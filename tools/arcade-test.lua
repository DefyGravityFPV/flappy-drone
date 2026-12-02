-- Run with Lua 5.3 and a generated cabinet folder. Pass the extracted SD root for a release parity check.
local packageRoot = arg[1] or "dist/arcade-cabinet/flappy-drone"
local sdRoot = arg[2] or "sd"
local toolsDir = string.match(arg[0], "^(.*[/\\])") or ""
local model = dofile(toolsDir .. "human-pilot.lua")
local flight = dofile(sdRoot .. "/SCRIPTS/FlappyDrone/flight.lua")
local dt = 1 / 60

local function check(condition, message)
  if not condition then error(message, 2) end
end

local function readPackageFile(relativePath)
  local file = assert(io.open(packageRoot .. "/" .. relativePath, "rb"))
  local content = assert(file:read("*a"))
  file:close()
  return content
end

local function loadArcade()
  local globals = {assert = assert, error = error, ipairs = ipairs, math = math, next = next,
    pairs = pairs, pcall = pcall, select = select, string = string, table = table, tonumber = tonumber,
    tostring = tostring, type = type}
  local env = setmetatable({}, {
    __index = function(_, name)
      return assert(globals[name], "Cabinet tried to read a forbidden global " .. name)
    end,
    __newindex = function(_, name) error("Cabinet tried to write global " .. name) end,
  })
  local open = assert(loadfile(packageRoot .. "/arcade.lua", "t", env))
  local arcade = open()
  check(arcade.api == 1 and arcade.id == "flappy-drone" and type(arcade.new) == "function", "Invalid arcade manifest")
  local credits = arcade.credits
  check(type(credits) == "table" and credits.title == "Flappy Drone"
    and credits.creator == "DefyGravityFPV / Variable Gravity"
    and credits.attribution == "Based on Flappy Drone, created by DefyGravityFPV / Variable Gravity.",
    "Cabinet manifest lacks credits for the host")
  local license = readPackageFile("LICENSE.txt")
  check(type(arcade.version) == "string" and string.find(license, arcade.version, 1, true)
    and string.find(license, "Flappy Drone Free Distribution License 1.0", 1, true)
    and string.find(license, "MIT License", 1, true)
    and string.find(license, "Ultra Dot contributors", 1, true), "Package lacks its version or license notices")
  return arcade
end

local function verifyCue(key)
  check(type(key) == "string" and string.match(key, "^[a-z0-9_-]+$"), "Invalid cabinet audio key")
  local wave = readPackageFile("media/" .. key .. ".wav")
  check(string.sub(wave, 1, 4) == "RIFF" and string.sub(wave, 9, 16) == "WAVEfmt "
    and string.sub(wave, 37, 40) == "data", "Missing PCM header for " .. key)
  local format, channels, rate = string.unpack("<I2I2I4", wave, 21)
  local bits = string.unpack("<I2", wave, 35)
  local bytes = string.unpack("<I4", wave, 41)
  check(format == 1 and channels == 1 and rate == 32000 and bits == 16 and bytes == #wave - 44
    and bytes > 0 and bytes <= 2 * rate, "Invalid short mono PCM cue " .. key)
end

local function rectangle(x, y, w, h)
  check(math.tointeger(x) and math.tointeger(y)
    and math.tointeger(w) and math.tointeger(h) and w > 0 and h > 0
    and x >= 0 and y >= 0 and x + w <= 480 and y + h <= 320, "Draw outside the cabinet bounds")
end

local function newHost()
  local trace = {cues = {}}
  local widths = {tiny = 5, small = 7, normal = 9, heading = 14}
  local function measure(value, size)
    check(type(value) == "string" and widths[size], "Invalid cabinet text")
    return #value * widths[size]
  end
  local function record(kind, rgb, ...)
    check(math.tointeger(rgb) and rgb >= 0 and rgb <= 0xffffff, "Expected 24-bit cabinet RGB")
    local command = {kind, rgb, ...}
    trace.commands[#trace.commands + 1] = table.concat(command, " ")
  end
  local host = {
    measure = measure,
    fill = function(x, y, w, h, rgb)
      rectangle(x, y, w, h)
      record("fill", rgb, x, y, w, h)
      if x == 0 and w == 480 then
        for row = y, y + h - 1 do trace.rows[row] = true end
      end
      if rgb == 0x5dc8b9 then
        if x == 111 and w == 3 and h == 2 then trace.altitude = y + 1 end
        if x == 106 and w == 13 then trace.altitude = y + 2 end
      end
    end,
    line = function(x, y, x2, y2, rgb)
      rectangle(x, y, 1, 1)
      rectangle(x2, y2, 1, 1)
      record("line", rgb, x, y, x2, y2)
    end,
    tri = function(x, y, x2, y2, x3, y3, rgb)
      rectangle(x, y, 1, 1)
      rectangle(x2, y2, 1, 1)
      rectangle(x3, y3, 1, 1)
      record("tri", rgb, x, y, x2, y2, x3, y3)
    end,
    text = function(x, y, value, rgb, size)
      rectangle(x, y, measure(value, size), 1)
      record("text", rgb, x, y, value, size)
    end,
    bitmap = function() return false end,
    play = function(key)
      check(trace.commands == nil, "Drawing must not play audio or advance a run")
      trace.cues[#trace.cues + 1] = key
    end,
  }
  return host, trace
end

local function snapshot(session, trace)
  trace.commands, trace.rows, trace.altitude = {}, {}, nil
  session:draw()
  for row = 0, 319 do check(trace.rows[row], "Frame did not paint the full 480 by 320 screen") end
  check(trace.altitude ~= nil, "The cabinet frame did not paint the quad")
  local frame, altitude = table.concat(trace.commands, "\n"), trace.altitude
  trace.commands, trace.rows, trace.altitude = nil, nil, nil
  return frame, altitude
end

local function smoke(arcade)
  local host, trace = newHost()
  local cloneHost, cloneTrace = newHost()
  local first, clone = arcade.new(host, 2147483647), arcade.new(cloneHost, 2147483647)
  local ready = snapshot(first, trace)
  check(ready == snapshot(first, trace), "A repeated initial draw changed the frame")
  check(#trace.cues == 0, "A fresh run should wait for the first step to play its launch cue")
  local input = {x = 0, y = 0, throttle = 0.5, action = false}
  -- The non-throttle fields are present but have no effect on flight.
  local cabinetInput = {x = 1, y = -1, throttle = 0.5, action = false}
  local completed = false
  for tick = 1, 420 do
    cabinetInput.action = tick == 29
    local level, score, finished = first:step(dt, cabinetInput)
    local cloneLevel, cloneScore, cloneFinished = clone:step(dt, input)
    check(level == score and math.tointeger(score) and score >= 0 and score <= 1000000
      and type(finished) == "boolean", "Malformed or divergent cabinet results")
    check(level == cloneLevel and score == cloneScore and finished == cloneFinished,
      "Same seed and throttle gave a different result with different draw cadence or unrelated inputs")
    if tick == 30 or finished then
      local frame = snapshot(first, trace)
      check(frame ~= ready and frame == snapshot(first, trace)
        and frame == snapshot(clone, cloneTrace), "Rendering changed game state or deterministic appearance")
    end
    if finished then
      check(score == 1, "Neutral throttle must score the opening gap, then hit the second pipe")
      completed = true
      break
    end
  end
  check(completed, "The cabinet reported no normal gameplay result")
  check(table.concat(trace.cues, ",") == "launch,point,crash", "Cabinet cues did not follow the run")
  for _, key in ipairs(trace.cues) do verifyCue(key) end

  local result = snapshot(first, trace)
  local restart = arcade.new(host, 2147483647)
  check(snapshot(restart, trace) == ready, "Restart did not restore the same initial frame")
  local initialLevel, initialScore, initialFinished = restart:step(dt, input)
  check(initialLevel == 0 and initialScore == 0 and initialFinished == false and trace.cues[4] == "launch",
    "Restart carried over run progress")
  local level, score, finished = first:step(dt, {x = 0, y = 0, throttle = 1, action = false})
  check(level == 1 and score == 1 and finished and #trace.cues == 4
    and snapshot(first, trace) == result, "A completed run changed after restart or further input")

  local climb, dive = arcade.new(host, 99), arcade.new(cloneHost, 99)
  local high = {x = -1, y = 1, throttle = 1, action = false}
  local low = {x = 1, y = -1, throttle = 0, action = false}
  for _ = 1, 12 do
    climb:step(dt, high)
    dive:step(dt, low)
  end
  local heldFrame, up = snapshot(climb, trace)
  local _, down = snapshot(dive, cloneTrace)
  check(up < 145 and down > 183, "Full absolute throttle must climb when raised and dive when lowered")
  check(heldFrame == snapshot(climb, trace), "The frame advanced while the host withheld simulation steps")
  local highDone, lowDone
  for _ = 1, 60 do
    local highLevel, _, highFinished = climb:step(dt, high)
    local lowLevel, _, lowFinished = dive:step(dt, low)
    check(highLevel == 0 and lowLevel == 0, "A held extreme should hit a boundary before the first gap")
    highDone, lowDone = highFinished, lowFinished
    if highDone and lowDone then break end
  end
  check(highDone and lowDone, "The stick endpoints should reach the ceiling and floor")
  print("Arcade API smoke passed: neutral and full axes, single action edge, host-held frame, scoring, restart and cues")
end

local function benchmark(arcade)
  local profile = model.cabinet
  local host = newHost()
  host.play = function() end
  local function compareRun(seed)
    local session = arcade.new(host, seed)
    local input = {x = 0, y = 0, throttle = 0.5, action = false}
    return function(step, throttle, score, finished)
      input.throttle = throttle
      local cabinetLevel, cabinetScore, cabinetFinished = session:step(step, input)
      check(cabinetLevel == score and cabinetScore == score and cabinetFinished == finished,
        "Cabinet and packaged standalone flight diverged under the same sampled inputs")
    end
  end
  print("Arcade benchmark: 60 fixed steps/s, 280 ms +/- 90 ms response, 238 ms per quarter-stick travel,")
  print("  1/32 target rounding, +/- 10 px aim error, and 25 ms anticipated clearance lead.")
  print("  Each of 128 seeded runs stops at impact or the 50-point cap.")
  for _, hz in ipairs({20, 60}) do
    local stats = model.benchmark(flight, profile, {goal = 50, threshold = 30,
      viewHz = hz, newObserver = compareRun})
    print(string.format("  %d Hz display and stick samples: %d/%d at 30 (%0.1f%%), median %g, range %d-%d",
      hz, stats.reached, model.trials, 100 * stats.reached / model.trials, stats.median, stats.low, stats.high))
    check(stats.reached >= model.trials // 2, "Score 30 should be credible on at least half the modeled courses")
  end
  print("  Matched cabinet and packaged standalone flight level, score and finish on every simulated step.")
end

-- Match firmware builds without string instance methods.
local stringMeta = getmetatable("")
local stringIndex = stringMeta.__index
stringMeta.__index = nil
local ok, failure = pcall(function()
  local arcade = loadArcade()
  print("Testing " .. arcade.id .. " API v" .. arcade.api .. " build " .. arcade.version)
  smoke(arcade)
  benchmark(arcade)
end)
stringMeta.__index = stringIndex
check(ok, failure)
