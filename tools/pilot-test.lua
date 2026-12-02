-- Run with Lua 5.3. Pass an arcade folder containing arcade.lua and test/pilot.lua.
local root = arg[1] or "dist/arcade-cabinet/flappy-drone"
local arcade = assert(loadfile(root .. "/arcade.lua"))()
local pilot = assert(loadfile(root .. "/test/pilot.lua"))()
assert(arcade.api == 1 and arcade.id == "flappy-drone" and pilot.api == arcade.api and pilot.id == arcade.id)
assert(#pilot.source_sha256 == 64 and string.match(pilot.source_sha256, "^[a-f0-9]+$"))
assert(pilot.sample_hz == 20 and pilot.max_seconds == 60)

local function noop() end
local host = { fill = noop, line = noop, text = noop, tri = noop, play = noop,
  measure = function(value) return #value * 7 end, bitmap = function() return false end }
local simulationHz = 60
local stepsPerSample = simulationHz // pilot.sample_hz
local goal = 10

local function play(seed)
  local session = arcade.new(host, seed)
  local sample = pilot.new(session, seed)
  for frame = 0, pilot.max_seconds * pilot.sample_hz - 1 do
    local input = sample(1 / pilot.sample_hz)
    assert(input.x == 0 and input.y == 0 and input.action == false
      and input.throttle >= 0 and input.throttle <= 1, "Invalid Cabinet API v1 control sample")
    local level, score, finished
    for step = 1, stepsPerSample do
      level, score, finished = session:step(1 / simulationHz, input)
      assert(level == score, "Flappy Drone level and score should both count cleared gaps")
      if finished or level >= goal then
        return level, (frame * stepsPerSample + step) / simulationHz
      end
    end
    session:draw()
  end
  error("Pilot did not clear the required gaps or finish before its time limit")
end

local level, seconds = play(pilot.seed)
assert(level == goal, "Representative seed did not clear ten gaps")
print(string.format("%s %s / seed %d: %d gaps in %.3f seconds at %d Hz held input",
  arcade.id, arcade.version, pilot.seed, level, seconds, pilot.sample_hz))

local passes, trials = 0, 32
for trial = 2, trials + 1 do
  local level = play((trial * 40503) % 65536)
  if level >= goal then passes = passes + 1 end
end
assert(passes >= trials * 0.9, "Expected the focused live pilot to clear ten gaps on most additional seeds")
print(string.format("Live cabinet pilot: %d/%d additional seeded runs cleared %d gaps", passes, trials, goal))
