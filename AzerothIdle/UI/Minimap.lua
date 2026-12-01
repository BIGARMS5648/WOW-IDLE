-- 미니맵 버튼
local _, ns = ...
local UI = ns.UI

local button

local function place()
    local angle = math.rad(ns.db.settings.minimapAngle or 205)
    local radius = (Minimap:GetWidth() or 140) / 2 + 6
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

function UI.UpdateMinimapButton()
    if not button then return end
    button:SetShown(ns.db.settings.minimap and true or false)
end

ns:RegisterInit(function()
    if not Minimap then return end
    button = CreateFrame("Button", "AzerothIdleMinimapButton", Minimap)
    button:SetSize(30, 30)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetSize(24, 24)
    bg:SetPoint("CENTER")
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(19, 19)
    icon:SetPoint("CENTER")
    UI.SetIcon(icon, "Interface\\Icons\\INV_Box_01")
    local ring = button:CreateTexture(nil, "OVERLAY")
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ring:SetSize(52, 52)
    ring:SetPoint("TOPLEFT")
    local hl = button:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    hl:SetBlendMode("ADD")
    hl:SetAllPoints()

    button:SetScript("OnClick", function() UI.Toggle() end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("아제로스 키우기", 1, 0.82, 0)
        GameTooltip:AddLine("클릭: 열기 / 닫기", 0.9, 0.9, 0.9)
        GameTooltip:AddLine("끌기: 버튼 위치 이동", 0.9, 0.9, 0.9)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- 끌어서 미니맵 둘레를 따라 이동
    button:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            if mx and cx and scale and scale > 0 then
                local angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
                ns.db.settings.minimapAngle = angle
                place()
            end
        end)
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    place()
    UI.UpdateMinimapButton()
end)
