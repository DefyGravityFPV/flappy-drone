-- SPDX-License-Identifier: MIT
-- The cabinet supplies its own controls, lifecycle, and display.
local textSizes = { small = "small", heading = "heading" }

local function new(host, seed)
    local f = flight.new(seed)
    flight.reset(f)
    local ui = { state = "playing" }
    local render = scene.new({
        fill = host.fill,
        line = host.line,
        text = function(x, y, value, rgb, style, align)
            local size = textSizes[style] or "normal"
            if align then
                local width = host.measure(value, size)
                x = x - (align == "center" and math.floor(width / 2) or width)
            end
            host.text(x, y, value, rgb, size)
        end,
    }, materials)
    local started = false

    return {
        step = function(_, dt, input)
            if not f.reason then
                if not started then
                    started = true
                    host.play("launch")
                end
                local cue = flight.step(f, input.throttle, dt)
                if cue then host.play(cue) end
            end
            local score = math.min(f.score, 1000000)
            return score, score, f.reason ~= nil
        end,
        draw = function()
            render.draw(f, ui)
        end,
    }
end

return { api = 1, id = "flappy-drone", version = sourceVersion, new = new, credits = scene.credits }
