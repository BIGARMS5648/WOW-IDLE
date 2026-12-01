-- 메인 화면 (세로형 창)
--   머리줄 / 영웅 정보·재화 / 전투 화면 / 퀘스트 / 능력치 / 장비 칸 / 보물 상자 / 하단 탭
local _, ns = ...
local U, D, C, F = ns.U, ns.Data, ns.C, ns.F
local UI = ns.UI
local Scene = UI.Scene
local Battle = ns.Battle

local floor = math.floor
local I = "Interface\\Icons\\"

-- 화면 배치 치수
local L = { W = 440, HEADER = 24, TOP = 46, SCENE = 252, QUEST = 30, STATS = 38, GEAR = 138, CHEST = 104, NAV = 48 }
L.H = L.HEADER + L.TOP + L.SCENE + L.QUEST + L.STATS + L.GEAR + L.CHEST + L.NAV
L.PANEL = L.QUEST + L.STATS + L.GEAR + L.CHEST
UI.L = L

-- ---------------------------------------------------------------- 갱신 관리
-- 이벤트가 올 때마다 바로 그리지 않고, 표시만 해 두었다가 주기적으로 한 번에 갱신한다
local sections, dirty = {}, {}
function UI.Section(name, fn) sections[name] = fn end
function UI.Mark(name) dirty[name] = true end
function UI.MarkAll() for name in pairs(sections) do dirty[name] = true end end

local function flush()
    for name in pairs(dirty) do
        dirty[name] = nil
        local fn = sections[name]
        if fn then fn() end
    end
end

-- ---------------------------------------------------------------- 패널 (하단 탭 내용)
local panels, panelOrder = {}, {}
UI.panels = panels

-- def = { key, title, build = function(frame), refresh = function(frame) }
function UI.RegisterPanel(def)
    panels[def.key] = def
    panelOrder[#panelOrder + 1] = def.key
end

function UI.ClosePanel()
    if UI.activePanel then
        panels[UI.activePanel].frame:Hide()
        UI.activePanel = nil
        UI.panelHost:Hide()
        UI.Mark("nav")
    end
end

function UI.OpenPanel(key)
    local def = panels[key]
    if not def then return end
    if UI.activePanel == key then
        UI.ClosePanel()
        return
    end
    if UI.activePanel then panels[UI.activePanel].frame:Hide() end
    if not def.frame then
        local f = CreateFrame("Frame", nil, UI.panelHost)
        f:SetPoint("TOPLEFT", 6, -28)
        f:SetPoint("BOTTOMRIGHT", -6, 6)
        f:SetSize(L.W - 12, L.PANEL - 34)
        def.frame = f
        def.build(f)
    end
    UI.activePanel = key
    UI.panelHost.title:SetText(def.title)
    UI.panelHost:Show()
    def.frame:Show()
    if def.refresh then def.refresh(def.frame) end
    UI.Mark("nav")
end

function UI.RefreshPanel(key)
    if UI.activePanel and (not key or UI.activePanel == key) then
        local def = panels[UI.activePanel]
        if def.refresh and def.frame then def.refresh(def.frame) end
    end
end

-- ---------------------------------------------------------------- 알림 (토스트)
local toasts = {}
local function buildToasts(parent)
    for i = 1, 4 do
        local f = CreateFrame("Frame", nil, parent)
        f:SetSize(L.W - 60, 20)
        f:SetPoint("TOP", parent, "TOP", 0, -(L.HEADER + L.TOP + 84 + (i - 1) * 22))
        f:SetFrameLevel(parent:GetFrameLevel() + 40)
        f.bg = UI.Tex(f, "BACKGROUND", 0, 0, 0, 0.72)
        f.bg:SetAllPoints()
        f.text = UI.Text(f, 11, "", "OVERLAY")
        f.text:SetPoint("CENTER")
        f.text:SetJustifyH("CENTER")
        f.time = 0
        f:Hide()
        toasts[i] = f
    end
end

function UI.Toast(text)
    if not UI.main or not UI.main:IsShown() then return end
    -- 가장 오래된 줄을 재사용
    local slot = toasts[1]
    for i = 1, #toasts do
        if not toasts[i]:IsShown() then slot = toasts[i] break end
        if toasts[i].time < slot.time then slot = toasts[i] end
    end
    slot.text:SetText(text)
    slot.time = 2.8
    slot:SetAlpha(1)
    slot:Show()
end

local function updateToasts(dt)
    for i = 1, #toasts do
        local f = toasts[i]
        if f:IsShown() then
            f.time = f.time - dt
            if f.time <= 0 then
                f:Hide()
            elseif f.time < 0.5 then
                f:SetAlpha(f.time / 0.5)
            end
        end
    end
end

ns:On("TOAST", function(text) UI.Toast(text) end)
ns:On("REWARD", function(reward, title)
    UI.Toast((title and ("|cffffd100" .. title .. "|r  ") or "") .. UI.RewardText(reward))
    ns:Sound(SOUNDKIT.LOOT_WINDOW_COIN_SOUND)
end)

-- ---------------------------------------------------------------- 머리줄
local function buildHeader(main)
    local header = CreateFrame("Frame", nil, main)
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    header:SetHeight(L.HEADER)
    header.bg = UI.Tex(header, "BACKGROUND", 0.13, 0.10, 0.05, 1)
    header.bg:SetAllPoints()
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() main:StartMoving() end)
    header:SetScript("OnDragStop", function()
        main:StopMovingOrSizing()
        local point, _, relPoint, x, y = main:GetPoint(1)
        if point then
            ns.db.settings.pos = { point, relPoint, x, y }
        end
    end)
    local title = UI.Text(header, 13, "OUTLINE", "OVERLAY", UI.C.gold)
    title:SetPoint("LEFT", 10, 0)
    title:SetText("아제로스 키우기")

    local close = UI.Button(header, 22, 20, "X", function() main:Hide() end, "red")
    close:SetPoint("RIGHT", -2, 0)
    local gear = UI.Button(header, 44, 20, "설정", function() UI.ShowSettings() end, "flat")
    gear:SetPoint("RIGHT", close, "LEFT", -3, 0)
    local quest = UI.Button(header, 44, 20, "임무", function() UI.ShowQuests() end, "flat")
    quest:SetPoint("RIGHT", gear, "LEFT", -3, 0)
    quest.dot = UI.Tex(quest, "OVERLAY", 1, 0.2, 0.2, 1)
    quest.dot:SetSize(6, 6)
    quest.dot:SetPoint("TOPRIGHT", -2, -2)
    UI.questButton = quest
end

-- ---------------------------------------------------------------- 영웅 정보 / 재화
local top = {}
local function buildTop(main)
    local f = CreateFrame("Frame", nil, main)
    f:SetPoint("TOPLEFT", 0, -L.HEADER)
    f:SetPoint("TOPRIGHT", 0, -L.HEADER)
    f:SetHeight(L.TOP)
    f.bg = UI.Tex(f, "BACKGROUND", UI.C.panel[1], UI.C.panel[2], UI.C.panel[3], 1)
    f.bg:SetAllPoints()

    top.class = UI.IconButton(f, 38, function() UI.OpenPanel("hero") end)
    top.class:SetPoint("LEFT", 6, 0)
    UI.Tooltip(top.class, function(tip)
        local class = D.CLASSES[ns.db.hero.class]
        UI.TipTitle(tip, class.name)
        UI.TipLine(tip, "클릭하면 영웅 정보를 엽니다.")
    end)

    top.name = UI.Text(f, 12, "OUTLINE", "OVERLAY")
    top.name:SetPoint("TOPLEFT", top.class, "TOPRIGHT", 6, -1)
    top.xp = UI.Bar(f, 150, 11, 0.45, 0.30, 0.85)
    top.xp:SetPoint("BOTTOMLEFT", top.class, "BOTTOMRIGHT", 6, 2)

    top.power = UI.Text(f, 12, "OUTLINE", "OVERLAY", UI.C.gold)
    top.power:SetPoint("TOPRIGHT", -8, -6)
    top.power:SetJustifyH("RIGHT")

    -- 재화 영역 (마우스를 올리면 전체 재화 목록)
    local cur = CreateFrame("Frame", nil, f)
    cur:SetSize(210, 18)
    cur:SetPoint("BOTTOMRIGHT", -6, 4)
    cur:EnableMouse(true)
    top.cur = UI.Text(cur, 12, "OUTLINE", "OVERLAY")
    top.cur:SetPoint("RIGHT", 0, 0)
    top.cur:SetJustifyH("RIGHT")
    UI.Tooltip(cur, function(tip)
        UI.TipTitle(tip, "보유 재화")
        for _, kind in ipairs(D.CURRENCY_ORDER) do
            tip:AddDoubleLine(D.CURRENCY[kind].name, U.Num(ns.db.cur[kind] or 0), 0.9, 0.9, 0.9, 1, 1, 1)
        end
    end, "ANCHOR_BOTTOMLEFT")
end

UI.Section("top", function()
    local db = ns.db
    local class = D.CLASSES[db.hero.class]
    top.class:SetIconTexture(class.icon)
    top.class:SetQuality(math.min(10, 2 + db.hero.rank))
    local name = UnitName("player") or "용사"
    top.name:SetText(string.format("|cffffd100Lv.%d|r %s", db.hero.level, name))
    local need = F.XPNeed(db.hero.level)
    top.xp:SetValue(db.hero.xp / need)
    top.xp.text:SetText(string.format("%.1f%%", db.hero.xp / need * 100))
    top.power:SetText("전투력 " .. U.Num(ns.stats.power))
    top.cur:SetText(UI.CurText("gold", db.cur.gold) .. "   " .. UI.CurText("gem", db.cur.gem))
end)

-- ---------------------------------------------------------------- 전투 화면 위 표시 (HUD)
local hud = { skills = {} }
local function buildSceneHUD(main)
    local scene = Scene:Build(main, L.W, L.SCENE)
    scene:SetPoint("TOPLEFT", 0, -(L.HEADER + L.TOP))
    local ov = Scene.overlay

    hud.stage = UI.Text(ov, 13, "OUTLINE", "OVERLAY")
    hud.stage:SetPoint("TOPLEFT", 30, -6)
    hud.wave = UI.Text(ov, 11, "OUTLINE", "OVERLAY", UI.C.dim)
    hud.wave:SetPoint("TOPLEFT", 8, -24)

    hud.prev = UI.Button(ov, 20, 18, "<", function() ns.Stage:Goto(ns.db.stage.cur - 1) end, "flat")
    hud.prev:SetPoint("TOPLEFT", 6, -4)
    hud.prev.tip = function(tip) UI.TipLine(tip, "이전 스테이지로 이동") end
    hud.next = UI.Button(ov, 20, 18, ">", function() ns.Stage:Goto(ns.db.stage.cur + 1) end, "flat")
    hud.next:SetPoint("LEFT", hud.stage, "RIGHT", 6, 0)
    hud.next.tip = function(tip) UI.TipLine(tip, "돌파한 다음 스테이지로 이동") end

    hud.boss = UI.Button(ov, 78, 22, "보스 도전", function()
        if ns.Challenge:InSpecial() then
            ns.Challenge:Leave()
        else
            ns.Stage:ChallengeBoss()
        end
    end, "red")
    hud.boss:SetPoint("TOPRIGHT", -6, -4)
    hud.auto = UI.Check(ov, "자동 도전", function() return ns.db.stage.auto end, function(v) ns.Stage:SetAuto(v) end)
    hud.auto:SetPoint("TOPRIGHT", -62, -30)

    -- 왼쪽: 방치 보상
    hud.afk = UI.IconButton(ov, 34, function() UI.ShowOffline() end)
    hud.afk:SetPoint("TOPLEFT", 6, -42)
    hud.afk:SetIconTexture(I .. "INV_Misc_Bag_10")
    hud.afk:SetQuality(6)
    hud.afkText = UI.Text(ov, 10, "OUTLINE", "OVERLAY", UI.C.gold)
    hud.afkText:SetPoint("TOP", hud.afk, "BOTTOM", 0, -1)
    hud.afkText:SetJustifyH("CENTER")
    UI.Tooltip(hud.afk, function(tip)
        UI.TipTitle(tip, "방치 보상")
        UI.TipLine(tip, "시간이 지나면 보상이 쌓입니다. (최대 " .. floor(C.OFFLINE_CAP_MIN / 60) .. "시간)")
    end)

    -- 오른쪽: 배속
    hud.speed = UI.Button(ov, 34, 22, "x1", function()
        local s = ns.db.settings
        local maxSpeed = ns.Stage:MaxSpeed()
        s.speed = s.speed % maxSpeed + 1
        UI.Mark("stage")
    end, "flat")
    hud.speed:SetPoint("TOPRIGHT", -6, -52)
    hud.speed.tip = function(tip)
        UI.TipTitle(tip, "전투 배속")
        UI.TipLine(tip, string.format("x2: 스테이지 %d, x3: 스테이지 %d 도달 시 해금", C.SPEED_UNLOCK[2], C.SPEED_UNLOCK[3]))
    end

    -- 주문 막대
    for i = 1, C.SKILL_SLOTS + 1 do
        local b = UI.IconButton(ov, 30, function() UI.OpenPanel("skill") end)
        b:SetPoint("BOTTOM", ov, "BOTTOM", (i - (C.SKILL_SLOTS + 2) / 2) * 34, 5)
        b.cd = UI.Tex(b, "OVERLAY", 0, 0, 0, 0.72)
        b.cd:SetPoint("BOTTOMLEFT", 2, 2)
        b.cd:SetPoint("BOTTOMRIGHT", -2, 2)
        b.cd:SetHeight(1)
        UI.Tooltip(b, function(tip, self)
            local skill = self.skill
            if skill then
                UI.TipTitle(tip, skill.def.name)
                UI.TipLine(tip, skill.def.desc or "")
                UI.TipLine(tip, "재사용 대기시간 " .. skill.def.cd .. "초", 0.6, 0.8, 1)
            else
                UI.TipLine(tip, "빈 주문 칸")
            end
        end)
        hud.skills[i] = b
    end
end

UI.Section("stage", function()
    local db = ns.db
    local enc = Battle.enc
    local special = ns.Challenge:InSpecial()
    hud.stage:SetText(enc and enc.label or D.StageLabel(db.stage.cur))
    if special then
        hud.wave:SetText("도전 진행 중")
        hud.boss:SetLabel("포기")
        hud.boss:SetOn(true)
    elseif enc and enc.mode == "boss" then
        hud.wave:SetText("보스 전투 중")
        hud.boss:SetLabel("보스 도전")
        hud.boss:SetOn(false)
    else
        local cleared = math.min(ns.Stage.wavesCleared, C.WAVES_PER_STAGE)
        if ns.Stage:BossReady() then
            hud.wave:SetText("|cff59e659보스 도전 가능|r")
        else
            hud.wave:SetText(string.format("웨이브 %d/%d", cleared, C.WAVES_PER_STAGE))
        end
        hud.boss:SetLabel("보스 도전")
        hud.boss:SetOn(true)
    end
    hud.prev:SetShown(not special)
    hud.next:SetShown(not special)
    hud.prev:SetOn(db.stage.cur > 1)
    hud.next:SetOn(db.stage.cur <= db.stage.best)
    hud.auto:SetShown(not special)
    hud.auto:Refresh()
    local maxSpeed = ns.Stage:MaxSpeed()
    if db.settings.speed > maxSpeed then db.settings.speed = maxSpeed end
    hud.speed:SetLabel("x" .. db.settings.speed)
end)

UI.Section("skills", function()
    for i = 1, #hud.skills do
        local b = hud.skills[i]
        local skill = Battle.skills[i]
        b.skill = skill
        if skill then
            b:SetIconTexture(skill.def.iconPath or skill.def.icon)
            b:SetQuality(skill.def.r and D.RARITY[skill.def.r].q or 7)
            b:Show()
        else
            b:SetIconTexture(nil)
            b:SetQuality(nil)
            b.cd:Hide()
        end
    end
end)

local function updateCooldowns()
    for i = 1, #hud.skills do
        local b = hud.skills[i]
        local skill = b.skill
        if skill then
            local p = skill.cd > 0 and U.Clamp(skill.cd / skill.def.cd, 0, 1) or 0
            if p > 0.02 then
                b.cd:SetHeight(26 * p)
                b.cd:Show()
            else
                b.cd:Hide()
            end
        end
    end
end

-- ---------------------------------------------------------------- 메인 퀘스트 줄
local quest = {}
local function buildQuest(main, y)
    local b = CreateFrame("Button", nil, main)
    b:SetPoint("TOPLEFT", 0, y)
    b:SetSize(L.W, L.QUEST)
    b.bg = UI.Tex(b, "BACKGROUND", 0.09, 0.08, 0.05, 1)
    b.bg:SetAllPoints()
    b.glow = UI.Tex(b, "BORDER", 0.9, 0.7, 0.1, 0.22)
    b.glow:SetAllPoints()
    b.tag = UI.Text(b, 11, "OUTLINE", "OVERLAY", UI.C.gold)
    b.tag:SetPoint("LEFT", 8, 0)
    b.tag:SetText("[퀘스트]")
    b.text = UI.Text(b, 12, "", "OVERLAY")
    b.text:SetPoint("LEFT", b.tag, "RIGHT", 6, 0)
    b.reward = UI.Text(b, 11, "", "OVERLAY")
    b.reward:SetPoint("RIGHT", -8, 0)
    b.reward:SetJustifyH("RIGHT")
    b:SetScript("OnClick", function()
        if ns.Quests:ClaimMain() then
            ns:Sound(SOUNDKIT.IG_QUEST_LIST_COMPLETE)
        end
    end)
    quest.button = b
end

UI.Section("quest", function()
    local info = ns.Quests:MainInfo()
    local b = quest.button
    if info.done then
        b.text:SetText(info.text .. "  |cff59e659완료! 클릭해서 보상 받기|r")
        b.glow:Show()
    else
        b.text:SetText(string.format("%s  |cffaaaaaa(%s/%s)|r", info.text, U.Num(info.value), U.Num(info.target)))
        b.glow:Hide()
    end
    b.reward:SetText(UI.RewardText(info.reward))
    UI.questButton.dot:SetShown(ns.Quests:HasClaimable())
end)

-- ---------------------------------------------------------------- 능력치 줄
local statCells = {}
local function buildStats(main, y)
    local f = CreateFrame("Frame", nil, main)
    f:SetPoint("TOPLEFT", 0, y)
    f:SetSize(L.W, L.STATS)
    f.bg = UI.Tex(f, "BACKGROUND", UI.C.panel[1], UI.C.panel[2], UI.C.panel[3], 1)
    f.bg:SetAllPoints()
    local keys = { "atk", "hp", "def", "aspd" }
    local cw = (L.W - 60) / 4
    for i, key in ipairs(keys) do
        local label = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
        label:SetPoint("TOPLEFT", 10 + (i - 1) * cw, -5)
        label:SetText(D.STAT[key].name)
        local value = UI.Text(f, 13, "OUTLINE", "OVERLAY")
        value:SetPoint("TOPLEFT", 10 + (i - 1) * cw, -18)
        statCells[key] = value
    end
    local more = UI.Button(f, 44, 26, "상세", function() UI.OpenPanel("hero") end, "flat")
    more:SetPoint("RIGHT", -6, 0)
end

UI.Section("stats", function()
    local s = ns.stats
    statCells.atk:SetText(U.Num(s.atk))
    statCells.hp:SetText(U.Num(s.hp))
    statCells.def:SetText(U.Num(s.def))
    statCells.aspd:SetText(string.format("%.2f/초", s.aps))
end)

-- ---------------------------------------------------------------- 장비 칸
local gearButtons = {}
local function buildGear(main, y)
    local f = CreateFrame("Frame", nil, main)
    f:SetPoint("TOPLEFT", 0, y)
    f:SetSize(L.W, L.GEAR)
    local size, gap = 62, 5
    local left = (L.W - (6 * size + 5 * gap)) / 2
    for slot = 1, #D.SLOTS do
        local col, row = (slot - 1) % 6, floor((slot - 1) / 6)
        local b = UI.IconButton(f, size)
        b:SetPoint("TOPLEFT", left + col * (size + gap), -3 - row * (size + gap))
        b.slotName = UI.Text(b, 11, "", "ARTWORK", UI.C.dim)
        b.slotName:SetPoint("CENTER")
        b.slotName:SetText(D.SLOTS[slot].name)
        b.slot = slot
        UI.Tooltip(b, function(tip, self)
            local item = ns.db.gear[self.slot]
            if item then
                UI.ItemTip(tip, item)
                local gold, xp = ns.Gear:SellValue(item)
                tip:AddLine(" ")
                tip:AddLine("판매 시 골드 " .. U.Num(gold) .. ", 경험치 " .. U.Num(xp), 0.6, 0.6, 0.6)
            else
                UI.TipTitle(tip, D.SLOTS[self.slot].name)
                UI.TipLine(tip, "비어 있음 - 상자를 열어 장비를 얻으세요.")
            end
        end)
        gearButtons[slot] = b
    end
end

UI.Section("gear", function()
    for slot, b in ipairs(gearButtons) do
        local item = ns.db.gear[slot]
        if item then
            b:SetIconTexture(D.ItemIcon(item.s, item.q))
            b:SetQuality(item.q)
            b.level:SetText(item.l)
            b.slotName:Hide()
        else
            b:SetIconTexture(nil)
            b:SetQuality(nil)
            b.level:SetText("")
            b.slotName:Show()
        end
    end
end)

-- ---------------------------------------------------------------- 보물 상자
local chest = {}
local CHEST_ICONS = { "INV_Box_01", "INV_Box_02", "INV_Box_03", "INV_Box_04" }

local function buildChest(main, y)
    local f = CreateFrame("Frame", nil, main)
    f:SetPoint("TOPLEFT", 0, y)
    f:SetSize(L.W, L.CHEST)
    f.bg = UI.Tex(f, "BACKGROUND", 0.08, 0.07, 0.05, 1)
    f.bg:SetAllPoints()

    chest.open = UI.IconButton(f, 74, function()
        local item, reason = ns.Gear:Open()
        if item then
            ns:Sound(SOUNDKIT.IG_BACKPACK_OPEN)
            UI.ShowGearPopup()
        elseif reason == "pending" then
            UI.ShowGearPopup()
        else
            UI.Toast("열쇠가 부족합니다. 몬스터를 처치하거나 방치 보상을 받아 보세요.")
        end
    end)
    chest.open:SetPoint("TOP", 0, -4)
    chest.open:SetQuality(6)
    UI.Tooltip(chest.open, function(tip)
        UI.TipTitle(tip, "보물 상자 열기")
        UI.TipLine(tip, "열쇠 1개로 무작위 장비 하나를 얻습니다.")
        UI.TipLine(tip, "상자 레벨이 높을수록 좋은 등급이 나옵니다.")
    end)
    chest.keys = UI.Text(f, 13, "OUTLINE", "OVERLAY")
    chest.keys:SetPoint("TOP", chest.open, "BOTTOM", 0, -4)
    chest.keys:SetJustifyH("CENTER")

    chest.level = UI.Button(f, 132, 38, "", function() UI.ShowChestUpgrade() end)
    chest.level:SetPoint("LEFT", 12, 12)
    chest.levelSub = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
    chest.levelSub:SetPoint("TOP", chest.level, "BOTTOM", 0, -4)
    chest.levelSub:SetJustifyH("CENTER")

    chest.auto = UI.Button(f, 132, 38, "", function()
        if not ns.Gear:AutoUnlocked() then
            UI.Toast("자동 열기는 영웅 레벨 " .. C.AUTO_UNLOCK_LEVEL .. "부터 사용할 수 있습니다.")
            return
        end
        ns.Gear:SetAuto(not ns.db.chest.auto.on)
    end)
    chest.auto:SetPoint("RIGHT", -12, 12)
    chest.autoSet = UI.Button(f, 132, 20, "자동 열기 설정", function() UI.ShowAutoSettings() end, "flat")
    chest.autoSet:SetPoint("TOP", chest.auto, "BOTTOM", 0, -4)
end

UI.Section("chest", function()
    local db = ns.db
    local c = db.chest
    chest.open:SetIconTexture(I .. CHEST_ICONS[math.min(4, floor((c.level - 1) / 8) + 1)])
    chest.open.mark:SetText(db.pending and "|cffffd100!|r" or "")
    chest.keys:SetText(UI.CurText("key", db.cur.key))
    chest.level:SetLabel("상자 Lv." .. c.level)
    local remain = ns.Gear:UpgradeRemaining()
    if remain then
        chest.levelSub:SetText("강화 중 " .. U.Time(remain))
    elseif c.level >= C.CHEST_MAX then
        chest.levelSub:SetText("최고 레벨")
    else
        local cost = ns.Gear:UpgradeInfo()
        if ns:Has("gold", cost) then
            chest.levelSub:SetText("|cff59e659강화 가능|r")
        else
            chest.levelSub:SetText("강화 비용 " .. U.Num(cost))
        end
    end
    if not ns.Gear:AutoUnlocked() then
        chest.auto:SetLabel("자동 열기 (Lv." .. C.AUTO_UNLOCK_LEVEL .. ")")
        chest.auto:SetStyle(UI.C.panel2, UI.C.panel3)
    elseif c.auto.on then
        chest.auto:SetLabel("자동 열기: 켜짐")
        chest.auto:SetStyle(UI.C.green, UI.C.greenHot)
    else
        chest.auto:SetLabel("자동 열기: 꺼짐")
        chest.auto:SetStyle(UI.C.btn, UI.C.btnHot)
    end
end)

-- ---------------------------------------------------------------- 하단 탭
local NAV = {
    { key = "hero", label = "영웅", icon = "INV_Helmet_25" },
    { key = "skill", label = "주문", icon = "INV_Misc_Book_09" },
    { key = "pet", label = "동료", icon = "Ability_Hunter_BeastCall" },
    { key = "mount", label = "탈것", icon = "Ability_Mount_RidingHorse" },
    { key = "relic", label = "유물", icon = "INV_Sword_39" },
    { key = "challenge", label = "도전", icon = "INV_Banner_03" },
    { key = "research", label = "연구", icon = "Trade_Engineering" },
    { key = "shop", label = "상점", icon = "INV_Misc_Bag_10" },
}
local navButtons = {}

local function buildNav(main)
    local f = CreateFrame("Frame", nil, main)
    f:SetPoint("BOTTOMLEFT")
    f:SetPoint("BOTTOMRIGHT")
    f:SetHeight(L.NAV)
    f.bg = UI.Tex(f, "BACKGROUND", 0.13, 0.10, 0.05, 1)
    f.bg:SetAllPoints()
    local w = L.W / #NAV
    for i, tab in ipairs(NAV) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(w - 2, L.NAV - 4)
        b:SetPoint("LEFT", (i - 1) * w + 1, 0)
        b.bg = UI.Tex(b, "BACKGROUND", 0.2, 0.16, 0.08, 1)
        b.bg:SetAllPoints()
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(24, 24)
        b.icon:SetPoint("TOP", 0, -3)
        UI.SetIcon(b.icon, I .. tab.icon)
        b.label = UI.Text(b, 11, "OUTLINE", "OVERLAY")
        b.label:SetPoint("BOTTOM", 0, 3)
        b.label:SetJustifyH("CENTER")
        b.label:SetText(tab.label)
        b.hl = UI.Tex(b, "HIGHLIGHT", 1, 1, 1, 0.1)
        b.hl:SetAllPoints()
        b:SetScript("OnClick", function()
            ns:Sound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
            UI.OpenPanel(tab.key)
        end)
        navButtons[tab.key] = b
    end
end

UI.Section("nav", function()
    for key, b in pairs(navButtons) do
        if UI.activePanel == key then
            b.bg:SetColorTexture(0.45, 0.34, 0.10, 1)
            b.label:SetTextColor(1, 0.9, 0.5, 1)
        else
            b.bg:SetColorTexture(0.2, 0.16, 0.08, 1)
            b.label:SetTextColor(0.93, 0.93, 0.93, 1)
        end
    end
end)

-- ---------------------------------------------------------------- 창 만들기
local function buildMain()
    local main = CreateFrame("Frame", "AzerothIdleFrame", UIParent)
    UI.main = main
    main:SetSize(L.W, L.H)
    main:SetFrameStrata("MEDIUM")
    main:SetToplevel(true)
    main:SetMovable(true)
    main:EnableMouse(true)
    main:SetClampedToScreen(true)
    local pos = ns.db.settings.pos
    if pos and pos[1] then
        main:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
    else
        main:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    main:SetScale(ns.db.settings.scale or 1)
    main.bg = UI.Tex(main, "BACKGROUND", UI.C.bg[1], UI.C.bg[2], UI.C.bg[3], 1)
    main.bg:SetAllPoints()
    main.border = UI.Border(main, UI.C.border[1], UI.C.border[2], UI.C.border[3], 1, 2, "OVERLAY")

    buildHeader(main)
    buildTop(main)
    buildSceneHUD(main)
    local y = -(L.HEADER + L.TOP + L.SCENE)
    buildQuest(main, y)
    y = y - L.QUEST
    buildStats(main, y)
    y = y - L.STATS
    buildGear(main, y)
    y = y - L.GEAR
    buildChest(main, y)
    buildNav(main)

    -- 패널 영역 (퀘스트 줄 ~ 상자 영역을 덮는다)
    local host = CreateFrame("Frame", nil, main)
    host:SetPoint("TOPLEFT", 0, -(L.HEADER + L.TOP + L.SCENE))
    host:SetSize(L.W, L.PANEL)
    host:SetFrameLevel(main:GetFrameLevel() + 10)
    host:EnableMouse(true)
    host.bg = UI.Tex(host, "BACKGROUND", UI.C.panel[1], UI.C.panel[2], UI.C.panel[3], 1)
    host.bg:SetAllPoints()
    host.bar = UI.Tex(host, "BORDER", 0.18, 0.14, 0.07, 1)
    host.bar:SetPoint("TOPLEFT")
    host.bar:SetPoint("TOPRIGHT")
    host.bar:SetHeight(24)
    host.title = UI.Text(host, 13, "OUTLINE", "OVERLAY", UI.C.gold)
    host.title:SetPoint("TOPLEFT", 10, -5)
    local close = UI.Button(host, 44, 20, "닫기", function() UI.ClosePanel() end, "flat")
    close:SetPoint("TOPRIGHT", -3, -2)
    host:Hide()
    UI.panelHost = host

    buildToasts(main)

    local timer = 0
    local slow = 0
    main:SetScript("OnUpdate", function(_, dt)
        updateToasts(dt)
        timer = timer + dt
        if timer >= 0.12 then
            timer = 0
            flush()
            updateCooldowns()
        end
        slow = slow + dt
        if slow >= 1 then
            slow = 0
            UI.Mark("chest")
            local _, minutes = ns.Offline:Pending()
            hud.afkText:SetText(U.Time(minutes * 60))
            if UI.activePanel and panels[UI.activePanel].tick then
                panels[UI.activePanel].tick(panels[UI.activePanel].frame)
            end
            if UI.TickPopups then UI.TickPopups() end
        end
    end)
    main:SetScript("OnShow", function()
        ns:Sound(SOUNDKIT.IG_MAINMENU_OPEN)
        UI.MarkAll()
        flush()
        if ns.db.pending then
            UI.ShowGearPopup()
        elseif not UI.greeted then
            -- 접속 후 처음 열 때: 쌓인 방치 보상 또는 첫 안내
            local _, minutes = ns.Offline:Pending()
            if minutes >= 5 then
                UI.ShowOffline()
            elseif ns.db.stats.chestOpened == 0 then
                UI.Toast("아래의 보물 상자를 눌러 첫 장비를 얻어 보세요!")
            end
        end
        UI.greeted = true
    end)
    main:SetScript("OnHide", function()
        ns:Sound(SOUNDKIT.IG_MAINMENU_CLOSE)
    end)

    table.insert(UISpecialFrames, "AzerothIdleFrame")
    main:Hide()
end

function UI.Toggle()
    if not UI.main then return end
    if UI.main:IsShown() then
        UI.main:Hide()
    else
        UI.main:Show()
    end
end

function UI.SetScale(scale)
    scale = U.Clamp(scale, 0.6, 1.5)
    ns.db.settings.scale = scale
    if UI.main then UI.main:SetScale(scale) end
end

-- ---------------------------------------------------------------- 이벤트 -> 갱신 표시
ns:On("CURRENCY", function() UI.Mark("top") UI.Mark("chest") end)
ns:On("STATS", function() UI.Mark("stats") UI.Mark("top") end)
ns:On("XP", function() UI.Mark("top") end)
ns:On("LEVEL_UP", function() UI.Mark("top") UI.Mark("chest") ns:Sound(SOUNDKIT.IG_QUEST_LIST_COMPLETE) end)
ns:On("ADVANCE", function() UI.Mark("top") UI.Mark("skills") end)
ns:On("ITEM_EQUIPPED", function() UI.Mark("gear") end)
ns:On("PENDING_CLEARED", function() UI.Mark("chest") end)
ns:On("AUTO_CHANGED", function() UI.Mark("chest") end)
ns:On("CHEST_UPGRADE", function() UI.Mark("chest") end)
ns:On("CHEST_LEVEL", function(level)
    UI.Mark("chest")
    UI.Toast("|cffffd100보물 상자가 " .. level .. "레벨이 되었습니다!|r")
end)
ns:On("STAGE_PROGRESS", function() UI.Mark("stage") end)
ns:On("STAGE_CHANGED", function() UI.Mark("stage") end)
ns:On("B_START", function() UI.Mark("stage") end)
ns:On("B_LOADOUT", function() UI.Mark("skills") end)
ns:On("QUEST", function() UI.Mark("quest") end)
ns:On("QUEST_PROGRESS", function() UI.Mark("quest") end)

-- ---------------------------------------------------------------- 시작 / 명령어
ns:RegisterInit(function()
    buildMain()
    UI.MarkAll()
end)

SLASH_AZEROTHIDLE1 = "/azi"
SLASH_AZEROTHIDLE2 = "/azerothidle"
SLASH_AZEROTHIDLE3 = "/아제"
SLASH_AZEROTHIDLE4 = "/아제로스"
SlashCmdList["AZEROTHIDLE"] = function(msg)
    msg = (msg or ""):lower()
    local scale = msg:match("^scale%s+([%d%.]+)") or msg:match("^크기%s+([%d%.]+)")
    if scale then
        UI.SetScale(tonumber(scale) or 1)
        ns:Print("창 크기 배율: " .. ns.db.settings.scale)
    elseif msg == "reset pos" or msg == "위치" then
        ns.db.settings.pos = nil
        if UI.main then
            UI.main:ClearAllPoints()
            UI.main:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        end
    else
        UI.Toggle()
    end
end

-- 애드온 목록 버튼(미니맵 옆 애드온 칸)에서 호출
function AzerothIdle_OnAddonCompartmentClick()
    UI.Toggle()
end
