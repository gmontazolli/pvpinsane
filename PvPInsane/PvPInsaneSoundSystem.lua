local addonName, addon = ...

addon.SoundSystem = {}
local SoundSystem = addon.SoundSystem

SoundSystem.SOUND_MODE = {
    SOUND_PACK = "sound_pack",
    SINGLE_SOUND = "single_sound",
}

SoundSystem.AVAILABLE_SOUND_MODES = {
    { "Insane Streak Pack", SoundSystem.SOUND_MODE.SOUND_PACK },
    { "Random Single Sound", SoundSystem.SOUND_MODE.SINGLE_SOUND },
}

SoundSystem.AVAILABLE_SOUND_PACKS = {
    { "PvP Insane", "insane" },
}

SoundSystem.STREAK_SOUNDS = {
    [1] = "firstblood",
    [2] = "killingspree",
    [3] = "dominating",
    [4] = "ultrakill",
    [5] = "unstoppable",
    [6] = "wickedsick",
    [7] = "monsterkill",
    [8] = "godlike",
    [9] = "holysht",
}

SoundSystem.MULTI_KILL_SOUNDS = {
    [2] = "multikill",
    [3] = "triplekill",
    [4] = "megakill",
}

SoundSystem.SINGLE_SOUND_FOLDER = "single"
SoundSystem.AVAILABLE_SINGLE_SOUNDS = {
    { "Headshot", "headshot" },
    { "Gunshot 3 / AWP", "gunshot3" },
    { "Multi Kill", "multikill" },
    { "Triple Kill", "triplekill" },
    { "Mega Kill", "megakill" },
}

local previewIndex = 1

local function getAddonFolderName()
    -- Keeps the sound path stable even if the display name changes.
    return "PvPInsane"
end

function SoundSystem.BuildPath(folder, soundName)
    return string.format("Interface\\AddOns\\%s\\sounds\\%s\\%s.ogg", getAddonFolderName(), folder, soundName)
end

function SoundSystem.PlayPath(path, useMaster, quiet)
    if not path then return false end

    local ok
    if C_Sound and C_Sound.PlaySoundFile then
        ok = C_Sound.PlaySoundFile(path, useMaster and "Master" or nil)
    elseif PlaySoundFile then
        ok = PlaySoundFile(path, useMaster and "Master" or nil)
    end

    -- Modern clients usually return true/handle on success. If it returns false/nil, show the exact path.
    if ok == false or ok == nil then
        if not quiet then
            print("|cff63d8ffPvP Insane|r: não consegui tocar o som: " .. tostring(path))
            print("|cff63d8ffPvP Insane|r: confira se a pasta está em Interface\\AddOns\\PvPInsane e se os .ogg estão dentro de sounds.")
        end
        return false
    end

    return true
end

function SoundSystem.Play(folder, soundName, useMaster, quiet)
    return SoundSystem.PlayPath(SoundSystem.BuildPath(folder, soundName), useMaster, quiet)
end

function SoundSystem.TestSound()
    print("|cff63d8ffPvP Insane|r: testando som firstblood...")
    local ok = SoundSystem.Play("insane", "firstblood", true)
    if ok then
        print("|cff63d8ffPvP Insane|r: comando de som enviado com sucesso.")
    end
    return ok
end

function SoundSystem.GetStreakSound(count)
    return SoundSystem.STREAK_SOUNDS[math.min(#SoundSystem.STREAK_SOUNDS, count)]
end

function SoundSystem.GetMultiKillSound(count)
    if count >= 4 then return SoundSystem.MULTI_KILL_SOUNDS[4] end
    return SoundSystem.MULTI_KILL_SOUNDS[count]
end

function SoundSystem.PlayPackPreview(folder, useMaster)
    local soundName = SoundSystem.STREAK_SOUNDS[previewIndex] or SoundSystem.STREAK_SOUNDS[1]
    SoundSystem.Play(folder, soundName, useMaster)
    previewIndex = previewIndex + 1
    if previewIndex > #SoundSystem.STREAK_SOUNDS then previewIndex = 1 end
end
