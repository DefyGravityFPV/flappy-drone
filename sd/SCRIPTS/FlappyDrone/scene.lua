-- Shared flight scene. The standalone display can also paint its menu artwork in strips.
local floor, min, max = math.floor, math.min, math.max
local artWidth, stripHeight, stripCount = 480, 16, 20
local credits = { title = "Flappy Drone", creator = "DefyGravityFPV / Variable Gravity" }
local attributionLead = "Based on " .. credits.title .. ", created by"
credits.attribution = attributionLead .. " " .. credits.creator .. "."

local function makePalette(rgb)
    return {
        black = rgb(0x000000), ink = rgb(0x131824), panel = rgb(0x202B3B),
        outline = rgb(0x4D5666),
        ivory = rgb(0xFFF1D8), fog = rgb(0xBAC8CC), mint = rgb(0x85E5D1),
        amber = rgb(0xFFCB74), coral = rgb(0xFF8167),
        sky1 = rgb(0x2C3455), sky2 = rgb(0x443E62), sky3 = rgb(0x644767),
        sky4 = rgb(0x8D5770), sky5 = rgb(0xB96B76), sky6 = rgb(0xD98278),
        sun = rgb(0xFFC994), cloud = rgb(0x955C78), star = rgb(0xB7A1AC),
        distant = rgb(0x945C6C), near = rgb(0x4C4058), windows = rgb(0xCB8982),
        floorLip = rgb(0x886D70), floorBeam = rgb(0x524452), floorFace = rgb(0x362E3C),
        pipeDark = rgb(0x292331), pipeShadow = rgb(0x78434B),
        pipeShade = rgb(0xA66056), pipeCopper = rgb(0xBF765E),
        pipeLight = rgb(0xE49668), pipeStripe = rgb(0xFCD184),
        droneShadow = rgb(0x2A5961), droneShell = rgb(0x5DC8B9),
        droneProp = rgb(0xD4F2E7), droneRim = rgb(0x9CBDBF),
        droneTrim = rgb(0x537581), droneLens = rgb(0x7B679C),
    }
end

local sunBands = {
    {114, 4, 28}, {118, 6, 48}, {124, 8, 64}, {132, 12, 76},
    {144, 16, 84}, {160, 10, 76}, {170, 7, 64}, {177, 4, 50},
    {181, 3, 34},
}

local skyline = {
    {0, 258, 44}, {31, 242, 11}, {51, 247, 51}, {62, 238, 21},
    {126, 253, 50}, {160, 236, 8}, {187, 264, 77}, {242, 251, 12},
    {276, 248, 53}, {301, 239, 10}, {339, 256, 59}, {366, 242, 9},
    {397, 246, 46}, {427, 233, 8}, {454, 253, 26},
}

local reasons = {
    pipe = "Hit a pipe.",
    floor = "Hit the floor.",
    ceiling = "Hit the ceiling.",
}

local function pipeBands(source, rgb)
    if type(source) ~= "table" or #source < 1 or #source > 12 then return end
    local bands = {}
    local edge = 1
    for i = 1, #source do
        local band = source[i]
        if type(band) ~= "table" then return end
        local x, width, color = math.tointeger(band[1]), math.tointeger(band[2]), math.tointeger(band[3])
        if not x or not width or not color
            or x ~= edge or width < 1 or x + width > 53 or color < 0 or color > 0xFFFFFF then return end
        bands[i] = {x, width, rgb(color)}
        edge = x + width
    end
    if edge == 53 then return bands end
end

-- Two-blade propellers repeat after half a turn. Neighboring props counter-rotate.
local bladeDirections = {{3, 0}, {2, 2}, {0, 3}, {-2, 2}}

local function new(display, materials)
    local fill, line, text = display.fill, display.line, display.text
    local paintMenuStrip = display.paintMenuStrip
    local paintPlayfield = display.paintPlayfield
    local readyFrameDrawn, nextMenuStrip = false, paintMenuStrip and 1 or nil
    local rgb = display.rgb or function(value) return value end
    local colors = makePalette(rgb)
    local bands = materials and pipeBands(materials.pipe, rgb)

    local function backdrop(c)
        fill(0, 48, 480, 31, c.sky1)
        fill(0, 79, 480, 29, c.sky2)
        fill(0, 108, 480, 33, c.sky3)
        fill(0, 141, 480, 35, c.sky4)
        fill(0, 176, 480, 40, c.sky5)
        fill(0, 216, 480, 64, c.sky6)
        fill(29, 64, 2, 2, c.star)
        fill(201, 81, 2, 2, c.star)
        fill(411, 70, 3, 2, c.star)
        fill(449, 92, 2, 2, c.star)

        for i = 1, #sunBands do
            local band = sunBands[i]
            fill(361 - band[3] / 2, band[1], band[3], band[2], c.sun)
        end
        fill(254, 149, 128, 3, c.cloud)
        fill(293, 157, 44, 3, c.cloud)
        fill(365, 173, 59, 2, c.cloud)
        fill(18, 195, 79, 3, c.cloud)
        fill(63, 201, 63, 2, c.cloud)

        fill(0, 229, 61, 51, c.distant)
        fill(58, 235, 91, 45, c.distant)
        fill(133, 222, 17, 58, c.distant)
        fill(151, 242, 61, 38, c.distant)
        fill(206, 232, 128, 48, c.distant)
        fill(271, 223, 16, 57, c.distant)
        fill(332, 239, 148, 41, c.distant)
        fill(424, 225, 53, 55, c.distant)
        fill(436, 215, 8, 65, c.distant)

        for i = 1, #skyline do
            local roof = skyline[i]
            fill(roof[1], roof[2], roof[3], 280 - roof[2], c.near)
        end
        fill(68, 254, 6, 2, c.windows)
        fill(81, 254, 6, 2, c.windows)
        fill(137, 259, 9, 2, c.windows)
        fill(292, 254, 6, 2, c.windows)
        fill(304, 254, 6, 2, c.windows)
        fill(402, 252, 8, 2, c.windows)
    end

    local function clippedFill(x, y, width, height, color)
        local left, edge = max(0, x), min(480, x + width)
        if edge > left and height > 0 then
            fill(left, y, edge - left, height, color)
        end
    end

    local function pipeEnd(x, y, height, upper, c)
        if height <= 0 then return end
        local rimHeight = min(height, 14)
        local rimY = upper and y + height - rimHeight or y
        if bands then
            for i = 1, #bands do
                local band = bands[i]
                clippedFill(x + band[1], y, band[2], height, band[3])
            end
        else
            clippedFill(x, y, 54, height, c.pipeDark)
            clippedFill(x + 3, y, 48, height, c.pipeCopper)
            clippedFill(x + 9, y, 5, height, c.pipeLight)
            clippedFill(x + 38, y, 7, height, c.pipeShade)
            clippedFill(x + 45, y, 6, height, c.pipeShadow)
        end

        -- Recess the mouth behind a copper collar with stepped warm highlights.
        local faceY = upper and rimY + 1 or rimY + 4
        local faceHeight = rimHeight - 5
        local mouthDepth = min(rimHeight - 1, 3)
        local mouthY = upper and rimY + rimHeight - 1 - mouthDepth or rimY + 1
        clippedFill(x + 1, rimY, 52, rimHeight, c.pipeShade)
        clippedFill(x + 2, faceY, 50, faceHeight, c.pipeLight)
        clippedFill(x + 4, faceY + 1, 46, faceHeight - 2, c.pipeCopper)
        clippedFill(x + 4, mouthY, 46, mouthDepth, c.pipeDark)
        for stripe = 0, 2 do
            local offset = x + 10 + stripe * 15
            clippedFill(offset, faceY + 1, 5, min(faceHeight - 1, 2), c.pipeStripe)
            clippedFill(offset - 3, faceY + 3, 5, min(faceHeight - 3, 3), c.pipeStripe)
        end
        -- The rails and gap-facing cap mark the real collision boundaries.
        clippedFill(x, y, 1, height, c.pipeShadow)
        clippedFill(x + 53, y, 1, height, c.pipeShadow)
        clippedFill(x, upper and y + height - 1 or y, 54, 1, c.pipeShadow)
    end

    local function drawPipes(pipes, c)
        for i = 1, #pipes do
            local pipe = pipes[i]
            local x = floor(pipe.x + 0.5)
            if x < 480 and x + 54 > 0 then
                local top, bottom = floor(pipe.top + 0.5), floor(pipe.bottom + 0.5)
                pipeEnd(x, 48, top - 48, true, c)
                pipeEnd(x, bottom, 280 - bottom, false, c)
            end
        end
    end

    local function rotor(x, y, radius, phase, blade, c)
        local span = 2 * radius + 1
        local rise = radius - 1
        fill(x - radius, y - rise + 1, span, 2 * rise - 1, c.ink)
        fill(x - radius + 1, y - rise, span - 2, 2 * rise + 1, c.droneShadow)
        fill(x - radius + 1, y - rise, span - 2, 1, c.droneRim)
        fill(x - radius + 1, y + rise, span - 2, 1, c.droneRim)
        local direction = bladeDirections[phase + 1]
        local dx = max(1 - rise, min(rise - 1, direction[1]))
        local dy = min(rise - 1, direction[2])
        line(x - dx, y - dy, x + dx, y + dy, blade)
        fill(x, y, 1, 1, c.amber)
    end

    local function drawDrone(f, c, x, y)
        x, y = x or floor(f.x + 0.5), y or floor(f.y + 0.5)
        local left, rightEdge = x - f.halfWidth, x + f.halfWidth
        local top, bottom = y - f.halfHeight, y + f.halfHeight
        local climbing, diving = f.vy < -18, f.vy > 18
        local phase = floor(f.time * 16) % 4
        local reversePhase = (1 - phase) % 4
        -- The canopy leans inside the stationary frame. The outer ducts mark the footprint.
        local lean = climbing and -2 or diving and 2 or 0
        local roof = climbing and c.droneProp or c.droneShell
        local skirt = diving and c.amber or c.droneShadow

        line(left + 4, top + 3, rightEdge - 5, bottom - 4, c.ink)
        line(rightEdge - 4, top + 3, left + 5, bottom - 4, c.ink)
        line(left + 4, top + 4, rightEdge - 5, bottom - 3, c.droneTrim)
        line(rightEdge - 4, top + 4, left + 5, bottom - 3, c.droneTrim)
        rotor(left + 4, top + 3, 4, phase, climbing and c.ivory or c.droneRim, c)
        rotor(rightEdge - 4, top + 3, 4, reversePhase, climbing and c.ivory or c.droneRim, c)
        rotor(left + 5, bottom - 4, 5, reversePhase, diving and c.amber or c.mint, c)
        rotor(rightEdge - 5, bottom - 4, 5, phase, diving and c.amber or c.mint, c)
        fill(left, top, 1, 1, c.droneRim)
        fill(rightEdge, top, 1, 1, c.droneRim)
        fill(left, bottom, 1, 1, c.droneRim)
        fill(rightEdge, bottom, 1, 1, c.droneRim)

        fill(x - 5, y - 5, 11, 11, c.ink)
        fill(x - 7, y - 3, 15, 7, c.ink)
        fill(x - 5, y - 2, 11, 5, c.droneShell)
        line(x - 5, y - 3, x + 4, y - 3 + lean, roof)
        line(x - 5, y - 2, x + 3, y - 2 + lean, climbing and c.ivory or c.mint)
        line(x - 4, y + 2, x + 4, y + 2 + lean, skirt)
        line(x - 4, y + 3, x + 4, y + 3 + lean, skirt)
        fill(x - 4, y, 2, 1, c.droneShadow)
        fill(x + 2, y - 2 + lean, 4, 4, c.ink)
        fill(x + 3, y - 1 + lean, 2, 2, c.droneLens)
        fill(x + 3, y - 1 + lean, 1, 1, c.ivory)
        fill(x - 1, y - 1, 3, 2, c.droneShell)
    end

    local function drawFloor(c)
        -- Align the lip of the foreground roof to the collision floor.
        fill(0, 280, 480, 40, c.floorFace)
        fill(0, 280, 480, 2, c.floorLip)
        fill(0, 282, 480, 4, c.floorBeam)
        for x = 26, 479, 96 do
            fill(x, 286, 3, 34, c.floorBeam)
        end
        fill(0, 312, 480, 2, c.floorBeam)
    end

    local function hud(f, ui, c)
        fill(0, 0, 480, 48, c.ink)
        fill(0, 46, 480, 2, c.outline)
        fill(13, 12, 3, 23, c.mint)
        text(23, 14, "FLAPPY DRONE", c.ivory, "bold")
        text(240, 3, "SCORE", c.fog, "small", "center")
        text(240, 17, tostring(f.score), c.ivory, "medium", "center")
        if ui.best ~= nil then
            text(462, 3, "BEST", c.fog, "small", "right")
            text(462, 17, tostring(ui.best), c.amber, "medium", "right")
        end
    end

    local function card(x, y, width, height, accent, c)
        fill(x + 5, y + 6, width, height, c.ink)
        fill(x, y, width, height, c.outline)
        fill(x + 1, y + 1, width - 2, height - 2, c.panel)
        fill(x, y, 4, height, accent)
    end

    local function button(x, y, label, c)
        fill(x, y, 236, 36, c.mint)
        text(x + 13, y + 8, label, c.ink, "bold")
    end

    local function drawPractice(f, c)
        fill(17, 103, 102, 167, c.outline)
        fill(18, 104, 100, 165, c.black)
        fill(33, 121, 1, 131, c.outline)
        for y = 121, 251, 26 do
            fill(31, y, 5, 1, c.outline)
        end
        fill(28, 186, 12, 1, c.outline)

        -- The preview travels through the well while preserving the flight sprite's size.
        local progress = max(0, min(1, (f.y - 70) / 188))
        local y = 121 + floor(progress * 130 + 0.5)
        fill(30, y, 7, 2, c.mint)
        drawDrone(f, c, 68, y)
    end

    local function drawMenuLabels(ui, c)
        text(19, 20, "Flappy Drone", c.black, "heading")
        text(17, 18, "Flappy Drone", c.ivory, "heading")
        text(18, 80, "Practice with the left stick", c.black, "small")
        text(17, 79, "Practice with the left stick", c.ivory, "small")
        fill(19, 279, 123, 31, c.black)
        fill(17, 277, 123, 31, c.mint)
        text(28, 282, (ui.actionHint or "OK") .. "  Fly", c.black, "bold")
        if ui.creditsHint then
            text(158, 285, "PAGE>  Credits", c.black, "small")
            text(157, 284, ui.creditsHint .. "  Credits", c.ivory, "small")
        end

        if ui.best ~= nil then
            local best = "BEST  " .. ui.best
            text(462, 271, best, c.black, "small", "right")
            text(461, 270, best, c.amber, "small", "right")
        end
        if ui.backHint ~= false then
            text(462, 288, "RTN  Exit", c.black, "small", "right")
            text(461, 287, "RTN  Exit", c.ivory, "small", "right")
        end
    end

    local function drawMenuFallback(c)
        fill(0, 0, 480, 320, c.sky1)
        backdrop(c)
        fill(0, 280, 480, 40, c.near)
    end

    local function drawReady(f, ui, c)
        if not readyFrameDrawn then
            drawMenuFallback(c)
            drawMenuLabels(ui, c)
            readyFrameDrawn = true
        elseif nextMenuStrip then
            if paintMenuStrip(nextMenuStrip, artWidth, stripHeight, 0, stripHeight * (nextMenuStrip - 1)) then
                nextMenuStrip = nextMenuStrip < stripCount and nextMenuStrip + 1 or nil
            else
                nextMenuStrip = nil
                drawMenuFallback(c)
            end
            drawMenuLabels(ui, c)
        end

        drawPractice(f, c)
    end

    local function drawCard(f, ui, c)
        if ui.state == "paused" then
            card(188, 104, 269, 116, c.amber, c)
            text(204, 116, "Paused", c.ivory, "heading")
            button(204, 167, (ui.actionHint or "OK") .. "  Resume", c)
        elseif ui.state == "result" then
            card(188, 75, 269, 185, c.coral, c)
            text(204, 88, "Run over", c.ivory, "heading")
            text(204, 133, reasons[f.reason] or "Flight ended.", c.coral)
            if ui.newBest then text(440, 137, "NEW BEST", c.amber, "small", "right") end
            text(204, 166, "Pipes cleared  " .. f.score, c.ivory, "bold")
            button(204, 204, (ui.actionHint or "OK") .. "  Retry", c)
        elseif ui.state == "blocked" then
            card(76, 112, 328, 104, c.coral, c)
            text(92, 123, "Flight unavailable", c.ivory, "medium")
            text(92, 167, ui.status or "Check radio setup.", c.fog, "small")
            if ui.creditsHint then text(92, 197, ui.creditsHint .. "  Credits", c.fog, "small") end
            if ui.backHint ~= false then text(388, 197, "RTN  Exit", c.fog, "small", "right") end
        end
    end

    local function drawCredits(c)
        fill(0, 0, 480, 320, c.ink)
        card(34, 46, 412, 224, c.mint, c)
        text(53, 64, "Credits", c.ivory, "heading")
        text(53, 124, attributionLead, c.fog)
        text(53, 151, credits.creator .. ".", c.ivory, "bold")
        text(53, 218, "Free Distribution License 1.0", c.amber, "small")
        text(53, 287, "RTN  Back", c.fog)
    end

    local function draw(f, ui)
        local c = colors
        if ui.state == "ready" then
            drawReady(f, ui, c)
            return
        elseif ui.state == "credits" then
            drawCredits(c)
            readyFrameDrawn, nextMenuStrip = false, paintMenuStrip and 1 or nil
            return
        end
        if ui.state == "blocked" or not paintPlayfield or not paintPlayfield() then backdrop(c) end
        drawFloor(c)
        if ui.state ~= "blocked" then
            drawPipes(f.pipes, c)
            drawDrone(f, c)
        end
        hud(f, ui, c)
        drawCard(f, ui, c)
    end

    return { draw = draw }
end

return { new = new, credits = credits }
