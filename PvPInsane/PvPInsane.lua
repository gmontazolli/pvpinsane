-- PvP Insane - PvP Kill Announcer Core
-- Core intentionally kept close to the working HK Sounds event model.
local addonName, addon = ...
local DB = addon.DB
local SoundSystem = addon.SoundSystem

local KILL_RESET_TIME = 5
local SOUND_DELAY = 1.6

local lifecycleFrame
local killFrame
local totalKillsCount = 0
local killStreak = 0
local multiKill = 0
local killTime = 0
local streakTimer = nil
local deadUnitsInArena = {}
local lastKillSoundAt = 0
local lastStartSoundAt = 0

local function safeCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
    print("|cff63d8ffPvP Insane|r: erro interno: " .. tostring(a))
    return nil
end

local function ensureDB()
    if not DB then DB = addon.DB end
    if DB and DB.Init then safeCall(DB.Init) end
    return DB ~= nil
end

local function getOpt(key, fallback)
    ensureDB()
    if DB and DB.Get then
        local v = DB.Get(key)
        if v ~= nil then return v end
    end
    return fallback
end

local function setOpt(key, value)
    ensureDB()
    if DB and DB.Set then DB.Set(key, value) end
end

local function debugPrint(msg)
    if getOpt("debugEnabled", false) then
        print("|cff63d8ffPvP Insane debug|r: " .. tostring(msg))
    end
end

local function getCurrentTotalKills()
    local _, _, _, killCount = GetAchievementCriteriaInfoByID(1487, 0)
    return killCount
end

local function syncTotalKills()
    local current = getCurrentTotalKills()
    if current ~= nil then totalKillsCount = current end
end

local function isInOpenWorld()
    local _, instanceType = IsInInstance()
    return instanceType == "none"
end

local function isInBattleground()
    local _, instanceType = IsInInstance()
    return instanceType == "pvp"
end

local function isInArena()
    local inInstance, instanceType = IsInInstance()
    return inInstance and instanceType == "arena"
end

local function isInPvPInstance()
    local _, instanceType = IsInInstance()
    return instanceType == "pvp" or instanceType == "arena"
end

local function isSecret(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

local function useMaster()
    return getOpt("useMasterChannel", true)
end

local function playPack(soundName)
    if not SoundSystem then SoundSystem = addon.SoundSystem end
    if not SoundSystem or not SoundSystem.Play then return end
    SoundSystem.Play(getOpt("selectedSoundPack", "insane"), soundName, useMaster())
end

local function playRandomFromOption(optionKey)
    if not SoundSystem then SoundSystem = addon.SoundSystem end
    if not SoundSystem then return end

    local arr = {}
    if DB and DB.GetSelectedArray then
        arr = DB.GetSelectedArray(optionKey) or {}
    end
    if #arr == 0 then return end
    SoundSystem.Play(SoundSystem.SINGLE_SOUND_FOLDER or "single", arr[math.random(#arr)], useMaster())
end

local function updateKillCounters()
    local now = GetTime()
    if killTime + KILL_RESET_TIME > now then
        multiKill = multiKill + 1
    else
        multiKill = 1
    end
    killTime = now
    killStreak = killStreak + 1
    return multiKill, killStreak
end

local function resetKillState()
    killStreak = 0
    multiKill = 0
    killTime = 0
    if streakTimer then
        streakTimer:Cancel()
        streakTimer = nil
    end
end

local function playKillingBlowMainSound(force)
    if getOpt("selectedSoundMode", "sound_pack") == (SoundSystem and SoundSystem.SOUND_MODE and SoundSystem.SOUND_MODE.SINGLE_SOUND or "single_sound") then
        playRandomFromOption("selectedSingleSounds")
        return
    end

    local multiCount, streakCount = updateKillCounters()
    local multiSound = SoundSystem and SoundSystem.GetMultiKillSound and SoundSystem.GetMultiKillSound(multiCount)
    local streakSound = SoundSystem and SoundSystem.GetStreakSound and SoundSystem.GetStreakSound(streakCount)

    if multiSound then playPack(multiSound) end
    if not streakSound then return end

    if multiSound and C_Timer and C_Timer.NewTimer then
        if streakTimer then streakTimer:Cancel() end
        streakTimer = C_Timer.NewTimer(SOUND_DELAY, function()
            playPack(streakSound)
            streakTimer = nil
        end)
    else
        playPack(streakSound)
    end
end

local function playKillingBlowSound(force)
    if not force and (not getOpt("addonEnabled", true) or not getOpt("killingBlowEnabled", true)) then return end
    local now = GetTime and GetTime() or 0
    if not force and now - lastKillSoundAt < 0.35 then return end
    lastKillSoundAt = now

    local hasExtraAlert = getOpt("killingBlowExtraEnabled", true) and #(DB.GetSelectedArray and DB.GetSelectedArray("selectedKillingBlowExtraSounds") or {}) > 0
    if hasExtraAlert then
        playRandomFromOption("selectedKillingBlowExtraSounds")
        if C_Timer and C_Timer.After then
            C_Timer.After(0.5, function() playKillingBlowMainSound(force) end)
        else
            playKillingBlowMainSound(force)
        end
    else
        playKillingBlowMainSound(force)
    end
end

local function handleOpenWorldPartyKill(attackerGUID, targetGUID)
    if attackerGUID ~= UnitGUID("player") then return end
    if type(targetGUID) ~= "string" or targetGUID:match("^Player%-") == nil then return end
    playKillingBlowSound()
end

local function handleBGPartyKill(attackerGUID, targetGUID)
    if isSecret(attackerGUID) then
        local current = getCurrentTotalKills()
        if current == nil or current <= totalKillsCount then return end
    else
        if attackerGUID ~= UnitGUID("player") then return end
    end

    if not isSecret(targetGUID) then
        if type(targetGUID) ~= "string" or targetGUID:match("^Player%-") == nil then return end
    end

    playKillingBlowSound()
end

local function handlePartyKill(attackerGUID, targetGUID)
    if not getOpt("addonEnabled", true) or not getOpt("killingBlowEnabled", true) then return end
    if isInBattleground() then
        handleBGPartyKill(attackerGUID, targetGUID)
    else
        handleOpenWorldPartyKill(attackerGUID, targetGUID)
    end
end

local function handleCombatLogFallback()
    if not CombatLogGetCurrentEventInfo then return end
    local _, subevent, _, sourceGUID, _, _, _, destGUID = CombatLogGetCurrentEventInfo()
    if subevent ~= "PARTY_KILL" then return end
    debugPrint("CLEU PARTY_KILL")
    if isInArena() or isInBattleground() then
        handleBGPartyKill(sourceGUID, destGUID)
    elseif isInOpenWorld() then
        handleOpenWorldPartyKill(sourceGUID, destGUID)
    end
end

local function isUnitNewlyDead(unit)
    return UnitExists(unit) and UnitIsDead(unit) and not deadUnitsInArena[unit]
end

local function markUnitDead(unit) deadUnitsInArena[unit] = true end

local function getNewlyDeadFriendlyUnit()
    if isUnitNewlyDead("player") then return "player" end
    local partySize = GetNumGroupMembers and GetNumGroupMembers() or 0
    for i = 1, math.max(0, partySize - 1) do
        local unit = "party" .. i
        if isUnitNewlyDead(unit) then return unit end
    end
end

local function getNewlyDeadEnemyUnit()
    local count = GetNumArenaOpponentSpecs and GetNumArenaOpponentSpecs() or 0
    for i = 1, count do
        local unit = "arena" .. i
        if isUnitNewlyDead(unit) then return unit end
    end
end

local function handleUnitDiedArena()
    if not getOpt("addonEnabled", true) then return end

    local friendly = getNewlyDeadFriendlyUnit()
    if friendly then
        markUnitDead(friendly)
        if getOpt("friendlyDeathEnabled", false) then
            playRandomFromOption("selectedFriendlyDeathSounds")
        end
    end

    local enemy = getNewlyDeadEnemyUnit()
    if enemy then
        markUnitDead(enemy)
        local current = getCurrentTotalKills()
        local playerGotKill = current ~= nil and totalKillsCount ~= nil and current > totalKillsCount
        if playerGotKill and getOpt("killingBlowEnabled", true) then
            playKillingBlowSound()
        elseif getOpt("enemyDeathEnabled", false) then
            playRandomFromOption("selectedEnemyDeathSounds")
        end
    end
end

local function safeRegister(frame, eventName)
    if not frame or not eventName then return end
    pcall(function() frame:RegisterEvent(eventName) end)
end

local function safeUnregister(frame, eventName)
    if not frame or not eventName then return end
    pcall(function()
        if frame:IsEventRegistered(eventName) then frame:UnregisterEvent(eventName) end
    end)
end

local function killHandler(_, event, ...)
    if event == "PARTY_KILL" then
        debugPrint("PARTY_KILL recebido")
        handlePartyKill(...)
        syncTotalKills()
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        handleCombatLogFallback()
        syncTotalKills()
    elseif event == "UNIT_DIED" then
        handleUnitDiedArena()
        syncTotalKills()
    end
end

local function ensureKillFrame()
    if not killFrame then
        killFrame = CreateFrame("Frame")
        killFrame:SetScript("OnEvent", killHandler)
    end
    return killFrame
end

local function refreshKillEventRegistration()
    ensureDB()
    ensureKillFrame()

    local addonEnabled = getOpt("addonEnabled", true) == true
    local kbEnabled = getOpt("killingBlowEnabled", true) == true

    if addonEnabled and kbEnabled then
        safeRegister(killFrame, "PARTY_KILL")
        safeRegister(killFrame, "COMBAT_LOG_EVENT_UNFILTERED")
    else
        safeUnregister(killFrame, "PARTY_KILL")
        safeUnregister(killFrame, "COMBAT_LOG_EVENT_UNFILTERED")
    end

    local arenaFeature = addonEnabled and (kbEnabled or getOpt("friendlyDeathEnabled", false) or getOpt("enemyDeathEnabled", false))
    if arenaFeature then
        -- Keep UNIT_DIED registered too; handler only acts when arena units exist.
        safeRegister(killFrame, "UNIT_DIED")
    else
        safeUnregister(killFrame, "UNIT_DIED")
        wipe(deadUnitsInArena)
    end
end

addon.RefreshKillEventRegistration = refreshKillEventRegistration
addon.EnsureCore = refreshKillEventRegistration

local function maybePlayPvPStartSound()
    if not getOpt("addonEnabled", true) or not getOpt("enableStartSound", true) then return end
    if not isInPvPInstance() then return end
    if getOpt("selectedSoundMode", "sound_pack") ~= "sound_pack" then return end
    local now = GetTime and GetTime() or 0
    if now - lastStartSoundAt < 8 then return end
    lastStartSoundAt = now
    playPack("firstblood")
end

local function lifecycleHandler(_, event)
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event == "ADDON_LOADED" then
        syncTotalKills()
        refreshKillEventRegistration()
        if event == "PLAYER_ENTERING_WORLD" then maybePlayPvPStartSound() end
        if C_Timer and C_Timer.After then
            C_Timer.After(1, function() syncTotalKills(); refreshKillEventRegistration() end)
        end
    elseif event == "PLAYER_DEAD" then
        resetKillState()
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        wipe(deadUnitsInArena)
        resetKillState()
        syncTotalKills()
        refreshKillEventRegistration()
        maybePlayPvPStartSound()
    end
end

local function init()
    ensureDB()
    if math and math.randomseed and time then math.randomseed(time()) end
    ensureKillFrame()
    refreshKillEventRegistration()

    lifecycleFrame = lifecycleFrame or CreateFrame("Frame")
    lifecycleFrame:SetScript("OnEvent", lifecycleHandler)
    safeRegister(lifecycleFrame, "ADDON_LOADED")
    safeRegister(lifecycleFrame, "PLAYER_LOGIN")
    safeRegister(lifecycleFrame, "PLAYER_ENTERING_WORLD")
    safeRegister(lifecycleFrame, "PLAYER_DEAD")
    safeRegister(lifecycleFrame, "ZONE_CHANGED_NEW_AREA")

    if C_Timer and C_Timer.After then
        C_Timer.After(0.5, function() syncTotalKills(); refreshKillEventRegistration() end)
        C_Timer.After(2.0, function() syncTotalKills(); refreshKillEventRegistration() end)
    end
end

-- Run protected so a UI/minimap/options error can never kill the sound core.
pcall(init)

SLASH_PVPINSANE1 = "/pvpinsane"
SLASH_PVPINSANE2 = "/pvpi"
SlashCmdList["PVPINSANE"] = function(msg)
    msg = string.lower(msg or "")
    if msg == "test" or msg == "som" or msg == "sound" then
        if SoundSystem and SoundSystem.TestSound then SoundSystem.TestSound() end
        return
    end
    if msg == "fakekb" or msg == "kb" then
        print("|cff63d8ffPvP Insane|r: teste interno de killing blow...")
        playKillingBlowSound(true)
        return
    end
    if msg == "debug" then
        setOpt("debugEnabled", not getOpt("debugEnabled", false))
        print("|cff63d8ffPvP Insane|r: debug " .. (getOpt("debugEnabled", false) and "ligado." or "desligado."))
        refreshKillEventRegistration()
        return
    end
    if msg == "reloadcore" then
        refreshKillEventRegistration()
        syncTotalKills()
        print("|cff63d8ffPvP Insane|r: core reiniciado.")
        return
    end
    if msg == "status" then
        refreshKillEventRegistration()
        local _, instanceType = IsInInstance()
        print("|cff63d8ffPvP Insane|r: addon=" .. tostring(getOpt("addonEnabled", true)) .. ", KB=" .. tostring(getOpt("killingBlowEnabled", true)) .. ", modo=" .. tostring(getOpt("selectedSoundMode", "sound_pack")) .. ", instance=" .. tostring(instanceType))
        print("|cff63d8ffPvP Insane|r: PARTY_KILL=" .. tostring(killFrame and killFrame:IsEventRegistered("PARTY_KILL")) .. ", CLEU=" .. tostring(killFrame and killFrame:IsEventRegistered("COMBAT_LOG_EVENT_UNFILTERED")) .. ", UNIT_DIED=" .. tostring(killFrame and killFrame:IsEventRegistered("UNIT_DIED")))
        return
    end
    if PvPInsane_OpenOptions then
        PvPInsane_OpenOptions()
    else
        print("|cff63d8ffPvP Insane|r: use /pvpi test para testar o som.")
    end
end
