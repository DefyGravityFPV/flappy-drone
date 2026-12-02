local flight = {
  ceiling = 48,
  floor = 280,
  pipeWidth = 54,
  halfWidth = 14,
  halfHeight = 9,
  cues = {
    launch = {540, 110, 5},
    crash = {490, 170, -2},
  },
}

local stepTime = 1 / 60
local laneCenter = (flight.ceiling + flight.floor) / 2

local firstPipeX, openingSpacing = 390, 209
-- Build pressure in the first ten clears, then keep tightening the course into the late game.
local speedByScore = {{0, 162}, {4, 199}, {10, 243}, {20, 266}, {32, 281}, {50, 337}}
local gapByScore = {{0, 82}, {3, 77}, {8, 67}, {15, 59}, {24, 54}, {36, 50}, {50, 45}}
local spacingByScore = {{0, 220}, {6, 222}, {16, 227}, {30, 217}, {50, 191}}
local startSpeed = speedByScore[1][2]

local function ramp(score, points)
  for i = 2, #points do
    local previous, nextPoint = points[i - 1], points[i]
    if score <= nextPoint[1] then
      return previous[2] + (nextPoint[2] - previous[2]) * (score - previous[1]) / (nextPoint[1] - previous[1])
    end
  end
  return points[#points][2]
end

local function clamp(value, low, high)
  return math.max(low, math.min(high, value))
end

local function random(f, count)
  -- Park-Miller using Schrage's decomposition to avoid overflow on the radio.
  local nextSeed = 48271 * (f.seed % 44488) - 3399 * (f.seed // 44488)
  f.seed = nextSeed > 0 and nextSeed or nextSeed + 2147483647
  return f.seed % count
end

local function chooseCenter(f, low, high, reach)
  local last, earlier = f.lastCenter, f.previousCenter
  local first = math.max(low, last - reach)
  local count = math.min(high, last + reach) - first + 1
  local center
  -- Sample a small pool of heights. Favor larger moves, but leave room for
  -- drifts and avoid habitually returning to the same lane after one pipe.
  for _ = 1, 5 do
    center = first + random(f, count)
    local shift = center - last
    local distance = math.abs(shift)
    local weight = 9
    if distance < 8 then
      weight = 2
    elseif distance < 22 then
      weight = 5
    elseif distance < 44 then
      weight = 7
    end
    if earlier then
      if distance >= 20 and math.abs(center - earlier) <= 14 then
        weight = 1
      elseif shift * (last - earlier) > 0 then
        weight = math.min(10, weight + 2)
      end
    end
    if random(f, 10) < weight then break end
  end
  return center
end

local function addPipe(f, x, center)
  local gap = math.floor(0.5 + ramp(f.score, gapByScore))
  if not center then
    local reach = math.max(66, 77 - f.score // 4)
    local margin = gap / 2 + 18
    center = chooseCenter(f, math.ceil(flight.ceiling + margin), math.floor(flight.floor - margin), reach)
  end
  f.previousCenter, f.lastCenter = f.lastCenter, center
  local top = math.floor(center - gap / 2)
  f.pipes[#f.pipes + 1] = {x = x, top = top, bottom = top + gap, passed = false}
end

function flight.new(seed)
  return {
    seed = (math.floor(seed or 1) - 1) % 2147483646 + 1,
    x = 112,
    y = laneCenter,
    halfWidth = flight.halfWidth,
    halfHeight = flight.halfHeight,
    vy = 0,
    score = 0,
    time = 0,
    speed = startSpeed,
    pipes = {},
  }
end

function flight.reset(f)
  f.y, f.vy = laneCenter, 0
  f.score, f.time = 0, 0
  f.speed, f.reason = startSpeed, nil
  f.pipes = {}
  f.lastCenter, f.previousCenter = nil, nil
  addPipe(f, firstPipeX, laneCenter)
  -- The second gap always asks for a change of height after the opening pass.
  local offset = 42 + random(f, 16)
  if random(f, 2) == 0 then offset = -offset end
  addPipe(f, firstPipeX + openingSpacing, laneCenter + offset)
  addPipe(f, firstPipeX + 2 * openingSpacing)
end

local function steer(f, throttle, inset, dt)
  local top, bottom = flight.ceiling + inset, flight.floor - inset
  local target = bottom - throttle * (bottom - top)
  local desired = clamp((target - f.y) * 6, -210, 210)
  f.vy = f.vy + (desired - f.vy) * 0.17
  f.y = f.y + f.vy * dt
  f.time = f.time + dt
end

function flight.preview(f, throttle)
  steer(f, throttle, 22, stepTime)
end

function flight.step(f, throttle, dt)
  if f.reason then return end

  dt = dt or stepTime
  steer(f, throttle, 0, dt)
  f.speed = ramp(f.score, speedByScore)
  local advance = f.speed * dt
  local left, right = f.x - f.halfWidth, f.x + f.halfWidth
  local top, bottom = f.y - f.halfHeight, f.y + f.halfHeight

  if top <= flight.ceiling then
    f.reason = "ceiling"
    f.y = flight.ceiling + f.halfHeight
  elseif bottom >= flight.floor then
    f.reason = "floor"
    f.y = flight.floor - f.halfHeight
  end

  for _, pipe in ipairs(f.pipes) do
    pipe.x = pipe.x - advance
    if right >= pipe.x and left <= pipe.x + flight.pipeWidth
        and (top <= pipe.top or bottom >= pipe.bottom) then
      f.reason = f.reason or "pipe"
    end
  end
  if f.reason then return "crash" end

  local scored = false
  for _, pipe in ipairs(f.pipes) do
    if not pipe.passed and left > pipe.x + flight.pipeWidth then
      pipe.passed = true
      f.score = f.score + 1
      scored = true
    end
  end

  if f.pipes[1].x + flight.pipeWidth < 0 then
    local spacing = math.floor(0.5 + ramp(f.score, spacingByScore))
    local nextX = f.pipes[#f.pipes].x + spacing
    table.remove(f.pipes, 1)
    addPipe(f, nextX)
  end

  if scored then return "point" end
end

return flight

