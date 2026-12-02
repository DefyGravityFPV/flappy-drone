-- Run with Lua 5.3 against the root of an extracted EdgeTX ZIP.
local sd = assert(arg[1], "Pass an extracted Flappy Drone SD package")
local data = "/SCRIPTS/FlappyDrone/"
local launcher = "/SCRIPTS/TOOLS/Flappy Drone.lua"
local rfBands, bandHeight, reserve = 6, 16, 12 * 1024
local enter, back, holdEnter, repeatEnter, releaseHeldEnter = 100, 101, 103, 104, 105
local glyphWidths = {[1] = 5, [2] = 9, [4] = 14}

local function artBand(path)
  local menu = tonumber(string.match(path, "^" .. data .. "menu%-(%d+)%.bmp$"))
  local lockout = tonumber(string.match(path, "^" .. data .. "rf%-lock%-(%d+)%.bmp$"))
  return menu, lockout
end

-- Model stock switch metadata independently of the launcher profile selection.
-- `2` is a maintained switch. `1` is spring-return in EdgeTX metadata.
local radios = {
  {"tx15", 3, 480, 320, "SF", {SF = 1}},
  {"tx16smk3", 3, 800, 480, "SH", {SF = 2, SH = 2}},
  {"gx15", 4, 480, 320, "SH", {SF = 2, SH = 1}},
  {"gx10", 6, 320, 240, "SH", {SA = 1, SF = 3, SH = 1}},
  {"t15pro", 3, 480, 320, "SF", {SF = 2}},
  {"t15h7", 5, 480, 320, "SF", {SF = 1}},
  {"t18h7", 5, 480, 272, "SH", {SF = 2, SH = 1}},
  {"t22", 3, 480, 320, "SG", {SF = 2, SG = 1, SH = 1}},
  {"pa01", 3, 320, 240, "SF", {SD = 1, SE = 1, SF = 1}},
  {"st16", 3, 480, 320, "SG", {SF = 2, SG = 1, SH = 1}},
  {"c14", 3, 480, 272, false, {SA = 3, SE = 2, SF = 2}},
  {"v12", 3, 320, 240, "SD", {SD = 1}},
  {"v15", 5, 480, 272, "SF", {SF = 1}},
  {"h17", 5, 480, 272, "SG", {SG = 1}},
}

local function radio(profile, mode, patch, options)
  local target, _, width, height, _, switches = table.unpack(profile)
  options = options or {}
  local fixture = {horizontal = 0, vertical = 0, rf = options.rf or {0, 0}, rfReads = {0, 0},
    loaded = 0, opened = 0, playfieldOpens = 0, rfArtOpens = 0, rfArtPaints = 0, rfHeaders = 0, rfIconPaints = 0,
    memoryReads = 0, availableMemory = options.availableMemory or 512 * 1024, audio = 0, lockoutLabels = {},
    files = options.files or {}, storageStats = 0, storageReads = 0, storageWrites = 0, storageMoves = 0,
    modeReads = 0, modeCloses = 0,
    primitives = 0, switch = {}, shown = {}, textBounds = {}, frameText = {}}
  local thr, ele, firstSwitch = 31, 32, 41
  local left = (mode == 2 or mode == 4) and thr or ele
  local sources = {THR = thr, ELE = ele}
  local names = {[thr] = "Thr", [ele] = "Ele"}
  for name in pairs(switches) do
    local index = firstSwitch + string.byte(name, 2) - string.byte("A")
    sources[name], names[index] = index, name
    fixture.switch[name] = name == options.heldSwitch and 1024 or -1024
  end

  local function check(ok, message)
    assert(ok, target .. " (mode " .. mode .. ", 2.12." .. patch .. "): " .. message)
  end
  local function inside(x, y, w, h)
    fixture.primitives = fixture.primitives + 1
    check(w > 0 and h > 0 and x >= 0 and y >= 0 and x + w <= width and y + h <= height,
      string.format("drawing outside the display: %.1f, %.1f, %.1f, %.1f", x, y, w, h))
  end
  local function artKeepsWarningVisible(x, y, w, h)
    for _, label in ipairs(fixture.lockoutLabels) do
      check(x >= label.right or x + w <= label.left or y >= label.bottom or y + h <= label.top,
        "RF artwork covers a lockout label")
    end
  end
  local function lookup(name)
    return sources[string.upper(name)]
  end
  local function read(id)
    if id == left then return fixture.vertical end
    if id == thr or id == ele then return fixture.horizontal end
    return fixture.switch[names[id]]
  end

  local tick = 0
  local getVersion = options.getVersion
  if getVersion == nil then
    getVersion = function() return "2.12." .. patch, target, 2, 12, patch, "EdgeTX" end
  end
  local savedMode = options.modeSettings
  if savedMode == nil then
    -- Stock EdgeTX writes a zero-based mode as a top-level YAML setting.
    savedMode = "manuallyEdited: 1\r\nsemver: 2.12." .. patch .. "\r\nboard: " .. target
      .. "\r\ncalib:\r\n   LH:\r\n      mid: 1023\r\nstickMode: " .. (mode - 1) .. "\r\n"
  end
  local env = setmetatable({
    LCD_W = width, LCD_H = height,
    SMLSIZE = 1, MIDSIZE = 2, DBLSIZE = 4, BOLD = 8, CENTER = 16, RIGHT = 32,
    EVT_VIRTUAL_ENTER = not options.rawKeys and enter or nil, EVT_ENTER_BREAK = enter,
    EVT_VIRTUAL_EXIT = not options.rawKeys and back or nil, EVT_EXIT_BREAK = back, EVT_VIRTUAL_NEXT_PAGE = 102,
    EVT_VIRTUAL_ENTER_LONG = not options.rawKeys and holdEnter or nil, EVT_ENTER_LONG = holdEnter,
    MIXSRC_THR = thr, MIXSRC_ELE = ele, MIXSRC_FIRST_SWITCH = firstSwitch,
    getTime = function() return tick end,
    getVersion = getVersion or nil,
    getAvailableMemory = not options.noMemoryApi and function()
      fixture.memoryChecked = true
      fixture.memoryReads = fixture.memoryReads + 1
      if fixture.availableMemory == "throws" then error("Memory report unavailable") end
      return fixture.availableMemory
    end or nil,
    collectgarbage = function(operation)
      if operation == "collect" then fixture.bandReleasePending = false end
    end,
    getStickMode = patch >= 5 and not options.noLiveMode and function() return mode end or nil,
    getValue = read,
    getSourceValue = not options.legacySource and read or nil,
    getSourceIndex = not options.legacySource and lookup or nil,
    getSourceName = function(index) return names[index] end,
    getFieldInfo = function(name)
      local id = lookup(name)
      return id and {id = id, name = names[id]} or nil
    end,
    getSwitchInfo = not options.noSwitchInfo and function(index)
      local name = names[index]
      local kind = switches[name]
      return kind and {type = kind, isCustomisableSwitch = name == options.customSwitch} or nil
    end or nil,
    model = {getModule = function(index)
      fixture.rfReads[index + 1] = fixture.rfReads[index + 1] + 1
      local value = fixture.rf[index + 1]
      if value == "throws" then error("RF module unavailable") end
      if value ~= nil then return {Type = value} end
    end},
    playTone = function() fixture.audio = fixture.audio + 1 end,
    playFile = function() fixture.audio = fixture.audio + 1 end,
    fstat = function(path)
      fixture.storageStats = fixture.storageStats + 1
      local content = fixture.files[path]
      if content then return {size = #content, attrib = 0} end
    end,
    rename = not options.noRename and function(from, to)
      if fixture.failMove or fixture.files[from] == nil or fixture.files[to] ~= nil then return 4 end
      fixture.files[from], fixture.files[to] = nil, fixture.files[from]
      fixture.storageMoves = fixture.storageMoves + 1
      return 0
    end or nil,
    Bitmap = {
      open = function(path)
        fixture.opened = fixture.opened + 1
        local menu, lockout = artBand(path)
        if menu or lockout then
          check(fixture.memoryChecked and fixture.headerChecked == path,
            "Stripe decoded without memory and header checks")
          fixture.bandReleasePending = true
        end
        if path == data .. "playfield.bmp" then
          fixture.playfieldOpens = fixture.playfieldOpens + 1
        elseif lockout then
          check(lockout == fixture.rfArtOpens + 1 and lockout <= rfBands, "Unexpected RF stripe request")
          fixture.rfArtOpens = fixture.rfArtOpens + 1
          if lockout == 2 and options.rfArt == "throws" then error("RF art load failed") end
          if lockout == 2 and options.rfArt == "wrong size" then
            return {width = 121, height = bandHeight, rfArt = lockout}
          end
        end
        local handle = assert(io.open(sd .. path, "rb"))
        local header = handle:read(54)
        handle:close()
        check(string.sub(header, 1, 2) == "BM", "Invalid bitmap in package")
        local w, h = string.unpack("<i4i4", header, 19)
        if lockout then check(w == 120 and h == bandHeight, "RF stripe size is not 120 x 16") end
        if menu then check(w == 480 and h == bandHeight, "Menu stripe size is not 480 x 16") end
        return {width = w, height = h, rfArt = lockout}
      end,
      getSize = function(bitmap)
        if bitmap.rfArt == 2 and options.rfArt == "size throws" then error("RF art size unavailable") end
        return bitmap.width, bitmap.height
      end,
    },
    lcd = {
      RGB = function(rgb) return rgb << 8 end,
      clear = function() end,
      drawFilledRectangle = function(x, y, w, h, color)
        inside(x, y, w, h)
        if x == 0 and y == 0 and w == width and h == height then fixture.lockoutLabels = {} end
        if w == 120 and h == 96 then
          artKeepsWarningVisible(x, y, w, h)
          fixture.rfIconPaints = fixture.rfIconPaints + 1
        end
        if color == (0x85E5D1 << 8) and w >= 80 and h >= 15 then
          fixture.buttonRight = x + w
        end
      end,
      drawLine = function(x, y, x2, y2)
        inside(x, y, 1, 1)
        inside(x2, y2, 1, 1)
      end,
      drawText = function(x, y, value, flags)
        fixture.shown[value] = true
        fixture.frameText[value] = (fixture.frameText[value] or 0) + 1
        inside(x, y, 1, 1)
        local face = (flags or 0) & 15
        -- EdgeTX's bold flag can select the full bold font even when it is
        -- combined with small. The native PA01 replay exposed that case.
        local advance = (face & 8) ~= 0 and 9 or glyphWidths[face] or 7
        local span = #value * advance
        local edge = (flags or 0) & 48
        if edge == 32 then x = x - span end
        if edge == 16 then x = x - span / 2 end
        local height = face == 4 and 27 or (face == 2 and 19 or 13)
        inside(x, y, math.max(span, 1), height)
        if fixture.frameText["RF lockout"] then
          fixture.lockoutLabels[#fixture.lockoutLabels + 1] = {left = x, right = x + span, top = y, bottom = y + height}
        end
        fixture.textBounds[value] = x + span
      end,
      drawBitmap = function(bitmap, x, y)
        if bitmap.rfArt then
          if bitmap.rfArt == 1 then fixture.rfX, fixture.rfY = x, y end
          check(bitmap.rfArt == fixture.rfArtPaints + 1 and x == fixture.rfX
            and y == fixture.rfY + (bitmap.rfArt - 1) * bandHeight, "RF stripes did not paint in order")
          artKeepsWarningVisible(x, y, bitmap.width, bitmap.height)
          fixture.rfArtPaints = fixture.rfArtPaints + 1
        end
        inside(x, y, bitmap.width, bitmap.height)
      end,
    },
    io = {
      -- Model radio settings and per-launch score files in memory.
      open = function(path, access)
        if path == "/RADIO/radio.yml" and access == "r" and savedMode then
          return {offset = 1, settings = true}
        end
        local menu, lockout = artBand(path)
        if access == "r" and (menu or lockout) then
          check(fixture.memoryChecked, "Artwork header opened without a memory check")
          if lockout then fixture.rfHeaders = fixture.rfHeaders + 1 end
          if lockout == 2 and options.rfArt == "missing" then return end
          local file = io.open(sd .. path, "rb")
          if file then return {art = file, path = path, rfArt = lockout} end
          return
        end
        if string.sub(path, 1, #data) == data then
          if access == "r" then
            fixture.storageReads = fixture.storageReads + 1
            if fixture.files[path] then return {path = path, offset = 1} end
          elseif access == "w" then
            fixture.storageWrites = fixture.storageWrites + 1
            fixture.files[path] = ""
            return {path = path}
          end
        end
      end,
      read = function(handle, size)
        if handle.art then
          check(size == 54, "Artwork preflight should read one bounded BMP header")
          fixture.headerChecked = handle.path
          local header = handle.art:read(size) or ""
          if handle.rfArt == 2 and options.rfArt == "header" then return "ZZ" .. string.sub(header, 3) end
          return header
        end
        if handle.settings then fixture.modeReads = fixture.modeReads + 1 end
        local content = handle.settings and savedMode or fixture.files[handle.path]
        local bytes = string.sub(content, handle.offset, handle.offset + size - 1)
        handle.offset = handle.offset + #bytes
        return bytes
      end,
      write = function(handle, bytes)
        fixture.files[handle.path] = fixture.files[handle.path] .. bytes
        return handle
      end,
      close = function(handle)
        if handle.art then return handle.art:close() end
        if handle.settings then fixture.modeCloses = fixture.modeCloses + 1 end
      end,
    },
  }, {__index = _G})
  for name, index in pairs(sources) do
    if not options.legacySource or name == "THR" or name == "ELE" then
      env["MIXSRC_" .. name] = index
    end
  end
  env._G = env
  env.loadScript = function(path)
    fixture.loaded = fixture.loaded + 1
    local chunk = assert(loadfile(sd .. path, "t", env))
    if path ~= data .. "scene.lua" then return chunk end
    return function()
      local scene = chunk()
      local new = scene.new
      scene.new = function(display)
        local rendition = new(display)
        local draw = rendition.draw
        rendition.draw = function(f, ui)
          fixture.f, fixture.ui = f, ui
          draw(f, ui)
        end
        return rendition
      end
      return scene
    end
  end
  local game = assert(loadfile(sd .. launcher, "t", env))()
  game.init()
  fixture.check = check
  function fixture.advance(event)
    tick = tick + 5
    local before = fixture.opened
    fixture.frameText = {}
    fixture.memoryChecked, fixture.headerChecked = false, nil
    local value = game.run(event or 0)
    check(fixture.opened - before <= 1, "More than one bitmap decoded on a callback")
    check(not fixture.bandReleasePending, "Decoded stripe was not released before the next callback")
    return value
  end
  function fixture.wait(frames)
    for _ = 1, frames do fixture.advance() end
  end
  function fixture.expect(state)
    check(fixture.ui and fixture.ui.state == state,
      "expected " .. state .. ", got " .. tostring(fixture.ui and fixture.ui.state))
  end
  return fixture
end

local function firstGap(fixture, centering)
  -- A centering stick returns to neutral with small jitter. The other case
  -- models holding the non-centering throttle slightly above midpoint.
  fixture.vertical = centering and 0 or 64
  for callback = 1, 80 do
    if centering then fixture.vertical = (callback % 5 - 2) * 10 end
    fixture.advance()
    if fixture.f.score > 0 then break end
  end
  fixture.check(fixture.f.score == 1 and not fixture.f.reason, "did not clear the first gap")
  fixture.vertical = -1024
  fixture.wait(30)
  fixture.expect("result")
  fixture.vertical = centering and 0 or 64
end

local function flightLifecycle(fixture, preferred, centering)
  local function shortcut()
    if not preferred then
      fixture.advance(enter)
      return
    end
    fixture.switch[preferred] = 1024
    fixture.advance()
    fixture.switch[preferred] = -1024
    fixture.advance()
  end

  -- Use the hardware shortcut when present and verify OK can retry everywhere.
  fixture.vertical = centering and 0 or 64
  shortcut()
  fixture.expect("playing")
  firstGap(fixture, centering)
  fixture.advance(enter)
  fixture.expect("playing")
  fixture.check(fixture.f.score == 0, "retry did not reset the score")
  firstGap(fixture, centering)
  shortcut()
  fixture.expect("playing")
  fixture.advance(back)
  fixture.expect("paused")
  local pausedTime = fixture.f.time
  fixture.wait(5)
  fixture.check(fixture.f.time == pausedTime, "paused flight advanced")
  fixture.advance(enter)
  fixture.expect("playing")
  fixture.advance(back)
  fixture.expect("paused")
  fixture.check(fixture.advance(back) ~= 0, "RTN did not exit")
end

local function blockedControls(fixture, spring, reason)
  fixture.check(fixture.advance(enter) == 0, reason .. " did not stay on the lockout screen after OK")
  if spring then
    fixture.switch[spring] = 1024
    fixture.check(fixture.advance() == 0, reason .. " did not stay on the lockout screen after " .. spring)
    fixture.switch[spring] = -1024
    fixture.advance()
  end
end

local function verifyScoreReset()
  local legacy = data .. "best-b.dat"
  local archive = legacy .. ".rejected-1"
  local oldScore = "FD1 83\n"
  for _, profile in ipairs({radios[1], radios[9]}) do
    local files = {[legacy] = oldScore}
    local locked = radio(profile, 2, profile[2], {files = files, rawKeys = profile == radios[9]})
    blockedControls(locked, "SF", "legacy score lockout")
    locked.check(locked.shown["Scores locked"] and locked.shown["Hold OK to reset."]
      and not locked.shown["Reset Endless best?"], "short OK or SF opened reset")
    locked.advance(holdEnter)
    locked.check(locked.frameText["Reset Endless best?"] and locked.frameText["Endless best resets to 0."]
      and locked.frameText["Release OK, then hold OK again."] and locked.frameText["RTN  Back"],
      "long OK did not open a readable confirmation")
    locked.advance(repeatEnter)
    locked.check(files[legacy] == oldScore and locked.storageMoves == 0 and locked.storageWrites == 0,
      "one continuous hold changed the save")
    locked.check(locked.advance(back) == 0 and locked.frameText["Scores locked"], "RTN did not cancel reset")
    locked.advance(holdEnter)
    locked.advance(releaseHeldEnter)
    locked.check(locked.storageMoves == 0, "long release changed the save")
    locked.advance(holdEnter)
    locked.check(locked.frameText["Fresh start ready"] and locked.frameText["Endless best is 0."]
      and files[legacy] == nil and files[archive] == oldScore and locked.storageMoves == 1,
      "confirmed reset did not preserve the legacy file and create a fresh start")
    locked.check(locked.advance(enter) == 0 and not locked.ui and locked.audio == 0,
      "reset completion or its release started a run")
    locked.check(locked.advance(back) ~= 0, "RTN did not exit the completion screen")

    local reopened = radio(profile, 2, profile[2], {files = files})
    reopened.advance()
    reopened.expect("ready")
    reopened.check(reopened.ui.best == 0 and reopened.storageWrites == 0, "reset did not leave a signed zero for relaunch")
    reopened.advance(enter)
    reopened.expect("playing")
  end

  local profile = radios[1]
  local failed = radio(profile, 2, profile[2], {files = {[legacy] = oldScore}})
  failed.failMove = true
  failed.advance(holdEnter)
  failed.advance(releaseHeldEnter)
  failed.advance(holdEnter)
  failed.check(failed.frameText["Reset failed. Check the SD card."] and failed.files[legacy] == oldScore
    and failed.storageWrites == 0 and failed.advance(back) ~= 0, "failed archive did not stay safely locked")

  local rf = radio(profile, 2, profile[2], {files = {[legacy] = oldScore}})
  rf.advance(holdEnter)
  rf.advance(releaseHeldEnter)
  rf.rf[2] = 5
  rf.advance(holdEnter)
  rf.check(rf.frameText["RF lockout"] and rf.storageMoves == 0 and rf.storageWrites == 0
    and rf.files[legacy] == oldScore and rf.advance(back) ~= 0, "live RF change did not take precedence over reset")

  local unsupported = radio(profile, 2, profile[2], {files = {[legacy] = oldScore}, noRename = true})
  unsupported.advance(holdEnter)
  unsupported.check(unsupported.frameText["Scores locked"] and not unsupported.shown["Hold OK to reset."]
    and unsupported.advance(back) ~= 0, "radio without file rename exposed an unusable reset")
end

local function firmwareBlocked(fixture, floor, spring, reason, detected)
  blockedControls(fixture, spring, reason)
  fixture.check(fixture.loaded == 0 and not fixture.ui, reason .. " loaded game modules")
  fixture.check(fixture.shown["Firmware lockout"] and fixture.shown["Detected: " .. detected]
    and fixture.shown["Requires EdgeTX 2.12." .. floor .. " or newer."]
    and fixture.shown["Update EdgeTX for this radio."], reason .. " did not show the firmware requirements")
  fixture.check(fixture.shown["RTN  Exit"] and fixture.advance(back) ~= 0, reason .. " trapped the player")
  fixture.check(fixture.opened == 0 and fixture.memoryReads == 0 and fixture.rfHeaders == 0
    and fixture.audio == 0 and fixture.modeReads == 0
    and fixture.storageStats == 0 and fixture.storageReads == 0 and fixture.storageWrites == 0 and fixture.rfReads[1] == 0
    and fixture.rfReads[2] == 0, reason .. " touched radio or game resources")
end

local function verifyFirmwareDetection()
  local gx10 = radios[4]
  local unverified = {
    {"missing version API", 3, false},
    {"throwing version API", 3, function() error("version unavailable") end},
    {"missing version text", 6, function() return nil, "gx10", 2, 12, 6, "EdgeTX" end},
    {"malformed version text", 6, function() return "2.12.6broken", "gx10", 2, 12, 6, "EdgeTX" end},
    {"partial version return", 6, function() return "2.12.6", "gx10", 2, 12, nil, "EdgeTX" end},
    {"conflicting version fields", 6, function() return "2.12.6", "gx10", 2, 12, 5, "EdgeTX" end},
    {"unidentified operating system", 6, function() return "2.12.6", "gx10", 2, 12, 6 end},
    {"different operating system", 6, function() return "2.12.6", "gx10", 2, 12, 6, "OpenTX" end},
  }
  for _, case in ipairs(unverified) do
    local name, floor, getVersion = table.unpack(case)
    local fixture = radio(gx10, 2, 6, {getVersion = getVersion, rawKeys = true})
    firmwareBlocked(fixture, floor, "SH", name, "Unverified")
    fixture.check(fixture.shown["Cannot verify EdgeTX firmware."], name .. " did not identify the verification problem")
  end

  local olderMinor = radio(gx10, 2, 6, {getVersion = function()
    return "2.11.106", "gx10", 2, 11, 106, "EdgeTX"
  end})
  firmwareBlocked(olderMinor, 6, "SH", "older minor version with a large patch", "2.11.106")
  olderMinor.check(olderMinor.shown["Firmware too old."], "an older minor version was misread")
end

local function checkRfCard(fixture, internal, external)
  local shown = fixture.frameText
  fixture.check(shown["RF lockout"] and shown["Choose an RF-off game model."]
    and shown["Or open Model Setup and set:"] and shown["Internal RF: Off"]
    and shown["External RF: Off"] and shown["RTN  Exit"], "RF lockout did not show the recovery instructions")
  -- An off slot appears once in the current status and once in the instructions.
  fixture.check((shown["Internal RF: " .. internal] or 0) >= (internal == "Off" and 2 or 1)
    and (shown["External RF: " .. external] or 0) >= (external == "Off" and 2 or 1),
    "RF lockout did not correctly identify the live module status")
end

local function verifyRfLockout()
  local tx15, gx10 = radios[1], radios[4]
  local rfBudget = 120 * bandHeight * 2 + reserve
  local startup = {
    {tx15, {4, 0}, "On", "Off"},
    {gx10, {0, 5}, "Off", "On"},
    {gx10, {nil, 0}, "Unknown", "Off"},
    {gx10, {0, "throws"}, "Off", "Unknown"},
  }
  for _, case in ipairs(startup) do
    local profile, rf, internal, external = table.unpack(case)
    local fixture = radio(profile, 2, profile[2], {rf = rf, availableMemory = rfBudget})
    fixture.advance()
    checkRfCard(fixture, internal, external)
    fixture.check(fixture.rfHeaders == 0 and fixture.opened == 0, "RF text must draw before artwork loads")
    blockedControls(fixture, profile[5], "startup RF lockout")
    fixture.wait(rfBands + 1)
    fixture.check(fixture.advance(back) ~= 0, "startup RF lockout trapped the player")
    fixture.check(fixture.loaded == 0 and fixture.opened == rfBands and fixture.rfArtOpens == rfBands
      and fixture.rfHeaders == rfBands and fixture.rfArtPaints == rfBands and fixture.rfIconPaints == 1
      and not fixture.ui and fixture.audio == 0 and fixture.modeReads == 0
      and fixture.storageStats == 0 and fixture.storageReads == 0 and fixture.storageWrites == 0,
      "startup RF lockout touched game resources")
  end

  for _, problem in ipairs({"missing", "header", "wrong size", "throws", "size throws"}) do
    local fixture = radio(gx10, 2, 6, {rf = {0, 5}, rfArt = problem})
    fixture.advance()
    checkRfCard(fixture, "Off", "On")
    blockedControls(fixture, "SH", "RF lockout with " .. problem .. " artwork")
    fixture.wait(rfBands + 1)
    local expectedOpens = (problem == "missing" or problem == "header") and 1 or 2
    fixture.check(fixture.advance(back) ~= 0 and fixture.rfHeaders == 2 and fixture.rfArtOpens == expectedOpens
      and fixture.opened == expectedOpens and fixture.rfArtPaints == 1 and fixture.rfIconPaints == 2
      and fixture.loaded == 0 and fixture.audio == 0
      and fixture.storageStats == 0 and fixture.storageReads == 0 and fixture.storageWrites == 0,
      "RF lockout did not replace the partially painted artwork with its drawn fallback")
  end

  for _, options in ipairs({{availableMemory = rfBudget - 1}, {availableMemory = 1000},
      {availableMemory = "throws"}, {noMemoryApi = true}}) do
    options.rf = {0, 5}
    local fixture = radio(gx10, 2, 6, options)
    fixture.advance()
    checkRfCard(fixture, "Off", "On")
    fixture.advance()
    fixture.availableMemory = rfBudget
    fixture.wait(rfBands + 1)
    fixture.check(fixture.advance(back) ~= 0 and fixture.rfHeaders == 0 and fixture.opened == 0
      and fixture.rfIconPaints == 2 and fixture.memoryReads == (options.noMemoryApi and 0 or 1),
      "Unknown or insufficient memory did not stop RF artwork before decoding")
  end
  local depleted = radio(gx10, 2, 6, {rf = {0, 5}, availableMemory = rfBudget})
  depleted.advance()
  checkRfCard(depleted, "Off", "On")
  depleted.advance()
  depleted.check(depleted.rfArtPaints == 1, "Low-memory RF fixture did not paint its first stripe")
  depleted.availableMemory = rfBudget - 1
  depleted.wait(rfBands + 1)
  depleted.check(depleted.memoryReads == 2 and depleted.rfHeaders == 1 and depleted.rfArtPaints == 1
    and depleted.rfIconPaints == 2 and depleted.advance(back) ~= 0,
    "Loss of memory between stripes did not repaint the RF fallback")

  local live = {
    {{4, 0}, "On", "Off"},
    {{0, 5}, "Off", "On"},
    {{4, 5}, "On", "On"},
    {{false, 0}, "Unknown", "Off"},
    {{0, "throws"}, "Off", "Unknown"},
  }
  for caseIndex, case in ipairs(live) do
    local fixture = radio(gx10, 2, 6)
    fixture.advance(enter)
    fixture.expect("playing")
    for _ = 1, 3 do
      local beforeInternal, beforeExternal = table.unpack(fixture.rfReads)
      fixture.advance()
      fixture.check(fixture.rfReads[1] > beforeInternal and fixture.rfReads[2] > beforeExternal,
        "active flight did not verify both RF slots on this callback")
    end
    if caseIndex == 1 then
      for _ = 1, 80 do
        fixture.advance()
        if fixture.f.score > 0 then break end
      end
      fixture.check(fixture.f.score == 1, "live RF save fixture did not clear the first gap")
    end
    local time, score, y = fixture.f.time, fixture.f.score, fixture.f.y
    local modules, art, cues = fixture.loaded, fixture.opened, fixture.audio
    local stats, reads, writes = fixture.storageStats, fixture.storageReads, fixture.storageWrites
    fixture.rf = case[1]
    fixture.advance()
    fixture.expect("blocked")
    checkRfCard(fixture, case[2], case[3])
    fixture.rf = {0, 0}
    blockedControls(fixture, "SH", "live RF lockout")
    fixture.wait(rfBands + 1)
    fixture.expect("blocked")
    fixture.check(fixture.f.time == time and fixture.f.score == score and fixture.f.y == y,
      "a flight step ran after RF became unsafe")
    fixture.check(fixture.loaded == modules and fixture.opened == art + rfBands and fixture.rfArtOpens == rfBands
      and fixture.rfHeaders == rfBands and fixture.rfArtPaints == rfBands
      and fixture.audio == cues and fixture.storageStats == stats and fixture.storageReads == reads
      and fixture.storageWrites == writes,
      "live RF lockout triggered gameplay side effects")
    fixture.rf = case[1]
    fixture.check(fixture.advance(back) ~= 0, "live RF lockout trapped the player")
    fixture.check(fixture.storageWrites == writes + (caseIndex == 1 and 2 or 0),
      "RTN did not preserve the normal best-score handling")
  end
end

local function verifyProfiles()
  for _, profile in ipairs(radios) do
    local target, floor, width, height, preferred, switches = table.unpack(profile)
    local prompt = preferred and (preferred .. " / OK  Fly") or "OK  Fly"
    local old = radio(profile, 2, floor - 1, {rf = {4, 5}})
    firmwareBlocked(old, floor, preferred, "below-floor firmware", "2.12." .. (floor - 1))
    old.check(old.shown["Firmware too old."], "did not identify the old firmware")

    for mode = 1, 4 do
      local fixture = radio(profile, mode, floor)
      fixture.advance()
      fixture.expect("ready")
      local usedSettings = fixture.modeReads > 0 and fixture.modeCloses == 1
      fixture.check(usedSettings == (floor < 5), "saved mode fallback did not match firmware API availability")
      fixture.check(fixture.shown[prompt], "ready screen did not name the applicable start control")
      if width == 320 then
        fixture.check(fixture.textBounds[prompt] <= fixture.buttonRight, "start label did not fit its button")
        fixture.advance(holdEnter)
        fixture.expect("credits")
        local attribution = fixture.textBounds["DefyGravityFPV / Variable Gravity."]
        fixture.check(attribution and attribution <= 298, "attribution did not fit the compact credits card")
        fixture.advance(back)
        fixture.expect("ready")
      end
      fixture.vertical, fixture.horizontal = -800, 800
      fixture.wait(20)
      local low = fixture.f.y
      fixture.vertical, fixture.horizontal = 800, -800
      fixture.wait(25)
      fixture.check(low > 219 and fixture.f.y < 111 and fixture.primitives > 10,
        "physical left stick did not drive height in the expected direction")
      if mode == 2 or mode == 3 then
        for name, kind in pairs(switches) do
          if name ~= preferred and kind ~= 1 then
            fixture.switch[name] = 1024
            fixture.advance()
            fixture.expect("ready")
            fixture.switch[name] = -1024
          end
        end
        flightLifecycle(fixture, preferred, mode == 3)
        local nativeArtSize = width == 480 and height == 320
        fixture.check(fixture.playfieldOpens == (nativeArtSize and 1 or 0),
          "gameplay bitmap was decoded again or on an incompatible display")
      else
        fixture.check(fixture.advance(back) ~= 0, "RTN did not leave the title")
      end
    end

    local rf = radio(profile, 2, floor)
    rf.advance()
    rf.rf[2] = 5
    rf.advance(enter)
    rf.expect("blocked")
    rf.check(rf.advance(back) ~= 0, "RF lockout trapped the player")

    if floor < 6 then
      -- Some radios report their true spring as a two-position switch. Test
      -- stock preference with the newer metadata branch too, especially SH.
      local current = radio(profile, 2, 6)
      current.advance()
      current.expect("ready")
      current.check(current.shown[prompt], "firmware metadata changed the stock action prompt")
      if preferred then current.switch[preferred] = 1024 end
      current.advance(not preferred and enter or nil)
      current.expect("playing")
    end
    print(string.format("Modeled %-9s 2.12.%d  %dx%d  %-9s  Firmware gate, modes 1–4, two stick models, launch/retry/RTN, RF gate",
      target, floor, width, height, preferred and (preferred .. "/OK") or "OK"))
  end

  -- Sources by name still work when only older lookup APIs are present.
  local fallback = radio(radios[1], 2, 6, {legacySource = true, noSwitchInfo = true})
  fallback.advance()
  fallback.switch.SF = 1024
  fallback.advance()
  fallback.expect("playing")

  -- Newer metadata can substitute a configured spring, while a customizable
  -- function switch and a maintained replacement remain ineligible.
  local configured = {"tx15-max-simu", 6, 480, 320, "SE", {SD = 1, SE = 1, SF = 3}}
  local remapped = radio(configured, 4, 6, {customSwitch = "SD", heldSwitch = "SE", availableMemory = 1000})
  remapped.advance()
  remapped.expect("ready")
  remapped.check(remapped.shown["SE / OK  Fly"], "did not display the configured spring shortcut")
  remapped.switch.SE, remapped.switch.SD = -1024, 1024
  remapped.advance()
  remapped.expect("ready")
  remapped.check(remapped.opened == 1, "Companion's placeholder memory report stopped its bounded title artwork")
  remapped.switch.SE = 1024
  remapped.advance()
  remapped.expect("playing")

  local noSpring = radios[11]
  local rawKeys = radio(noSpring, 2, 6, {rawKeys = true})
  rawKeys.advance(holdEnter)
  rawKeys.expect("credits")
  rawKeys.advance(enter)
  rawKeys.expect("credits")
  rawKeys.advance(back)
  rawKeys.expect("ready")
  rawKeys.advance(enter)
  rawKeys.expect("playing")
  rawKeys.advance(back)
  rawKeys.expect("paused")
  rawKeys.check(rawKeys.advance(back) ~= 0, "physical RTN fallback did not exit")

  local invalidSettings = {false, "board: tx15\n", "stickMode: 4\n", "stickMode: 2junk\n",
    "calib:\n   stickMode: 1\n", "otherStickMode: 0\n"}
  for _, value in ipairs(invalidSettings) do
    local unknown = radio(radios[1], 2, 3, {modeSettings = value})
    unknown.advance(enter)
    unknown.expect("blocked")
    unknown.check(unknown.advance(back) ~= 0, "missing or invalid radio settings trapped the player")
  end

  local modern = radio(radios[1], 4, 6, {modeSettings = "stickMode: 4\n"})
  modern.advance(enter)
  modern.expect("playing")
  modern.check(modern.modeReads == 0, "a valid live stick mode should take precedence over the settings file")
  verifyFirmwareDetection()
  verifyRfLockout()
  verifyScoreReset()
  print("Score-lock UI replay passed: two OK holds, RTN cancel and exit, archival, fresh launch, write failure, and live RF.")
  print("Radio lockout replay passed: firmware refusals, live RF interruption, and text-only artwork fallback.")
  print("Packaged controller profile replay passed (modeled hardware and firmware APIs).")
end

-- The packaged Lua runs without method syntax on strings, as on EdgeTX.
local stringMeta = getmetatable("")
local stringIndex = stringMeta.__index
stringMeta.__index = nil
local ok, problem = pcall(verifyProfiles)
stringMeta.__index = stringIndex
assert(ok, problem)
