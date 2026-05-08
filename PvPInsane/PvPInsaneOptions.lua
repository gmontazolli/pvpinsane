local addonName, addon = ...
local DB = addon.DB
local SoundSystem = addon.SoundSystem

local loader = CreateFrame("Frame")
local categoryId
local rootFrame
local PANEL_W = 920
local PANEL_H = 780

local ICE = {0.15, 0.82, 1.00}
local ICE_SOFT = {0.55, 0.93, 1.00}
local PURPLE = {0.62, 0.35, 1.00}
local DARK = {0.005, 0.018, 0.035}
local SKULL = "Interface\\AddOns\\PvPInsane\\media\\PvPInsaneSkull.tga"
local LOGO = "Interface\\AddOns\\PvPInsane\\media\\PvPInsaneLogo.tga"

local function ColorText(text, r, g, b)
    return string.format("|cff%02x%02x%02x%s|r", r * 255, g * 255, b * 255, text)
end

local function CountSelected(optionKey)
    local selected = DB.Get(optionKey) or {}
    local n = 0
    if type(selected) ~= "table" then return 0 end
    for _ in pairs(selected) do n = n + 1 end
    return n
end

local function SetDropText(drop, optionKey)
    if not drop or not drop.SetText then return end
    local n = CountSelected(optionKey)
    if n == 0 then
        drop:SetText("Nenhum som selecionado")
    elseif n == 1 then
        local arr = DB.GetSelectedArray(optionKey)
        local id = arr[1]
        for _, item in ipairs(SoundSystem.AVAILABLE_SINGLE_SOUNDS) do
            if item[2] == id then drop:SetText(item[1]); return end
        end
        drop:SetText(id)
    else
        drop:SetText(n .. " sons selecionados")
    end
end

local function SetEnabled(frame, enabled)
    if not frame then return end
    if frame:GetObjectType() == "FontString" then
        if enabled then frame:SetTextColor(ICE_SOFT[1], ICE_SOFT[2], ICE_SOFT[3], 1) else frame:SetTextColor(.42, .47, .54, 1) end
    else
        if enabled then
            if frame.Enable then frame:Enable() end
            frame:SetAlpha(1)
        else
            if frame.Disable then frame:Disable() end
            frame:SetAlpha(.42)
        end
    end
end

local function CreateBorder(parent)
    local line = parent:CreateTexture(nil, "BORDER")
    line:SetPoint("TOPLEFT", 1, -1)
    line:SetPoint("BOTTOMRIGHT", -1, 1)
    line:SetColorTexture(ICE[1], ICE[2], ICE[3], .18)
    return line
end

local function CreatePanel(parent, x, y, w, h, borderPurple)
    local p = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    p:SetPoint("TOPLEFT", x, y)
    p:SetSize(w, h)
    p:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        edgeSize = 13,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    })
    p:SetBackdropColor(DARK[1], DARK[2], DARK[3], .94)
    if borderPurple then
        p:SetBackdropBorderColor(PURPLE[1], PURPLE[2], PURPLE[3], .95)
    else
        p:SetBackdropBorderColor(ICE[1], ICE[2], ICE[3], .75)
    end

    local top = p:CreateTexture(nil, "ARTWORK")
    top:SetPoint("TOPLEFT", 10, -4)
    top:SetPoint("TOPRIGHT", -10, -4)
    top:SetHeight(2)
    top:SetColorTexture(borderPurple and PURPLE[1] or ICE[1], borderPurple and PURPLE[2] or ICE[2], borderPurple and PURPLE[3] or ICE[3], .8)
    return p
end

local function CreateSectionTitle(parent, text, icon)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    fs:SetPoint("TOPLEFT", 18, -16)
    fs:SetText(text)
    fs:SetTextColor(ICE[1], ICE[2], ICE[3], 1)
    if icon then
        local tex = parent:CreateTexture(nil, "OVERLAY")
        tex:SetTexture(icon)
        tex:SetSize(22, 22)
        tex:SetPoint("RIGHT", fs, "LEFT", -8, 0)
    end
    return fs
end

local function CreateSub(parent, text, anchor)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -5)
    fs:SetPoint("RIGHT", parent, "RIGHT", -18, 0)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    fs:SetTextColor(.76, .87, 1, 1)
    return fs
end

local function CreateCheck(parent, label, key, x, y, desc, onChange)
    local cb = CreateFrame("CheckButton", nil, parent, "MinimalCheckboxTemplate")
    cb:SetPoint("TOPLEFT", x, y)
    cb:SetChecked(DB.Get(key))
    cb:SetScript("OnClick", function(self)
        DB.Set(key, self:GetChecked() and true or false)
        if addon.RefreshKillEventRegistration then addon.RefreshKillEventRegistration() end
        if onChange then onChange() end
    end)
    local title = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", cb, "RIGHT", 8, 1)
    title:SetText(label)
    title:SetTextColor(ICE_SOFT[1], ICE_SOFT[2], ICE_SOFT[3], 1)
    if desc then
        local d = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        d:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
        d:SetText(desc)
        d:SetTextColor(.73, .82, .94, 1)
    end
    return cb, title
end

local function CreatePreviewButton(parent, x, y, w, text, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", x, y)
    b:SetSize(w or 132, 26)
    b:SetText(text or "Preview")
    b:SetScript("OnClick", onClick)
    return b
end

local function RandomPreview(optionKey)
    local arr = DB.GetSelectedArray(optionKey)
    if #arr == 0 then
        print("|cff63d8ffPvP|r |cff9b7cffInsane|r: nenhum som selecionado.")
        return
    end
    SoundSystem.Play(SoundSystem.SINGLE_SOUND_FOLDER, arr[math.random(#arr)], DB.Get("useMasterChannel"))
end

local function CreateMultiDrop(parent, x, y, w, optionKey, afterChange)
    local drop = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    drop:SetPoint("TOPLEFT", x, y)
    drop:SetWidth(w)

    MenuUtil.CreateCheckboxMenu(drop,
        function(value)
            local selected = DB.Get(optionKey) or {}
            return selected[value] == true
        end,
        function(value)
            local selected = DB.Get(optionKey)
            if type(selected) ~= "table" then selected = {} end
            if selected[value] then
                selected[value] = nil
            else
                selected[value] = true
            end
            DB.Set(optionKey, selected)
            SetDropText(drop, optionKey)
            if afterChange then afterChange() end
        end,
        unpack(SoundSystem.AVAILABLE_SINGLE_SOUNDS)
    )
    SetDropText(drop, optionKey)
    return drop
end

local function CreateNavButton(parent, y, icon, title, sub, active)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetPoint("TOPLEFT", 16, y)
    b:SetSize(250, 58)
    b:SetBackdrop({ bgFile = "Interface/Tooltips/UI-Tooltip-Background", edgeFile = "Interface/Tooltips/UI-Tooltip-Border", edgeSize = 10, insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    b:SetBackdropColor(.01, .04, .075, active and .92 or .45)
    b:SetBackdropBorderColor(active and ICE[1] or PURPLE[1], active and ICE[2] or PURPLE[2], active and ICE[3] or PURPLE[3], active and .95 or .25)
    local i = b:CreateTexture(nil, "OVERLAY")
    i:SetTexture(icon)
    i:SetSize(30, 30)
    i:SetPoint("LEFT", 14, 0)
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", i, "TOPRIGHT", 12, -3)
    t:SetText(title)
    t:SetTextColor(active and ICE[1] or PURPLE[1], active and ICE[2] or PURPLE[2], active and ICE[3] or PURPLE[3], 1)
    local s = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -2)
    s:SetText(sub)
    s:SetTextColor(.74, .84, 1, 1)
    return b
end

local function BuildOptions()
    local frame = CreateFrame("Frame", addonName .. "Options", UIParent, "BackdropTemplate")
    rootFrame = frame
    frame.name = addonName
    frame:SetSize(PANEL_W, PANEL_H)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
    frame:SetFrameStrata("DIALOG")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:Hide()

    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.002, .01, .025, .98)

    local outer = CreatePanel(frame, 8, -8, PANEL_W - 16, PANEL_H - 24, false)

    local header = outer:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    header:SetPoint("TOP", outer, "TOP", 0, -18)
    header:SetText("|cff63d8ffPvP|r |cff9b7cffInsane|r")

    local closeHint = outer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    closeHint:SetPoint("TOPRIGHT", -18, -22)
    closeHint:SetText("/pvpi test  |  /pvpi reset")
    closeHint:SetTextColor(.60, .78, 1, 1)

    local close = CreateFrame("Button", nil, outer, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", outer, "TOPRIGHT", -6, -6)
    close:SetScript("OnClick", function() frame:Hide() end)

    local side = CreatePanel(outer, 14, -56, 282, 640, false)
    local logo = side:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(LOGO)
    logo:SetPoint("TOP", 0, -14)
    logo:SetSize(220, 220)
    local slogan = side:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    slogan:SetPoint("TOP", logo, "BOTTOM", 0, -2)
    slogan:SetText("DOMINE. ANUNCIE. INSANE.")
    slogan:SetTextColor(ICE[1], ICE[2], ICE[3], 1)

    CreateNavButton(side, -262, "Interface\\Icons\\inv_misc_gear_01", "GERAL", "Configurações gerais do addon", true)
    CreateNavButton(side, -326, "Interface\\Icons\\ability_dualwield", "KILLING BLOW SOUNDS", "Sons de streak, multi kill, etc.", false)
    CreateNavButton(side, -390, SKULL, "ARENA ALERTS", "Morte de aliados e inimigos", false)
    CreateNavButton(side, -454, "Interface\\Icons\\spell_frost_frostbolt02", "APARÊNCIA", "Azul gelado + roxo", false)

    local version = side:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    version:SetPoint("BOTTOM", 0, 18)
    version:SetText("PvP Insane v1.1.0")
    version:SetTextColor(.60, .78, 1, 1)

    local main = CreatePanel(outer, 308, -56, 570, 260, false)
    local mainTitle = CreateSectionTitle(main, "CONTROLE GERAL")
    CreateCheck(main, "Ativar addon", "addonEnabled", 26, -56, "Ativa ou desativa o PvP Insane.")
    CreateCheck(main, "Tocar no canal Master", "useMasterChannel", 26, -106, "Os sons serão reproduzidos no canal Master.")
    CreateCheck(main, "Som ao entrar em PvP", "enableStartSound", 26, -156, "Toca um som quando você entra em PvP.")

    local skullMark = main:CreateTexture(nil, "ARTWORK")
    skullMark:SetTexture(SKULL)
    skullMark:SetSize(155, 155)
    skullMark:SetPoint("RIGHT", -32, -2)
    skullMark:SetAlpha(.26)

    local miniLine = main:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    miniLine:SetPoint("TOPLEFT", 26, -196)
    miniLine:SetText("BOTÃO DO MINIMAP")
    miniLine:SetTextColor(ICE[1], ICE[2], ICE[3], 1)
    CreateCheck(main, "Mostrar botão", "minimapButtonShown", 26, -220, "Mostra o botão no minimapa.", function() if addon.UpdateMinimapButton then addon.UpdateMinimapButton() end end)
    CreateCheck(main, "Travar posição", "minimapButtonLocked", 266, -220, "Impede que o botão seja arrastado.", function() if addon.UpdateMinimapButton then addon.UpdateMinimapButton() end end)

    local kb = CreatePanel(outer, 308, -328, 570, 245, true)
    local kbTitle = CreateSectionTitle(kb, "KILLING BLOW SOUNDS", "Interface\\Icons\\ability_dualwield")
    CreateSub(kb, "Toca sons de streak, multi kill, triple kill e mega kill quando você garante o abate.", kbTitle)

    local refreshKB
    CreateCheck(kb, "Ativar killing blow", "killingBlowEnabled", 22, -62, nil, function() if refreshKB then refreshKB() end end)

    local modeLabel = kb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    modeLabel:SetPoint("TOPLEFT", 22, -94); modeLabel:SetText("Modo")
    local mode = CreateFrame("DropdownButton", nil, kb, "WowStyle1DropdownTemplate")
    mode:SetPoint("TOPLEFT", 22, -110)
    mode:SetWidth(175)
    MenuUtil.CreateRadioMenu(mode,
        function(value) return value == DB.Get("selectedSoundMode") end,
        function(value) DB.Set("selectedSoundMode", value); if refreshKB then refreshKB() end end,
        unpack(SoundSystem.AVAILABLE_SOUND_MODES)
    )

    local packLabel = kb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    packLabel:SetPoint("TOPLEFT", 214, -94); packLabel:SetText("Pack")
    local pack = CreateFrame("DropdownButton", nil, kb, "WowStyle1DropdownTemplate")
    pack:SetPoint("TOPLEFT", 214, -110)
    pack:SetWidth(150)
    MenuUtil.CreateRadioMenu(pack,
        function(value) return value == DB.Get("selectedSoundPack") end,
        function(value) DB.Set("selectedSoundPack", value) end,
        unpack(SoundSystem.AVAILABLE_SOUND_PACKS)
    )
    local packPreview = CreatePreviewButton(kb, 378, -110, 146, "Preview Pack", function()
        SoundSystem.PlayPackPreview(DB.Get("selectedSoundPack"), DB.Get("useMasterChannel"))
    end)

    local singleLabel = kb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    singleLabel:SetPoint("TOPLEFT", 22, -142); singleLabel:SetText("Sons selecionados")
    local singlePreview
    local single = CreateMultiDrop(kb, 22, -158, 250, "selectedSingleSounds", function() if refreshKB then refreshKB() end end)
    singlePreview = CreatePreviewButton(kb, 290, -158, 146, "Preview", function() RandomPreview("selectedSingleSounds") end)

    local extraHint = kb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    extraHint:SetPoint("TOPLEFT", 22, -188)
    extraHint:SetText("Som extra: toca 0.5s antes do announcer quando VOCÊ mata alguém.")
    extraHint:SetTextColor(.72, .86, 1, 1)
    local extraCb = CreateCheck(kb, "Som extra no KB", "killingBlowExtraEnabled", 22, -218, nil, function() if refreshKB then refreshKB() end end)
    local extraDrop = CreateMultiDrop(kb, 198, -218, 205, "selectedKillingBlowExtraSounds", function() if refreshKB then refreshKB() end end)
    local extraPreview = CreatePreviewButton(kb, 420, -218, 125, "Preview", function() RandomPreview("selectedKillingBlowExtraSounds") end)

    refreshKB = function()
        local enabled = DB.Get("addonEnabled") and DB.Get("killingBlowEnabled")
        local isPack = enabled and DB.Get("selectedSoundMode") == SoundSystem.SOUND_MODE.SOUND_PACK
        local isSingle = enabled and DB.Get("selectedSoundMode") == SoundSystem.SOUND_MODE.SINGLE_SOUND
        local extraEnabled = enabled and DB.Get("killingBlowExtraEnabled")
        SetEnabled(mode, enabled); SetEnabled(modeLabel, enabled)
        SetEnabled(pack, isPack); SetEnabled(packLabel, isPack); SetEnabled(packPreview, isPack)
        SetEnabled(single, isSingle); SetEnabled(singleLabel, isSingle); SetEnabled(singlePreview, isSingle and CountSelected("selectedSingleSounds") > 0)
        SetEnabled(extraHint, enabled); SetEnabled(extraDrop, extraEnabled); SetEnabled(extraPreview, extraEnabled and CountSelected("selectedKillingBlowExtraSounds") > 0)
        SetDropText(single, "selectedSingleSounds")
        SetDropText(extraDrop, "selectedKillingBlowExtraSounds")
    end
    refreshKB()

    local arena = CreatePanel(outer, 308, -586, 570, 134, true)
    local arenaTitle = CreateSectionTitle(arena, "ARENA ALERTS", SKULL)
    CreateSub(arena, "Alertas opcionais para morte de aliados ou inimigos na arena. KB sempre tem prioridade.", arenaTitle)

    local refreshArena
    local friendlyCb = CreateCheck(arena, "Morte de aliado", "friendlyDeathEnabled", 22, -62, nil, function() if refreshArena then refreshArena() end end)
    local friendlyDrop = CreateMultiDrop(arena, 198, -62, 205, "selectedFriendlyDeathSounds", function() if refreshArena then refreshArena() end end)
    local friendlyPreview = CreatePreviewButton(arena, 420, -62, 125, "Preview", function() RandomPreview("selectedFriendlyDeathSounds") end)

    local enemyCb = CreateCheck(arena, "Morte de inimigo", "enemyDeathEnabled", 22, -98, nil, function() if refreshArena then refreshArena() end end)
    local enemyDrop = CreateMultiDrop(arena, 198, -98, 205, "selectedEnemyDeathSounds", function() if refreshArena then refreshArena() end end)
    local enemyPreview = CreatePreviewButton(arena, 420, -98, 125, "Preview", function() RandomPreview("selectedEnemyDeathSounds") end)

    refreshArena = function()
        local base = DB.Get("addonEnabled")
        local f = base and DB.Get("friendlyDeathEnabled")
        local e = base and DB.Get("enemyDeathEnabled")
        SetEnabled(friendlyDrop, f); SetEnabled(friendlyPreview, f and CountSelected("selectedFriendlyDeathSounds") > 0)
        SetEnabled(enemyDrop, e); SetEnabled(enemyPreview, e and CountSelected("selectedEnemyDeathSounds") > 0)
        SetDropText(friendlyDrop, "selectedFriendlyDeathSounds")
        SetDropText(enemyDrop, "selectedEnemyDeathSounds")
    end
    refreshArena()

    local slash = outer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    slash:SetPoint("BOTTOMLEFT", 22, 14)
    slash:SetText("COMANDOS:  |cff63d8ff/pvpi|r ou |cff63d8ff/pvpinsane|r  - Abrir opções     |cff63d8ff/pvpi test|r - Testar som     |cff63d8ff/pvpi reset|r - Restaurar")
    slash:SetTextColor(.75, .85, 1, 1)

end

local function OpenOptions()
    if UnitAffectingCombat("player") then
        print("|cff63d8ffPvP|r |cff9b7cffInsane|r: abra as opções fora de combate.")
        return
    end
    if not rootFrame then BuildOptions() end
    if rootFrame:IsShown() then
        rootFrame:Hide()
    else
        rootFrame:ClearAllPoints()
        rootFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
        rootFrame:Show()
    end
end
_G.PvPInsane_OpenOptions = OpenOptions

loader:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == addonName then
        BuildOptions()
        loader:UnregisterEvent("ADDON_LOADED")
    end
end)
loader:RegisterEvent("ADDON_LOADED")
