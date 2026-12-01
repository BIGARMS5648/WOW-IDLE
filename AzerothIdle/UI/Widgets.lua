-- UI 공용 위젯: 색상, 텍스트, 테두리, 버튼, 아이콘, 진행 막대, 툴팁
-- 외부 템플릿에 의존하지 않고 단색 텍스처와 기본 아이콘만으로 그린다.
local _, ns = ...
local U, D = ns.U, ns.Data
local UI = ns.UI

UI.WHITE = "Interface\\Buttons\\WHITE8X8"
UI.QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

UI.C = {
    bg      = { 0.05, 0.05, 0.07 },
    panel   = { 0.10, 0.10, 0.13 },
    panel2  = { 0.15, 0.15, 0.19 },
    panel3  = { 0.21, 0.21, 0.26 },
    border  = { 0.33, 0.29, 0.20 },
    gold    = { 1.00, 0.82, 0.00 },
    text    = { 0.93, 0.93, 0.93 },
    dim     = { 0.62, 0.62, 0.66 },
    good    = { 0.35, 0.90, 0.35 },
    bad     = { 1.00, 0.35, 0.35 },
    blue    = { 0.35, 0.65, 1.00 },
    btn     = { 0.24, 0.20, 0.10 },
    btnHot  = { 0.36, 0.30, 0.14 },
    green   = { 0.14, 0.34, 0.16 },
    greenHot = { 0.20, 0.48, 0.22 },
    red     = { 0.38, 0.13, 0.12 },
    redHot  = { 0.52, 0.18, 0.16 },
}

local function font()
    return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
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

function UI.Text(parent, size, flags, layer, color)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY", "GameFontNormal")
    fs:SetFont(font(), size or 12, flags or "")
    local c = color or UI.C.text
    fs:SetTextColor(c[1], c[2], c[3], 1)
    fs:SetShadowColor(0, 0, 0, 0.9)
    fs:SetShadowOffset(1, -1)
    fs:SetJustifyH("LEFT")
    return fs
end

-- 아이콘 설정. 파일이 없으면 물음표 아이콘으로 대체
function UI.SetIcon(tex, path)
    local ok = tex:SetTexture(path or UI.QUESTION)
    if ok == false then
        tex:SetTexture(UI.QUESTION)
    end
    tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
end

-- 1픽셀 테두리 4개
function UI.Border(frame, r, g, b, a, size, layer)
    size = size or 1
    local edges = {}
    for i = 1, 4 do
        edges[i] = UI.Tex(frame, layer or "BORDER", r, g, b, a or 1)
    end
    edges[1]:SetPoint("TOPLEFT"); edges[1]:SetPoint("TOPRIGHT"); edges[1]:SetHeight(size)
    edges[2]:SetPoint("BOTTOMLEFT"); edges[2]:SetPoint("BOTTOMRIGHT"); edges[2]:SetHeight(size)
    edges[3]:SetPoint("TOPLEFT"); edges[3]:SetPoint("BOTTOMLEFT"); edges[3]:SetWidth(size)
    edges[4]:SetPoint("TOPRIGHT"); edges[4]:SetPoint("BOTTOMRIGHT"); edges[4]:SetWidth(size)
    local border = { edges = edges }
    function border:SetColor(r2, g2, b2, a2)
        for i = 1, 4 do edges[i]:SetColorTexture(r2, g2, b2, a2 or 1) end
    end
    function border:SetShown(shown)
        for i = 1, 4 do edges[i]:SetShown(shown) end
    end
    return border
end

function UI.Panel(parent, w, h, color, borderColor)
    local f = CreateFrame("Frame", nil, parent)
    if w and h then f:SetSize(w, h) end
    local c = color or UI.C.panel
    f.bg = UI.Tex(f, "BACKGROUND", c[1], c[2], c[3], c[4] or 1)
    f.bg:SetAllPoints()
    local bc = borderColor or UI.C.border
    f.border = UI.Border(f, bc[1], bc[2], bc[3], bc[4] or 1)
    return f
end

-- ---------------------------------------------------------------- 툴팁
-- build(tooltip, owner) 에서 AddLine 으로 내용을 채운다
function UI.Tooltip(owner, build, anchor)
    owner:SetScript("OnEnter", function(self)
        if self.onHover then self.onHover(self, true) end
        GameTooltip:SetOwner(self, anchor or "ANCHOR_RIGHT")
        build(GameTooltip, self)
        GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", function(self)
        if self.onHover then self.onHover(self, false) end
        GameTooltip:Hide()
    end)
end

function UI.TipTitle(tip, text, r, g, b)
    tip:AddLine(text, r or 1, g or 0.82, b or 0)
end

function UI.TipLine(tip, text, r, g, b)
    tip:AddLine(text, r or 0.9, g or 0.9, b or 0.9, true)
end

-- ---------------------------------------------------------------- 버튼
-- style: nil(기본) / "green" / "red" / "flat"
function UI.Button(parent, w, h, label, onClick, style)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    local base, hot = UI.C.btn, UI.C.btnHot
    if style == "green" then base, hot = UI.C.green, UI.C.greenHot
    elseif style == "red" then base, hot = UI.C.red, UI.C.redHot
    elseif style == "flat" then base, hot = UI.C.panel2, UI.C.panel3 end
    b.base, b.hot = base, hot
    b.bg = UI.Tex(b, "BACKGROUND", base[1], base[2], base[3], 1)
    b.bg:SetAllPoints()
    b.border = UI.Border(b, UI.C.border[1], UI.C.border[2], UI.C.border[3], 1)
    b.label = UI.Text(b, 12, "", "OVERLAY")
    b.label:SetPoint("CENTER", 0, 0)
    b.label:SetJustifyH("CENTER")
    b.label:SetText(label or "")
    b.enabled = true

    local function paint(self, over, down)
        local c = self.base
        if not self.enabled then
            self.bg:SetColorTexture(0.14, 0.14, 0.15, 1)
            self.label:SetTextColor(0.45, 0.45, 0.45, 1)
            return
        end
        if over then c = self.hot end
        local k = down and 0.8 or 1
        self.bg:SetColorTexture(c[1] * k, c[2] * k, c[3] * k, 1)
        self.label:SetTextColor(1, 0.92, 0.7, 1)
    end
    b.paint = paint
    paint(b)

    b:SetScript("OnEnter", function(self)
        self.over = true
        paint(self, true)
        if self.tip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            self.tip(GameTooltip, self)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        self.over = false
        paint(self, false)
        if self.tip then GameTooltip:Hide() end
    end)
    b:SetScript("OnMouseDown", function(self) paint(self, self.over, true) end)
    b:SetScript("OnMouseUp", function(self) paint(self, self.over, false) end)
    b:SetScript("OnClick", function(self, button)
        if not self.enabled then return end
        ns:Sound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        if self.onClick then self.onClick(self, button) end
    end)
    b.onClick = onClick

    function b:SetLabel(text) self.label:SetText(text) end
    function b:SetOn(enabled)
        self.enabled = enabled and true or false
        paint(self, self.over)
    end
    function b:SetStyle(base2, hot2)
        self.base, self.hot = base2, hot2
        paint(self, self.over)
    end
    return b
end

-- ---------------------------------------------------------------- 아이콘 칸
-- 등급 테두리, 우하단 수량, 좌상단 레벨 표기를 가진 정사각형 버튼
function UI.IconButton(parent, size, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.bg = UI.Tex(b, "BACKGROUND", 0.03, 0.03, 0.04, 1)
    b.bg:SetAllPoints()
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 2, -2)
    b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    b.border = UI.Border(b, 0.25, 0.25, 0.28, 1, 2, "OVERLAY")
    b.hl = UI.Tex(b, "HIGHLIGHT", 1, 1, 1, 0.12)
    b.hl:SetAllPoints()
    b.count = UI.Text(b, 10, "OUTLINE", "OVERLAY")
    b.count:SetPoint("BOTTOMRIGHT", -3, 3)
    b.count:SetJustifyH("RIGHT")
    b.level = UI.Text(b, 10, "OUTLINE", "OVERLAY", UI.C.gold)
    b.level:SetPoint("TOPLEFT", 3, -3)
    b.mark = UI.Text(b, 10, "OUTLINE", "OVERLAY", UI.C.good)
    b.mark:SetPoint("TOPRIGHT", -3, -3)
    b.mark:SetJustifyH("RIGHT")
    b.onClick = onClick
    b:SetScript("OnClick", function(self, button)
        ns:Sound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        if self.onClick then self.onClick(self, button) end
    end)

    function b:SetIconTexture(path)
        if path then
            UI.SetIcon(self.icon, path)
            self.icon:Show()
        else
            self.icon:Hide()
        end
    end
    function b:SetQuality(q)
        if q then
            local r, g, bl = D.QColor(q)
            self.border:SetColor(r, g, bl, 1)
        else
            self.border:SetColor(0.25, 0.25, 0.28, 1)
        end
    end
    function b:SetDim(dim)
        self.icon:SetDesaturated(dim and true or false)
        self.icon:SetAlpha(dim and 0.45 or 1)
    end
    return b
end

-- ---------------------------------------------------------------- 진행 막대
function UI.Bar(parent, w, h, r, g, b)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w, h)
    f.bg = UI.Tex(f, "BACKGROUND", 0, 0, 0, 0.7)
    f.bg:SetAllPoints()
    f.fill = UI.Tex(f, "ARTWORK", r or 0.2, g or 0.7, b or 0.2, 1)
    f.fill:SetPoint("TOPLEFT", 1, -1)
    f.fill:SetPoint("BOTTOMLEFT", 1, 1)
    f.fill:SetWidth(1)
    f.text = UI.Text(f, math.max(8, math.min(11, h - 2)), "OUTLINE", "OVERLAY")
    f.text:SetPoint("CENTER", 0, 0)
    f.text:SetJustifyH("CENTER")
    f.barWidth = w - 2
    function f:SetValue(v)
        v = U.Clamp(v or 0, 0, 1)
        if v <= 0.001 then
            self.fill:Hide()
        else
            self.fill:Show()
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
function UI.Check(parent, label, get, set)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(18, 18)
    b.bg = UI.Tex(b, "BACKGROUND", 0.03, 0.03, 0.04, 1)
    b.bg:SetAllPoints()
    b.border = UI.Border(b, UI.C.border[1], UI.C.border[2], UI.C.border[3], 1)
    b.tick = UI.Tex(b, "ARTWORK", UI.C.gold[1], UI.C.gold[2], UI.C.gold[3], 1)
    b.tick:SetPoint("TOPLEFT", 4, -4)
    b.tick:SetPoint("BOTTOMRIGHT", -4, 4)
    b.label = UI.Text(b, 12, "", "OVERLAY")
    b.label:SetPoint("LEFT", b, "RIGHT", 6, 0)
    b.label:SetText(label or "")
    function b:Refresh() self.tick:SetShown(get() and true or false) end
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
-- "아이콘 + 수량" 문자열 (채팅/텍스트 내 아이콘 삽입)
function UI.CurText(kind, amount)
    local def = D.CURRENCY[kind]
    if not def then return U.Num(amount) end
    return "|T" .. def.icon .. ":14:14:0:0:64:64:5:59:5:59|t " .. U.Num(amount)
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
function UI.ItemTip(tip, item, compare)
    local q = D.QUALITY[item.q]
    tip:AddLine(D.ItemName(item), q.r, q.g, q.b)
    tip:AddLine(string.format("%s · %s · 레벨 %d", q.name, D.SLOTS[item.s].name, item.l), 0.7, 0.7, 0.7)
    local function line(key, value, old)
        local text = D.STAT[key].name .. " +" .. D.StatText(key, value)
        if old then
            local diff = value - old
            if math.abs(diff) > 0.005 then
                text = text .. (diff > 0 and "  |cff59e659▲" or "  |cffff5959▼") .. D.StatText(key, math.abs(diff)) .. "|r"
            end
        end
        tip:AddLine(text, 1, 1, 1)
    end
    line("atk", item.atk, compare and compare.atk)
    line("hp", item.hp, compare and compare.hp)
    line("def", item.def, compare and compare.def)
    for i = 1, #item.sub do
        local a = item.sub[i]
        tip:AddLine(D.STAT[a[1]].name .. " +" .. D.StatText(a[1], a[2]), 0.4, 0.9, 1)
    end
end
