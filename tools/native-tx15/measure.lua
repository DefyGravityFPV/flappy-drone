-- Appended only to the disposable native test copy of the launcher.
local firstTick, calls, initialHeap, peakHeap
local measured = false

local function measuredRun(event)
    local result = run(event)
    if not measured and ui.state == "playing" then
        local tick = getTime()
        local heap = collectgarbage("count")
        if not firstTick then
            firstTick, calls, initialHeap, peakHeap = tick, 0, heap, heap
        else
            calls = calls + 1
            peakHeap = math.max(peakHeap, heap)
        end
        local elapsed = (tick - firstTick) / 100
        if elapsed >= 2 then
            local report = io.open("/SCRIPTS/FlappyDrone/measure.txt", "w")
            if report then
                io.write(report, string.format(
                    "%d Lua run callbacks in %.2f radio-clock seconds (%.2f/s)\n" ..
                    "Lua VM heap initial %.2f KiB, sampled peak %.2f KiB, end %.2f KiB\n",
                    calls, elapsed, calls / elapsed, initialHeap, peakHeap, heap))
                io.close(report)
                measured = true
            end
        end
    elseif ui.state ~= "playing" then
        firstTick = nil
    end
    return result
end

return { init = init, run = measuredRun }
