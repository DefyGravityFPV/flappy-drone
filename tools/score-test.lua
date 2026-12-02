-- Run with Lua 5.3 against the root of an extracted EdgeTX ZIP.
local sd = assert(arg[1], "Pass an extracted Flappy Drone SD package")
local data = sd .. "/SCRIPTS/FlappyDrone/"
local key, head, first, second, recovery = "best-key.dat", "best-head.dat", "best-record-a.dat",
  "best-record-b.dat", "best-recovery.dat"

local function copyFiles(files)
  local copy = {}
  for path, bytes in pairs(files) do copy[path] = bytes end
  return copy
end

local function sameFiles(files, original, except)
  for path, bytes in pairs(files) do
    if path ~= except and original[path] ~= bytes then return false end
  end
  for path, bytes in pairs(original) do
    if path ~= except and files[path] ~= bytes then return false end
  end
  return true
end

local function memory(files)
  local fixture = {files = copyFiles(files or {}), writes = {}, moves = {}}
  fixture.storage = {
    read = function(path)
      if fixture.unreadable == path then return nil, nil end
      local bytes = fixture.files[path]
      return bytes, bytes ~= nil
    end,
    write = function(path, bytes)
      fixture.writes[#fixture.writes + 1] = path
      if fixture.failedWrite == path then return false end
      fixture.files[path] = bytes
      return true
    end,
    move = function(path, destination)
      if fixture.failedMove == path or fixture.files[path] == nil or fixture.files[destination] ~= nil then
        return false
      end
      fixture.moves[#fixture.moves + 1] = path
      fixture.files[destination], fixture.files[path] = fixture.files[path], nil
      return true
    end,
    entropyContext = function() return "isolated score test" end,
  }
  return fixture
end

local function changeHex(bytes)
  local last = assert(string.match(bytes, "([0-9a-f])\n$"), "Expected authenticated file bytes")
  return string.sub(bytes, 1, -3) .. (last == "0" and "1" or "0") .. "\n"
end

local function test()
  local auth = dofile(data .. "score-auth.lua")
  local scores = dofile(data .. "score-store.lua")
  local function open(fixture)
    return scores.open(fixture.storage, "endless", auth)
  end
  assert(auth.hex(auth.hmac(string.rep(string.char(0x0b), 20), "Hi There"))
    == "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7", "HMAC-SHA256 known vector failed")

  local device = memory()
  local new = open(device)
  assert(new.status == nil and new.score == 0 and device.files[key] and device.files[head]
    and device.files[first] and device.files[second], "First launch did not initialize usable authentication")
  assert(new:write(7) and open(device).score == 7, "First authenticated best did not survive reopening")
  local committed = copyFiles(device.files)
  local writes = #device.writes
  new:write(7)
  new:write(5)
  assert(#device.writes == writes and sameFiles(device.files, committed), "Duplicate or lower best changed the store")

  local failed = memory(committed)
  local update = open(failed)
  failed.failedWrite = head
  assert(not update:write(19), "Uncommitted higher score was accepted")
  local afterFailure = open(failed)
  assert(afterFailure.status == "unverified" and afterFailure.canRecover and afterFailure.score == nil
    and failed.files[head] == committed[head] and failed.files[second] == committed[second],
    "Failed update did not preserve the committed best for acknowledged recovery")
  local interrupted = memory(failed.files)
  failed.failedWrite = nil
  assert(afterFailure:acknowledgeRecovery() and open(failed).score == 7, "Failed write recovery changed the best")
  interrupted.files[head] = string.sub(interrupted.files[head], 1, 12)
  local interruptedHead = open(interrupted)
  assert(interruptedHead.status == "unverified" and interruptedHead.canRecover and interruptedHead.score == nil,
    "A partial head write did not require backup acknowledgement")
  assert(interruptedHead:acknowledgeRecovery() and open(interrupted).score == 7,
    "Recovery promoted an uncommitted staged score")
  assert(new:write(12) and open(device).score == 12, "Store did not commit the next verified best")

  local tampered = memory(device.files)
  tampered.files[first] = changeHex(tampered.files[first])
  local damaged = copyFiles(tampered.files)
  local blocked = open(tampered)
  assert(blocked.status == "unverified" and blocked.canRecover and blocked.score == nil,
    "A tampered best was accepted or the authentic backup was lost")
  assert(blocked:acknowledgeRecovery() and tampered.files[recovery] and #tampered.writes == 1
    and tampered.writes[1] == recovery and sameFiles(tampered.files, damaged, recovery),
    "Recovery acknowledgement touched the original records")
  local recovered = open(tampered)
  assert(recovered.status == nil and recovered.score == 7 and open(tampered).score == 7,
    "A recovery receipt did not make the authentic backup available on reopen")

  local wrongKey = memory(device.files)
  wrongKey.files[key] = changeHex(wrongKey.files[key])
  local missingKey = memory(device.files)
  missingKey.files[key] = nil
  local legacy = memory({["best-a.dat"] = "FD1 70\n", ["best-b.dat"] = "FD1 80\n"})
  local unreadable = memory(device.files)
  unreadable.unreadable = key
  for _, case in ipairs({{wrongKey, "unverified"}, {missingKey, "unverified"}, {legacy, "legacy"},
      {unreadable, "storage"}}) do
    local fixture, expected = table.unpack(case)
    local original = copyFiles(fixture.files)
    local locked = open(fixture)
    assert(locked.status == expected and locked.score == nil and not locked.canRecover,
      "Score store accepted an unusable record: " .. expected)
    assert(not locked:acknowledgeRecovery() and #fixture.writes == 0 and sameFiles(fixture.files, original),
      "Lockout attempted to repair unusable files: " .. expected)
  end

  local blockedReset = open(unreadable)
  assert(not blockedReset.canReset and not blockedReset:reset() and #unreadable.moves == 0 and #unreadable.writes == 0,
    "Reset did not remain blocked when the active storage could not be inspected")

  local previousArchive = "older rejected file"
  legacy.files["best-b.dat.rejected-1"] = previousArchive
  legacy.files["language.txt"] = "en"
  local legacyReset = open(legacy)
  assert(legacyReset.canReset and legacyReset:reset() and legacyReset.score == 0 and open(legacy).score == 0,
    "Explicit legacy reset did not create an authenticated zero")
  assert(legacy.files["best-a.dat"] == nil and legacy.files["best-b.dat"] == nil
    and legacy.files["best-a.dat.rejected-2"] == "FD1 70\n" and legacy.files["best-b.dat.rejected-2"] == "FD1 80\n"
    and legacy.files["best-b.dat.rejected-1"] == previousArchive and legacy.files["language.txt"] == "en",
    "Legacy reset lost old bytes, reused an archive, or touched unrelated settings")
  assert(not legacyReset.canReset and not legacyReset:reset() and legacyReset:write(3) and open(legacy).score == 3,
    "The fresh store did not return to normal signed-score operation")

  local declineBackup = memory(damaged)
  for _, fixture in ipairs({wrongKey, missingKey, declineBackup}) do
    local original = copyFiles(fixture.files)
    local locked = open(fixture)
    assert(locked.canReset and locked:reset() and locked.score == 0 and open(fixture).score == 0,
      "Explicit reset accepted an old score or failed to initialize")
    for path, bytes in pairs(original) do
      assert(fixture.files[path .. ".rejected-1"] == bytes, "Reset did not preserve " .. path)
    end
    assert(fixture.files[key] ~= original[key], "Reset did not create a new installation key")
  end

  local changed = memory({["best-b.dat"] = "FD1 50\n"})
  local confirmation = open(changed)
  changed.files["best-b.dat"] = "FD1 51\n"
  assert(not confirmation:reset() and confirmation.status and confirmation.canReset
    and #changed.moves == 0 and #changed.writes == 0, "Reset archived score data changed after it was presented")
  assert(confirmation:reset() and changed.files["best-b.dat.rejected-1"] == "FD1 51\n",
    "New confirmation did not reset the refreshed snapshot")

  local archiveFailure = memory(damaged)
  local interruptedReset = open(archiveFailure)
  archiveFailure.failedMove = head
  assert(not interruptedReset:reset() and interruptedReset.status and interruptedReset.canReset
    and archiveFailure.files[key] == nil and archiveFailure.files[key .. ".rejected-1"] == damaged[key]
    and archiveFailure.files[head] == damaged[head] and open(archiveFailure).score == nil,
    "Interrupted archive accepted a score, discarded original bytes, or prevented explicit retry")
  archiveFailure.failedMove = nil
  assert(interruptedReset:reset() and open(archiveFailure).score == 0
    and archiveFailure.files[key .. ".rejected-1"] == damaged[key]
    and archiveFailure.files[head .. ".rejected-2"] == damaged[head],
    "Archive retry did not retain prior archives and reopen at zero")

  local freshFailure = memory(damaged)
  local failedReset = open(freshFailure)
  freshFailure.failedWrite = head
  assert(not failedReset:reset() and failedReset.status and failedReset.canReset and not open(freshFailure).score
    and freshFailure.files[head .. ".rejected-1"] == damaged[head],
    "Interrupted initialization exposed a score or lost the old archive")
  freshFailure.failedWrite = nil
  assert(failedReset:reset() and open(freshFailure).score == 0
    and freshFailure.files[head .. ".rejected-1"] == damaged[head],
    "Reset did not recover from an interrupted fresh journal")

  local withoutMove = memory({["best-b.dat"] = "FD1 50\n"})
  withoutMove.storage.move = nil
  local unsupported = open(withoutMove)
  assert(unsupported.status == "legacy" and not unsupported.canReset and not unsupported:reset()
    and #withoutMove.writes == 0, "Unavailable file moves did not block reset")
  print("Authenticated score replay passed: verified best, lockout, backup, fresh reset, and interrupted reset retry.")
end

local stringMeta = getmetatable("")
local stringIndex = stringMeta.__index
stringMeta.__index = nil
local ok, problem = pcall(test)
stringMeta.__index = stringIndex
assert(ok, problem)
