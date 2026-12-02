-- Pass the root of an extracted SD package, or use the source SD tree.
local sd = arg[1] or "sd"
local language = dofile(sd .. "/SCRIPTS/FlappyDrone/radio-language.lua")

local function verify()
  -- These are EdgeTX's menu codes, which the Lua API reports in uppercase.
  local stock = {
    CN = "zh_cn", CZ = "cs", DA = "da", DE = "de", EN = "en", ES = "es", FI = "fi",
    FR = "fr", HE = "he", HU = "hu", IT = "it", JP = "ja", KO = "ko", NL = "nl",
    PL = "pl", PT = "pt_br", RU = "ru", SE = "sv", SK = "sk", TW = "zh_tw", UA = "uk",
  }
  for code, expected in pairs(stock) do
    assert(language.detect(function() return {language = code, voice = "en"} end) == expected, code)
  end

  local variants = {
    {" es-MX ", "es"}, {"fr_CA", "fr"}, {"pt-PT", "pt_br"}, {"PT-BR", "pt_br"},
    {"uk-UA", "uk"}, {"ru-RU", "ru"}, {"id-ID", "id"}, {"in", "id"}, {"iw-IL", "he"},
    {"vi", "vi"}, {"tr", "tr"}, {"ro", "ro"}, {"ar-SA", "ar"}, {"hi-IN", "hi"}, {"th", "th"},
    {"zh", "zh_cn"}, {"zh-CN", "zh_cn"}, {"zh-SG", "zh_cn"}, {"zh-Hans", "zh_cn"},
    {"zh-Hans-HK", "zh_cn"}, {"zh_TW", "zh_tw"}, {"zh-HK", "zh_tw"},
    {"zh_MO", "zh_tw"}, {"zh-Hant", "zh_tw"}, {"zh-Hant-CN", "zh_tw"},
  }
  for _, variant in ipairs(variants) do
    assert(language.normalize(variant[1]) == variant[2], variant[1])
  end

  assert(language.detect() == "en")
  assert(language.detect(function() error("missing settings") end) == "en")
  assert(language.detect(function() return "not a table" end) == "en")
  assert(language.detect(function() return {language = "XX", voice = "es"} end) == "en")
  assert(language.detect(function() return {language = "", voice = "zh-Hant"} end) == "zh_tw")
  assert(language.detect(function() return {voice = "pt"} end) == "pt_br")
  assert(language.normalize("zh__tw") == nil)
    assert(language.normalize("zh2") == nil)
  assert(language.normalize("en-") == nil)
  assert(language.normalize("es\0") == nil)
end

-- EdgeTX does not expose the standard Lua string method metatable.
local strings = getmetatable("")
local index = strings.__index
strings.__index = nil
local ok, problem = pcall(verify)
strings.__index = index
assert(ok, problem)
print("Radio locale detection passed for EdgeTX menu codes and regional aliases.")
