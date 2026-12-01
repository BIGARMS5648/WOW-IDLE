-- 수집 패널: 주문 / 동료 / 탈것 (공통 구조) 과 유물
local _, ns = ...
local U, D, C = ns.U, ns.Data, ns.C
local UI = ns.UI

local floor = math.floor

-- ---------------------------------------------------------------- 툴팁
local function collectTip(kind, def)
    return function(tip)
        local own = ns.db[kind].owned[def.id]
        local r, g, b = D.RColor(def.r)
        tip:AddLine(def.name, r, g, b)
        if own then
            local need = own.lv < D.COLLECT_MAX_LEVEL and (own.cnt .. "/" .. D.CollectNeed(own.lv)) or "최고 레벨"
            tip:AddLine(string.format("%s / Lv.%d (%s)", D.RARITY[def.r].name, own.lv, need), 0.8, 0.73, 0.59)
        else
            tip:AddLine(D.RARITY[def.r].name .. " / 미보유", 0.8, 0.73, 0.59)
        end
        local lv = own and own.lv or 1
        local mult = 1 + 0.1 * (lv - 1)
        if kind == "skill" then
            if def.desc then UI.TipLine(tip, def.desc) end
            if def.coef then
                local hits = def.hits and (" x " .. def.hits .. "회") or ""
                tip:AddLine(string.format("피해: 공격력의 %d%%%s", floor(def.coef * mult + 0.5), hits), 1, 0.6, 0.3)
            end
            if def.kind == "heal" then
                tip:AddLine(string.format("회복: 최대 생명력의 %d%%", floor(def.heal * (1 + 0.05 * (lv - 1)) + 0.5)), 0.4, 1, 0.5)
            elseif def.heal then
                tip:AddLine("적중 시 최대 생명력의 " .. def.heal .. "% 회복", 0.4, 1, 0.5)
            end
            if def.stun then tip:AddLine("기절 " .. def.stun .. "초", 0.6, 0.8, 1) end
            tip:AddLine("재사용 대기시간 " .. def.cd .. "초", 0.6, 0.8, 1)
        elseif kind == "pet" then
            tip:AddLine(string.format("공격: %.1f초마다 공격력의 %d%%", def.iv, floor(def.coef * mult + 0.5)), 1, 0.6, 0.3)
            UI.TipLine(tip, "전투에 함께 나서 적을 공격합니다.")
        elseif kind == "mount" then
            UI.TipLine(tip, "영웅을 따라다니며 힘을 보탭니다.")
            tip:AddLine("동행 효과:", 1, 0.84, 0.29)
            for key, value in pairs(def.ride) do
                tip:AddLine("  " .. D.STAT[key].name .. " +" .. D.StatText(key, value * mult), 0.4, 0.9, 1)
            end
        end
        tip:AddLine(string.format("보유 효과: %s +%s (레벨당 +%s)", D.STAT[def.own[1]].name,
            D.StatText(def.own[1], def.own[2] * (own and own.lv or 0)), D.StatText(def.own[1], def.own[2])), 0.5, 1, 0.5)
        if own then
            tip:AddLine(" ")
            tip:AddLine(ns.Collect:IsEquipped(kind, def.id) and "클릭: 해제" or "클릭: 장착", 0.6, 0.6, 0.6)
        end
    end
end

-- ---------------------------------------------------------------- 공통 패널
local function refreshCollect(kind, f)
    local cfg = D.COLLECTION[kind]
    local data = ns.db[kind]
    local slotCount = ns.Collect:SlotCount(kind)
    for i, b in ipairs(f.slots) do
        local id = data.slots[i]
        local def = id and cfg.byId[id]
        b.def = def
        if i > slotCount then
            b:SetIconTexture(nil)
            b:SetQuality(nil)
            b.level:SetText("")
            b.lock:SetText("스테이지\n" .. C.SLOT_UNLOCK_STAGE[i])
            b.lock:Show()
        elseif def and data.owned[id] then
            b:SetIconTexture(def.icon, def.tint)
            b:SetQuality(D.RARITY[def.r].q)
            b.level:SetText(data.owned[id].lv)
            b.lock:Hide()
        else
            b:SetIconTexture(nil)
            b:SetQuality(nil)
            b.level:SetText("")
            b.lock:SetText("빈 칸")
            b.lock:Show()
        end
    end

    local level, pulls, nextNeed = ns.Collect:GachaLevel(kind)
    if nextNeed then
        f.gacha:SetText(string.format("뽑기 Lv.%d  |cffaaaaaa(%d/%d)|r", level, pulls, nextNeed))
    else
        f.gacha:SetText(string.format("뽑기 Lv.%d  |cff73f266(최고)|r", level))
    end
    local tickets = ns.db.cur[cfg.ticket] or 0
    f.ticket:SetText(UI.CurText(cfg.ticket, tickets) .. "   " .. UI.CurText("gem", ns.db.cur.gem))
    f.pull1:SetOn(tickets >= 1)
    f.pull10:SetOn(tickets >= 10)
    f.pullGem:SetOn(ns:Has("gem", cfg.gem * 10))

    for i, def in ipairs(cfg.list) do
        local b = f.cells[i]
        local own = data.owned[def.id]
        b:SetIconTexture(def.icon, def.tint)
        b:SetQuality(D.RARITY[def.r].q)
        if own then
            b:SetDim(false)
            b.level:SetText(own.lv)
            b.count:SetText(own.lv < D.COLLECT_MAX_LEVEL and (own.cnt .. "/" .. D.CollectNeed(own.lv)) or "MAX")
            b.mark:SetText(ns.Collect:IsEquipped(kind, def.id) and "|cff73f266E|r" or "")
        else
            b:SetDim(true)
            b.level:SetText("")
            b.count:SetText("")
            b.mark:SetText("")
        end
    end
end

local function doPull(kind, count, pay)
    local results, lacking = ns.Collect:Pull(kind, count, pay)
    if results then
        UI.ShowGachaResult(kind, results)
    else
        UI.Toast(D.CURRENCY[lacking].name .. "이(가) 부족합니다.")
    end
end

local function registerCollect(kind)
    local cfg = D.COLLECTION[kind]
    UI.RegisterPanel({
        key = kind, title = cfg.name,
        build = function(f)
            -- 장착 칸
            f.slots = {}
            for i = 1, cfg.slots do
                local b = UI.IconButton(f, 42, function(self)
                    if self.def then ns.Collect:Unequip(kind, self.def.id) end
                end)
                b:SetPoint("TOPLEFT", 2 + (i - 1) * 46, -2)
                b.lock = UI.Text(b, 9, "", "ARTWORK", UI.C.dim)
                b.lock:SetPoint("CENTER")
                b.lock:SetJustifyH("CENTER")
                UI.Tooltip(b, function(tip, self)
                    if self.def then
                        collectTip(kind, self.def)(tip)
                    else
                        UI.TipLine(tip, "아래 목록에서 눌러 장착합니다.")
                    end
                end)
                f.slots[i] = b
            end
            f.gacha = UI.Text(f, 11, "", "OVERLAY")
            f.gacha:SetPoint("TOPRIGHT", -30, -4)
            f.gacha:SetJustifyH("RIGHT")
            local info = UI.Button(f, 22, 18, "?", nil, "flat")
            info:SetPoint("TOPRIGHT", -2, -2)
            info.tip = function(tip)
                local level = ns.Collect:GachaLevel(kind)
                UI.TipTitle(tip, "뽑기 확률 (Lv." .. level .. ")")
                for r, rate in ipairs(D.GACHA_RATES[level]) do
                    local cr, cg, cb = D.RColor(r)
                    tip:AddDoubleLine(D.RARITY[r].name, string.format("%.1f%%", rate), cr, cg, cb, 1, 1, 1)
                end
                UI.TipLine(tip, "뽑기를 많이 할수록 뽑기 레벨이 올라 높은 등급이 잘 나옵니다.", 0.6, 0.6, 0.6)
            end
            f.ticket = UI.Text(f, 11, "", "OVERLAY")
            f.ticket:SetPoint("TOPRIGHT", -4, -26)
            f.ticket:SetJustifyH("RIGHT")

            f.pull1 = UI.Button(f, 126, 26, "1회 (" .. D.CURRENCY[cfg.ticket].name .. " 1)", function() doPull(kind, 1, "ticket") end)
            f.pull1:SetPoint("TOPLEFT", 2, -52)
            f.pull10 = UI.Button(f, 126, 26, "10회 (" .. D.CURRENCY[cfg.ticket].name .. " 10)", function() doPull(kind, 10, "ticket") end)
            f.pull10:SetPoint("LEFT", f.pull1, "RIGHT", 5, 0)
            f.pullGem = UI.Button(f, 146, 26, "10회 (보석 " .. (cfg.gem * 10) .. ")", function() doPull(kind, 10, "gem") end, "green")
            f.pullGem:SetPoint("LEFT", f.pull10, "RIGHT", 5, 0)

            -- 전체 목록
            f.cells = {}
            local size, gap, perRow = 42, 3, 9
            for i, def in ipairs(cfg.list) do
                local col, row = (i - 1) % perRow, floor((i - 1) / perRow)
                local b = UI.IconButton(f, size, function()
                    if not ns.db[kind].owned[def.id] then
                        UI.Toast("아직 보유하지 않았습니다. 뽑기로 획득하세요.")
                    elseif ns.Collect:IsEquipped(kind, def.id) then
                        ns.Collect:Unequip(kind, def.id)
                    elseif ns.Collect:SlotCount(kind) <= 0 then
                        UI.Toast("아직 장착 칸이 해금되지 않았습니다.")
                    else
                        ns.Collect:EquipAuto(kind, def.id)
                    end
                end)
                b:SetPoint("TOPLEFT", 2 + col * (size + gap), -88 - row * (size + gap + 2))
                UI.Tooltip(b, collectTip(kind, def))
                f.cells[i] = b
            end
            local hint = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
            hint:SetPoint("BOTTOMLEFT", 4, 2)
            hint:SetText("중복 획득 시 자동으로 레벨이 오릅니다. 보유만 해도 보유 효과가 적용됩니다.")
        end,
        refresh = function(f) refreshCollect(kind, f) end,
    })
end

registerCollect("skill")
registerCollect("pet")
registerCollect("mount")

ns:On("COLLECTION", function(kind) UI.RefreshPanel(kind) end)
ns:On("CURRENCY", function(kind)
    if kind == "gem" or kind == "skillTicket" or kind == "petTicket" or kind == "mountTicket" or kind == "shard" then
        local active = UI.activePanel
        if active == "skill" or active == "pet" or active == "mount" or active == "relic" then
            UI.RefreshPanel(active)
        end
    end
end)
ns:On("STAGE_CHANGED", function()
    local active = UI.activePanel
    if active == "skill" or active == "pet" then UI.RefreshPanel(active) end
end)

-- ---------------------------------------------------------------- 유물
local function refreshRelics(f)
    f.shards:SetText("보유 " .. UI.CurText("shard", ns.db.cur.shard or 0))
    for i, def in ipairs(D.RELICS) do
        local row = f.rows[i]
        local lv = ns.Collect:RelicLevel(def.id)
        row.icon:SetDim(lv <= 0)
        row.icon:SetQuality(lv > 0 and 6 or nil)
        row.icon.level:SetText(lv > 0 and lv or "")
        if lv > 0 then
            row.effect:SetText(D.STAT[def.stat].name .. " |cff73f266+" .. D.StatText(def.stat, def.val * lv) .. "|r")
        else
            row.effect:SetText("|cffaaaaaa미보유 / " .. D.STAT[def.stat].name .. " +" .. D.StatText(def.stat, def.val) .. "|r")
        end
        if lv >= D.RELIC_MAX_LEVEL then
            row.btn:SetLabel("최고")
            row.btn:SetOn(false)
        else
            local cost = D.RelicCost(lv)
            row.btn:SetLabel((lv > 0 and "강화 " or "해금 ") .. cost)
            row.btn:SetOn(ns:Has("shard", cost))
        end
    end
end

UI.RegisterPanel({
    key = "relic", title = "유물",
    build = function(f)
        f.shards = UI.Text(f, 11, "", "OVERLAY")
        f.shards:SetPoint("TOPRIGHT", -4, -2)
        f.shards:SetJustifyH("RIGHT")
        local note = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
        note:SetPoint("TOPLEFT", 4, -3)
        note:SetText("유물 조각은 첨탑과 스트라솔름에서 얻습니다.")
        f.rows = {}
        for i, def in ipairs(D.RELICS) do
            local col, rowIdx = (i - 1) % 2, floor((i - 1) / 2)
            local x, y = 2 + col * 204, -20 - rowIdx * 49
            local row = {}
            row.icon = UI.IconButton(f, 42)
            row.icon:SetPoint("TOPLEFT", x, y)
            row.icon:SetIconTexture(def.icon)
            UI.Tooltip(row.icon, function(tip)
                UI.TipTitle(tip, def.name, 1, 0.55, 0.1)
                UI.TipLine(tip, string.format("레벨당 %s +%s (최대 Lv.%d)", D.STAT[def.stat].name, D.StatText(def.stat, def.val), D.RELIC_MAX_LEVEL))
            end)
            row.name = UI.Text(f, 10, "", "OVERLAY", UI.C.gold)
            row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 5, -1)
            row.name:SetWidth(152)
            row.name:SetWordWrap(false)
            row.name:SetText(def.name)
            row.effect = UI.Text(f, 10, "", "OVERLAY")
            row.effect:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 5, -14)
            row.btn = UI.Button(f, 84, 18, "", function()
                if ns.Collect:RelicUpgrade(def.id) then
                    ns:Sound(SOUNDKIT.ITEM_REPAIR)
                end
            end, "green")
            row.btn:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 5, -27)
            UI.SetFontSize(row.btn.label, 10)
            f.rows[i] = row
        end
    end,
    refresh = refreshRelics,
})

ns:On("RELIC", function() UI.RefreshPanel("relic") end)
