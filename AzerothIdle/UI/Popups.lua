-- 팝업 창: 장비 비교, 상자 강화, 자동 열기 설정, 방치 보상, 임무/업적, 설정, 뽑기 결과
local _, ns = ...
local U, D, C, F = ns.U, ns.Data, ns.C, ns.F
local UI = ns.UI
local L = UI.L

local floor = math.floor
local popups = {}
local tickers = {}

-- ---------------------------------------------------------------- 팝업 틀
local function hideOthers(key)
    for k, f in pairs(popups) do
        if k ~= key and f:IsShown() then f:Hide() end
    end
end

-- build(frame) 은 처음 열 때 한 번만 실행된다
local function getPopup(key, w, h, title, build, yOffset)
    local f = popups[key]
    if not f then
        f = CreateFrame("Frame", nil, UI.main)
        f:SetSize(w, h)
        f:SetPoint("CENTER", UI.main, "CENTER", 0, yOffset or -40)
        f:SetFrameLevel(UI.main:GetFrameLevel() + 30)
        f:EnableMouse(true)
        f.bg = UI.Tex(f, "BACKGROUND", 0.07, 0.07, 0.09, 0.98)
        f.bg:SetAllPoints()
        f.border = UI.Border(f, UI.C.gold[1] * 0.7, UI.C.gold[2] * 0.7, 0.1, 1, 2)
        f.bar = UI.Tex(f, "BORDER", 0.18, 0.14, 0.07, 1)
        f.bar:SetPoint("TOPLEFT", 2, -2)
        f.bar:SetPoint("TOPRIGHT", -2, -2)
        f.bar:SetHeight(24)
        f.title = UI.Text(f, 13, "OUTLINE", "OVERLAY", UI.C.gold)
        f.title:SetPoint("TOP", 0, -7)
        f.title:SetJustifyH("CENTER")
        f.close = UI.Button(f, 22, 20, "X", function() f:Hide() end, "red")
        f.close:SetPoint("TOPRIGHT", -4, -4)
        f:Hide()
        popups[key] = f
        build(f)
    end
    f.title:SetText(title)
    return f
end

function UI.TickPopups()
    for key, fn in pairs(tickers) do
        local f = popups[key]
        if f and f:IsShown() then fn(f) end
    end
end

function UI.ClosePopups()
    hideOthers(nil)
end

-- ================================================================ 장비 비교
local function buildCard(parent, title)
    local card = UI.Panel(parent, 188, 170, UI.C.panel2)
    card.head = UI.Text(card, 10, "", "OVERLAY", UI.C.dim)
    card.head:SetPoint("TOPLEFT", 8, -6)
    card.head:SetText(title)
    card.icon = UI.IconButton(card, 40)
    card.icon:SetPoint("TOPLEFT", 8, -22)
    card.icon:EnableMouse(false)
    card.name = UI.Text(card, 12, "OUTLINE", "OVERLAY")
    card.name:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 6, -2)
    card.name:SetWidth(126)
    card.name:SetWordWrap(false)
    card.sub = UI.Text(card, 10, "", "OVERLAY", UI.C.dim)
    card.sub:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 6, -20)
    card.lines = {}
    for i = 1, 6 do
        local fs = UI.Text(card, 11, "", "OVERLAY")
        fs:SetPoint("TOPLEFT", 10, -68 - (i - 1) * 16)
        card.lines[i] = fs
    end
    card.empty = UI.Text(card, 12, "", "OVERLAY", UI.C.dim)
    card.empty:SetPoint("CENTER", 0, -10)
    card.empty:SetText("장착한 장비 없음")
    return card
end

local function fillCard(card, item, other)
    if not item then
        card.icon:Hide()
        card.name:SetText("")
        card.sub:SetText("")
        for i = 1, #card.lines do card.lines[i]:SetText("") end
        card.empty:Show()
        card.border:SetColor(UI.C.border[1], UI.C.border[2], UI.C.border[3], 1)
        return
    end
    card.empty:Hide()
    card.icon:Show()
    card.icon:SetIconTexture(D.ItemIcon(item.s, item.q))
    card.icon:SetQuality(item.q)
    card.icon.level:SetText(item.l)
    card.name:SetText(D.QText(item.q, D.ItemName(item)))
    card.sub:SetText(D.QUALITY[item.q].name .. " · " .. D.SLOTS[item.s].name .. " · Lv." .. item.l)
    local r, g, b = D.QColor(item.q)
    card.border:SetColor(r, g, b, 1)
    local n = 0
    local function add(key, value, old)
        n = n + 1
        if n > #card.lines then return end
        local text = D.STAT[key].name .. " |cffffffff" .. D.StatText(key, value) .. "|r"
        if old then
            local diff = value - old
            if diff > 0.005 then
                text = text .. " |cff59e659▲|r"
            elseif diff < -0.005 then
                text = text .. " |cffff5959▼|r"
            end
        end
        card.lines[n]:SetText(text)
        card.lines[n]:SetTextColor(0.75, 0.75, 0.78, 1)
    end
    add("atk", item.atk, other and other.atk)
    add("hp", item.hp, other and other.hp)
    add("def", item.def, other and other.def)
    for i = 1, #item.sub do
        n = n + 1
        if n <= #card.lines then
            card.lines[n]:SetText(D.STAT[item.sub[i][1]].name .. " +" .. D.StatText(item.sub[i][1], item.sub[i][2]))
            card.lines[n]:SetTextColor(0.4, 0.9, 1, 1)
        end
    end
    for i = n + 1, #card.lines do card.lines[i]:SetText("") end
end

function UI.ShowGearPopup()
    local item = ns.db.pending
    if not item or not UI.main:IsShown() then return end
    local f = getPopup("gear", 404, 286, "새 장비 획득", function(f)
        f.close:Hide()
        f.old = buildCard(f, "장착 중")
        f.old:SetPoint("TOPLEFT", 10, -32)
        f.new = buildCard(f, "새 장비")
        f.new:SetPoint("TOPRIGHT", -10, -32)
        f.power = UI.Text(f, 13, "OUTLINE", "OVERLAY")
        f.power:SetPoint("TOP", 0, -210)
        f.power:SetJustifyH("CENTER")
        f.sell = UI.Button(f, 186, 34, "판매", function() ns.Gear:Resolve("sell") end, "red")
        f.sell:SetPoint("BOTTOMLEFT", 10, 10)
        f.equip = UI.Button(f, 186, 34, "장착", function()
            ns:Sound(SOUNDKIT.ITEM_REPAIR)
            ns.Gear:Resolve("equip")
        end, "green")
        f.equip:SetPoint("BOTTOMRIGHT", -10, 10)
    end, -150)
    local old = ns.db.gear[item.s]
    fillCard(f.old, old, item)
    fillCard(f.new, item, old)
    local cur = ns.stats.power
    local new = ns.Gear:PowerWith(item)
    local diff = new - cur
    local pct = cur > 0 and diff / cur * 100 or 0
    if diff >= 0 then
        f.power:SetText(string.format("전투력 |cff59e659▲ %s (+%.1f%%)|r", U.Num(diff), pct))
    else
        f.power:SetText(string.format("전투력 |cffff5959▼ %s (%.1f%%)|r", U.Num(-diff), pct))
    end
    local gold, xp = ns.Gear:SellValue(item)
    f.sell:SetLabel("판매  (골드 " .. U.Num(gold) .. " / 경험치 " .. U.Num(xp) .. ")")
    f.equip:SetLabel(old and "교체 장착" or "장착")
    hideOthers("gear")
    f:Show()
end

ns:On("PENDING_WAIT", function()
    if UI.main and UI.main:IsShown() then
        UI.ShowGearPopup()
        ns:Sound(SOUNDKIT.UI_EPICLOOT_TOAST)
    end
end)
ns:On("PENDING_CLEARED", function()
    if popups.gear then popups.gear:Hide() end
end)

-- ================================================================ 상자 강화
local function refreshChestUpgrade(f)
    local chest = ns.db.chest
    local level = chest.level
    local maxed = level >= C.CHEST_MAX
    f.head:SetText(maxed and ("상자 레벨 " .. level .. " (최고)") or string.format("상자 레벨 %d  →  |cff59e659%d|r", level, level + 1))
    local cur = F.ChestRates(level)
    local nxt = not maxed and F.ChestRates(level + 1) or nil
    for q = 1, 10 do
        local row = f.rows[q]
        row.cur:SetText(cur[q] > 0 and string.format("%.2f%%", cur[q]) or "-")
        if nxt then
            local color = nxt[q] > cur[q] + 0.005 and "|cff59e659" or (nxt[q] < cur[q] - 0.005 and "|cffff8888" or "|cffffffff")
            row.next:SetText(nxt[q] > 0 and (color .. string.format("%.2f%%", nxt[q]) .. "|r") or "-")
        else
            row.next:SetText("")
        end
    end
    local remain = ns.Gear:UpgradeRemaining()
    f.start:Hide(); f.speed:Hide(); f.gem:Hide()
    if maxed then
        f.info:SetText("더 이상 강화할 수 없습니다.")
    elseif remain then
        f.info:SetText("강화 진행 중 · 남은 시간 |cffffd100" .. U.Time(remain) .. "|r")
        f.speed:SetLabel("가속권 사용 (보유 " .. (ns.db.cur.speedup or 0) .. "분)")
        f.speed:SetOn((ns.db.cur.speedup or 0) > 0)
        f.speed:Show()
        local cost = ns.Gear:GemFinishCost()
        f.gem:SetLabel("즉시 완료 (보석 " .. cost .. ")")
        f.gem:SetOn(ns:Has("gem", cost))
        f.gem:Show()
    else
        local cost, duration = ns.Gear:UpgradeInfo()
        f.info:SetText("소요 시간 " .. U.Time(duration))
        f.start:SetLabel("강화 시작 (골드 " .. U.Num(cost) .. ")")
        f.start:SetOn(ns:Has("gold", cost))
        f.start:Show()
    end
end

function UI.ShowChestUpgrade()
    local f = getPopup("chest", 360, 330, "보물 상자 강화", function(f)
        f.head = UI.Text(f, 13, "OUTLINE", "OVERLAY")
        f.head:SetPoint("TOP", 0, -34)
        f.head:SetJustifyH("CENTER")
        local h1 = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
        h1:SetPoint("TOPLEFT", 30, -56); h1:SetText("등급")
        local h2 = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
        h2:SetPoint("TOPLEFT", 150, -56); h2:SetText("현재 확률")
        local h3 = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
        h3:SetPoint("TOPLEFT", 250, -56); h3:SetText("다음 레벨")
        f.rows = {}
        for q = 1, 10 do
            local y = -70 - (q - 1) * 17
            local name = UI.Text(f, 11, "", "OVERLAY")
            name:SetPoint("TOPLEFT", 30, y)
            name:SetText(D.QText(q))
            local cur = UI.Text(f, 11, "", "OVERLAY")
            cur:SetPoint("TOPLEFT", 150, y)
            local nxt = UI.Text(f, 11, "", "OVERLAY")
            nxt:SetPoint("TOPLEFT", 250, y)
            f.rows[q] = { cur = cur, next = nxt }
        end
        f.info = UI.Text(f, 12, "", "OVERLAY")
        f.info:SetPoint("BOTTOM", 0, 52)
        f.info:SetJustifyH("CENTER")
        f.start = UI.Button(f, 240, 32, "", function()
            local ok, reason = ns.Gear:StartUpgrade()
            if not ok and reason == "gold" then UI.Toast("골드가 부족합니다.") end
            refreshChestUpgrade(f)
        end, "green")
        f.start:SetPoint("BOTTOM", 0, 12)
        f.speed = UI.Button(f, 166, 32, "", function()
            ns.Gear:SpeedUp()
            refreshChestUpgrade(f)
        end)
        f.speed:SetPoint("BOTTOMLEFT", 10, 12)
        f.gem = UI.Button(f, 166, 32, "", function()
            ns.Gear:GemFinish()
            refreshChestUpgrade(f)
        end)
        f.gem:SetPoint("BOTTOMRIGHT", -10, 12)
    end, -110)
    refreshChestUpgrade(f)
    hideOthers("chest")
    f:Show()
end
tickers.chest = refreshChestUpgrade

-- ================================================================ 자동 열기 설정
local function refreshAuto(f)
    local auto = ns.db.chest.auto
    if auto.sellQ <= 0 then
        f.sellText:SetText("자동 판매: |cffaaaaaa사용 안 함|r")
    else
        f.sellText:SetText("자동 판매: " .. D.QText(auto.sellQ) .. " 등급 이하")
    end
    f.equip:Refresh()
    for key, b in pairs(f.keep) do
        if auto.keep[key] then
            b:SetStyle(UI.C.green, UI.C.greenHot)
        else
            b:SetStyle(UI.C.panel2, UI.C.panel3)
        end
    end
end

function UI.ShowAutoSettings()
    local f = getPopup("auto", 380, 330, "자동 열기 설정", function(f)
        local auto = ns.db.chest.auto
        f.sellText = UI.Text(f, 12, "", "OVERLAY")
        f.sellText:SetPoint("TOP", 0, -42)
        f.sellText:SetJustifyH("CENTER")
        local minus = UI.Button(f, 30, 24, "<", function()
            auto.sellQ = math.max(0, auto.sellQ - 1)
            refreshAuto(f)
        end)
        minus:SetPoint("TOPLEFT", 24, -36)
        local plus = UI.Button(f, 30, 24, ">", function()
            auto.sellQ = math.min(9, auto.sellQ + 1)
            refreshAuto(f)
        end)
        plus:SetPoint("TOPRIGHT", -24, -36)

        f.equip = UI.Check(f, "전투력이 더 높으면 자동으로 장착", function() return auto.equip end, function(v) auto.equip = v end)
        f.equip:SetPoint("TOPLEFT", 24, -76)

        local note = UI.Text(f, 11, "", "OVERLAY", UI.C.dim)
        note:SetPoint("TOPLEFT", 24, -106)
        note:SetWidth(332)
        note:SetText("보관할 옵션: 선택한 옵션이 붙은 장비가 나오면 자동 열기를 멈추고 직접 고를 수 있습니다. (자동 판매 등급 이하는 제외)")

        f.keep = {}
        for i, a in ipairs(D.AFFIX) do
            local col, row = (i - 1) % 4, floor((i - 1) / 4)
            local b = UI.Button(f, 80, 24, D.STAT[a.k].name, function()
                auto.keep[a.k] = not auto.keep[a.k] or nil
                refreshAuto(f)
            end, "flat")
            b:SetPoint("TOPLEFT", 24 + col * 84, -156 - row * 28)
            b.label:SetFont(STANDARD_TEXT_FONT, 10, "")
            f.keep[a.k] = b
        end
        local ok = UI.Button(f, 140, 30, "확인", function() f:Hide() end, "green")
        ok:SetPoint("BOTTOM", 0, 12)
    end, -110)
    refreshAuto(f)
    hideOthers("auto")
    f:Show()
end

-- ================================================================ 방치 보상
local function refreshOffline(f)
    local reward, minutes = ns.Offline:Pending()
    local rates = ns.Offline:Rates()
    f.time:SetText(string.format("누적 시간 |cffffd100%s|r / 최대 %d시간", U.Time(minutes * 60), floor(C.OFFLINE_CAP_MIN / 60)))
    f.reward:SetText(UI.RewardText(reward))
    f.rate:SetText(string.format("분당  골드 %s · 경험치 %s · 열쇠 %.1f", U.Num(rates.gold), U.Num(rates.xp), rates.key))
    f.claim:SetOn(minutes >= 1)
end

function UI.ShowOffline()
    local f = getPopup("offline", 340, 190, "방치 보상", function(f)
        f.time = UI.Text(f, 12, "", "OVERLAY")
        f.time:SetPoint("TOP", 0, -40)
        f.time:SetJustifyH("CENTER")
        f.reward = UI.Text(f, 13, "OUTLINE", "OVERLAY")
        f.reward:SetPoint("TOP", 0, -68)
        f.reward:SetJustifyH("CENTER")
        f.rate = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
        f.rate:SetPoint("TOP", 0, -98)
        f.rate:SetJustifyH("CENTER")
        f.claim = UI.Button(f, 160, 34, "보상 받기", function()
            if ns.Offline:Claim() then f:Hide() end
        end, "green")
        f.claim:SetPoint("BOTTOM", 0, 14)
    end)
    refreshOffline(f)
    hideOthers("offline")
    f:Show()
end
tickers.offline = refreshOffline

-- ================================================================ 임무 / 업적
local function refreshQuests(f)
    local daily = ns.db.quest.daily
    local showDaily = f.tab == "daily"
    f.dailyFrame:SetShown(showDaily)
    f.achFrame:SetShown(not showDaily)
    f.tabDaily:SetStyle(showDaily and UI.C.btnHot or UI.C.panel2, UI.C.btnHot)
    f.tabAch:SetStyle(showDaily and UI.C.panel2 or UI.C.btnHot, UI.C.btnHot)
    if showDaily then
        local pts = daily.points or 0
        f.points:SetValue(pts / 100)
        f.points.text:SetText("활약도 " .. pts .. " / 100")
        for i, chest in ipairs(D.DAILY_CHESTS) do
            local b = f.chests[i]
            if daily.chests[i] then
                b:SetLabel("완료")
                b:SetOn(false)
            else
                b:SetLabel(chest.pts .. "점")
                b:SetOn(pts >= chest.pts)
            end
        end
        for i, def in ipairs(D.DAILY) do
            local row = f.dailyRows[i]
            local value, target, done, claimed = ns.Quests:DailyInfo(def)
            row.text:SetText(string.format(def.name, target))
            row.prog:SetText(string.format("%d/%d  |cffffd100+%d점|r", value, target, def.pts))
            if claimed then
                row.btn:SetLabel("완료")
                row.btn:SetOn(false)
            else
                row.btn:SetLabel("받기")
                row.btn:SetOn(done)
            end
        end
    else
        for i, def in ipairs(D.ACHIEVEMENTS) do
            local row = f.achRows[i]
            local info = ns.Quests:AchInfo(def)
            if info.complete then
                row.text:SetText(def.name .. "  |cff59e659모두 달성|r")
                row.prog:SetText("")
                row.btn:SetLabel("완료")
                row.btn:SetOn(false)
            else
                row.text:SetText(def.name .. "  |cffaaaaaa" .. string.format(def.fmt, U.Num(info.target)) .. "|r")
                row.prog:SetText(U.Num(math.min(info.value, info.target)) .. "/" .. U.Num(info.target))
                row.btn:SetLabel("보석 " .. info.reward.gem)
                row.btn:SetOn(info.done)
            end
        end
    end
end

local function questRow(parent, y, onClick)
    local row = {}
    row.text = UI.Text(parent, 11, "", "OVERLAY")
    row.text:SetPoint("TOPLEFT", 10, y)
    row.prog = UI.Text(parent, 10, "", "OVERLAY", UI.C.dim)
    row.prog:SetPoint("TOPLEFT", 10, y - 15)
    row.btn = UI.Button(parent, 70, 26, "받기", onClick, "green")
    row.btn:SetPoint("TOPRIGHT", -10, y - 1)
    return row
end

function UI.ShowQuests()
    local f = getPopup("quests", 400, 400, "임무와 업적", function(f)
        f.tab = "daily"
        f.tabDaily = UI.Button(f, 120, 24, "일일 임무", function() f.tab = "daily" refreshQuests(f) end, "flat")
        f.tabDaily:SetPoint("TOPLEFT", 10, -32)
        f.tabAch = UI.Button(f, 120, 24, "업적", function() f.tab = "ach" refreshQuests(f) end, "flat")
        f.tabAch:SetPoint("LEFT", f.tabDaily, "RIGHT", 4, 0)

        local d = CreateFrame("Frame", nil, f)
        d:SetPoint("TOPLEFT", 0, -60)
        d:SetPoint("BOTTOMRIGHT", 0, 0)
        d:SetSize(400, 340)
        f.dailyFrame = d
        f.points = UI.Bar(d, 380, 16, 0.85, 0.65, 0.1)
        f.points:SetPoint("TOP", 0, -2)
        f.chests = {}
        for i, chest in ipairs(D.DAILY_CHESTS) do
            local b = UI.Button(d, 72, 22, "", function()
                ns.Quests:ClaimDailyChest(i)
                refreshQuests(f)
            end, "flat")
            b:SetPoint("TOPLEFT", 10 + (i - 1) * 77, -22)
            b.tip = function(tip)
                UI.TipTitle(tip, "활약도 " .. chest.pts .. "점 보상")
                UI.TipLine(tip, ns:RewardText(chest.reward))
            end
            f.chests[i] = b
        end
        f.dailyRows = {}
        for i, def in ipairs(D.DAILY) do
            f.dailyRows[i] = questRow(d, -52 - (i - 1) * 35, function()
                ns.Quests:ClaimDaily(def.key)
                refreshQuests(f)
            end)
        end

        local a = CreateFrame("Frame", nil, f)
        a:SetPoint("TOPLEFT", 0, -60)
        a:SetPoint("BOTTOMRIGHT", 0, 0)
        a:SetSize(400, 340)
        f.achFrame = a
        f.achRows = {}
        for i, def in ipairs(D.ACHIEVEMENTS) do
            f.achRows[i] = questRow(a, -6 - (i - 1) * 40, function()
                ns.Quests:ClaimAch(def.key)
                refreshQuests(f)
            end)
        end
    end, -20)
    ns.Quests:CheckDaily()
    refreshQuests(f)
    hideOthers("quests")
    f:Show()
end
tickers.quests = refreshQuests

-- ================================================================ 설정
local resetArmed = 0

local function refreshSettings(f)
    f.scale:SetText(string.format("창 크기 %d%%", floor((ns.db.settings.scale or 1) * 100 + 0.5)))
    for _, c in ipairs(f.checks) do c:Refresh() end
    f.reset:SetLabel(GetTime() < resetArmed and "한 번 더 누르면 초기화됩니다" or "진행 상황 초기화")
end

function UI.ShowSettings()
    local f = getPopup("settings", 340, 330, "설정", function(f)
        local s = ns.db.settings
        f.scale = UI.Text(f, 12, "", "OVERLAY")
        f.scale:SetPoint("TOP", 0, -44)
        f.scale:SetJustifyH("CENTER")
        local minus = UI.Button(f, 34, 24, "-", function()
            UI.SetScale((s.scale or 1) - 0.05)
            refreshSettings(f)
        end)
        minus:SetPoint("TOPLEFT", 40, -38)
        local plus = UI.Button(f, 34, 24, "+", function()
            UI.SetScale((s.scale or 1) + 0.05)
            refreshSettings(f)
        end)
        plus:SetPoint("TOPRIGHT", -40, -38)

        f.checks = {}
        local function check(label, key, y, onChange)
            local c = UI.Check(f, label, function() return s[key] end, function(v)
                s[key] = v
                if onChange then onChange(v) end
            end)
            c:SetPoint("TOPLEFT", 30, y)
            f.checks[#f.checks + 1] = c
        end
        check("효과음", "sound", -78)
        check("피해량 숫자 표시", "dmgText", -104)
        check("미니맵 버튼 표시", "minimap", -130, function() if UI.UpdateMinimapButton then UI.UpdateMinimapButton() end end)
        check("모델 방향 뒤집기 (서로 등을 돌리고 있을 때)", "flipFacing", -156, function() UI.Scene:Sync() end)

        local help = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
        help:SetPoint("TOPLEFT", 30, -190)
        help:SetWidth(280)
        help:SetText("명령어: /아제 (열기·닫기), /아제 크기 0.9 (창 크기), /아제 위치 (창 위치 초기화)\n창 위쪽 제목 줄을 끌어서 옮길 수 있습니다.")

        f.reset = UI.Button(f, 240, 28, "", function()
            if GetTime() < resetArmed then
                resetArmed = 0
                ns:ResetDB()
                ns:Recalc()
                ns.Battle:RefreshLoadout()
                ns.Stage:Farm()
                ns.Challenge:CheckDaily()
                ns.Quests:CheckDaily()
                UI.ClosePanel()
                UI.MarkAll()
                f:Hide()
                UI.Toast("진행 상황을 초기화했습니다.")
            else
                resetArmed = GetTime() + 5
                refreshSettings(f)
            end
        end, "red")
        f.reset:SetPoint("BOTTOM", 0, 14)
    end, -60)
    refreshSettings(f)
    hideOthers("settings")
    f:Show()
end
tickers.settings = refreshSettings

-- ================================================================ 뽑기 결과
function UI.ShowGachaResult(kind, results)
    local f = getPopup("gacha", 404, 250, "뽑기 결과", function(f)
        f.cells = {}
        for i = 1, 10 do
            local col, row = (i - 1) % 5, floor((i - 1) / 5)
            local b = UI.IconButton(f, 52)
            b:SetPoint("TOPLEFT", 24 + col * 73, -36 - row * 84)
            b.name = UI.Text(f, 10, "", "OVERLAY")
            b.name:SetPoint("TOP", b, "BOTTOM", 0, -2)
            b.name:SetWidth(72)
            b.name:SetJustifyH("CENTER")
            b.name:SetWordWrap(false)
            UI.Tooltip(b, function(tip, self)
                if self.def then
                    local r, g, bl = D.RColor(self.def.r)
                    tip:AddLine(self.def.name, r, g, bl)
                    if self.def.desc then UI.TipLine(tip, self.def.desc) end
                end
            end)
            f.cells[i] = b
        end
        local ok = UI.Button(f, 140, 28, "확인", function() f:Hide() end, "green")
        ok:SetPoint("BOTTOM", 0, 10)
    end, -100)
    f.title:SetText(D.COLLECTION[kind].name .. " 뽑기 결과")
    local best = 0
    for i = 1, 10 do
        local cell = f.cells[i]
        local res = results[i]
        if res then
            cell.def = res.def
            cell:SetIconTexture(res.def.iconPath)
            cell:SetQuality(D.RARITY[res.def.r].q)
            cell.mark:SetText(res.isNew and "|cffffd100NEW|r" or (res.leveled and "|cff59e659UP|r" or ""))
            cell.name:SetText(D.RText(res.def.r, res.def.name))
            cell:Show()
            cell.name:Show()
            if res.def.r > best then best = res.def.r end
        else
            cell:Hide()
            cell.name:Hide()
        end
    end
    if best >= 5 then
        ns:Sound(SOUNDKIT.UI_LEGENDARY_LOOT_TOAST)
    elseif best >= 4 then
        ns:Sound(SOUNDKIT.UI_EPICLOOT_TOAST)
    end
    hideOthers("gacha")
    f:Show()
end

-- 다른 파일에서도 같은 팝업 틀을 쓴다
UI.GetPopup = getPopup
UI.HidePopupsExcept = hideOthers
UI.popupTickers = tickers
