local addonName, addon = ...
local DB = addon.DB

local ICON = "Interface\\AddOns\\PvPInsane\\media\\PvPInsaneSkull.tga"
local button

local function placeButton(angle)
    if not button then return end
    local radius = 82
    local rad = math.rad(angle or DB.Get("minimapButtonAngle") or 225)
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
end

local function updateShown()
    if not button then return end
    if DB.Get("minimapButtonShown") then button:Show() else button:Hide() end
end

local function setAngleFromCursor()
    local mx, my = Minimap:GetCenter()
    local scale = UIParent:GetEffectiveScale()
    local x, y = GetCursorPosition()
    x, y = x / scale, y / scale
    local angle = math.deg(math.atan2(y - my, x - mx))
    DB.Set("minimapButtonAngle", angle)
    placeButton(angle)
end

function addon.UpdateMinimapButton()
    updateShown()
    placeButton()
end

local function createMinimapButton()
    if button then return end

    button = CreateFrame("Button", addonName .. "MinimapButton", Minimap, "BackdropTemplate")
    button:SetSize(34, 34)
    button:SetFrameStrata("MEDIUM")
    button:SetClampedToScreen(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    button:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    })
    button:SetBackdropColor(0.02, 0.08, 0.14, 0.95)
    button:SetBackdropBorderColor(0.35, 0.85, 1, 1)

    local tex = button:CreateTexture(nil, "ARTWORK")
    tex:SetTexture(ICON)
    tex:SetPoint("TOPLEFT", 4, -4)
    tex:SetPoint("BOTTOMRIGHT", -4, 4)

    local glow = button:CreateTexture(nil, "OVERLAY")
    glow:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    glow:SetBlendMode("ADD")
    glow:SetAllPoints(button)
    glow:SetAlpha(0.65)

    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    button:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "RightButton" then
            DB.Set("minimapButtonLocked", not DB.Get("minimapButtonLocked"))
            print("|cff63d8ffPvP|r |cff9b7cffInsane|r: botão do minimapa " .. (DB.Get("minimapButtonLocked") and "travado." or "destravado."))
            return
        end
        if _G.PvPInsane_OpenOptions then _G.PvPInsane_OpenOptions() end
    end)

    button:SetScript("OnDragStart", function(self)
        if DB.Get("minimapButtonLocked") then return end
        self:SetScript("OnUpdate", setAngleFromCursor)
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        placeButton()
    end)

    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("PvP Insane", 0.39, 0.85, 1)
        GameTooltip:AddLine("Clique: abrir opções", 0.9, 0.9, 0.9)
        GameTooltip:AddLine("Arraste: mover no minimapa", 0.75, 0.85, 1)
        GameTooltip:AddLine("Clique direito: travar/destravar", 0.72, 0.55, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)

    addon.UpdateMinimapButton()
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", createMinimapButton)
