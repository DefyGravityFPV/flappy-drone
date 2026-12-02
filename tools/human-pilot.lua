local simulationHz = 60
local screenWidth = 480
local dt = 1 / simulationHz

local model = {
  trials = 128,
  focused = {label = "Focused", response = 0.230, responseError = 0.030,
    travelRate = 1.4, aimError = 6, lead = 0.070},
  delayed = {label = "Delayed turn", response = 0.230, responseError = 0.030,
    travelRate = 1.4, aimError = 6, lead = 0.1325 - 0.230},
  slower = {label = "Slower stick, delayed turn", response = 0.280, responseError = 0.090,
    travelRate = 1.05, aimError = 10, lead = 0.1325 - 0.280, stickPositions = 32},
  cabinet = {label = "Slower stick, anticipates the next gap", response = 0.280, responseError = 0.090,
    travelRate = 1.05, aimError = 10, lead = 0.025, stickPositions = 32},
  reactive = {label = "Same hand, reacting after each pass", response = 0.230,
    responseError = 0.030, travelRate = 1.4, aimError = 6},
}

local function round(value)
  return math.floor(value + 0.5)
end

local function randomFor(seed)
  return function()
    seed = (25173 * seed + 13849) % 65536
    return seed / 65536
  end
end

function model.newPolicy(flight, f, seed, pilot, viewHz)
  local random = randomFor(seed + 23717)
  local observations, nextGate = {}, 0
  local plannedGate, pending = 0, nil
  local hand, target = 0.5, 0.5
  local estimatedSpeed = 0
  local clearanceX = f.x - f.halfWidth
  local handStep = pilot.travelRate * dt
  local altitudeRange = flight.floor - flight.ceiling
  local stickPositions = pilot.stickPositions or 48

  return function(now, hasNewFrame)
    if hasNewFrame then
      local seen = {}
      local visible = {}
      local measuredDistance, measurements = 0, 0
      for _, pipe in ipairs(f.pipes) do
        local x = round(pipe.x)
        if x >= 0 and x + flight.pipeWidth <= screenWidth then
          -- Identity associates consecutive views of the same visible pipe.
          local previous = observations[pipe]
          if previous then
            measuredDistance = measuredDistance + previous.x - x
            measurements = measurements + 1
          else
            nextGate = nextGate + 1
          end
          local sample = {x = x, id = previous and previous.id or nextGate,
            center = (round(pipe.top) + round(pipe.bottom)) / 2}
          seen[pipe] = sample
          visible[#visible + 1] = sample
        end
      end
      observations = seen
      if measurements > 0 then
        local measuredSpeed = measuredDistance * viewHz / measurements
        estimatedSpeed = estimatedSpeed > 0 and (estimatedSpeed + measuredSpeed) / 2 or measuredSpeed
      end
      -- A focused pilot estimates where the current pipe will be when their
      -- planned movement starts. A reactive pilot waits to see it clear.
      local lookAhead = pilot.lead and estimatedSpeed * (pilot.response + pilot.lead) or 0
      for _, pipe in ipairs(visible) do
        if pipe.x + flight.pipeWidth > clearanceX + lookAhead then
          if pipe.id > plannedGate then
            local center = pipe.center + (2 * random() - 1) * pilot.aimError
            local response = pilot.response + (2 * random() - 1) * pilot.responseError
            local roundedStick = round((flight.floor - center) / altitudeRange * stickPositions) / stickPositions
            pending = {time = now + response, throttle = roundedStick}
            plannedGate = pipe.id
          end
          break
        end
      end
    end
    if pending and now >= pending.time then
      target, pending = pending.throttle, nil
    end
    hand = hand + math.max(-handStep, math.min(handStep, target - hand))
    return hand
  end
end

local function run(flight, seed, pilot, goal, viewHz, onStep)
  local f = flight.new(seed)
  flight.reset(f)
  local policy = model.newPolicy(flight, f, seed, pilot, viewHz)
  local sampledThrottle = 0.5
  local sampleTicks = simulationHz / viewHz

  for tick = 0, 90 * simulationHz - 1 do
    local hasNewFrame = tick % sampleTicks == 0
    local hand = policy(tick * dt, hasNewFrame)
    -- Each platform holds its latest sampled stick value between callbacks.
    if hasNewFrame then sampledThrottle = hand end
    flight.step(f, sampledThrottle, dt)
    local finished = f.reason ~= nil
    if onStep then onStep(dt, sampledThrottle, f.score, finished) end
    if finished or f.score >= goal then return f.score, f.time end
  end
  error("Flight did not reach the benchmark limit or crash in 90 seconds")
end

function model.benchmark(flight, pilot, options)
  local goal = options.goal
  local threshold = options.threshold or goal
  local viewHz = options.viewHz
  local seedOffset = options.seedOffset or 0
  local scores = {}
  local reached, completed, seconds = 0, 0, 0
  for trial = 1, model.trials do
    -- Disperse deterministic course seeds across the generator's 16-bit range.
    local seed = ((trial + seedOffset) * 40503) % 65536
    local onStep = options.newObserver and options.newObserver(seed)
    local score, elapsed = run(flight, seed, pilot, goal, viewHz, onStep)
    scores[trial] = score
    if score >= threshold then reached = reached + 1 end
    if score == goal then completed, seconds = completed + 1, seconds + elapsed end
  end
  table.sort(scores)
  local median = (scores[model.trials // 2] + scores[model.trials // 2 + 1]) / 2
  return {reached = reached, median = median, low = scores[1], high = scores[#scores], scores = scores,
    meanSeconds = completed > 0 and seconds / completed or nil}
end

return model
