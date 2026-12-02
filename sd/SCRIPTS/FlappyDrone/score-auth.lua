-- SHA-256 and HMAC adapted from Grand Theft Drone's save_auth.lua.
-- Copyright (c) 2026 DefyGravityFPV / Variable Gravity and Grand Theft Drone contributors.
-- See /SCRIPTS/FlappyDrone/LICENSE.txt.

local Auth = {}

local mask = 0xffffffff
local rounds = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
}

local function rotate(word, bits)
    return ((word >> bits) | (word << (32 - bits))) & mask
end

local function wordBytes(word)
    return string.char((word >> 24) & 255, (word >> 16) & 255, (word >> 8) & 255, word & 255)
end

local initial = {0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19}

local function compress(digest, words, message, start)
    for i = 1, 16 do
        local a, b, c, d = string.byte(message, start + (i - 1) * 4, start + i * 4 - 1)
        words[i] = (a << 24) | (b << 16) | (c << 8) | d
    end
    for i = 17, 64 do
        local a, b = words[i - 15], words[i - 2]
        local smallA = rotate(a, 7) ~ rotate(a, 18) ~ (a >> 3)
        local smallB = rotate(b, 17) ~ rotate(b, 19) ~ (b >> 10)
        words[i] = (words[i - 16] + smallA + words[i - 7] + smallB) & mask
    end
    local a, b, c, d, e, f, g, h = table.unpack(digest)
    for i = 1, 64 do
        local s1 = rotate(e, 6) ~ rotate(e, 11) ~ rotate(e, 25)
        local choose = (e & f) ~ ((~e) & g)
        local first = (h + s1 + choose + rounds[i] + words[i]) & mask
        local s0 = rotate(a, 2) ~ rotate(a, 13) ~ rotate(a, 22)
        local majority = (a & b) ~ (a & c) ~ (b & c)
        h, g, f, e, d, c, b, a = g, f, e, (d + first) & mask, c, b, a, (first + s0 + majority) & mask
    end
    digest[1], digest[2], digest[3], digest[4] = (digest[1] + a) & mask, (digest[2] + b) & mask,
        (digest[3] + c) & mask, (digest[4] + d) & mask
    digest[5], digest[6], digest[7], digest[8] = (digest[5] + e) & mask, (digest[6] + f) & mask,
        (digest[7] + g) & mask, (digest[8] + h) & mask
end

local function sha256(message, prefix)
    local digest = {table.unpack(prefix or initial)}
    local length = #message + (prefix and 64 or 0)
    -- The score store bounds all inputs well below the 32-bit byte-length limit.
    message = message .. "\128" .. string.rep("\0", (55 - length) % 64) .. "\0\0\0\0" .. wordBytes(length * 8)
    local words = {}
    for start = 1, #message, 64 do compress(digest, words, message, start) end
    for i = 1, #digest do digest[i] = wordBytes(digest[i]) end
    return table.concat(digest)
end

function Auth.hex(bytes)
    return (string.gsub(bytes, ".", function(byte) return string.format("%02x", string.byte(byte)) end))
end

local function unhex(bytes)
    return (string.gsub(bytes, "..", function(pair) return string.char(tonumber(pair, 16)) end))
end

local cachedKey, innerPrefix, outerPrefix

local function prepareKey(key)
    local inner, outer = {}, {}
    for i = 1, 64 do
        local byte = string.byte(key, i) or 0
        inner[i], outer[i] = string.char(byte ~ 0x36), string.char(byte ~ 0x5c)
    end
    -- Keep the two key-only SHA blocks for the current installation.
    innerPrefix, outerPrefix = {table.unpack(initial)}, {table.unpack(initial)}
    compress(innerPrefix, {}, table.concat(inner), 1)
    compress(outerPrefix, {}, table.concat(outer), 1)
    cachedKey = key
end

function Auth.hmac(key, message)
    if #key > 64 then key = sha256(key) end
    if key ~= cachedKey then prepareKey(key) end
    return sha256(sha256(message, innerPrefix), outerPrefix)
end

function Auth.readKey(file)
    if type(file) ~= "string" then return end
    local key = string.match(file, "^FDKEY1\n([0-9a-f]+)\n$")
    if key and #key == 64 then return unhex(key) end
end

function Auth.newKey(context)
    -- EdgeTX does not provide a Lua CSPRNG. Mix per-launch device/time input
    -- with the process's PRNG and object identity for a local installation key.
    local key = sha256("Flappy Drone local installation\0" .. context .. "\0" .. tostring({})
        .. "\0" .. tostring(math.random(0, 1073741823)) .. "\0" .. tostring(math.random(0, 1073741823)))
    return key, "FDKEY1\n" .. Auth.hex(key) .. "\n"
end

function Auth.mac(key, scope, body)
    return Auth.hex(Auth.hmac(key, "flappy-drone\0score\0v1\0" .. scope .. "\0" .. body))
end

function Auth.seal(key, scope, body)
    return "FDSEALED1\n" .. body .. "\n" .. Auth.mac(key, scope, body) .. "\n"
end

function Auth.open(key, scope, file)
    if type(file) ~= "string" or #file > 256 then return end
    local body, signed = string.match(file, "^FDSEALED1\n([^\n]+)\n([0-9a-f]+)\n$")
    if not body or #signed ~= 64 then return end
    local expected, different = Auth.mac(key, scope, body), 0
    for i = 1, #expected do
        different = different | (string.byte(expected, i) ~ string.byte(signed, i))
    end
    if different == 0 then return body end
end

return Auth
