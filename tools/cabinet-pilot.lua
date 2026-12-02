-- SPDX-License-Identifier: MIT
-- Bundled with the shared visible-gap policy by export-pilot.ps1.
local simulationHz, sampleHz = 60, 20
local ticksPerSample = simulationHz // sampleHz

local function boundState(run)
  -- Only the development pilot can see these upvalues. The live cabinet
  -- remains the sole owner of its flight state, clock, and drawing.
  local getUpvalue = assert(debug and debug.getupvalue, "The developer pilot needs debug.getupvalue")
  local state, geometry
  local index = 1
  while true do
    local name, value = getUpvalue(run.step, index)
    if not name then break end
    if name == "f" then state = value end
    if name == "flight" then geometry = value end
    index = index + 1
  end
  assert(state and geometry, "The developer pilot needs the matching, unstripped Flappy Drone session")
  return geometry, state
end

return {
  api = 1,
  id = "flappy-drone",
  source_sha256 = sourceSha256,
  seed = 40503,
  sample_hz = sampleHz,
  max_seconds = 60,
  new = function(run, seed)
    local geometry, state = boundState(run)
    local policy = model.newPolicy(geometry, state, seed, model.focused, sampleHz)
    local tick = 0
    local dt = 1 / simulationHz
    return function(sampleDuration)
      assert(math.abs(sampleDuration - 1 / sampleHz) < 0.000001, "Sample the Flappy Drone pilot at 20 Hz")
      -- The measured hand keeps moving between samples. Only the final tick
      -- reads the live frame and sends a new value to the host.
      if tick > 0 then
        for previousTick = tick - ticksPerSample + 1, tick - 1 do
          policy(previousTick * dt, false)
        end
      end
      local throttle = policy(tick * dt, true)
      tick = tick + ticksPerSample
      return {x = 0, y = 0, throttle = throttle, action = false}
    end
  end,
}
