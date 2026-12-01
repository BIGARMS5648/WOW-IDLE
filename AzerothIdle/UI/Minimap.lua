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

    local ring = button:CreateTexture(nil, "BACKGROUND")
    UI.SetPart(ring, "round")
    ring:SetAllPoints()
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 0)
    UI.SetIcon(icon, "I_Chest01")
    local hl = UI.Tex(button, "HIGHLIGHT", 1, 1, 1, 0.2)
    hl:SetPoint("TOPLEFT", 5, -5)
    hl:SetPoint("BOTTOMRIGHT", -5, 5)

    button:SetScript("OnClick", function() UI.Toggle() end)
    button:SetScript("OnEnter", function(self)
        local tip = UI.GetTip()
        tip:SetOwner(self, "ANCHOR_LEFT")
        tip:AddLine("아제로스 키우기", 1, 0.84, 0.29)
        tip:AddLine("클릭: 열기 / 닫기", 0.96, 0.92, 0.83)
        tip:AddLine("끌기: 버튼 위치 이동", 0.96, 0.92, 0.83)
        tip:Show()
    end)
    button:SetScript("OnLeave", function() UI.GetTip():Hide() end)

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
