-- Run with Lua 5.3. Pass an extracted SD root to test a ZIP.
local sdRoot = arg[1] or "sd"
local toolsDir = string.match(arg[0], "^(.*[/\\])") or ""
local pilot = dofile(toolsDir .. "human-pilot.lua")
local flight = assert(loadfile(sdRoot .. "/SCRIPTS/FlappyDrone/flight.lua"))()

local goal, viewHz = 50, 20
local options = {goal = goal, viewHz = viewHz}
local function report(profile)
  local result = pilot.benchmark(flight, profile, options)
  local ten, thirty = 0, 0
  for _, score in ipairs(result.scores) do
    if score >= 10 then ten = ten + 1 end
    if score >= 30 then thirty = thirty + 1 end
  end
  print(string.format("%s: %d/%d at 10, %d/%d at 30, %d/%d at 50; median %.1f, lowest %d",
    profile.label, ten, pilot.trials, thirty, pilot.trials, result.reached, pilot.trials, result.median, result.low))
  if result.meanSeconds then print(string.format("  Mean time to %d: %.1f seconds", goal, result.meanSeconds)) end
  return ten, thirty, result.reached
end

local focused = pilot.focused
print(string.format("%d Hz display/stick samples; %.0f ms +/- %.0f ms response; %.0f ms for 25%% stick travel",
  viewHz, focused.response * 1000, focused.responseError * 1000, 0.25 / focused.travelRate * 1000))
print("Delayed turns use 132.5 ms of preview before the current pipe clears. The slower hand takes 238 ms for quarter-stick travel.")
print("Each trial ends at 50 or on impact.")
local _, _, reached = report(focused)
local delayedTen, delayedThirty = report(pilot.delayed)
local slowerTen = report(pilot.slower)
report(pilot.reactive)
assert(reached >= pilot.trials // 2, "Focused pilot should be able to reach 50 on at least half the test courses")
assert(reached <= pilot.trials * 0.90, "Score 50 should ask more of the focused pilot than almost every course")
assert(delayedTen >= pilot.trials * 0.85 and slowerTen >= pilot.trials * 0.75,
  "The opening ten should remain accessible with delayed and slower stick inputs")
assert(delayedThirty >= pilot.trials * 0.20 and delayedThirty <= pilot.trials * 0.75,
  "Score 30 should remain a stretch for a pilot who starts their turns late")
