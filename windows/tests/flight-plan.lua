local goal, dt = 13, 1 / 60
local pilot = {response = model.focused.response, responseError = model.focused.responseError,
    travelRate = 1.15, aimError = model.focused.aimError, lead = model.focused.lead}

for attempt = 1, 32 do
    local seed = (attempt * 40503) % 65536
    local run = flight.new(seed)
    flight.reset(run)
    local input = model.newPolicy(flight, run, seed, pilot, 60)
    local samples = {}
    for tick = 0, 60 * 35 - 1 do
        local throttle = input(tick * dt, true)
        samples[#samples + 1] = throttle
        flight.step(run, throttle, dt)
        if run.reason then break end
        if run.score == goal then
            local lines = {tostring(seed)}
            for _, sample in ipairs(samples) do lines[#lines + 1] = string.format("%.17g", sample) end
            return table.concat(lines, "\n")
        end
    end
end
error("No pilot run reached " .. goal .. " gaps.")
