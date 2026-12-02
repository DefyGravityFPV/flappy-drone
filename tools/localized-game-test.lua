-- Pass the root of an extracted standalone SD package.
local sd = assert(arg[1], "Pass an extracted Flappy Drone SD package")
local gamePath = "/SCRIPTS/TOOLS/Flappy Drone.lua"
local data = "/SCRIPTS/FlappyDrone/"
local enter, back = 100, 101

local function host(options)
  local width, height = options.compact and 320 or 480, options.compact and 240 or 320
  local display = {masks = {}, text = {}}
  local fixture = {display = display, opened = {}, atlasReadSizes = {}, loads = 0, reads = 0, audio = 0, settings = 0}
  local files, atlasFiles, tick = {}, {}, 0
  if options.override then files[data .. "language.txt"] = options.override end
  local function atlasPath(path)
    return string.match(path, "^" .. data .. "locale%-[a-z_]+%.bin$")
  end
  local function disk(path)
    if not atlasPath(path) or options.missingAtlas then return end
    return io.open(sd .. path, "rb")
  end
  local env = setmetatable({
    LCD_W = width, LCD_H = height, SMLSIZE = 1, MIDSIZE = 2, DBLSIZE = 4,
    BOLD = 8, CENTER = 16, RIGHT = 32, TINSIZE = 1,
    EVT_VIRTUAL_ENTER = enter, EVT_VIRTUAL_EXIT = back,
    getTime = function() return tick end,
    getStickMode = function() return 2 end,
    getAvailableMemory = function() return options.memory or 512 * 1024 end,
    getVersion = function()
      local board = options.compact and "pa01" or "tx15"
      local patch = options.oldFirmware and 2 or 6
      return "2.12." .. patch, board, 2, 12, patch, "EdgeTX"
    end,
    getGeneralSettings = function()
      fixture.settings = fixture.settings + 1
      return {language = options.language, voice = options.voice}
    end,
    MIXSRC_THR = 31,
    getValue = function(index) if index == 31 then return 0 end end,
    model = {getModule = function(slot) return {Type = options.rfOn and slot == 1 and 1 or 0} end},
    playTone = function() fixture.audio = fixture.audio + 1 end,
    playFile = function() fixture.audio = fixture.audio + 1 end,
    fstat = function(path)
      fixture.reads = fixture.reads + 1
      if files[path] then return {size = #files[path], attrib = 0} end
      local file = disk(path)
      if file then
        local size = file:seek("end")
        file:close()
        return {size = size, attrib = 0}
      end
    end,
    io = {
      open = function(path, mode)
        assert(string.sub(path, 1, #data) == data, "Unexpected SD path: " .. path)
        if mode == "w" then
          files[path] = ""
          return {path = path}
        end
        fixture.reads = fixture.reads + 1
        if files[path] then return {path = path, offset = 1} end
        local file = disk(path)
        if file then
          fixture.opened[path] = (fixture.opened[path] or 0) + 1
          atlasFiles[file] = path
          return file
        end
      end,
      read = function(file, length)
        if type(file) == "userdata" then
          local path = atlasFiles[file]
          fixture.atlasReadSizes[path] = math.max(length, fixture.atlasReadSizes[path] or 0)
          return file:read(length)
        end
        local bytes = string.sub(files[file.path], file.offset, file.offset + length - 1)
        file.offset = file.offset + #bytes
        return bytes
      end,
      write = function(file, value)
        files[file.path] = files[file.path] .. value
        return file
      end,
      close = function(file)
        if type(file) == "userdata" then
          atlasFiles[file] = nil
          return file:close()
        end
      end,
    },
    lcd = {
      RGB = function(color) return color << 8 end,
      clear = function() end,
      drawFilledRectangle = function() end,
      drawLine = function() end,
      drawText = function(_, y, label)
        display.text[label] = y
      end,
      drawBitmapPattern = function(mask, x, y)
        assert(type(mask) == "string" and #mask >= 5, "Truncated LCD mask")
        local w, h = string.unpack("<I2I2", mask)
        assert(w > 0 and h > 0 and #mask == 4 + w * h, "LCD mask dimensions disagree with its bytes")
        assert(x >= 0 and y >= 0 and x + w <= width and y + h <= height, "Localized mask clips the display")
        assert(string.find(mask, string.char(255), 5, true), "Localized mask has no visible pixels")
        display.masks[#display.masks + 1] = {bytes = mask, y = y}
      end,
    },
  }, {__index = _G})
  env._G = env
  env.loadScript = function(path)
    fixture.loads = fixture.loads + 1
    return loadfile(sd .. path, "t", env)
  end
  fixture.env = env
  local game = assert(loadfile(sd .. gamePath, "t", env))()
  game.init()
  function fixture.advance(event)
    tick = tick + 5
    display.masks, display.text = {}, {}
    return game.run(event or 0)
  end
  return fixture
end

local function renderer(fixture, locale)
  local module = assert(loadfile(sd .. data .. "localized-text.lua", "t", fixture.env))()
  return assert(module.new(data, locale, fixture.env.getAvailableMemory), "Missing pack: " .. locale)
end

local function expectedMask(fixture, locale, key, height, limit, argument)
  local text = renderer(fixture, locale)
  local width = assert(text.measure(key, height, argument), "Missing translated key: " .. key .. " / " .. locale)
  if limit and width > limit then height = math.max(8, math.floor(height * limit / width)) end
  assert(text.draw(0, 0, key, 0, height, argument), "Pack did not draw translated key: " .. key)
  return assert(fixture.display.masks[#fixture.display.masks]).bytes
end

local function includesMask(display, expected, y)
  for _, mask in ipairs(display.masks) do
    if mask.bytes == expected and mask.y == y then return true end
  end
  return false
end

local function verifyPlaying(options, locale)
  local game = host(options)
  assert(game.opened[data .. "locale-" .. locale .. ".bin"], "Launcher did not open " .. locale)
  for path in pairs(game.opened) do
    assert(path == data .. "locale-" .. locale .. ".bin", "Launcher opened an unrelated language pack")
  end
  local scoreboard = expectedMask(game, locale, "SCORE", 15)
  local practice = expectedMask(game, locale, "Practice with the left stick", 15, 202)
  local start = expectedMask(game, locale, "%s  Fly", 16, 102, "OK")
  assert(game.advance() == 0 and includesMask(game.display, practice, 79), "Title text was not translated for " .. locale)
  assert(includesMask(game.display, start, 282), "Title action was not translated for " .. locale)
  assert(game.advance(enter) == 0 and includesMask(game.display, scoreboard, 3), "Game HUD was not translated for " .. locale)
  assert(game.advance(back) == 0 and game.advance(back) ~= 0, "Localization changed pause or exit controls")
  return practice
end

local function verifyCompact(locale)
  local game = host({language = locale, compact = true})
  assert(game.advance() == 0 and #game.display.masks >= 3, locale .. " did not draw the compact title")
  assert(game.advance(enter) == 0, locale .. " did not start from the compact title")
  local numberY = assert(game.display.text["0"], locale .. " did not draw the compact HUD numbers")
  local labels = 0
  for _, label in ipairs(game.display.masks) do
    if label.y == 15 then
      local width, height = string.unpack("<I2I2", label.bytes)
      assert(height >= 15, locale .. " drew an undersized compact HUD label")
      local firstNumber = 5 + width * (numberY - label.y)
      assert(not string.find(label.bytes, string.char(255), firstNumber, true),
        locale .. " drew compact HUD label ink over the number")
      labels = labels + 1
    end
  end
  assert(labels == 2, locale .. " did not localize both compact HUD labels")
  assert(game.advance(back) == 0 and game.advance(back) ~= 0, locale .. " broke compact pause or exit")
end

local function verifyPacks()
  local fixture = host({language = "EN"})
  local languages = "ar cs da de es fi fr he hi hu id it ja ko nl pl pt_br ro ru sk sv th tr uk vi zh_cn zh_tw"
  local labels = {
    {"Practice with the left stick", 12}, {"SCORE", 12}, {"Choose an RF-off game model.", 13},
    {"%s  Fly", 16, "SF / OK"}, {"%s  Credits", 12, "PAGE>"}, {"%s  Credits", 12, "Hold OK"},
    {"BEST  %d", 12, "2031"},
  }
  local compactLabels = {
    {"Practice with the left stick", 134}, {"%s  Fly", 68, "SF / OK"},
    {"RF lockout", 157}, {"Internal RF: Unknown", 157}, {"Internal RF: Off", 118},
    {"External RF: Unknown", 157}, {"Record could not be verified.", 157},
    {"Choose an RF-off game model.", 285}, {"RTN  Exit", 285},
  }
  for locale in string.gmatch(languages, "%S+") do
    fixture.display.masks = {}
    local text = renderer(fixture, locale)
    for _, label in ipairs(labels) do
      local key, size, argument = table.unpack(label)
      assert(text.measure(key, size, argument), locale .. " missing " .. key)
      assert(text.draw(0, 0, key, 0, size, argument), locale .. " could not draw " .. key)
    end
    assert(#fixture.display.masks == #labels, locale .. " produced an incomplete LCD mask set")
    assert(text.measure("BEST  %d", 12, "2031") > text.measure("BEST  %d", 12, "0"),
      locale .. " does not size a formatted score for its digit count")
    for _, label in ipairs(compactLabels) do
      local key, limit, argument = table.unpack(label)
      local width = assert(text.measure(key, 8, argument), locale .. " missing " .. key)
      assert(width <= limit, locale .. " cannot fit compact LCD label " .. key)
    end
    verifyCompact(locale)
  end
end

local function verify()
  verifyPacks()
  local simplified = verifyPlaying({language = "CN", voice = "TW"}, "zh_cn")
  local traditional = verifyPlaying({language = "TW", voice = "CN"}, "zh_tw")
  assert(simplified ~= traditional, "Simplified and Traditional Chinese render the same practice text")
  verifyPlaying({language = "JP"}, "ja")
  verifyPlaying({language = "ar-SA"}, "ar")
  verifyPlaying({language = "FR"}, "fr")
  assert(verifyPlaying({language = "EN", override = "zh-Hant\n"}, "zh_tw") == traditional)
  verifyPlaying({language = "FR", override = "invalid\n"}, "fr")

  local rf = host({language = "TW", compact = true, rfOn = true})
  local rfTitle = expectedMask(rf, "zh_tw", "RF lockout", 21, 157)
  local rfInstruction = expectedMask(rf, "zh_tw", "Choose an RF-off game model.", 18, 285)
  local rfExit = expectedMask(rf, "zh_tw", "RTN  Exit", 18, 285)
  assert(rf.advance() == 0 and includesMask(rf.display, rfTitle, 41), "Compact RF lockout was not localized")
  assert(includesMask(rf.display, rfInstruction, 132) and includesMask(rf.display, rfExit, 218),
    "RF setup and exit instructions were not localized")
  assert(rf.advance(enter) == 0 and rf.audio == 0 and rf.advance(back) ~= 0, "Localization bypassed RF lockout")

  for _, fallback in ipairs({{missingAtlas = true}, {memory = 512}}) do
    fallback.language = "CN"
    local game = host(fallback)
    assert(game.advance() == 0 and #game.display.masks == 0 and game.display.text["Practice with the left stick"],
      "Missing font or insufficient heap did not fall back to English")
    if fallback.memory then
      assert(game.atlasReadSizes[data .. "locale-zh_cn.bin"] == 11,
        "Low-memory fallback attempted to load the atlas body without enough heap")
    end
  end

  local old = host({language = "CN", override = "zh-tw", oldFirmware = true})
  assert(old.advance() == 0 and old.display.text["Firmware lockout"] and old.display.text["RTN  Exit"],
    "Firmware check did not retain the standalone English safety message")
  assert(old.loads == 0 and old.reads == 0 and old.settings == 0 and #old.display.masks == 0,
    "Localization touched the SD or radio settings before firmware verification")
  assert(old.advance(enter) == 0 and old.audio == 0 and old.advance(back) ~= 0, "Localization bypassed firmware lockout")

  print("All 27 atlas packs passed. Packaged launcher localization, SD overrides and safety fallback passed.")
end

local strings = getmetatable("")
local index = strings.__index
strings.__index = nil
local ok, problem = pcall(verify)
strings.__index = index
assert(ok, problem)
