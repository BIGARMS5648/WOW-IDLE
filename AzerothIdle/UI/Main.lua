-- 메인 화면 (세로형 창)
--   머리줄 / 영웅 정보·재화 / 전투 화면 / 퀘스트 / 능력치 / 장비 칸 / 보물 상자 / 하단 탭
local _, ns = ...
local U, D, C, F, A = ns.U, ns.Data, ns.C, ns.F, ns.Assets
local UI = ns.UI
local Scene = UI.Scene
local Battle = ns.Battle

local floor = math.floor

-- 화면 배치 치수
local L = { W = 440, HEADER = 30, TOP = 48, SCENE = 252, QUEST = 32, STATS = 38, GEAR = 138, CHEST = 106, NAV = 50, EDGE = 6 }
L.H = L.HEADER + L.TOP + L.SCENE + L.QUEST + L.STATS + L.GEAR + L.CHEST + L.NAV + 6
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
        f:SetPoint("TOPLEFT", 10, -34)
        f:SetSize(L.W - 2 * L.EDGE - 20, L.PANEL - 44)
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
        f:SetSize(L.W - 60, 22)
        f:SetPoint("TOP", parent, "TOP", 0, -(L.HEADER + L.TOP + 96 + (i - 1) * 24))
        f:SetFrameLevel(parent:GetFrameLevel() + 40)
        f.bg = UI.Tex(f, "BACKGROUND", 0.10, 0.06, 0.04, 0.82)
        f.bg:SetAllPoints()
        f.text = UI.Text(f, 12, "", "OVERLAY")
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
    UI.Toast((title and ("|cffffd64a" .. title .. "|r  ") or "") .. UI.RewardText(reward))
    ns:Sound(SOUNDKIT.LOOT_WINDOW_COIN_SOUND)
end)

-- ---------------------------------------------------------------- 머리줄
local function buildHeader(main)
    local header = CreateFrame("Frame", nil, main)
    header:SetPoint("TOPLEFT", 4, -3)
    header:SetPoint("TOPRIGHT", -4, -3)
    header:SetHeight(L.HEADER)
    header.skin = UI.NineSlice(header, "panel_light", 9)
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
    local title = UI.Text(header, 15, "", "OVERLAY", UI.C.ink)
    title:SetPoint("LEFT", 12, 0)
    title:SetText("아제로스 키우기")

    local close = UI.Button(header, 26, 22, "X", function() main:Hide() end, "red")
    close:SetPoint("RIGHT", -5, 0)
    local gear = UI.Button(header, 46, 22, "설정", function() UI.ShowSettings() end)
    gear:SetPoint("RIGHT", close, "LEFT", -3, 0)
    local quest = UI.Button(header, 46, 22, "임무", function() UI.ShowQuests() end)
    quest:SetPoint("RIGHT", gear, "LEFT", -3, 0)
    quest.dot = UI.Tex(quest, "OVERLAY", 1, 0.25, 0.2, 1)
    quest.dot:SetSize(7, 7)
    quest.dot:SetPoint("TOPRIGHT", -1, -1)
    UI.questButton = quest
end

-- ---------------------------------------------------------------- 영웅 정보 / 재화
local top = {}
local function pill(parent, w)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w, 20)
    f.bg = UI.Tex(f, "BACKGROUND", 0.09, 0.06, 0.04, 0.9)
    f.bg:SetAllPoints()
    f.border = UI.Border(f, UI.C.border[1], UI.C.border[2], UI.C.border[3], 1)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetSize(24, 24)
    f.icon:SetPoint("LEFT", -4, 0)
    f.text = UI.Text(f, 12, "", "OVERLAY")
    f.text:SetPoint("RIGHT", -6, 0)
    f.text:SetJustifyH("RIGHT")
    return f
end

local function buildTop(main)
    local f = CreateFrame("Frame", nil, main)
    f:SetPoint("TOPLEFT", L.EDGE, -(L.HEADER + 3))
    f:SetSize(L.W - 2 * L.EDGE, L.TOP)

    top.class = UI.IconButton(f, 40, function() UI.OpenPanel("hero") end)
    top.class:SetPoint("LEFT", 2, 0)
    UI.Tooltip(top.class, function(tip)
        local class = D.CLASSES[ns.db.hero.class]
        UI.TipTitle(tip, class.name)
        UI.TipLine(tip, "클릭하면 영웅 정보를 엽니다.")
    end)

    top.level = UI.Text(f, 13, "", "OVERLAY", UI.C.gold)
    top.level:SetPoint("TOPLEFT", top.class, "TOPRIGHT", 6, -3)
    -- 플레이어 이름에는 묶음 글꼴에 없는 글자가 있을 수 있어 게임 기본 글꼴을 쓴다
    top.name = UI.Text(f, 13, "", "OVERLAY")
    top.name:SetFont(STANDARD_TEXT_FONT, 12, "")
    top.name:SetPoint("LEFT", top.level, "RIGHT", 5, 0)
    top.xp = UI.Bar(f, 150, 12, 0.38, 0.62, 0.95)
    top.xp:SetPoint("BOTTOMLEFT", top.class, "BOTTOMRIGHT", 6, 3)

    top.power = UI.Text(f, 13, "", "OVERLAY")
    top.power:SetPoint("TOPRIGHT", -6, -5)
    top.power:SetJustifyH("RIGHT")

    -- 재화 (마우스를 올리면 전체 재화 목록)
    top.gem = pill(f, 84)
    top.gem:SetPoint("BOTTOMRIGHT", -4, 4)
    UI.SetIcon(top.gem.icon, "I_Diamond")
    top.gold = pill(f, 92)
    top.gold:SetPoint("RIGHT", top.gem, "LEFT", -10, 0)
    UI.SetIcon(top.gold.icon, "I_GoldCoin")
    local hover = CreateFrame("Frame", nil, f)
    hover:SetPoint("TOPLEFT", top.gold, "TOPLEFT", -6, 2)
    hover:SetPoint("BOTTOMRIGHT", top.gem, "BOTTOMRIGHT", 0, -2)
    hover:SetSize(190, 24)
    hover:EnableMouse(true)
    UI.Tooltip(hover, function(tip)
        UI.TipTitle(tip, "보유 재화")
        for _, kind in ipairs(D.CURRENCY_ORDER) do
            tip:AddDoubleLine(UI.IconText(D.CURRENCY[kind].icon, 14) .. " " .. D.CURRENCY[kind].name, U.Num(ns.db.cur[kind] or 0),
                0.96, 0.92, 0.83, 1, 1, 1)
        end
    end, "ANCHOR_LEFT")
end

UI.Section("top", function()
    local db = ns.db
    local class = D.CLASSES[db.hero.class]
    top.class:SetIconTexture(class.icon)
    top.class:SetQuality(math.min(10, 2 + db.hero.rank))
    local name = UnitName("player") or "용사"
    top.level:SetText("Lv." .. db.hero.level)
    top.name:SetText(name)
    local need = F.XPNeed(db.hero.level)
    top.xp:SetValue(db.hero.xp / need)
    top.xp.text:SetText(string.format("%.1f%%", db.hero.xp / need * 100))
    top.power:SetText("전투력 |cffffd64a" .. U.Num(ns.stats.power) .. "|r")
    top.gold.text:SetText(U.Num(db.cur.gold))
    top.gem.text:SetText(U.Num(db.cur.gem))
end)

-- ---------------------------------------------------------------- 전투 화면 위 표시 (HUD)
local hud = { skills = {} }
local function buildSceneHUD(main)
    local scene = Scene:Build(main, L.W - 2 * L.EDGE, L.SCENE)
    scene:SetPoint("TOPLEFT", L.EDGE, -(L.HEADER + L.TOP + 3))
    local ov = Scene.overlay

    hud.plate = UI.Tex(ov, "BACKGROUND", 0.06, 0.04, 0.02, 0.6)
    hud.plate:SetPoint("TOPLEFT", 5, -5)
    hud.plate:SetSize(160, 40)
    hud.prev = UI.Button(ov, 22, 20, "<", function() ns.Stage:Goto(ns.db.stage.cur - 1) end)
    hud.prev:SetPoint("TOPLEFT", 8, -8)
    hud.prev.tip = function(tip) UI.TipLine(tip, "이전 스테이지로 이동") end
    hud.next = UI.Button(ov, 22, 20, ">", function() ns.Stage:Goto(ns.db.stage.cur + 1) end)
    hud.next:SetPoint("TOPLEFT", 140, -8)
    hud.next.tip = function(tip) UI.TipLine(tip, "돌파한 다음 스테이지로 이동") end
    hud.stage = UI.Text(ov, 13, "", "OVERLAY")
    hud.stage:SetPoint("TOP", ov, "TOPLEFT", 85, -11)
    hud.stage:SetJustifyH("CENTER")
    hud.wave = UI.Text(ov, 11, "", "OVERLAY", UI.C.dim)
    hud.wave:SetPoint("TOPLEFT", 12, -30)

    hud.boss = UI.Button(ov, 84, 26, "보스 도전", function()
        if ns.Challenge:InSpecial() then
            ns.Challenge:Leave()
        else
            ns.Stage:ChallengeBoss()
        end
    end, "red")
    hud.boss:SetPoint("TOPRIGHT", -6, -6)
    UI.SetFontSize(hud.boss.label, 13)
    hud.auto = UI.Check(ov, "자동 도전", function() return ns.db.stage.auto end, function(v) ns.Stage:SetAuto(v) end)
    hud.auto:SetPoint("TOPRIGHT", -72, -36)

    -- 방치 보상
    hud.afk = UI.IconButton(ov, 36, function() UI.ShowOffline() end)
    hud.afk:SetPoint("TOPLEFT", 6, -50)
    hud.afk:SetIconTexture("I_Chest01")
    hud.afkText = UI.Text(ov, 10, "OUTLINE", "OVERLAY", UI.C.gold)
    hud.afkText:SetPoint("TOP", hud.afk, "BOTTOM", 0, -1)
    hud.afkText:SetJustifyH("CENTER")
    UI.Tooltip(hud.afk, function(tip)
        UI.TipTitle(tip, "방치 보상")
        UI.TipLine(tip, "시간이 지나면 보상이 쌓입니다. (최대 " .. floor(C.OFFLINE_CAP_MIN / 60) .. "시간)")
    end)

    -- 배속
    hud.speed = UI.Button(ov, 36, 22, "x1", function()
        local s = ns.db.settings
        local maxSpeed = ns.Stage:MaxSpeed()
        s.speed = s.speed % maxSpeed + 1
        UI.Mark("stage")
    end, "flat")
    hud.speed:SetPoint("TOPRIGHT", -6, -60)
    hud.speed.tip = function(tip)
        UI.TipTitle(tip, "전투 배속")
        UI.TipLine(tip, string.format("x2: 스테이지 %d, x3: 스테이지 %d 도달 시 해금", C.SPEED_UNLOCK[2], C.SPEED_UNLOCK[3]))
    end

    -- 주문 막대
    for i = 1, C.SKILL_SLOTS + 1 do
        local b = UI.IconButton(ov, 32, function() UI.OpenPanel("skill") end)
        b:SetPoint("BOTTOM", ov, "BOTTOM", (i - (C.SKILL_SLOTS + 2) / 2) * 35, 4)
        b.cd = UI.Tex(b, "OVERLAY", 0, 0, 0, 0.66)
        b.cd:SetPoint("BOTTOMLEFT", 3, 3)
        b.cd:SetPoint("BOTTOMRIGHT", -3, 3)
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
            hud.wave:SetText("|cff73f266보스 도전 가능|r")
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
            b:SetIconTexture(skill.def.icon)
            b:SetQuality(skill.def.r and D.RARITY[skill.def.r].q or 7)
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
    b:SetPoint("TOPLEFT", L.EDGE, y - 2)
    b:SetSize(L.W - 2 * L.EDGE, L.QUEST - 2)
    b.skin = UI.NineSlice(b, "panel_light", 9)
    b.glow = UI.Tex(b, "BORDER", 1.0, 0.80, 0.20, 0.35)
    b.glow:SetPoint("TOPLEFT", 5, -5)
    b.glow:SetPoint("BOTTOMRIGHT", -5, 5)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(24, 24)
    b.icon:SetPoint("LEFT", 6, 0)
    UI.SetIcon(b.icon, "I_Scroll02")
    b.text = UI.Text(b, 13, "", "OVERLAY", UI.C.ink)
    b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
    b.reward = UI.Text(b, 12, "", "OVERLAY", UI.C.ink)
    b.reward:SetPoint("RIGHT", -10, 0)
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
        b.text:SetText(info.text .. "  |cff1f7a12완료! 눌러서 보상 받기|r")
        b.glow:Show()
    else
        b.text:SetText(string.format("%s  |cff8a6a45(%s/%s)|r", info.text, U.Num(info.value), U.Num(info.target)))
        b.glow:Hide()
    end
    b.reward:SetText(UI.RewardText(info.reward))
    UI.questButton.dot:SetShown(ns.Quests:HasClaimable())
end)

-- ---------------------------------------------------------------- 능력치 줄
local statCells = {}
local STAT_ICON = { atk = "W_Sword001", hp = "P_Red01", def = "E_Metal04", aspd = "S_Wind07" }
local function buildStats(main, y)
    local f = CreateFrame("Frame", nil, main)
    f:SetPoint("TOPLEFT", L.EDGE, y)
    f:SetSize(L.W - 2 * L.EDGE, L.STATS)
    local keys = { "atk", "hp", "def", "aspd" }
    local cw = (L.W - 2 * L.EDGE - 60) / 4
    for i, key in ipairs(keys) do
        local icon = f:CreateTexture(nil, "ARTWORK")
        icon:SetSize(24, 24)
        icon:SetPoint("LEFT", 4 + (i - 1) * cw, 0)
        UI.SetIcon(icon, STAT_ICON[key])
        local label = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
        label:SetPoint("TOPLEFT", 30 + (i - 1) * cw, -5)
        label:SetText(D.STAT[key].name)
        local value = UI.Text(f, 13, "", "OVERLAY")
        value:SetPoint("TOPLEFT", 30 + (i - 1) * cw, -18)
        statCells[key] = value
    end
    local more = UI.Button(f, 48, 26, "상세", function() UI.OpenPanel("hero") end)
    more:SetPoint("RIGHT", -4, 0)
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
        b.slotName = UI.Text(b, 12, "", "ARTWORK", UI.C.dim)
        b.slotName:SetPoint("CENTER")
        b.slotName:SetText(D.SLOTS[slot].name)
        b.slot = slot
        UI.Tooltip(b, function(tip, self)
            local item = ns.db.gear[self.slot]
            if item then
                UI.ItemTip(tip, item)
                local gold, xp = ns.Gear:SellValue(item)
                tip:AddLine(" ")
                tip:AddLine("판매 시 골드 " .. U.Num(gold) .. ", 경험치 " .. U.Num(xp), 0.8, 0.73, 0.59)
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

-- 상자 스프라이트: 닫힘 -> 열리는 동작 -> 열림
local function setChestFrame(index)
    chest.sprite:SetTexCoord(UI.FrameCoords(A.SPRITES.chest, index))
end

local function playChest()
    chest.animTime = 0
end

local function updateChest(dt)
    if not chest.animTime then return end
    local def = A.SPRITES.chest
    chest.animTime = chest.animTime + dt
    local open = def.anims.open
    local n = floor(chest.animTime * open[3])
    if n < open[2] then
        setChestFrame(open[1] + n)
    elseif chest.animTime < 1.1 then
        setChestFrame(def.anims.opened[1])
    else
        chest.animTime = nil
        setChestFrame(def.anims.idle[1])
    end
end

local function buildChest(main, y)
    local f = CreateFrame("Frame", nil, main)
    f:SetPoint("TOPLEFT", L.EDGE, y)
    f:SetSize(L.W - 2 * L.EDGE, L.CHEST - 4)
    f.skin = UI.NineSlice(f, "panel_light", 10)

    local def = A.SPRITES.chest
    local scale = 3
    chest.open = CreateFrame("Button", nil, f)
    chest.open:SetSize(110, 76)
    chest.open:SetPoint("TOP", 0, -2)
    chest.glow = chest.open:CreateTexture(nil, "BACKGROUND")
    UI.SetPart(chest.glow, "glow")
    chest.glow:SetVertexColor(1, 0.80, 0.25, 0.75)
    chest.glow:SetSize(124, 96)
    chest.glow:SetPoint("CENTER", 0, -4)
    chest.sprite = chest.open:CreateTexture(nil, "ARTWORK")
    chest.sprite:SetTexture(UI.TexPath(def.tex), nil, nil, "NEAREST")
    chest.sprite:SetSize(def.cw * scale, def.ch * scale)
    chest.sprite:SetPoint("BOTTOM", 0, 2)
    setChestFrame(def.anims.idle[1])
    chest.mark = UI.Text(chest.open, 20, "OUTLINE", "OVERLAY", UI.C.gold)
    chest.mark:SetPoint("TOPRIGHT", -8, -2)
    chest.open:SetScript("OnClick", function()
        local item, reason = ns.Gear:Open()
        if item then
            ns:Sound(SOUNDKIT.IG_BACKPACK_OPEN)
            playChest()
            UI.ShowGearPopup()
        elseif reason == "pending" then
            UI.ShowGearPopup()
        else
            UI.Toast("열쇠가 부족합니다. 몬스터를 처치하거나 방치 보상을 받아 보세요.")
        end
    end)
    chest.open:SetScript("OnMouseDown", function() chest.sprite:SetPoint("BOTTOM", 0, 0) end)
    chest.open:SetScript("OnMouseUp", function() chest.sprite:SetPoint("BOTTOM", 0, 2) end)
    UI.Tooltip(chest.open, function(tip)
        UI.TipTitle(tip, "보물 상자 열기")
        UI.TipLine(tip, "열쇠 1개로 무작위 장비 하나를 얻습니다.")
        UI.TipLine(tip, "상자 레벨이 높을수록 좋은 등급이 나옵니다.")
    end)
    chest.keys = UI.Text(f, 14, "", "OVERLAY", UI.C.ink)
    chest.keys:SetPoint("BOTTOM", 0, 5)
    chest.keys:SetJustifyH("CENTER")

    chest.level = UI.Button(f, 128, 40, "", function() UI.ShowChestUpgrade() end)
    chest.level:SetPoint("TOPLEFT", 12, -14)
    UI.SetFontSize(chest.level.label, 15)
    chest.levelSub = UI.Text(f, 11, "", "OVERLAY", UI.C.inkDim)
    chest.levelSub:SetPoint("TOP", chest.level, "BOTTOM", 0, -5)
    chest.levelSub:SetJustifyH("CENTER")

    chest.auto = UI.Button(f, 128, 40, "", function()
        if not ns.Gear:AutoUnlocked() then
            UI.Toast("자동 열기는 영웅 레벨 " .. C.AUTO_UNLOCK_LEVEL .. "부터 사용할 수 있습니다.")
            return
        end
        ns.Gear:SetAuto(not ns.db.chest.auto.on)
    end)
    chest.auto:SetPoint("TOPRIGHT", -12, -14)
    UI.SetFontSize(chest.auto.label, 13)
    chest.autoSet = UI.Button(f, 128, 22, "자동 열기 설정", function() UI.ShowAutoSettings() end, "flat")
    chest.autoSet:SetPoint("TOP", chest.auto, "BOTTOM", 0, -4)
    UI.SetFontSize(chest.autoSet.label, 11)
end

UI.Section("chest", function()
    local db = ns.db
    local c = db.chest
    chest.mark:SetText(db.pending and "!" or "")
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
            chest.levelSub:SetText("|cff1f7a12강화 가능|r")
        else
            chest.levelSub:SetText("강화 비용 " .. U.Num(cost))
        end
    end
    if not ns.Gear:AutoUnlocked() then
        chest.auto:SetLabel("자동 열기 (Lv." .. C.AUTO_UNLOCK_LEVEL .. ")")
        chest.auto:SetStyle("flat")
    elseif c.auto.on then
        chest.auto:SetLabel("자동 열기: 켜짐")
        chest.auto:SetStyle("green")
    else
        chest.auto:SetLabel("자동 열기: 꺼짐")
        chest.auto:SetStyle("brown")
    end
end)

ns:On("CHEST_OPENED", function()
    if UI.main and UI.main:IsShown() and chest.sprite then playChest() end
end)

-- ---------------------------------------------------------------- 하단 탭
local NAV = {
    { key = "hero", label = "영웅", icon = "C_Elm03" },
    { key = "skill", label = "주문", icon = "W_Book03" },
    { key = "pet", label = "동료", icon = "spr_dog_retriever" },
    { key = "mount", label = "탈것", icon = "spr_worm" },
    { key = "relic", label = "유물", icon = "Ac_Medal04" },
    { key = "challenge", label = "도전", icon = "S_Sword09" },
    { key = "research", label = "연구", icon = "I_Map" },
    { key = "shop", label = "상점", icon = "I_GoldBar" },
}
local navButtons = {}

local function buildNav(main)
    local f = CreateFrame("Frame", nil, main)
    f:SetPoint("BOTTOMLEFT", L.EDGE, 5)
    f:SetSize(L.W - 2 * L.EDGE, L.NAV)
    local w = (L.W - 2 * L.EDGE) / #NAV
    for i, tab in ipairs(NAV) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(w - 1, L.NAV - 2)
        b:SetPoint("LEFT", (i - 1) * w, 0)
        b.skin = UI.NineSlice(b, "panel_dark", 8)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(28, 28)
        b.icon:SetPoint("TOP", 0, -2)
        UI.SetIcon(b.icon, tab.icon)
        b.label = UI.Text(b, 12, "", "OVERLAY")
        b.label:SetPoint("BOTTOM", 0, 4)
        b.label:SetJustifyH("CENTER")
        b.label:SetText(tab.label)
        b.hl = UI.Tex(b, "HIGHLIGHT", 1, 1, 1, 0.12)
        b.hl:SetPoint("TOPLEFT", 3, -3)
        b.hl:SetPoint("BOTTOMRIGHT", -3, 3)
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
            b.skin:SetPart("panel_light")
            b.label:SetTextColor(UI.C.ink[1], UI.C.ink[2], UI.C.ink[3], 1)
            b.label:SetShadowColor(1, 1, 1, 0.25)
        else
            b.skin:SetPart("panel_dark")
            b.label:SetTextColor(UI.C.text[1], UI.C.text[2], UI.C.text[3], 1)
            b.label:SetShadowColor(0.08, 0.04, 0.02, 0.95)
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
    main.skin = UI.NineSlice(main, "panel_dark", 12, "BACKGROUND", -8)
    main.bg = UI.Tex(main, "BACKGROUND", UI.C.bg[1], UI.C.bg[2], UI.C.bg[3], 1, -7)
    main.bg:SetPoint("TOPLEFT", 5, -5)
    main.bg:SetPoint("BOTTOMRIGHT", -5, 5)

    buildHeader(main)
    buildTop(main)
    buildSceneHUD(main)
    local y = -(L.HEADER + L.TOP + L.SCENE + 3)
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
    host:SetPoint("TOPLEFT", L.EDGE, -(L.HEADER + L.TOP + L.SCENE + 4))
    host:SetSize(L.W - 2 * L.EDGE, L.PANEL - 2)
    host:SetFrameLevel(main:GetFrameLevel() + 10)
    host:EnableMouse(true)
    host.skin = UI.NineSlice(host, "panel_dark", 10)
    host.bg = UI.Tex(host, "BORDER", UI.C.bg[1], UI.C.bg[2], UI.C.bg[3], 0.96)
    host.bg:SetPoint("TOPLEFT", 5, -28)
    host.bg:SetPoint("BOTTOMRIGHT", -5, 5)
    host.title = UI.Text(host, 14, "", "OVERLAY")
    host.title:SetPoint("TOPLEFT", 12, -8)
    local close = UI.Button(host, 46, 20, "닫기", function() UI.ClosePanel() end)
    close:SetPoint("TOPRIGHT", -6, -5)
    host:Hide()
    UI.panelHost = host

    buildToasts(main)

    local timer = 0
    local slow = 0
    main:SetScript("OnUpdate", function(_, dt)
        updateToasts(dt)
        updateChest(dt)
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
        UI.GetTip():Hide()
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
    UI.Toast("|cffffd64a보물 상자가 " .. level .. "레벨이 되었습니다!|r")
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
