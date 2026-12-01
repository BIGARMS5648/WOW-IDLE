-- UI 공용 위젯: 9분할 스킨, 아이콘, 글자, 버튼, 진행 막대, 체크 상자, 툴팁
-- 모든 그림은 Assets 폴더의 외부 무료 에셋(CREDITS.md 참고)만 사용한다.
local _, ns = ...
local U, D, A = ns.U, ns.Data, ns.Assets
local UI = ns.UI

UI.C = {
    bg      = { 0.16, 0.12, 0.09 },
    panel   = { 0.16, 0.12, 0.09 },
    panel2  = { 0.22, 0.17, 0.13 },
    panel3  = { 0.30, 0.23, 0.17 },
    border  = { 0.42, 0.29, 0.17 },
    gold    = { 1.00, 0.84, 0.29 },
    text    = { 0.96, 0.92, 0.83 },
    dim     = { 0.80, 0.73, 0.59 },
    ink     = { 0.29, 0.17, 0.08 },      -- 밝은 패널 위 글자색
    inkDim  = { 0.54, 0.41, 0.27 },
    good    = { 0.45, 0.95, 0.40 },
    goodInk = { 0.16, 0.50, 0.10 },
    bad     = { 1.00, 0.40, 0.35 },
    blue    = { 0.55, 0.80, 1.00 },
}

local ICON_TEX = A.DIR .. A.ICONS.tex .. A.EXT
local UI_TEX = A.DIR .. A.UI.tex .. A.EXT

function UI.TexPath(tex)
    return A.DIR .. tex .. A.EXT
end

-- ---------------------------------------------------------------- 기본 요소
function UI.Tex(parent, layer, r, g, b, a, sub)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
    t:SetColorTexture(r or 0, g or 0, b or 0, a or 1)
    return t
end

-- 세로 그라데이션 (아래 -> 위)
function UI.Gradient(tex, r1, g1, b1, a1, r2, g2, b2, a2)
    tex:SetColorTexture(1, 1, 1, 1)
    tex:SetGradient("VERTICAL", CreateColor(r1, g1, b1, a1), CreateColor(r2, g2, b2, a2))
end

-- 글자. color 가 UI.C.ink / inkDim / goodInk 면 밝은 바탕용(그림자 없음)
function UI.Text(parent, size, flags, layer, color)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY", "GameFontNormal")
    local c = color or UI.C.text
    local onLight = c == UI.C.ink or c == UI.C.inkDim or c == UI.C.goodInk
    if onLight and flags == "OUTLINE" then flags = "" end
    local ok = fs:SetFont(A.FONT, size or 12, flags or "")
    if not ok then
        fs:SetFont(STANDARD_TEXT_FONT, size or 12, flags or "")
    end
    fs:SetTextColor(c[1], c[2], c[3], 1)
    if onLight then
        fs:SetShadowColor(1, 1, 1, 0.25)
        fs:SetShadowOffset(0, -1)
    else
        fs:SetShadowColor(0.08, 0.04, 0.02, 0.95)
        fs:SetShadowOffset(1, -1)
    end
    fs:SetJustifyH("LEFT")
    return fs
end

function UI.SetFontSize(fs, size, flags)
    local ok = fs:SetFont(A.FONT, size, flags or "")
    if not ok then fs:SetFont(STANDARD_TEXT_FONT, size, flags or "") end
end

-- UI 아틀라스의 조각 하나를 통째로 입힌다
function UI.SetPart(tex, name)
    local p = A.UI.parts[name]
    local s = A.UI.size
    tex:SetTexture(UI_TEX)
    tex:SetTexCoord(p.x / s, (p.x + p.w) / s, p.y / s, (p.y + p.h) / s)
end

-- 아이콘 아틀라스의 아이콘. 이름이 없으면 기본 아이콘
function UI.SetIcon(tex, name, tint)
    local pos = A.ICONS.map[name] or A.ICONS.map.I_Chest01
    local c = A.ICONS.cell
    tex:SetTexture(ICON_TEX, nil, nil, "NEAREST")
    tex:SetTexCoord(pos[1] / A.ICONS.w, (pos[1] + c) / A.ICONS.w, pos[2] / A.ICONS.h, (pos[2] + c) / A.ICONS.h)
    if tint then
        tex:SetVertexColor(tint[1], tint[2], tint[3], 1)
    else
        tex:SetVertexColor(1, 1, 1, 1)
    end
end

-- 글 안에 넣는 작은 아이콘
function UI.IconText(name, size)
    local pos = A.ICONS.map[name] or A.ICONS.map.I_Chest01
    local c = A.ICONS.cell
    size = size or 14
    return string.format("|T%s:%d:%d:0:0:%d:%d:%d:%d:%d:%d|t", ICON_TEX, size, size, A.ICONS.w, A.ICONS.h,
        pos[1], pos[1] + c, pos[2], pos[2] + c)
end

-- ---------------------------------------------------------------- 9분할 스킨
-- 조각의 모서리는 그대로 두고 가운데와 변만 늘려 어떤 크기에도 맞춘다
local SLICE_POINTS = {
    { "TOPLEFT", 0, 0, "TOPLEFT", 1, -1 }, { "TOPLEFT", 1, 0, "TOPRIGHT", -1, -1 }, { "TOPRIGHT", -1, 0, "TOPRIGHT", 0, -1 },
    { "TOPLEFT", 0, -1, "BOTTOMLEFT", 1, 1 }, { "TOPLEFT", 1, -1, "BOTTOMRIGHT", -1, 1 }, { "TOPRIGHT", -1, -1, "BOTTOMRIGHT", 0, 1 },
    { "BOTTOMLEFT", 0, 1, "BOTTOMLEFT", 1, 0 }, { "BOTTOMLEFT", 1, 1, "BOTTOMRIGHT", -1, 0 }, { "BOTTOMRIGHT", -1, 1, "BOTTOMRIGHT", 0, 0 },
}

function UI.NineSlice(frame, name, corner, layer, sub)
    corner = corner or 8
    local slice = { tex = {}, corner = corner }
    for i = 1, 9 do
        local t = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
        local p = SLICE_POINTS[i]
        -- 조각의 왼쪽 위 / 오른쪽 아래 꼭짓점을 틀의 기준점에서 모서리 크기만큼 떨어뜨려 고정한다
        t:SetPoint("TOPLEFT", frame, p[1], p[2] * corner, p[3] * corner)
        t:SetPoint("BOTTOMRIGHT", frame, p[4], p[5] * corner, p[6] * corner)
        slice.tex[i] = t
    end
    function slice:SetPart(partName)
        local p = A.UI.parts[partName]
        local s = A.UI.size
        local u = { p.x / s, (p.x + p.slice) / s, (p.x + p.w - p.slice) / s, (p.x + p.w) / s }
        local v = { p.y / s, (p.y + p.slice) / s, (p.y + p.h - p.slice) / s, (p.y + p.h) / s }
        for i = 1, 9 do
            local col, row = (i - 1) % 3 + 1, math.floor((i - 1) / 3) + 1
            self.tex[i]:SetTexture(UI_TEX)
            self.tex[i]:SetTexCoord(u[col], u[col + 1], v[row], v[row + 1])
        end
        self.part = partName
    end
    function slice:SetColor(r, g, b, a)
        for i = 1, 9 do self.tex[i]:SetVertexColor(r, g, b, a or 1) end
    end
    function slice:SetDesaturated(on)
        for i = 1, 9 do self.tex[i]:SetDesaturated(on and true or false) end
    end
    function slice:SetShown(shown)
        for i = 1, 9 do self.tex[i]:SetShown(shown) end
    end
    slice:SetPart(name)
    return slice
end

-- 단색 테두리 4개 (inset 만큼 안쪽으로)
function UI.Border(frame, r, g, b, a, size, layer, inset)
    size = size or 1
    inset = inset or 0
    local edges = {}
    for i = 1, 4 do
        edges[i] = UI.Tex(frame, layer or "BORDER", r, g, b, a or 1)
    end
    edges[1]:SetPoint("TOPLEFT", inset, -inset); edges[1]:SetPoint("TOPRIGHT", -inset, -inset); edges[1]:SetHeight(size)
    edges[2]:SetPoint("BOTTOMLEFT", inset, inset); edges[2]:SetPoint("BOTTOMRIGHT", -inset, inset); edges[2]:SetHeight(size)
    edges[3]:SetPoint("TOPLEFT", inset, -inset); edges[3]:SetPoint("BOTTOMLEFT", inset, inset); edges[3]:SetWidth(size)
    edges[4]:SetPoint("TOPRIGHT", -inset, -inset); edges[4]:SetPoint("BOTTOMRIGHT", -inset, inset); edges[4]:SetWidth(size)
    local border = { edges = edges }
    function border:SetColor(r2, g2, b2, a2)
        for i = 1, 4 do edges[i]:SetColorTexture(r2, g2, b2, a2 or 1) end
    end
    function border:SetShown(shown)
        for i = 1, 4 do edges[i]:SetShown(shown) end
    end
    return border
end

-- 스킨을 입힌 패널. part: panel_dark(기본) / panel_light / panel_slot / panel_grey
function UI.Panel(parent, w, h, part, corner)
    local f = CreateFrame("Frame", nil, parent)
    if w and h then f:SetSize(w, h) end
    f.skin = UI.NineSlice(f, part or "panel_dark", corner or 10)
    f.border = {
        SetColor = function(_, r, g, b) f.skin:SetColor(r, g, b, 1) end,
    }
    return f
end

-- ---------------------------------------------------------------- 툴팁 (자체 구현)
local tip
local function buildTip()
    tip = CreateFrame("Frame", "AzerothIdleTooltip", UIParent)
    tip:SetFrameStrata("TOOLTIP")
    tip:SetSize(120, 40)
    tip.skin = UI.NineSlice(tip, "panel_dark", 9)
    tip.inner = UI.Tex(tip, "BORDER", 0.12, 0.08, 0.05, 0.92)
    tip.inner:SetPoint("TOPLEFT", 5, -5)
    tip.inner:SetPoint("BOTTOMRIGHT", -5, 5)
    tip.left, tip.right, tip.count = {}, {}, 0
    tip:Hide()

    local MAXW = 250
    local function line(i)
        if not tip.left[i] then
            tip.left[i] = UI.Text(tip, 12, "", "OVERLAY")
            tip.right[i] = UI.Text(tip, 12, "", "OVERLAY")
            tip.right[i]:SetJustifyH("RIGHT")
        end
        return tip.left[i], tip.right[i]
    end
    function tip:ClearLines()
        for i = 1, #self.left do
            self.left[i]:Hide()
            self.right[i]:Hide()
        end
        self.count = 0
    end
    function tip:SetOwner(owner, anchor)
        self.owner, self.anchor = owner, anchor
        self:ClearLines()
    end
    function tip:AddLine(text, r, g, b, wrap)
        self.count = self.count + 1
        local l, rr = line(self.count)
        l:SetWidth(0)
        l:SetWordWrap(wrap and true or false)
        l:SetText(text or " ")
        l:SetTextColor(r or 0.96, g or 0.92, b or 0.83, 1)
        UI.SetFontSize(l, self.count == 1 and 13 or 12)
        l.wrap = wrap
        l:Show()
        rr:Hide()
    end
    function tip:AddDoubleLine(lt, rt, lr, lg, lb, rr2, rg, rb)
        self.count = self.count + 1
        local l, r = line(self.count)
        l:SetWidth(0)
        l:SetWordWrap(false)
        l:SetText(lt or "")
        l:SetTextColor(lr or 0.96, lg or 0.92, lb or 0.83, 1)
        UI.SetFontSize(l, 12)
        l.wrap = nil
        l:Show()
        r:SetText(rt or "")
        r:SetTextColor(rr2 or 1, rg or 1, rb or 1, 1)
        r:Show()
    end
    function tip:Layout()
        local width = 60
        for i = 1, self.count do
            local l, r = self.left[i], self.right[i]
            local w = l:GetStringWidth()
            if l.wrap and w > MAXW then
                l:SetWidth(MAXW)
                w = MAXW
            end
            if r:IsShown() then w = w + 16 + r:GetStringWidth() end
            if w > width then width = w end
        end
        local y = -9
        for i = 1, self.count do
            local l, r = self.left[i], self.right[i]
            l:ClearAllPoints()
            l:SetPoint("TOPLEFT", 10, y)
            if r:IsShown() then
                r:ClearAllPoints()
                r:SetPoint("TOPRIGHT", -10, y)
            end
            y = y - math.max(14, l:GetStringHeight() + 2)
        end
        self:SetSize(width + 20, -y + 8)
    end
    local shownFn = tip.Show
    function tip:Show()
        self:Layout()
        local owner = self.owner
        self:SetScale(ns.db.settings.scale or 1)
        self:ClearAllPoints()
        if owner then
            local toLeft = self.anchor == "ANCHOR_LEFT" or self.anchor == "ANCHOR_BOTTOMLEFT"
            if not toLeft and UI.main and owner.GetCenter and UI.main.GetCenter then
                local ox, mx = owner:GetCenter(), UI.main:GetCenter()
                if ox and mx and ox > mx + 60 then toLeft = true end
            end
            if toLeft then
                self:SetPoint("TOPRIGHT", owner, "TOPLEFT", -4, 0)
            else
                self:SetPoint("TOPLEFT", owner, "TOPRIGHT", 4, 0)
            end
        else
            self:SetPoint("CENTER", UIParent, "CENTER")
        end
        shownFn(self)
    end
end

function UI.GetTip()
    if not tip then buildTip() end
    return tip
end

-- build(tooltip, owner) 에서 AddLine 으로 내용을 채운다
function UI.Tooltip(owner, build, anchor)
    owner:SetScript("OnEnter", function(self)
        local t = UI.GetTip()
        t:SetOwner(self, anchor or "ANCHOR_RIGHT")
        build(t, self)
        t:Show()
    end)
    owner:SetScript("OnLeave", function()
        UI.GetTip():Hide()
    end)
end

function UI.TipTitle(t, text, r, g, b)
    t:AddLine(text, r or 1, g or 0.84, b or 0.29)
end

function UI.TipLine(t, text, r, g, b)
    t:AddLine(text, r or 0.96, g or 0.92, b or 0.83, true)
end

-- ---------------------------------------------------------------- 버튼
-- style: "brown"(기본) / "red" / "green" / "flat"
local BUTTON_STYLE = {
    brown = { part = "button_brown", ink = true },
    red   = { part = "button_red" },
    flat  = { part = "button_grey" },
    green = { part = "button_grey", tint = { 0.55, 1.00, 0.55 } },
}

function UI.Button(parent, w, h, label, onClick, style)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b.skin = UI.NineSlice(b, "button_brown", math.max(4, math.min(8, math.floor(h / 2) - 2)))
    b.hl = UI.Tex(b, "HIGHLIGHT", 1, 1, 1, 0.14)
    b.hl:SetPoint("TOPLEFT", 3, -3)
    b.hl:SetPoint("BOTTOMRIGHT", -3, 3)
    b.label = UI.Text(b, 12, "", "OVERLAY")
    b.label:SetPoint("CENTER", 0, 1)
    b.label:SetJustifyH("CENTER")
    b.label:SetText(label or "")
    b.enabled = true
    b.onClick = onClick

    local function paint(self, down)
        local st = BUTTON_STYLE[self.style] or BUTTON_STYLE.brown
        local k = down and 0.82 or 1
        local t = st.tint
        if not self.enabled then
            -- 비활성: 회색으로 빼고 글자는 흐리게
            self.skin:SetDesaturated(true)
            self.skin:SetColor(0.55, 0.55, 0.55, 0.9)
            self.label:SetTextColor(0.80, 0.78, 0.74, 1)
            self.label:SetShadowColor(0.08, 0.04, 0.02, 0.8)
            self.label:SetShadowOffset(1, -1)
        else
            self.skin:SetDesaturated(false)
            if t then
                self.skin:SetColor(t[1] * k, t[2] * k, t[3] * k, 1)
            else
                self.skin:SetColor(k, k, k, 1)
            end
            if st.ink then
                self.label:SetTextColor(UI.C.ink[1], UI.C.ink[2], UI.C.ink[3], 1)
                self.label:SetShadowColor(1, 1, 1, 0.25)
                self.label:SetShadowOffset(0, -1)
            else
                self.label:SetTextColor(1, 0.97, 0.90, 1)
                self.label:SetShadowColor(0.08, 0.04, 0.02, 0.9)
                self.label:SetShadowOffset(1, -1)
            end
        end
        self.label:ClearAllPoints()
        self.label:SetPoint("CENTER", 0, down and 0 or 1)
    end

    function b:SetStyle(name)
        if self.style == name then return end
        self.style = name
        self.skin:SetPart((BUTTON_STYLE[name] or BUTTON_STYLE.brown).part)
        paint(self)
    end
    function b:SetLabel(text) self.label:SetText(text) end
    function b:SetOn(enabled)
        enabled = enabled and true or false
        if self.enabled ~= enabled then
            self.enabled = enabled
            paint(self)
        end
    end
    b:SetStyle(style or "brown")

    b:SetScript("OnEnter", function(self)
        if self.tip then
            local t = UI.GetTip()
            t:SetOwner(self, "ANCHOR_RIGHT")
            self.tip(t, self)
            t:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        if self.tip then UI.GetTip():Hide() end
    end)
    b:SetScript("OnMouseDown", function(self) if self.enabled then paint(self, true) end end)
    b:SetScript("OnMouseUp", function(self) paint(self, false) end)
    b:SetScript("OnClick", function(self, button)
        if not self.enabled then return end
        ns:Sound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        if self.onClick then self.onClick(self, button) end
    end)
    return b
end

-- ---------------------------------------------------------------- 아이콘 칸
-- 등급 테두리, 우하단 수량, 좌상단 레벨 표기를 가진 정사각형 버튼
function UI.IconButton(parent, size, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local corner = math.max(4, math.min(8, math.floor(size / 5)))
    b.skin = UI.NineSlice(b, "panel_slot", corner)
    b.bg = b.skin.tex[5]
    b.icon = b:CreateTexture(nil, "ARTWORK")
    local inset = math.max(3, math.floor(size * 0.12))
    b.icon:SetPoint("TOPLEFT", inset, -inset)
    b.icon:SetPoint("BOTTOMRIGHT", -inset, inset)
    b.icon:Hide()
    b.border = UI.Border(b, 1, 1, 1, 1, 2, "OVERLAY", 1)
    b.border:SetShown(false)
    b.hl = UI.Tex(b, "HIGHLIGHT", 1, 1, 1, 0.14)
    b.hl:SetPoint("TOPLEFT", 2, -2)
    b.hl:SetPoint("BOTTOMRIGHT", -2, 2)
    b.count = UI.Text(b, 10, "OUTLINE", "OVERLAY")
    b.count:SetPoint("BOTTOMRIGHT", -3, 3)
    b.count:SetJustifyH("RIGHT")
    b.level = UI.Text(b, 11, "OUTLINE", "OVERLAY", UI.C.gold)
    b.level:SetPoint("TOPLEFT", 3, -2)
    b.mark = UI.Text(b, 10, "OUTLINE", "OVERLAY", UI.C.good)
    b.mark:SetPoint("TOPRIGHT", -3, -2)
    b.mark:SetJustifyH("RIGHT")
    b.onClick = onClick
    b:SetScript("OnClick", function(self, button)
        ns:Sound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        if self.onClick then self.onClick(self, button) end
    end)

    -- name: 아이콘 아틀라스의 이름, tint: { r, g, b } (선택)
    function b:SetIconTexture(name, tint)
        if name then
            UI.SetIcon(self.icon, name, tint)
            self.tint = tint
            self.icon:Show()
        else
            self.icon:Hide()
        end
    end
    function b:SetQuality(q)
        if q then
            local r, g, bl = D.QColor(q)
            self.border:SetColor(r, g, bl, 1)
            self.border:SetShown(true)
        else
            self.border:SetShown(false)
        end
    end
    function b:SetDim(dim)
        self.icon:SetDesaturated(dim and true or false)
        self.icon:SetAlpha(dim and 0.4 or 1)
    end
    return b
end

-- ---------------------------------------------------------------- 진행 막대
function UI.Bar(parent, w, h, r, g, b)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w, h)
    f.edge = UI.Tex(f, "BACKGROUND", 0.42, 0.29, 0.17, 1)
    f.edge:SetAllPoints()
    f.bg = UI.Tex(f, "BORDER", 0.10, 0.07, 0.05, 1)
    f.bg:SetPoint("TOPLEFT", 1, -1)
    f.bg:SetPoint("BOTTOMRIGHT", -1, 1)
    f.fill = UI.Tex(f, "ARTWORK", r or 0.2, g or 0.7, b or 0.2, 1)
    f.fill:SetPoint("TOPLEFT", 1, -1)
    f.fill:SetPoint("BOTTOMLEFT", 1, 1)
    f.fill:SetWidth(1)
    f.shine = UI.Tex(f, "ARTWORK", 1, 1, 1, 0.22, 1)
    f.shine:SetPoint("TOPLEFT", f.fill, "TOPLEFT", 0, 0)
    f.shine:SetPoint("TOPRIGHT", f.fill, "TOPRIGHT", 0, 0)
    f.shine:SetHeight(math.max(1, math.floor((h - 2) * 0.4)))
    f.text = UI.Text(f, math.max(8, math.min(11, h - 2)), "OUTLINE", "OVERLAY")
    f.text:SetPoint("CENTER", 0, 0)
    f.text:SetJustifyH("CENTER")
    f.barWidth = w - 2
    function f:SetValue(v)
        v = U.Clamp(v or 0, 0, 1)
        if v <= 0.001 then
            self.fill:Hide()
            self.shine:Hide()
        else
            self.fill:Show()
            self.shine:Show()
            self.fill:SetWidth(math.max(1, self.barWidth * v))
        end
    end
    function f:SetBarColor(r2, g2, b2)
        self.fill:SetColorTexture(r2, g2, b2, 1)
    end
    f:SetValue(0)
    return f
end

-- ---------------------------------------------------------------- 체크 상자
function UI.Check(parent, label, get, set, color)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(18, 18)
    b.box = b:CreateTexture(nil, "ARTWORK")
    b.box:SetAllPoints()
    b.label = UI.Text(b, 12, "", "OVERLAY", color)
    b.label:SetPoint("LEFT", b, "RIGHT", 5, 0)
    b.label:SetText(label or "")
    function b:Refresh()
        UI.SetPart(self.box, get() and "check_on" or "check_off")
    end
    b:SetScript("OnClick", function(self)
        ns:Sound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        set(not get())
        self:Refresh()
    end)
    b:SetScript("OnShow", function(self) self:Refresh() end)
    b:Refresh()
    return b
end

-- ---------------------------------------------------------------- 보상/재화 표기
function UI.CurText(kind, amount)
    local def = D.CURRENCY[kind]
    if not def then return U.Num(amount) end
    return UI.IconText(def.icon, 14) .. " " .. U.Num(amount)
end

function UI.RewardText(reward)
    local parts = {}
    for _, kind in ipairs(D.CURRENCY_ORDER) do
        if reward[kind] and reward[kind] > 0 then
            parts[#parts + 1] = UI.CurText(kind, reward[kind])
        end
    end
    if reward.xp and reward.xp > 0 then
        parts[#parts + 1] = "|cff8fd0ff경험치|r " .. U.Num(reward.xp)
    end
    return table.concat(parts, "  ")
end

-- 장비 툴팁 내용
function UI.ItemTip(t, item)
    local q = D.QUALITY[item.q]
    t:AddLine(D.ItemName(item), q.r, q.g, q.b)
    t:AddLine(string.format("%s / %s / 레벨 %d", q.name, D.SLOTS[item.s].name, item.l), 0.8, 0.73, 0.59)
    for _, key in ipairs({ "atk", "hp", "def" }) do
        t:AddLine(D.STAT[key].name .. " +" .. D.StatText(key, item[key]), 1, 1, 1)
    end
    for i = 1, #item.sub do
        local a = item.sub[i]
        t:AddLine(D.STAT[a[1]].name .. " +" .. D.StatText(a[1], a[2]), 0.5, 0.9, 1)
    end
end

-- 스프라이트/효과 아틀라스에서 index 번째(0부터) 프레임의 텍스처 좌표
function UI.FrameCoords(def, index)
    local col, row = index % def.cols, math.floor(index / def.cols)
    local x0, y0 = col * (def.cw + 2), row * (def.ch + 2)
    return x0 / def.w, (x0 + def.cw) / def.w, y0 / def.h, (y0 + def.ch) / def.h
end
