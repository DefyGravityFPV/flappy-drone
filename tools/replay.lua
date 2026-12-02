-- Run with Lua 5.3. The optional argument is the root of an extracted SD ZIP.
local sd = arg[1] or "sd"
local data = "/SCRIPTS/FlappyDrone/"
local flight = dofile(sd .. data .. "flight.lua")
local menuBands, rfBands, bandHeight = 20, 6, 16
local reserve = 12 * 1024

local function check(condition, message)
  if not condition then error(message, 2) end
end

local function enduranceThrottle(f)
  -- This fixture knows the geometry ahead and exercises six minutes of
  -- ordinary stick input. Reaction and hand speed are tested separately.
  local target = (flight.floor + flight.ceiling) / 2
  local clearanceX = f.x - f.halfWidth
  local clearanceY = f.halfHeight + 3
  for index, pipe in ipairs(f.pipes) do
    if not pipe.passed then
      target = (pipe.top + pipe.bottom) / 2
      local nextPipe = f.pipes[index + 1]
      local remaining = pipe.x + flight.pipeWidth - clearanceX
      if nextPipe and remaining < f.speed * 0.14 then
        target = (nextPipe.top + nextPipe.bottom) / 2
        if remaining >= f.speed / 30 then
          target = math.max(pipe.top + clearanceY, math.min(pipe.bottom - clearanceY, target))
        end
      end
      break
    end
  end
  return math.floor((flight.floor - target) / (flight.floor - flight.ceiling) * 48 + 0.5) / 48
end

local function routeHeights(seed)
  local f = flight.new(seed)
  flight.reset(f)
  local heights = {}
  local function record(pipe)
    check(pipe.top > flight.ceiling and pipe.bottom < flight.floor and pipe.bottom > pipe.top,
      "Course spawned a gap outside the playfield")
    heights[#heights + 1] = (pipe.top + pipe.bottom) / 2
  end
  for _, pipe in ipairs(f.pipes) do record(pipe) end
  local first = f.pipes[1]
  for _ = 1, 3600 do
    flight.step(f, enduranceThrottle(f))
    check(not f.reason, "Course audit pilot crashed before sampling all gaps")
    if first ~= f.pipes[1] then
      first = f.pipes[1]
      record(f.pipes[#f.pipes])
      if #heights == 32 then return heights end
    end
  end
  error("Course audit did not sample 32 gaps in one minute")
end

local function testCourseVariety()
  local short, middle, long, echoes, repeats, total = 0, 0, 0, 0, 0, 0
  local prior
  for run = 1, 32 do
    local seed = 40503 * run
    local heights = routeHeights(seed)
    local course = table.concat(heights, ",")
    if run == 1 then
      check(course == table.concat(routeHeights(seed), ","), "The same seed changed the course")
    end
    check(course ~= prior, "Consecutive test seeds produced the same course")
    prior = course
    for index = 4, #heights do
      local height = heights[index]
      local shift = math.abs(height - heights[index - 1])
      check(shift <= 80, "The pipe height jumped outside the intended steering range")
      if shift < 22 then short = short + 1
      elseif shift < 44 then middle = middle + 1
      else long = long + 1 end
      if shift >= 20 and math.abs(height - heights[index - 2]) <= 12 then
        echoes = echoes + 1
        if math.abs(heights[index - 1] - heights[index - 3]) <= 12 then repeats = repeats + 1 end
      end
      total = total + 1
    end
  end
  check(short > total * 0.15 and middle > total * 0.2 and long > total * 0.2,
    "Course should mix short, medium and long changes across seeds")
  check(echoes < total * 0.15 and repeats < total * 0.05,
    "Course fell back into repeating pairs of heights")
  print(string.format("Course variety passed: %d transitions across 32 seeds, %.1f/%.1f/%.1f%% short/medium/long, %.1f%% repeated pairs",
    total, short * 100 / total, middle * 100 / total, long * 100 / total, repeats * 100 / total))
end

local function testFlight()
  local f = flight.new(7604)
  flight.preview(f, 1)
  check(f.y < 164 and f.vy < 0, "Stick up must climb")
  for _ = 1, 90 do flight.preview(f, 0) end
  check(f.y > 246 and f.y < flight.floor and not f.reason, "Ready should allow throttle practice")

  for _, pair in ipairs({{0, "floor"}, {1, "ceiling"}, {0.17, "pipe"}}) do
    flight.reset(f)
    for _ = 1, 360 do flight.step(f, pair[1]) end
    check(f.reason == pair[2] and f.score == 0, "Expected collision with " .. pair[2])
  end

  flight.reset(f)
  local firstClear
  for _ = 1, 360 do
    if flight.step(f, 0.5) == "point" then firstClear = f.time end
  end
  check(f.score == 1 and f.reason == "pipe", "Holding mid-stick should clear only the opening gap")
  check(firstClear <= 2.3, "The opening pass should come quickly")

  for _, velocity in ipairs({-180, 0, 180}) do
    for clearance = 0, 1 do
      local nextY = 164 + (velocity - velocity * 0.17) * (1 / 60)
      local upper = nextY - f.halfHeight - clearance
      local lower = nextY + f.halfHeight + clearance
      for _, edges in ipairs({{upper, nextY + 45}, {nextY - 45, lower}}) do
        flight.reset(f)
        f.vy = velocity
        f.pipes[1] = {x = f.x + f.halfWidth - 1, top = edges[1], bottom = edges[2]}
        local event = flight.step(f, 0.5)
        check((event == "crash") == (clearance == 0), "Pipe contact must use the same edge at every vertical velocity")
      end
    end
  end

  local soundPoints, swaps = 0, 0
  local speeds = {}
  flight.reset(f)
  local first = f.pipes[1]
  for _ = 1, 21600 do
    if flight.step(f, enduranceThrottle(f)) == "point" then soundPoints = soundPoints + 1 end
    check(not f.reason, "Endurance replay crashed after " .. f.score .. " gates")
    if f.score == 10 or f.score == 30 then speeds[f.score] = f.speed end
    check(#f.pipes == 3, "Number of queued pipes must stay bounded")
    if first ~= f.pipes[1] then
      swaps, first = swaps + 1, f.pipes[1]
    end
  end
  check(f.score > 300 and f.score == soundPoints and swaps > 300, "Endless run or scoring regression")
  check(speeds[10] >= 230 and speeds[30] > speeds[10] + 20 and f.speed > speeds[30] + 40,
    "Difficulty should arrive early and build past the stretch goal")
  local lateGap = f.pipes[1].bottom - f.pipes[1].top
  check(f.speed <= 350 and lateGap >= 43 and lateGap <= 48, "Endless course missed its difficulty envelope")
  print(string.format("Flight replay passed: %d gates in six simulated minutes at 60 Hz", f.score))
  testCourseVariety()
end

local function host(mode, rf, unavailable, menuFailure, playfieldFailure, files)
  local t = {tick = 0, throttle = 0.5, sf = -1024, tones = {}, pointCues = 0, draws = 0, calls = 0,
    menuOpens = 0, menuPaints = 0, menuHeaders = 0, playfieldOpens = 0, playfieldPaints = 0,
    rfArtOpens = 0, rfArtPaints = 0, rfHeaders = 0, memoryChecks = 0, availableMemory = 512 * 1024,
    bitmapOpens = 0, fullBackgrounds = 0, rf = rf or {0, 0}, files = files or {}}
  local knownSource = {thr = 31, ele = 32, sf = 33}
  local expected = (mode == 2 or mode == 4) and 31 or 32
  local function draw() t.draws = t.draws + 1 end
  local function source(id)
    if type(id) == "string" then id = knownSource[string.lower(id)] end
    if id == expected then
      if not unavailable then return math.floor(2048 * t.throttle - 1024) end
      return nil
    end
    if id == 33 then return t.sf end
    return 0
  end
  local function bitmapHeader(path)
    local file = assert(io.open(sd .. path, "rb"))
    local header = file:read(54)
    file:close()
    check(string.sub(header, 1, 2) == "BM", "Packaged artwork is not a BMP")
    local width, height = string.unpack("<i4i4", header, 19)
    local depth = string.unpack("<I2", header, 29)
    return width, height, depth
  end
  local function artBand(path)
    local menu = tonumber(string.match(path, "^" .. data .. "menu%-(%d+)%.bmp$"))
    local lockout = tonumber(string.match(path, "^" .. data .. "rf%-lock%-(%d+)%.bmp$"))
    return menu, lockout
  end

  local env = setmetatable({
    getTime = function() return t.tick end,
    getStickMode = function() return mode end,
    getVersion = function() return "2.12.6", "tx15", 2, 12, 6, "EdgeTX" end,
    getAvailableMemory = function()
      t.memoryChecks = t.memoryChecks + 1
      t.memoryChecked = true
      if t.availableMemory == "throws" then error("Memory report unavailable") end
      return t.availableMemory
    end,
    collectgarbage = function(operation)
      if operation == "collect" then t.bandReleasePending = false end
    end,
    getValue = source,
    getSourceValue = source,
    getFieldInfo = function(name)
      local id = knownSource[string.lower(name)]
      if id then return {id = id} end
    end,
    MIXSRC_THR = 31, MIXSRC_ELE = 32, MIXSRC_FIRST_SWITCH = 33, MIXSRC_SF = 33,
    EVT_VIRTUAL_ENTER = 100, EVT_VIRTUAL_EXIT = 101, EVT_EXIT_BREAK = 102, EVT_VIRTUAL_NEXT_PAGE = 103,
    LCD_W = 480, LCD_H = 320, SMLSIZE = 2, MIDSIZE = 4, DBLSIZE = 8,
    INVERS = 16, BOLD = 32, RIGHT = 64, CENTER = 128, SOLID = 0, CUSTOM_COLOR = 256,
    WHITE = 0xffff, BLACK = 0, PLAY_BACKGROUND = 0, PLAY_NOW = 1,
    model = {getModule = function(index)
      local value = t.rf[index + 1]
      if value ~= nil then return {Type = value} end
    end},
    playTone = function(hz, ms, _, _, sweep)
      check(type(hz) == "number" and hz > 0 and type(ms) == "number" and ms > 0, "Invalid sound cue")
      if t.tones then t.tones[#t.tones + 1] = {hz = hz, ms = ms, sweep = sweep} end
    end,
    playFile = function(path)
      check(path == data .. "point.wav", "The score cue should use the packaged whoosh")
      t.pointCues = t.pointCues + 1
    end,
    fstat = function(path)
      local bytes = t.files[path]
      if bytes then return {size = #bytes, attrib = 0} end
    end,
    Bitmap = {
      open = function(path)
        t.bitmapOpens = t.bitmapOpens + 1
        local menu, lockout = artBand(path)
        if lockout then
          check(t.memoryChecked and t.headerChecked == path, "RF stripe decoded without memory and header checks")
          check(lockout == t.rfArtOpens + 1 and lockout <= rfBands, "Unexpected RF stripe request")
          t.rfArtOpens = t.rfArtOpens + 1
          t.bandReleasePending = true
          local width, height = bitmapHeader(path)
          check(width == 120 and height == bandHeight, "RF stripe size is not 120 x 16")
          return {rfArt = lockout, width = width, height = height}
        end
        if path == data .. "playfield.bmp" then
          t.playfieldOpens = t.playfieldOpens + 1
          if playfieldFailure == "memory" then return end
          if playfieldFailure == "missing" then error("Bitmap unavailable") end
          local width, height, depth = bitmapHeader(path)
          t.playfieldFormat = width == 480 and height == 232 and depth == 24
          if playfieldFailure == "dimensions" then height = 1 end
          return {playfield = true, width = width, height = height}
        end
        check(menu == t.menuOpens % menuBands + 1, "Unexpected menu stripe request")
        check(t.memoryChecked and t.headerChecked == path, "Menu stripe decoded without memory and header checks")
        t.menuOpens = t.menuOpens + 1
        t.bandReleasePending = true
        if menuFailure == "decode" and menu == 2 then return end
        local width, height = bitmapHeader(path)
        check(width == 480 and height == bandHeight, "Menu stripe size is not 480 x 16")
        if menuFailure == "dimensions" and menu == 2 then height = 1 end
        return {index = menu, width = width, height = height}
      end,
      getSize = function(bitmap) return bitmap.width, bitmap.height end,
    },
    lcd = {
      RGB = function(rgb) return ((rgb >> 19) & 31) << 11 | ((rgb >> 10) & 63) << 5 | ((rgb >> 3) & 31) end,
      clear = draw, setColor = draw, drawNumber = draw, drawLine = draw,
      drawText = function(_, _, value)
        if t.texts then t.texts[value] = true end
        draw()
      end,
      drawRectangle = draw, drawPoint = draw,
      drawFilledRectangle = function(x, y, width, height)
        if x == 0 and y == 0 and width == 480 and height == 320 then
          t.fullBackgrounds = t.fullBackgrounds + 1
        end
        draw()
      end,
      drawCircle = draw, drawFilledCircle = draw, invalidate = draw,
      drawBitmap = function(bitmap, x, y)
        if bitmap.rfArt then
          if bitmap.rfArt == 1 then t.rfX, t.rfY = x, y end
          check(bitmap.rfArt == t.rfArtPaints + 1 and x == t.rfX and y == t.rfY + (bitmap.rfArt - 1) * bandHeight,
            "RF stripes did not paint in order")
          t.rfArtPaints = t.rfArtPaints + 1
          draw()
          return
        end
        if bitmap.playfield then
          check(x == 0 and y == 48, "Gameplay bitmap was not placed inside the playfield")
          t.playfieldPaints = t.playfieldPaints + 1
          draw()
          return
        end
        check(bitmap.index == t.menuPaints % menuBands + 1 and x == 0 and y == (bitmap.index - 1) * bandHeight,
          "Menu stripe rendered out of order or at the wrong coordinates")
        t.menuPaints = t.menuPaints + 1
        draw()
      end,
    },
    io = {
      open = function(path, access)
        local menu, lockout = artBand(path)
        if access == "r" and (menu or lockout) then
          check(t.memoryChecked, "Artwork header opened without a memory check")
          if menu then t.menuHeaders = t.menuHeaders + 1 else t.rfHeaders = t.rfHeaders + 1 end
          if menuFailure == "missing" and menu == 2 then return end
          local file = io.open(sd .. path, "rb")
          if file then return {art = file, path = path, menu = menu} end
          return
        end
        if access == "w" then
          if t.failedWrite == path then return nil end
          t.files[path] = ""
        end
        if t.files[path] then return {path = path, offset = 1} end
      end,
      read = function(handle, count)
        if handle.art then
          check(count == 54, "Artwork preflight should read one bounded BMP header")
          t.headerChecked = handle.path
          local header = handle.art:read(count) or ""
          if menuFailure == "header" and handle.menu == 2 then return "ZZ" .. string.sub(header, 3) end
          return header
        end
        local bytes = string.sub(t.files[handle.path], handle.offset, handle.offset + count - 1)
        handle.offset = handle.offset + #bytes
        return bytes
      end,
      write = function(handle, bytes)
        t.files[handle.path] = t.files[handle.path] .. bytes
        return handle
      end,
      close = function(handle)
        if handle.art then return handle.art:close() end
      end,
    },
  }, {__index = _G})
  env._G = env
  env.loadScript = function(path)
    local chunk, message = loadfile(sd .. path, "t", env)
    if not chunk then return nil, message end
    if path ~= data .. "scene.lua" then return chunk end
    return function()
      local scene = chunk()
      local newScene = scene.new
      scene.new = function(display, materials)
        local instance = newScene(display, materials)
        local drawScene = instance.draw
        instance.draw = function(f, ui)
          t.f, t.ui = f, ui
          return drawScene(f, ui)
        end
        return instance
      end
      return scene
    end
  end
  local entry = assert(loadfile(sd .. "/SCRIPTS/TOOLS/Flappy Drone.lua", "t", env))()
  check(type(entry.init) == "function" and type(entry.run) == "function", "Missing radio entry point")
  entry.init()
  function t.advance(ticks, event)
    t.tick = t.tick + ticks
    t.calls = t.calls + 1
    t.memoryChecked, t.headerChecked = false, nil
    local oldOpens = t.bitmapOpens
    local result = entry.run(event or 0)
    check(t.bitmapOpens - oldOpens <= 1, "More than one bitmap decoded in a single callback")
    check(not t.bandReleasePending, "Decoded stripe was not released before the next callback")
    return result
  end
  function t.expect(state)
    check(t.ui and t.ui.state == state, "Expected " .. state .. ", got " .. tostring(t.ui and t.ui.state))
  end
  return t
end

local function frames(t, count)
  for _ = 1, count do t.advance(3) end
end

local function reopenScores(files)
  return host(2, nil, nil, nil, nil, files)
end

local function copyFiles(files)
  local copy = {}
  for path, bytes in pairs(files) do copy[path] = bytes end
  return copy
end

local function sameFiles(files, original, except)
  for path, bytes in pairs(files) do
    if path ~= except and original[path] ~= bytes then return false end
  end
  for path, bytes in pairs(original) do
    if path ~= except and files[path] ~= bytes then return false end
  end
  return true
end

local function changeHex(bytes)
  local last = assert(string.match(bytes, "([0-9a-f])\n$"), "Expected authenticated file bytes")
  return string.sub(bytes, 1, -3) .. (last == "0" and "1" or "0") .. "\n"
end

local function lockedScores(files, canRecover, reason)
  local original = copyFiles(files)
  local t = reopenScores(files)
  t.texts = {}
  check(t.advance(3, 100) == 0, "OK left the score lockout")
  t.sf = 1024
  check(t.advance(3) == 0, "SF left the score lockout")
  check(t.texts["Scores locked"] and t.texts["Endless best score"] and t.texts["RTN  Exit"],
    "Score lockout did not explain what was blocked")
  if reason then check(t.texts[reason], "Score lockout omitted its reason") end
  check((not t.ui or t.ui.state == "blocked") and t.menuOpens == 0 and t.playfieldOpens == 0
    and #t.tones == 0 and t.pointCues == 0 and sameFiles(files, original),
    "Score lockout advanced gameplay or changed the files")
  check(t.advance(3, 101) ~= 0, "Score lockout trapped the player")
  local receipt = data .. "best-recovery.dat"
  check(sameFiles(files, original, canRecover and receipt or nil), "Score lockout overwrote the records")
  check((files[receipt] ~= nil) == canRecover, "Recovery acknowledgement did not match available records")
end

local function clearGaps(t, target)
  t.advance(3, 100)
  for _ = 1, 150 do
    t.throttle = enduranceThrottle(t.f)
    t.advance(3)
    if t.f.score == target then break end
  end
  check(t.f.score == target and t.pointCues == target, "Could not reach a new best with one cue per gap")
end

local function testScoreAuthentication(t)
  local firstBest = t.ui.best
  local key, head = data .. "best-key.dat", data .. "best-head.dat"
  local first, second = data .. "best-record-a.dat", data .. "best-record-b.dat"
  check(t.files[key] and t.files[first] and t.files[second] and t.files[head],
    "First launch did not initialize the authenticated score files")

  local failed = reopenScores(copyFiles(t.files))
  failed.failedWrite, failed.texts = head, {}
  clearGaps(failed, firstBest + 1)
  failed.advance(3, 101)
  failed.expect("paused")
  check(failed.advance(3, 101) == 0 and failed.texts["Scores locked"], "An incomplete commit did not lock scores")
  check(failed.files[head] == t.files[head] and failed.files[second] == t.files[second],
    "An incomplete commit replaced the authenticated best")
  check(failed.advance(3, 101) ~= 0, "RTN did not acknowledge the previous best after a failed write")
  local previous = reopenScores(failed.files)
  previous.advance(1)
  previous.expect("ready")
  check(previous.ui.best == firstBest, "Reopening after a failed write credited the incomplete score")

  clearGaps(t, firstBest + 1)
  t.advance(3, 101)
  t.expect("paused")
  check(t.advance(3, 101) ~= 0, "RTN did not commit the new best")

  local committed = reopenScores(t.files)
  committed.advance(1)
  committed.expect("ready")
  check(committed.ui.best == firstBest + 1, "New authenticated best did not survive reopening")

  local tampered = copyFiles(t.files)
  tampered[first] = changeHex(tampered[first])
  lockedScores(tampered, true, "Record could not be verified.")
  local backup = reopenScores(tampered)
  backup.advance(1)
  backup.expect("ready")
  check(backup.ui.best == firstBest, "Reopening did not load the verified previous best")

  local wrongKey = copyFiles(t.files)
  wrongKey[key] = changeHex(wrongKey[key])
  lockedScores(wrongKey, false, "Record could not be verified.")
  local missingKey = copyFiles(t.files)
  missingKey[key] = nil
  lockedScores(missingKey, false, "Record could not be verified.")
  lockedScores({[data .. "best-a.dat"] = "FD1 17\n", [data .. "best-b.dat"] = "FD1 320"}, false)
end

local function testFlightArt(materials)
  local scene = dofile(sd .. data .. "scene.lua")
  local width, height, top, bottom = 480, 320, flight.ceiling, flight.floor
  local min, max, abs, floor = math.min, math.max, math.abs, math.floor
  local raster
  local function pixel(x, y, rgb)
    if x >= 0 and x < width and y >= top and y < height then
      raster[y * width + x] = rgb
    end
  end
  local function fill(x, y, w, h, rgb)
    for row = max(y, top), min(y + h, height) - 1 do
      for column = x, x + w - 1 do pixel(column, row, rgb) end
    end
  end
  local renderer = scene.new({
    fill = fill,
    line = function(x, y, x2, y2, rgb)
      local dx, dy = x2 - x, y2 - y
      local steps = max(abs(dx), abs(dy), 1)
      for i = 0, steps do
        pixel(floor(x + dx * i / steps + 0.5), floor(y + dy * i / steps + 0.5), rgb)
      end
    end,
    text = function(_, y)
      check(y < bottom, "Flight scenery must be clear of bottom-screen labels")
    end,
    paintPlayfield = materials and function()
      fill(0, top, width, bottom - top, 0x010305)
      return true
    end or nil,
  }, materials)
  local f = flight.new(37)
  local ui = {state = "playing", throttle = 0.5}
  local function render()
    raster = {}
    renderer.draw(f, ui)
    return raster
  end
  local hitX, hitY = f.x, 164
  f.pipes, f.x, f.y, f.time = {}, 419, hitY, 0
  local clear = render()
  f.x = hitX
  local boxLeft, boxRight = hitX - f.halfWidth, hitX + f.halfWidth
  local boxTop, boxBottom = hitY - f.halfHeight, hitY + f.halfHeight
  local function checkDroneBounds(sprite)
    local left, right, upper, lower = width, -1, bottom, -1
    -- The baseline's drone sits in the other half of the playfield.
    for y = top, bottom - 1 do
      for x = 0, 239 do
        local index = y * width + x
        local painted = sprite[index] ~= clear[index]
        if painted then
          left, right = min(x, left), max(x, right)
          upper, lower = min(y, upper), max(y, lower)
        end
      end
    end
    check(left == boxLeft and right == boxRight and upper == boxTop and lower == boxBottom,
      "The visible drone hull must match its fixed 29 x 19 flight footprint")
  end
  local function countChanged(first, second, left, right)
    local changed = 0
    for y = boxTop, boxBottom do
      for x = left, right do
        local index = y * width + x
        if first[index] ~= second[index] then changed = changed + 1 end
      end
    end
    return changed
  end

  local neutral = render()
  f.vy = -180
  local climb = render()
  f.vy = 180
  local dive = render()
  checkDroneBounds(neutral)
  checkDroneBounds(climb)
  checkDroneBounds(dive)
  check(countChanged(neutral, climb, hitX - 6, hitX + 6) > 3 and
    countChanged(neutral, dive, hitX - 6, hitX + 6) > 3 and
    countChanged(climb, dive, hitX - 6, hitX + 6) > 3,
    "The drone body must visibly distinguish level flight, climbs and dives")

  f.vy = 0
  local turning = false
  for frame = 1, 12 do
    f.time = frame / 60
    local rotors = render()
    checkDroneBounds(rotors)
    turning = turning or (countChanged(neutral, rotors, boxLeft, hitX - 7) > 2 and
      countChanged(neutral, rotors, hitX + 7, boxRight) > 2)
  end
  check(turning, "Both sets of rotors must animate even with the drone holding position")

  f.x, f.vy = 112, 0
  clear = render()
  local gapTop, gapBottom = 110, 195
  for _, pipeX in ipairs({269, -19, 457}) do
    f.pipes = {{x = pipeX, top = gapTop, bottom = gapBottom}}
    local withPipe = render()
    local left, right = max(0, pipeX), min(width, pipeX + flight.pipeWidth) - 1
    local topEdge, bottomEdge, leftEdge, rightEdge
    for y = top, bottom - 1 do
      for x = 0, width - 1 do
        local index = y * width + x
        if withPipe[index] ~= clear[index] then
          check(x >= left and x <= right and (y < gapTop or y >= gapBottom),
            "Pipe artwork extends beyond the solid boundary or into the opening")
          topEdge = topEdge or y == gapTop - 1
          bottomEdge = bottomEdge or y == gapBottom
          leftEdge, rightEdge = leftEdge or x == left, rightEdge or x == right
        end
      end
    end
    check(topEdge and bottomEdge and leftEdge and rightEdge,
      "Pipe artwork must mark each collision edge, including while clipped at the screen")
    local pipeCenter = pipeX + 26
    if pipeCenter >= left and pipeCenter <= right then
      check(withPipe[(gapTop - 1) * width + pipeCenter] == 0x78434B and
        withPipe[gapBottom * width + pipeCenter] == 0x78434B and
        withPipe[(gapTop - 2) * width + pipeCenter] == 0x292331 and
        withPipe[(gapBottom + 1) * width + pipeCenter] == 0x292331,
        "Both rims must mark the solid edge and recess the mouth on the pipe side")
    end
    local highlight = pipeX + 11
    if highlight >= left and highlight <= right then
      check(withPipe[(gapTop - 12) * width + highlight] == 0xFCD184 and
        withPipe[(gapBottom + 5) * width + highlight] == 0xFCD184,
        "The metallic step must remain visible on both rims while on screen")
    end
  end

  f.pipes = {}
  local floorBelowFlight = render()
  ui.throttle, ui.state = 1, "paused"
  local floorWhilePaused = render()
  for index = bottom * width, height * width - 1 do
    check(floorBelowFlight[index] and floorBelowFlight[index] == floorWhilePaused[index],
      "The flight floor must be fully painted scenery independent of throttle or pause")
  end
  print((materials and "Generated flight art" or "Procedural flight art")
    .. " passed: fixed drone hull, turning rotors, flight poses, recessed pipe rims and clear footer")
end

local function testPackage()
  -- EdgeTX scripts must work when the string metatable doesn't expose string methods.
  local stringMeta = getmetatable("")
  local stringIndex = stringMeta.__index
  stringMeta.__index = nil
  local ok, result = pcall(function()
    testFlightArt()
    testFlightArt(dofile(sd .. data .. "materials.lua"))
    for mode = 1, 4 do
      local t = host(mode)
      if mode == 1 then t.availableMemory = 480 * bandHeight * 2 + reserve end
      t.advance(1)
      t.expect("ready")
      t.throttle = 0.23
      frames(t, 40)
      local lowAltitude = t.f.y
      t.throttle = 0.77
      frames(t, 40)
      check(lowAltitude > 194 and t.f.y < 133, "Incorrect left-gimbal source or direction in stick mode " .. mode)
      check(t.menuHeaders == menuBands and t.menuOpens == menuBands and t.menuPaints == menuBands,
        "Ready must validate and paint each title stripe once")
      check(t.playfieldOpens == 0, "Gameplay artwork must stay unloaded until launch")
      check(t.advance(3, 101) ~= 0, "RTN must exit the ready screen")
    end

    local t = host(2)
    t.texts = {}
    t.advance(1)
    frames(t, menuBands + 1)
    check(t.texts["PAGE>  Credits"], "Title screen should show the Credits shortcut")
    t.advance(3, 103)
    t.expect("credits")
    check(t.texts["Based on Flappy Drone, created by"] and t.texts["DefyGravityFPV / Variable Gravity."],
      "Credits should give visible attribution to the original title and creator")
    local practiceTime = t.f.time
    t.sf = 1024
    t.advance(3, 100)
    t.expect("credits")
    check(t.f.time == practiceTime, "OK or SF advanced the game while viewing Credits")
    check(t.advance(3, 101) == 0, "RTN from Credits must return to the title")
    frames(t, menuBands + 1)
    t.expect("ready")
    check(t.menuPaints == menuBands * 2, "Leaving Credits must restore the complete title artwork")
    check(t.advance(3, 101) ~= 0, "RTN must still exit from the title")

    t = host(2)
    t.advance(1)
    t.sf = 1024
    t.advance(3)
    t.expect("playing")
    check(t.playfieldOpens == 1 and t.playfieldFormat and t.playfieldPaints == 1,
      "Launch must load and paint one 480 x 232 RGB playfield bitmap")
    frames(t, 45)
    t.advance(3, 101)
    t.expect("paused")
    local paused = t.f.time
    frames(t, 70)
    check(t.f.time == paused, "Pause or held SF advanced the flight")
    t.sf = -1024
    t.advance(3, 100)
    t.expect("playing")
    t.advance(100)
    check(t.f.time - paused < 0.2, "Callback catch-up must be bounded")
    local tonesBefore = #t.tones
    for _ = 1, 140 do
      t.advance(3)
      if t.f.score > 0 then break end
    end
    check(t.f.score == 1 and t.pointCues == 1, "First gate and score cue were missed")
    check(#t.tones == tonesBefore, "A point should never play a tone")
    local point = assert(io.open(sd .. data .. "point.wav", "rb"))
    check(point:read(4) == "RIFF", "The packaged score cue should be a WAV")
    point:close()
    local best = t.f.score
    t.throttle = 0
    frames(t, 54)
    t.expect("result")
    check(t.f.reason and t.ui.best == best and t.ui.newBest, "Result should show crash reason and new best")
    local settledDraws = t.draws
    frames(t, 25)
    check(t.draws == settledDraws, "Static result should hold the finished framebuffer")
    check(#t.tones == tonesBefore + 1, "Crash cue was missed")

    t.throttle = 0.5
    t.advance(3, 100)
    t.expect("playing")
    check(t.f.score == 0 and not t.f.reason, "Retry did not reset the flight")
    check(t.playfieldOpens == 1 and t.playfieldPaints > 1, "Retry must reuse the gameplay bitmap")
    t.advance(3, 101)
    t.expect("paused")
    check(t.advance(3, 101) ~= 0, "RTN from pause must exit")

    t = reopenScores(t.files)
    t.advance(1)
    t.expect("ready")
    check(t.ui.best == best, "Personal best did not survive a relaunch")
    testScoreAuthentication(t)

    for _, rf in ipairs({{5, 0}, {0, 5}, {0}}) do
      t = host(2, rf)
      t.texts = {}
      t.advance(1, 100)
      check(t.texts["RF lockout"] and t.rfArtOpens == 0, "RF warning must display before any artwork decode")
      t.sf = 1024
      t.advance(3)
      frames(t, rfBands)
      check(not t.ui and t.rfHeaders == rfBands and t.rfArtPaints == rfBands and t.menuOpens == 0
        and not next(t.files) and #t.tones == 0 and t.pointCues == 0,
        "RF startup lockout failed to paint the stripe artwork or touched gameplay")
      check(t.advance(3, 101) ~= 0, "RF lockout must allow RTN exit")
    end
    t = host(2)
    t.advance(1)
    t.advance(3, 100)
    t.rf[2] = 5
    frames(t, 80)
    t.expect("blocked")
    check(t.advance(3, 101) ~= 0, "RF interruption must allow RTN exit")
    t = host(2)
    t.advance(1)
    t.expect("ready")
    t.advance(3, 100)
    t.expect("playing")

    t = host(2, nil, true)
    t.advance(1, 100)
    t.expect("blocked")
    check(string.find(t.ui.status, "stick", 1, true), "Unavailable gimbal needs a clear setup message")

    for _, failure in ipairs({"missing", "header", "decode", "dimensions"}) do
      t = host(2, nil, false, failure)
      frames(t, 25)
      t.expect("ready")
      local stoppedBeforeDecode = failure == "missing" or failure == "header"
      check(t.menuHeaders == 2 and t.menuOpens == (stoppedBeforeDecode and 1 or 2) and t.menuPaints == 1
        and t.fullBackgrounds == 2, "Failed stripe must repaint the drawn title and stop artwork loading")
      t.advance(3, 100)
      t.expect("playing")
    end

    local titleBudget = 480 * bandHeight * 2 + reserve
    for _, available in ipairs({titleBudget - 1, false, "throws"}) do
      t = host(2)
      t.availableMemory = available
      frames(t, 5)
      t.availableMemory = titleBudget * 2
      frames(t, menuBands + 2)
      t.expect("ready")
      check(t.memoryChecks == 1 and t.menuHeaders == 0 and t.menuOpens == 0 and t.fullBackgrounds == 2,
        "Unverified or insufficient memory must leave the title in its drawn fallback")
    end
    t = host(2)
    frames(t, 2)
    check(t.menuPaints == 1, "Low-memory fixture did not paint its first title stripe")
    t.availableMemory = titleBudget - 1
    frames(t, menuBands + 2)
    check(t.memoryChecks == 2 and t.menuHeaders == 1 and t.menuPaints == 1 and t.fullBackgrounds == 2,
      "Loss of memory between stripes did not repaint the title fallback")

    for _, failure in ipairs({"missing", "memory", "dimensions"}) do
      t = host(2, nil, false, nil, failure)
      t.advance(3, 100)
      frames(t, 24)
      t.expect("playing")
      check(t.playfieldOpens == 1 and t.playfieldPaints == 0,
        "Unavailable gameplay artwork must fall back without decoding again")
    end

    t = host(2)
    t.availableMemory = 480 * 232 * 2 + reserve - 1
    t.advance(3, 100)
    frames(t, 24)
    t.expect("playing")
    check(t.playfieldOpens == 0 and t.playfieldPaints == 0,
      "Low memory must fall back before decoding the gameplay bitmap")

    t = host(2)
    frames(t, 3)
    t.expect("ready")
    local loadedWhileReady = t.menuOpens
    check(loadedWhileReady > 0 and loadedWhileReady < menuBands, "Expected a partially loaded title")
    t.advance(3, 100)
    t.expect("playing")
    frames(t, 10)
    check(t.menuOpens == loadedWhileReady, "Title loading must stop when flight begins")

    t = host(2)
    t.tones = nil
    t.advance(1)
    t.advance(3, 100)
    collectgarbage("collect")
    local memoryStart = collectgarbage("count")
    local memoryPeak, largestFrame = memoryStart, 0
    for callback = 1, 12000 do
      t.throttle = enduranceThrottle(t.f)
      local draws = t.draws
      t.advance(3)
      largestFrame = math.max(largestFrame, t.draws - draws)
      if callback % 100 == 0 then
        memoryPeak = math.max(memoryPeak, collectgarbage("count"))
        t.expect("playing")
      end
    end
    collectgarbage("collect")
    local memoryEnd = collectgarbage("count")
    check(t.f.score > 300 and largestFrame <= 240, "Packaged stress run exceeded expected scene bounds")
    print(string.format("Modeled stress: %d callbacks at 30 ms, %d gates, %d LCD calls max per frame, Lua heap %.1f KiB start / %.1f KiB sampled peak / %.1f KiB after GC",
      t.calls - 2, t.f.score, largestFrame, memoryStart, memoryPeak, memoryEnd))
    return best
  end)
  stringMeta.__index = stringIndex
  check(ok, result)
  print(string.format("Packaged tool replay passed: title strips and fallback, four stick modes, SF/OK/RTN, RF lockout, score %d, authenticated save and recovery", result))
end

testFlight()
if arg[1] then testPackage() end
