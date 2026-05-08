local addonName, addon = ...
local dbName = addonName .. "DB"

addon.DB = {}
local DB = addon.DB

local defaultOptions = {
    addonEnabled = true,
    killingBlowEnabled = true,
    selectedSoundMode = "sound_pack",
    selectedSoundPack = "insane",
    selectedSingleSounds = { headshot = true },
    killingBlowExtraEnabled = true,
    selectedKillingBlowExtraSounds = { gunshot3 = true },
    friendlyDeathEnabled = false,
    selectedFriendlyDeathSounds = { headshot = true },
    enemyDeathEnabled = false,
    selectedEnemyDeathSounds = { gunshot3 = true },
    useMasterChannel = true,
    enableStartSound = true,
    minimapButtonShown = true,
    minimapButtonLocked = false,
    minimapButtonAngle = 225,
    debugEnabled = false,
}

local function copyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if target[key] == nil then
            target[key] = type(value) == "table" and CopyTable(value) or value
        elseif type(value) == "table" and type(target[key]) == "table" then
            copyDefaults(target[key], value)
        end
    end
end

function DB.Init()
    _G[dbName] = _G[dbName] or {}
    _G[dbName].Options = _G[dbName].Options or CopyTable(defaultOptions)
    copyDefaults(_G[dbName].Options, defaultOptions)
end

function DB.Get(key)
    return _G[dbName] and _G[dbName].Options and _G[dbName].Options[key]
end

function DB.Set(key, value)
    _G[dbName].Options[key] = value
end

function DB.GetSelectedArray(key)
    local selected = DB.Get(key) or {}
    local arr = {}
    if type(selected) ~= "table" then return arr end
    for soundName in pairs(selected) do
        table.insert(arr, soundName)
    end
    table.sort(arr)
    return arr
end
