local Score = {}
Score.__index = Score

local keyFile, headFile, recoveryFile = "best-key.dat", "best-head.dat", "best-recovery.dat"
local records = {a = "best-record-a.dat", b = "best-record-b.dat"}
local protectedFiles = {keyFile, headFile, records.a, records.b, recoveryFile}
local legacyA, legacyB = "best-a.dat", "best-b.dat"
local resetFiles = {keyFile, headFile, records.a, records.b, recoveryFile, legacyA, legacyB}
local maximum = 999999999
local opposite = {a = "b", b = "a"}

local function number(text)
    local value = tonumber(text)
    if value and value >= 0 and value <= maximum and value % 1 == 0 and tostring(value) == text then
        return value
    end
end

local function read(storage, name)
    local ok, data, exists = pcall(storage.read, name)
    if not ok then return end
    if exists == false and data == nil then return nil, false end
    if exists == true then
        if type(data) == "string" and #data <= 256 then return data, true end
        return nil, true
    end
end

local function snapshot(storage, names)
    local state = {files = {}, present = {}}
    for _, name in ipairs(names or protectedFiles) do
        state.files[name], state.present[name] = read(storage, name)
        if state.present[name] == nil then return end
        state.hasFiles = state.hasFiles or state.present[name]
    end
    return state
end

local function sameStoredState(left, right, names)
    for _, name in ipairs(names or protectedFiles) do
        if left.present[name] ~= right.present[name] or left.files[name] ~= right.files[name] then return false end
    end
    return true
end

local function write(storage, name, data)
    local ok, written = pcall(storage.write, name, data)
    if not ok or written ~= true then return false end
    local verified, exists = read(storage, name)
    return exists == true and verified == data
end

local function scope(store, name)
    return store.mode .. "/" .. name
end

local function open(store, state, name)
    return store.auth.open(state.key, scope(store, name), state.files[name])
end

local function writeSeal(store, key, name, body)
    local data = store.auth.seal(key, scope(store, name), body)
    if write(store.storage, name, data) then return data end
end

local function recordBody(mode, sequence, best)
    return "RECORD1 flappy-drone " .. mode .. " " .. sequence .. " " .. best
end

local function headBody(slot, sequence, backup)
    return "HEAD1 " .. slot .. " " .. sequence .. " " .. backup
end

local function readRecord(store, state, name)
    local body = open(store, state, name)
    if not body then return end
    local mode, sequence, best = string.match(body, "^RECORD1 flappy%-drone ([a-z]+) (%d+) (%d+)$")
    sequence, best = number(sequence), number(best)
    if mode == store.mode and sequence and best then return {sequence = sequence, best = best} end
end

local function readHead(store, state)
    local body = open(store, state, headFile)
    if not body then return end
    local slot, sequence, backup = string.match(body, "^HEAD1 ([ab]) (%d+) (%d+)$")
    sequence, backup = number(sequence), number(backup)
    if sequence and backup and ((sequence == 0 and backup == 0) or backup < sequence) then
        return {slot = slot, sequence = sequence, backup = backup}
    end
end

local function readReceipt(store, state)
    local body = open(store, state, recoveryFile)
    if not body then return end
    local layout, slot, sequence = string.match(body, "^RECOVERY1 ([0-9a-f]+) ([ab]) (%d+)$")
    sequence = number(sequence)
    if layout and #layout == 64 and sequence then return {layout = layout, slot = slot, sequence = sequence} end
    sequence = number(string.match(body, "^RECOVERED1 (%d+)$"))
    if sequence then return {consumed = sequence} end
end

local function verify(store, state)
    state.key = store.auth.readKey(state.files[keyFile])
    if not state.key then return end
    state.records = {a = readRecord(store, state, records.a), b = readRecord(store, state, records.b)}
    state.head, state.receipt = readHead(store, state), readReceipt(store, state)
    local head = state.head
    if not head or (state.present[recoveryFile] and not state.receipt) then return end
    if state.receipt and state.receipt.consumed and head.sequence < state.receipt.consumed then return end
    local current, backup = state.records[head.slot], state.records[opposite[head.slot]]
    if current and backup and current.sequence == head.sequence and backup.sequence == head.backup
        and current.best >= backup.best then
        return current.best
    end
end

local function layout(store, state)
    local parts = {}
    for i = 1, #protectedFiles - 1 do -- Exclude the receipt itself.
        local name = protectedFiles[i]
        local data = state.files[name]
        parts[#parts + 1] = data and (#data .. ":" .. data)
            or state.present[name] and "invalid:" or "missing:"
    end
    return store.auth.mac(state.key, scope(store, "recovery layout"), table.concat(parts))
end

local function backupCandidate(state)
    if not state.key then return end
    local head, a, b = state.head, state.records.a, state.records.b
    if head then
        local current, backup = state.records[head.slot], state.records[opposite[head.slot]]
        if current and current.sequence == head.sequence then return head.slot, current end
        if backup and backup.sequence == head.backup then return opposite[head.slot], backup end
    elseif a and b then
        -- Without the head, only the earlier of two authenticated records
        -- can be trusted as a backup. A lone record could be uncommitted.
        if a.sequence <= b.sequence then return "a", a end
        return "b", b
    end
end

local function remember(state, filename, bytes)
    state.files[filename], state.present[filename], state.hasFiles = bytes, true, true
end

local function commit(store, state, slot, sequence, best, backup)
    -- Write only the inactive record until it has passed byte-for-byte readback.
    local name = records[slot]
    local record = writeSeal(store, state.key, name, recordBody(store.mode, sequence, best))
    local head = record and writeSeal(store, state.key, headFile, headBody(slot, sequence, backup))
    if not head then return false end
    remember(state, name, record)
    remember(state, headFile, head)
    state.records[slot] = {sequence = sequence, best = best}
    state.head = {slot = slot, sequence = sequence, backup = backup}
    return true
end

local function accept(store, state, best)
    store.score, store.status, store.canRecover, store.canReset = best, nil, false, false
    store.state, store.recovery, store.resetState = state, nil, nil
end

local function block(store, status, state)
    store.score, store.status, store.canRecover, store.canReset = nil, status, false, false
    store.state, store.recovery, store.resetState = nil, nil, nil
    if state then
        local slot, backup = backupCandidate(state)
        if backup then
            store.canRecover = true
            store.recovery = {slot = slot, sequence = backup.sequence, key = state.key, layout = layout(store, state)}
        end
        if type(store.storage.move) == "function" then
            local current = snapshot(store.storage, resetFiles)
            if current and sameStoredState(state, current) then
                store.canReset, store.resetState = true, current
            end
        end
    end
    return store
end

local function inspect(store)
    local state = snapshot(store.storage)
    if state then return state, verify(store, state) end
end

local function recheck(store)
    local state, best = inspect(store)
    if best ~= nil then
        accept(store, state, best)
    else
        block(store, state and state.hasFiles and "unverified" or "storage", state)
    end
end

local function startFresh(store, state)
    local context = ""
    if store.storage.entropyContext then
        local ok, sample = pcall(store.storage.entropyContext)
        if ok and type(sample) == "string" then context = string.sub(sample, 1, 256) end
    end
    local key, keyData = store.auth.newKey(context)
    local backup = write(store.storage, keyFile, keyData)
        and writeSeal(store, key, records.b, recordBody(store.mode, 0, 0))
    if backup then
        remember(state, keyFile, keyData)
        remember(state, records.b, backup)
        state.key, state.records = key, {b = {sequence = 0, best = 0}}
        if commit(store, state, "a", 0, 0, 0) then
            accept(store, state, 0)
            return
        end
    end
    recheck(store)
    if not store.status then block(store, "storage") end
end

local function recoverySequence(state)
    local highest = state.head and state.head.sequence or 0
    if state.receipt and state.receipt.consumed then highest = math.max(highest, state.receipt.consumed) end
    for _, record in pairs(state.records) do highest = math.max(highest, record.sequence) end
    return highest + 1
end

function Score.open(storage, mode, auth)
    if type(storage) == "table" then auth = auth or storage.auth end
    local store = setmetatable({storage = storage, mode = mode, auth = auth}, Score)
    if mode ~= "endless" or not auth or type(storage) ~= "table"
        or type(storage.read) ~= "function" or type(storage.write) ~= "function" then
        return block(store, "storage")
    end
    local state, best = inspect(store)
    if not state then return block(store, "storage") end
    if best ~= nil then
        accept(store, state, best)
    elseif not state.hasFiles then
        local _, hasLegacyA = read(storage, legacyA)
        local _, hasLegacyB = read(storage, legacyB)
        if hasLegacyA == nil or hasLegacyB == nil then return block(store, "storage") end
        if hasLegacyA or hasLegacyB then return block(store, "legacy", state) end
        startFresh(store, state)
    else
        local slot, backup = backupCandidate(state)
        local receipt = state.receipt
        if not backup or not receipt or receipt.slot ~= slot or receipt.sequence ~= backup.sequence
            or receipt.layout ~= layout(store, state) then
            return block(store, "unverified", state)
        end
        local sequence = recoverySequence(state)
        if sequence > maximum then return block(store, "storage") end
        if commit(store, state, opposite[slot], sequence, backup.best, backup.sequence) then
            local consumed = writeSeal(store, state.key, recoveryFile, "RECOVERED1 " .. sequence)
            if consumed then
                remember(state, recoveryFile, consumed)
                state.receipt = {consumed = sequence}
                accept(store, state, backup.best)
                return store
            end
        end
        local damaged = inspect(store)
        return block(store, damaged and "unverified" or "storage", damaged)
    end
    return store
end

function Score:write(best)
    if self.status or type(best) ~= "number" or best % 1 ~= 0 or best < 0 or best > maximum then return false end
    local disk, state = snapshot(self.storage), self.state
    if not disk then
        block(self, "storage")
        return false
    end
    if not sameStoredState(disk, state) then
        verify(self, disk)
        block(self, "unverified", disk)
        return false
    end
    if best <= self.score then return true end
    local previous = state.head.sequence
    if previous >= maximum then return false end
    if commit(self, state, opposite[state.head.slot], previous + 1, best, previous) then
        self.score = best
        return true
    end
    recheck(self)
    return false
end

function Score:acknowledgeRecovery()
    local recovery = self.recovery
    if not recovery then return false end
    local state = snapshot(self.storage)
    if not state or self.auth.readKey(state.files[keyFile]) ~= recovery.key then return false end
    state.key = recovery.key
    if layout(self, state) ~= recovery.layout then return false end
    return writeSeal(self, state.key, recoveryFile,
        "RECOVERY1 " .. recovery.layout .. " " .. recovery.slot .. " " .. recovery.sequence) ~= nil
end

local function unusedArchiveSuffix(storage)
    for index = 1, 64 do
        local suffix = ".rejected-" .. index
        local available = true
        for _, name in ipairs(resetFiles) do
            local _, exists = read(storage, name .. suffix)
            if exists == nil then return end
            if exists then
                available = false
                break
            end
        end
        if available then return suffix end
    end
end

local function archive(storage, state)
    if not state.hasFiles then return true end
    local suffix = unusedArchiveSuffix(storage)
    if not suffix then return false end
    -- Move the key first so an interrupted reset cannot accept any old active record.
    for _, name in ipairs(resetFiles) do
        if state.present[name] then
            local destination = name .. suffix
            local before, present = read(storage, name)
            local _, occupied = read(storage, destination)
            if present ~= true or before ~= state.files[name] or occupied ~= false then return false end
            local ok, moved = pcall(storage.move, name, destination)
            if not ok or moved ~= true then return false end
            local _, remaining = read(storage, name)
            local archived, exists = read(storage, destination)
            if remaining ~= false or exists ~= true or archived ~= before then return false end
        end
    end
    return true
end

local function failReset(store)
    local state, best = inspect(store)
    block(store, "storage", best == nil and state or nil)
    return false
end

function Score:reset()
    if not self.status or not self.canReset then return false end
    local state = snapshot(self.storage, resetFiles)
    if not state or not sameStoredState(state, self.resetState, resetFiles) or not archive(self.storage, state) then
        return failReset(self)
    end
    local empty = snapshot(self.storage, resetFiles)
    if not empty or empty.hasFiles then return failReset(self) end
    startFresh(self, empty)
    return self.status == nil and self.score == 0
end

return Score
