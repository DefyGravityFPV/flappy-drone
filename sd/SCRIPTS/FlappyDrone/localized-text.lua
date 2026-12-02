-- Packed localized text for the EdgeTX color LCD. See FONT-LICENSES.txt.
local Text = {}
local floor, max, min = math.floor, math.max, math.min
local sourceHeight, maximumWidth = 20, 480
local packLimit, cacheLimit = 56 * 1024, 20 * 1024
local zero, ink = string.char(0), string.char(255)

local function read(ioFile, length)
    local ok, data = pcall(io.read, ioFile, length)
    if ok and type(data) == "string" and #data == length then return data end
end

local function readPack(root, locale, freeMemory)
    local ok, file = pcall(io.open, root .. "locale-" .. locale .. ".bin", "r")
    if not ok or not file then return end
    local header = read(file, 11)
    local length, count, rtl
    if header and string.sub(header, 1, 4) == "FDF1" then
        length, count, rtl = string.unpack("<I4I2I1", header, 5)
    end
    local free = freeMemory and freeMemory()
    local data
    if length and length > 0 and length <= packLimit and count > 0 and count <= 192 and rtl <= 1
        and (type(free) ~= "number" or free >= length * 2 + count * 160 + 48 * 1024) then
        data = read(file, length)
    end
    pcall(io.close, file)
    if not data then return end

    local entries, position = {}, 1
    for _ = 1, count do
        if position + 2 > length then return end
        local keyLength, partCount, first = string.unpack("<I2I1", data, position)
        position = first + keyLength
        if keyLength < 1 or keyLength > 128 or position > length or partCount < 1 or partCount > 2 then return end
        local key = string.sub(data, first, position - 1)
        if entries[key] then return end
        local shapes = {}
        for part = 1, partCount do
            if position + 1 > length then return end
            local width
            width, position = string.unpack("<I2", data, position)
            if width > maximumWidth then return end
            local stride = (width + 7) // 8
            local nextPosition = position + stride * sourceHeight
            if nextPosition > length + 1 then return end
            shapes[part] = {start = position, width = width, stride = stride}
            position = nextPosition
        end
        entries[key] = shapes
    end
    if position == length + 1 then return data, entries, rtl == 1 end
end

local function scaledWidth(shape, height)
    return shape.width == 0 and 0 or max(1, floor(shape.width * height / sourceHeight + 0.5))
end

function Text.new(root, locale, freeMemory)
    if type(locale) ~= "string" or not lcd or type(lcd.drawBitmapPattern) ~= "function"
        or (not string.match(locale, "^[a-z][a-z]$") and not string.match(locale, "^[a-z][a-z]_[a-z][a-z]$")) then return end
    local data, entries, rtl = readPack(root, locale, freeMemory)
    if not data then return end

    local cache, order, cacheBytes = {}, {}, 0
    local function layout(key, height, argument)
        if type(height) ~= "number" or height < 8 or height > 32 or height ~= floor(height) then return end
        local entry = entries[key]
        if not entry then return end
        if #entry == 1 then return entry, scaledWidth(entry[1], height) end

        if type(argument) ~= "number" and type(argument) ~= "string" then return end
        local value = tostring(argument)
        if #value > 32 then return end
        local parts = {entry[rtl and 2 or 1]}
        local localized = entries[value]
        if localized and #localized == 1 then
            parts[#parts + 1] = localized[1]
        else
            for i = 1, #value do
                local literal = entries["@" .. string.sub(value, i, i)]
                if not literal then return end
                parts[#parts + 1] = literal[1]
            end
        end
        parts[#parts + 1] = entry[rtl and 1 or 2]
        local width = 0
        for _, part in ipairs(parts) do width = width + scaledWidth(part, height) end
        return parts, width
    end

    local function measure(key, height, argument)
        local _, width = layout(key, height, argument)
        return width
    end

    local function draw(x, y, key, flags, height, argument)
        local cacheKey = height .. ":" .. key .. "\0" .. tostring(argument)
        local mask = cache[cacheKey]
        if not mask then
            local parts, width = layout(key, height, argument)
            if not parts or width > maximumWidth then return false end
            if width == 0 then return true end
            local rows, offsets, bits, pixels = {}, {}, {}, {}
            for _, part in ipairs(parts) do
                local w = scaledWidth(part, height)
                for i = 0, w - 1 do
                    local sx = min(part.width - 1, floor((i + 0.5) * part.width / w))
                    offsets[i + 1], bits[i + 1] = sx // 8, 128 >> (sx % 8)
                end
                if w > 0 then
                    for row = 1, height do
                        local sy = min(sourceHeight - 1, floor((row - 0.5) * sourceHeight / height))
                        local start = part.start + sy * part.stride
                        for i = 1, w do
                            pixels[i] = string.byte(data, start + offsets[i]) & bits[i] ~= 0 and ink or zero
                        end
                        rows[row] = (rows[row] or "") .. table.concat(pixels, "", 1, w)
                    end
                end
            end
            mask = string.pack("<I2I2", width, height) .. table.concat(rows)
            while cacheBytes + #mask > cacheLimit and #order > 0 do
                local oldest = table.remove(order, 1)
                cacheBytes, cache[oldest] = cacheBytes - #cache[oldest], nil
            end
            if #mask <= cacheLimit then
                order[#order + 1], cache[cacheKey], cacheBytes = cacheKey, mask, cacheBytes + #mask
            end
        end
        lcd.drawBitmapPattern(mask, x, y, flags)
        return true
    end

    return {measure = measure, draw = draw}
end

return Text
