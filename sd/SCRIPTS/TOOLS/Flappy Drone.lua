-- SPDX-License-Identifier: MIT
-- RF, SF and score-file handling adapted from Ultra Dot, copyright (c) 2026
-- Ultra Dot contributors. See /SCRIPTS/FlappyDrone/LICENSE.txt.

local directory = "/SCRIPTS/FlappyDrone/"
local scoreMode = "endless"
local readSource = getSourceValue or getValue
local min, max, floor = math.min, math.max, math.floor
local ui = { state = "ready", throttle = 0.5, best = 0, newBest = false }
local flight, scene, runFlight, lastClock, nextRfCheck
local throttleSource, actionSource, actionDown
local stepCredit, paintedState = 0, nil
local creditsReturn, lockout, scoreStore, simulator, radioText
local bitmapBandRows, bitmapReserve = 16, 12 * 1024

-- EdgeTX 2.12.3 fixes the SD bitmap loader. Later board targets require their own floor.
local profiles = {
    tx15 = { patch = 3, spring = "SF" },
    tx16smk3 = { patch = 3, spring = "SH", twoPosition = true },
    gx15 = { patch = 4, spring = "SH" },
    gx10 = { patch = 6, spring = "SH" },
    t15pro = { patch = 3, spring = "SF", twoPosition = true },
    t15h7 = { patch = 5, spring = "SF" },
    t18h7 = { patch = 5, spring = "SH" },
    t22 = { patch = 3, spring = "SG" },
    pa01 = { patch = 3, spring = "SF" },
    st16 = { patch = 3, spring = "SG" },
    c14 = { patch = 3 },
    v12 = { patch = 3, spring = "SD" },
    v15 = { patch = 5, spring = "SF" },
    h17 = { patch = 5, spring = "SG" },
}

local function matchesVersionPart(text, value)
    return type(value) == "number" and value % 1 == 0 and value == tonumber(text)
end

local function radioProfile()
    if type(getVersion) ~= "function" then return end
    local ok, version, target, major, minor, patch, osName = pcall(getVersion)
    if not ok or type(target) ~= "string" then return end
    target = string.lower(target)
    local simulated = string.sub(target, -5) == "-simu"
    target = string.gsub(target, "%-simu$", "")
    target = string.gsub(target, "[^%w]", "")
    local base = string.match(target, "^(tx15)max$") or string.match(target, "^(tx16smk3)max$")
        or string.match(target, "^(gx15)max$") or string.match(target, "^(gx10)max$")
    local profile = profiles[base or target]

    -- EdgeTX reports the same release as a string and three integer fields.
    if osName ~= "EdgeTX" or type(version) ~= "string" then return profile end
    local releaseMajor, releaseMinor, releasePatch = string.match(version, "^(%d+)%.(%d+)%.(%d+)$")
    if not matchesVersionPart(releaseMajor, major) or not matchesVersionPart(releaseMinor, minor)
        or not matchesVersionPart(releasePatch, patch) then
        return profile
    end
    return profile, major, minor, patch, simulated
end

local function meetsFirmwareFloor(major, minor, patch, minimumPatch)
    return major > 2 or (major == 2 and (minor > 12 or (minor == 12 and patch >= minimumPatch)))
end

local function source(name)
    local id = _ENV["MIXSRC_" .. string.upper(name)]
    if type(id) == "number" and id > 0 then return id end
    id = getSourceIndex and getSourceIndex(name)
    if type(id) == "number" and id > 0 then return id end
    local info = getFieldInfo and getFieldInfo(name)
    if info and type(info.id) == "number" and info.id > 0 then
        return info.id
    end
end

local function stickMode()
    local mode = getStickMode and getStickMode()
    if mode == 1 or mode == 2 or mode == 3 or mode == 4 then return mode end

    -- Older 2.12 firmware stored zero-based stickMode without a Lua getter.
    local file = io.open("/RADIO/radio.yml", "r")
    if not file then return end
    local limit = 4096
    local settings = io.read(file, limit)
    io.close(file)
    if type(settings) ~= "string" then return end
    if #settings < limit then settings = settings .. "\n" end
    local saved = string.match("\n" .. settings, "\nstickMode:[ \t]*([0-3])[ \t]*\r?\n")
    if saved then return tonumber(saved) + 1 end
end

local function springSource(name, useFactory, allowTwoPosition)
    local id = source(name)
    if not id or type(readSource(id)) ~= "number" then return end
    if useFactory then return id end
    local switch = getSwitchInfo(id)
    if switch and not switch.isCustomisableSwitch
        and (switch.type == 1 or (allowTwoPosition and switch.type == 2)) then
        return id
    end
end

local function chooseAction(profile, hasNewSwitchMetadata)
    -- The first 2.12 releases could interpret a switch source as a position.
    local useFactory = not hasNewSwitchMetadata or not getSwitchInfo
    local name = profile.spring
    local id = name and springSource(name, useFactory, profile.twoPosition)
    if id then return id, name end
    if not useFactory then
        for letter = string.byte("A"), string.byte("L") do
            local alternative = "S" .. string.char(letter)
            if alternative ~= name then
                id = springSource(alternative, false, false)
                if id then return id, alternative end
            end
        end
    end
end

local function rfState(slot)
    if not model or type(model.getModule) ~= "function" then return "Unknown" end
    local ok, module = pcall(model.getModule, slot)
    local kind = ok and type(module) == "table" and module.Type
    if type(kind) ~= "number" or kind < 0 or kind % 1 ~= 0 then return "Unknown" end
    return kind == 0 and "Off" or "On"
end

local function throttle()
    local value = readSource(throttleSource)
    if type(value) ~= "number" then return end
    -- Calibrated stick range is -1024 to 1024. Leave 16 units at each end.
    return max(0, min(1, (value + 1008) / 2016))
end

local function actionPressed(event)
    local enter = EVT_VIRTUAL_ENTER or EVT_ENTER_BREAK
    local pressed = enter ~= nil and event == enter
    local value = actionSource and readSource(actionSource)
    if type(value) == "number" then
        if value < -512 then
            actionDown = false
        elseif value > 512 and not actionDown then
            actionDown, pressed = true, true
        end
    end
    return pressed
end

local function cue(name)
    if name == "point" then
        if playFile then playFile(directory .. "point.wav") end
    elseif playTone then
        local tone = flight.cues[name]
        playTone(tone[1], tone[2], 0, 0, tone[3])
    end
end

local function block(message)
    ui.state, ui.status = "blocked", message
end

local function requireFirmware(message, patch, detected)
    lockout = {kind = "firmware", message = message, minimum = "2.12." .. patch, detected = detected or "Unverified"}
    block(message)
end

local function requireRfOff()
    local internal, external = rfState(0), rfState(1)
    if internal == "Off" and external == "Off" then return true end
    lockout = {kind = "rf", internal = internal, external = external, band = 1}
    ui.creditsHint = nil
    scene, runFlight, flight = nil, nil, nil
    block("RF lockout")
    return false
end

local function requireVerifiedScore(status)
    lockout = {kind = "score", status = status}
    ui.best, ui.newBest, ui.creditsHint = 0, false, nil
    scene, runFlight, flight = nil, nil, nil
    block("Record could not be verified.")
end

local function readDataFile(name)
    local path = directory .. name
    local opened, file = pcall(io.open, path, "r")
    if not opened then return nil, true end
    if not file then
        if type(fstat) ~= "function" then return nil, true end
        local ok, info = pcall(fstat, path)
        return nil, not ok or info ~= nil
    end
    local read, contents = pcall(io.read, file, 512)
    local closed = pcall(io.close, file)
    return read and closed and type(contents) == "string" and contents or nil, true
end

local function writeScoreFile(name, contents)
    local opened, file = pcall(io.open, directory .. name, "w")
    if not opened or not file then return false end
    local written = pcall(io.write, file, contents)
    local closed = pcall(io.close, file)
    return written and closed
end

local function moveScoreFile(name, destination)
    local moved, result = pcall(rename, directory .. name, directory .. destination)
    return moved and result == 0
end

local function scoreEntropyContext()
    local ok, date = pcall(getDateTime)
    if not ok or type(date) ~= "table" then date = {} end
    return table.concat({getTime(), date.year or 0, date.mon or 0, date.day or 0,
        date.hour or 0, date.min or 0, date.sec or 0}, ":")
end

local function saveBest()
    if not scoreStore or scoreStore.status or ui.best <= scoreStore.score then return true end
    local ok, saved = pcall(scoreStore.write, scoreStore, ui.best)
    if ok and saved then return true end
    if not lockout then requireVerifiedScore(scoreStore.status or "storage") end
    return false
end

local function loadModule(name)
    local chunk = loadScript(directory .. name .. ".lua", "tx")
    if type(chunk) ~= "function" then return end
    local ok, loaded = pcall(chunk)
    if ok and type(loaded) == "table" then return loaded end
end

local function freeMemory()
    local ok, available = pcall(getAvailableMemory)
    if not ok or type(available) ~= "number" then return 0 end
    -- Companion reports a literal 1000 instead of the free heap on -simu targets.
    if simulator and available == 1000 then return end
    return available
end

local function configureLanguage()
    if type(getGeneralSettings) ~= "function" then return end
    local loaded, detector = pcall(loadModule, "radio-language")
    if not loaded or not detector or type(detector.detect) ~= "function" or type(detector.normalize) ~= "function" then return end
    local override
    local ok, info = pcall(fstat, directory .. "language.txt")
    if ok and type(info) == "table" and type(info.size) == "number" and info.size > 0 and info.size <= 32 then
        override = detector.normalize(readDataFile("language.txt"))
    end
    local language = override or detector.detect(getGeneralSettings)
    if language == "en" then return end
    local available, renderer = pcall(loadModule, "localized-text")
    if available and renderer and type(renderer.new) == "function" then
        local opened, text = pcall(renderer.new, directory, language, freeMemory)
        if opened and type(text) == "table" and type(text.measure) == "function" and type(text.draw) == "function" then
            radioText = text
        end
    end
end

local textFormats = {
    {"^(.-)  Fly$", "%s  Fly"}, {"^(.-)  Credits$", "%s  Credits"},
    {"^(.-)  Resume$", "%s  Resume"}, {"^(.-)  Retry$", "%s  Retry"},
    {"^BEST  (%d+)$", "BEST  %d"}, {"^Pipes cleared  (%d+)$", "Pipes cleared  %d"},
}
local textHeights = {small = 12, medium = 17, heading = 24, bold = 16}
local sceneTextWidths = {["%s  Fly"] = 102, ["%s  Resume"] = 196, ["%s  Retry"] = 196,
    ["%s  Credits"] = 206, ["Practice with the left stick"] = 202}

local function paintText(x, y, value, color, flags, height, limit, align, scale)
    if radioText then
        local key, argument, width = value, nil, radioText.measure(value, height)
        if not width and string.find(value, "  ", 1, true) then
            for _, format in ipairs(textFormats) do
                local match = string.match(value, format[1])
                if match then
                    key, argument = format[2], match
                    width = radioText.measure(key, height, argument)
                    break
                end
            end
        end
        if width then
            if scale and sceneTextWidths[key] then limit = min(limit, floor(sceneTextWidths[key] * scale)) end
            if width > limit then
                height = max(8, floor(height * limit / width))
                width = radioText.measure(key, height, argument)
                if width and width > limit and height > 8 then
                    height = height - 1
                    width = radioText.measure(key, height, argument)
                end
            end
            if width and width <= limit then
                local left = align == "right" and x - width or align == "center" and x - floor(width / 2) or x
                local ok, painted = pcall(radioText.draw, left, y, key, color, height, argument)
                if ok and painted then return end
                if not ok then radioText = nil end
            end
        end
    end
    lcd.drawText(x, y, value, flags)
end

local function openBitmap(name, width, height)
    local opened, bitmap = pcall(Bitmap.open, directory .. name)
    if not opened or not bitmap then return false end
    local measured, actualWidth, actualHeight = pcall(Bitmap.getSize, bitmap)
    if not measured or actualWidth ~= width or actualHeight ~= height then return false end
    return bitmap
end

local function bandHeaderMatches(name, width, height)
    local opened, file = pcall(io.open, directory .. name, "r")
    if not opened or not file then return false end
    local read, header = pcall(io.read, file, 54)
    local closed = pcall(io.close, file)
    if not read or not closed or type(header) ~= "string" or #header < 54
        or string.sub(header, 1, 2) ~= "BM" then return false end
    local w, h, planes, depth, compression = string.unpack("<i4i4I2I2I4", header, 19)
    return w == width and h == height and planes == 1
        and ((depth == 24 and compression == 0) or (depth == 16 and (compression == 0 or compression == 3)))
end

local function drawBand(name, width, height, x, y)
    local bitmap = openBitmap(name, width, height)
    if not bitmap then return false end
    local ok, result = pcall(lcd.drawBitmap, bitmap, x, y)
    return ok and result ~= false
end

local function hasBitmapMemory(width, height)
    local available = freeMemory()
    return available == nil or available >= width * height * 2 + bitmapReserve
end

local function paintBand(name, width, height, x, y)
    if not Bitmap or not Bitmap.open or not Bitmap.getSize or not lcd.drawBitmap or not collectgarbage then return false end
    if not hasBitmapMemory(width, height) then return false end
    if not bandHeaderMatches(name, width, height) then return false end
    local painted = drawBand(name, width, height, x, y)
    -- The bitmap handle has left scope. Release it before the next strip.
    local released = pcall(collectgarbage, "collect")
    return painted and released
end

local function paintMenuStrip(index, width, height, x, y)
    return paintBand("menu-" .. index .. ".bmp", width, height, x, y)
end

local function radioDisplay()
    local scale = min(LCD_W / 480, LCD_H / 320)
    local width, height = floor(480 * scale + 0.5), floor(320 * scale + 0.5)
    local offsetX, offsetY = floor((LCD_W - width) / 2), floor((LCD_H - height) / 2)
    local function screenX(x) return offsetX + floor(x * scale + 0.5) end
    local function screenY(y) return offsetY + floor(y * scale + 0.5) end
    local native = LCD_W == 480 and LCD_H == 320
    local styles = { small = SMLSIZE, medium = MIDSIZE, heading = DBLSIZE, bold = BOLD }
    if scale < 0.9 then
        styles.small, styles.medium, styles.heading = TINSIZE or SMLSIZE, nil, MIDSIZE
        styles.bold = SMLSIZE
    end
    local alignment = { center = CENTER or CENTERED, right = RIGHT }
    local solid = SOLID or 0
    local bitmapSupport = native and Bitmap and Bitmap.open and Bitmap.getSize and lcd.drawBitmap
    local display = {
        rgb = lcd.RGB,
        fill = lcd.drawFilledRectangle,
        line = function(x, y, x2, y2, color) lcd.drawLine(x, y, x2, y2, solid, color) end,
        paintMenuStrip = bitmapSupport and collectgarbage and paintMenuStrip,
    }
    function display.text(x, y, value, color, style, align)
        local px, py = screenX(x), screenY(y)
        local flags = color + (styles[style] or 0) + (alignment[align] or 0)
        if not radioText then
            lcd.drawText(px, py, value, flags)
            return
        end
        local left = px - offsetX
        local right = width - left
        local limit = align == "right" and left or align == "center" and 2 * min(left, right) or right
        -- The atlas has 20 rows, including its leading. At eight rows the
        -- LCD loses complete strokes in dense scripts on the compact screen.
        local height = max(15, floor((textHeights[style] or 14) * scale + 0.5))
        -- Lower the compact HUD numbers below the enlarged localized labels.
        if scale < 0.9 and y == 17 and style == "medium" then py = py + 6 end
        paintText(px, py, value, color, flags, height, limit, align, scale)
    end
    if bitmapSupport then
        local playfield
        function display.paintPlayfield()
            -- Keep one decoded bitmap while flying. A failed load keeps the
            -- procedural sky for this session, without retrying on every frame.
            if playfield == nil then playfield = hasBitmapMemory(480, 232) and openBitmap("playfield.bmp", 480, 232) end
            if not playfield then return false end
            lcd.drawBitmap(playfield, 0, 48)
            return true
        end
    end
    if not native then
        function display.fill(x, y, w, h, color)
            local left, top = screenX(x), screenY(y)
            local right, bottom = screenX(x + w), screenY(y + h)
            if right > left and bottom > top then
                lcd.drawFilledRectangle(left, top, right - left, bottom - top, color)
            end
        end
        function display.line(x, y, x2, y2, color)
            lcd.drawLine(screenX(x), screenY(y), screenX(x2), screenY(y2), solid, color)
        end
    end
    return display
end

local function init()
    local profile, major, minor, patch, simulated = radioProfile()
    simulator = simulated
    local detected = major and (major .. "." .. minor .. "." .. patch)
    if not major then
        requireFirmware("Cannot verify EdgeTX firmware.", profile and profile.patch or 3)
        return
    end
    if not profile then
        requireFirmware("Unsupported radio.", 3, detected)
        return
    end
    if not meetsFirmwareFloor(major, minor, patch, profile.patch) then
        requireFirmware("Firmware too old.", profile.patch, detected)
        return
    end
    if not LCD_W or not LCD_H or LCD_W < 320 or LCD_H < 240 or not lcd or not lcd.RGB then
        block("A color display of at least 320 x 240 is required.")
        return
    end
    if type(getTime) ~= "function" or type(loadScript) ~= "function" then
        requireFirmware("Required EdgeTX APIs unavailable.", profile.patch, detected)
        return
    end
    local rfOff = requireRfOff()
    configureLanguage()
    if not rfOff then return end
    local auth, scores = loadModule("score-auth"), loadModule("score-store")
    if not auth or not scores or type(scores.open) ~= "function" then
        block("Reinstall the Flappy Drone SD files.")
        return
    end
    local storage = {read = readDataFile, write = writeScoreFile, entropyContext = scoreEntropyContext,
        move = type(rename) == "function" and moveScoreFile or nil}
    local ok, opened = pcall(scores.open, storage, scoreMode, auth)
    if not ok or type(opened) ~= "table" then
        requireVerifiedScore("storage")
        return
    end
    scoreStore = opened
    if scoreStore.status then
        requireVerifiedScore(scoreStore.status)
        return
    end
    ui.best = scoreStore.score
    flight = loadModule("flight")
    local renderer = loadModule("scene")
    if renderer and type(renderer.new) == "function" then scene = renderer.new(radioDisplay(), loadModule("materials")) end
    if not flight or not scene then
        block("Reinstall the Flappy Drone SD files.")
        return
    end
    lastClock = getTime()
    runFlight = flight.new(lastClock)
    local page, longEnter = EVT_VIRTUAL_NEXT_PAGE, EVT_VIRTUAL_ENTER_LONG or EVT_ENTER_LONG
    ui.creditsHint = profile == profiles.tx15 and page and "PAGE>"
        or longEnter and "Hold OK" or page and "PAGE>"
    local mode = stickMode()
    if mode == 1 or mode == 3 then
        throttleSource = source("ele")
    elseif mode == 2 or mode == 4 then
        throttleSource = source("thr")
    end
    if not throttleSource or not readSource or throttle() == nil then
        block("Left stick input unavailable.")
        return
    end
    local actionName
    actionSource, actionName = chooseAction(profile, meetsFirmwareFloor(major, minor, patch, 5))
    local actionValue = actionSource and readSource(actionSource)
    actionDown = type(actionValue) == "number" and actionValue > 512
    ui.actionHint = actionName and actionName .. " / OK" or "OK"
    nextRfCheck = lastClock + 25
end

local function drawLockoutIcon(fill, x, y, shadow, copper, teal)
    fill(x, y, 120, 96, shadow)
    fill(x + 16, y + 13, 88, 3, copper)
    fill(x + 16, y + 80, 88, 3, copper)
    fill(x + 31, y + 44, 58, 5, copper)
    fill(x + 56, y + 27, 8, 39, copper)
    fill(x + 22, y + 39, 18, 15, teal)
    fill(x + 80, y + 39, 18, 15, teal)
    fill(x + 50, y + 39, 20, 22, teal)
    fill(x + 56, y + 52, 8, 5, shadow)
end

local function scoreResetAvailable()
    return scoreStore and scoreStore.canReset
        and (EVT_VIRTUAL_ENTER_LONG or EVT_ENTER_LONG or EVT_ROT_LONG)
end

local function scoreLockoutText()
    if lockout.resetDone then
        return "Fresh start ready", "Endless best is 0.", "Reopen Flappy Drone to play.",
            "Old score files stay on the SD card.", nil, "RTN  Exit"
    end
    if lockout.confirmReset then
        return "Reset Endless best?", "Endless best resets to 0.", "Release OK, then hold OK again.",
            "Old score files stay on the SD card.", nil, "RTN  Back"
    end
    local reason = lockout.resetFailed and "Reset failed. Check the SD card."
        or lockout.status == "legacy" and "Legacy scores are unsigned."
        or lockout.status == "storage" and "Check the SD card."
    local offer = scoreResetAvailable() and "Hold OK to reset."
    local recover = scoreStore and scoreStore.canRecover and "Exit and reopen to recover."
    local fallback = not offer and not recover and "Back up best-*.dat on the SD card."
    return "Scores locked", ui.status, offer or recover or fallback, reason, offer and recover, "RTN  Exit"
end

local function drawLockout()
    if not lcd or not lcd.drawText then return end
    local width, height = LCD_W or 128, LCD_H or 64
    local rf, scores = lockout.kind == "rf", lockout.kind == "score"
    local small, heading = SMLSIZE or 0, MIDSIZE or 0
    local title, first, second, scoreReason, scoreOther, exit
    if scores then
        title, first, second, scoreReason, scoreOther, exit = scoreLockoutText()
    elseif rf then
        title, first, second = "RF lockout", "Internal RF: " .. lockout.internal, "External RF: " .. lockout.external
    else
        title, first, second = "Firmware lockout", lockout.message, "Detected: " .. lockout.detected
    end
    exit = exit or "RTN  Exit"
    local required = not rf and not scores and ("Requires EdgeTX " .. lockout.minimum .. " or newer.")
    local rgb, fill = lcd.RGB, lcd.drawFilledRectangle
    if not rgb or not fill or width < 320 or height < 240 then
        lockout.band, lockout.frameDrawn = nil, true
        if lcd.clear then lcd.clear() end
        local line = max(8, floor((height - 8) / 5))
        lcd.drawText(3, 0, title, small)
        lcd.drawText(3, line, width < 192 and not rf and not scores and "Firmware incompatible" or first, small)
        if scores then
            if second then lcd.drawText(3, line * 2, second, small) end
            if scoreReason then lcd.drawText(3, line * 3, scoreReason, small) end
            if scoreOther then lcd.drawText(3, line * 4, scoreOther, small) end
        else
            lcd.drawText(3, line * 2, second, small)
            lcd.drawText(3, line * 3, rf and "Set both RF modules Off." or
                (width >= 192 and required or ("EdgeTX " .. lockout.minimum .. " required")), small)
            lcd.drawText(3, line * 4, rf and "Choose an RF-off model." or "Update EdgeTX.", small)
        end
        lcd.drawText(3, line * 5, exit, small)
        return
    end

    local frame = min(width, 480)
    local x, y = floor((width - frame) / 2), floor((height - 240) / 2)
    local amber, ivory, teal = rgb(0xFFBD73), rgb(0xFFF1DB), rgb(0x83DACC)
    local panel, copper, shadow = rgb(0x231D31), rgb(0x824A38), rgb(0x151321)
    local artX, artY = x + frame - 136, y + 15
    if rf and lockout.frameDrawn then
        local band = lockout.band
        if band then
            if paintBand("rf-lock-" .. band .. ".bmp", 120, bitmapBandRows, artX, artY + (band - 1) * bitmapBandRows) then
                lockout.band = band < 6 and band + 1 or nil
            else
                lockout.band = nil
                drawLockoutIcon(fill, artX, artY, shadow, copper, teal)
            end
        end
        return
    end

    fill(0, 0, width, height, shadow)
    fill(x + 9, y + 9, frame - 18, 109, panel)
    fill(x + 9, y + 123, frame - 18, 79, panel)
    fill(x + 9, y + 9, 3, 109, copper)
    fill(x + 9, y + 123, frame - 18, 2, copper)

    local showIcon = not scores or frame >= 400
    if showIcon then drawLockoutIcon(fill, artX, artY, shadow, copper, teal) end
    lockout.frameDrawn = true

    local function label(left, top, value, color, limit, large)
        paintText(x + left, y + top, value, color, color + (large and heading or small),
            large and 21 or 18, limit or (frame - left - 16))
    end
    local leftColumn = showIcon and frame - 163 or frame - 35
    label(19, 19, "FLAPPY DRONE", teal, leftColumn)
    label(19, 41, title, amber, leftColumn, true)
    label(19, 70, first, ivory, leftColumn)
    if not scores then label(19, 89, second, ivory, leftColumn) end
    if scores and not lockout.confirmReset and not lockout.resetDone then
        label(19, 89, "Endless best score", ivory, leftColumn)
    end
    if rf then
        label(19, 132, "Choose an RF-off game model.", ivory)
        label(19, 151, "Or open Model Setup and set:", ivory)
        label(19, 174, "Internal RF: Off", teal, 118)
        label(145, 174, "External RF: Off", teal)
    elseif scores then
        if scoreReason then label(19, 132, scoreReason, ivory) end
        if second then label(19, 154, second, teal) end
        if scoreOther then label(19, 176, scoreOther, ivory) end
    else
        label(19, 134, required, ivory)
        label(19, 157, "Update EdgeTX for this radio.", ivory)
    end
    label(19, 218, exit, ivory)
end

local function draw()
    if lockout then
        drawLockout()
    elseif scene and runFlight then
        if paintedState == nil and (LCD_W ~= 480 or LCD_H ~= 320) then
            lcd.drawFilledRectangle(0, 0, LCD_W, LCD_H, lcd.RGB(0))
        end
        scene.draw(runFlight, ui)
    else
        lcd.clear()
        lcd.drawText(6, 10, "Flappy Drone", MIDSIZE or 0)
        paintText(6, 39, ui.status, 0, SMLSIZE or 0, 13, (LCD_W or 128) - 12)
        paintText(6, 60, "RTN  Exit", 0, SMLSIZE or 0, 13, (LCD_W or 128) - 12)
    end
    paintedState = ui.state
end

local function advance(throttleValue, elapsed)
    -- Six hundredths of a step per millisecond. Use integer credit so a
    -- stream of 10 ms clock ticks produces exactly 60 steps per second.
    stepCredit = stepCredit + elapsed * 3
    local steps = floor(stepCredit / 5)
    stepCredit = stepCredit % 5
    local step = ui.state == "ready" and flight.preview or flight.step
    for _ = 1, steps do
        local outcome = step(runFlight, throttleValue)
        if outcome == "point" then
            if runFlight.score > ui.best then ui.best, ui.newBest = runFlight.score, true end
            cue("point")
        elseif outcome == "crash" then
            ui.state = "result"
            cue("crash")
            saveBest()
            break
        end
    end
end

local function runScoreLockout(event, back)
    local longEnter = EVT_VIRTUAL_ENTER_LONG or EVT_ENTER_LONG or EVT_ROT_LONG
    if back then
        if not lockout.confirmReset then
            if not lockout.resetDone and scoreStore and scoreStore.canRecover and requireRfOff() then
                pcall(scoreStore.acknowledgeRecovery, scoreStore)
            end
            return 1
        end
        lockout.confirmReset, lockout.frameDrawn = nil, nil
    elseif not lockout.resetDone and scoreResetAvailable() and event == longEnter then
        if not requireRfOff() then
            draw()
            return 0
        end
        if not lockout.confirmReset then
            lockout.confirmReset, lockout.resetFailed, lockout.frameDrawn = true, nil, nil
        else
            -- EdgeTX emits one long event per press and distinct repeat/release events.
            local ok, reset = pcall(scoreStore.reset, scoreStore)
            lockout.confirmReset, lockout.frameDrawn = nil, nil
            lockout.resetDone, lockout.resetFailed = ok and reset, not (ok and reset)
        end
    end
    if not lockout.frameDrawn then draw() end
    return 0
end

local function run(event)
    local back = (EVT_VIRTUAL_EXIT ~= nil and event == EVT_VIRTUAL_EXIT)
        or (EVT_EXIT_BREAK ~= nil and event == EVT_EXIT_BREAK)
    if lockout and lockout.kind == "score" then return runScoreLockout(event, back) end
    local longEnter = EVT_VIRTUAL_ENTER_LONG or EVT_ENTER_LONG
    local page = ui.creditsHint and ((EVT_VIRTUAL_NEXT_PAGE ~= nil and event == EVT_VIRTUAL_NEXT_PAGE)
        or (longEnter ~= nil and event == longEnter))
    if ui.state == "credits" then
        if back or page then
            ui.state, creditsReturn = creditsReturn, nil
            if ui.state == "ready" then
                lastClock = getTime()
                actionPressed(event) -- Consume a switch movement made in Credits.
            end
            draw()
        end
        return 0
    elseif page and (ui.state == "ready" or ui.state == "blocked") then
        creditsReturn, ui.state = ui.state, "credits"
        draw()
        return 0
    end
    if back then
        if ui.state ~= "playing" then
            if not saveBest() and lockout and lockout.kind == "score" then
                draw()
                return 0
            end
            return 1
        end
        ui.state = "paused"
    end

    if ui.state ~= "blocked" then
        local now = getTime()
        local elapsed = max(0, min(10, now - lastClock))
        lastClock = now
        local pressed = actionPressed(event)
        if ui.state == "playing" or pressed or now >= nextRfCheck then
            nextRfCheck = now + 25
            requireRfOff()
        end
        if ui.state ~= "blocked" then
            local throttleValue = throttle()
            if throttleValue == nil then block("Left stick input unavailable.")
            else ui.throttle = throttleValue end
        end

        if not back and pressed and (ui.state == "ready" or ui.state == "result") then
            flight.reset(runFlight)
            ui.state, ui.newBest, stepCredit = "playing", false, 0
            cue("launch")
        elseif not back and pressed and ui.state == "paused" then
            ui.state = "playing"
        elseif ui.state == "ready" or ui.state == "playing" then
            advance(ui.throttle, elapsed)
        end
    end

    if ui.state ~= paintedState or ui.state == "playing" or ui.state == "ready" or (lockout and lockout.band) then draw() end
    return 0
end

return { init = init, run = run }
