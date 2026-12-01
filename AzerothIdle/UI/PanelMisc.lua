-- 연구(전문 기술) 패널과 상점 패널
local _, ns = ...
local U, D, C = ns.U, ns.Data, ns.C
local UI = ns.UI

-- ================================================================ 전문 기술
local function refreshResearch(f)
    local active = ns.db.research.active
    local remain = ns.Research:Remaining()
    f.ore:SetText("보유 " .. UI.CurText("ore", ns.db.cur.ore or 0) .. "   " .. UI.CurText("speedup", ns.db.cur.speedup or 0))
    for i, def in ipairs(D.RESEARCH) do
        local row = f.rows[i]
        local lv = ns.Research:Level(def.key)
        row.name:SetText(string.format("%s |cffffd100Lv.%d|r|cff888888/%d|r", def.name, lv, def.max))
        local effect
        if def.stat then
            effect = D.STAT[def.stat].name .. " +" .. D.StatText(def.stat, def.val * lv)
        else
            effect = def.desc
        end
        local isActive = active and active.key == def.key
        if isActive then
            row.effect:SetText("|cffffd100연구 중 · " .. U.Time(remain or 0) .. "|r")
            if (ns.db.cur.speedup or 0) > 0 then
                row.btn:SetLabel("가속권")
                row.btn:SetOn(true)
            else
                local cost = ns.Research:GemFinishCost()
                row.btn:SetLabel("보석 " .. cost)
                row.btn:SetOn(ns:Has("gem", cost))
            end
        elseif lv >= def.max then
            row.effect:SetText(effect .. "  |cff59e659(최고)|r")
            row.btn:SetLabel("완료")
            row.btn:SetOn(false)
        else
            local cost = D.ResearchCost(lv)
            row.effect:SetText(string.format("%s  |cffaaaaaa· 광석 %s · %s|r", effect, U.Num(cost), U.Time(D.ResearchTime(lv))))
            row.btn:SetLabel("연구")
            row.btn:SetOn(not active and ns:Has("ore", cost))
        end
    end
end

UI.RegisterPanel({
    key = "research", title = "전문 기술 연구",
    build = function(f)
        f.ore = UI.Text(f, 11, "", "OVERLAY")
        f.ore:SetPoint("TOPRIGHT", -4, -1)
        f.ore:SetJustifyH("RIGHT")
        local note = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
        note:SetPoint("TOPLEFT", 4, -2)
        note:SetText("광석은 광산에서 얻습니다. 한 번에 하나씩 연구합니다.")
        f.rows = {}
        for i, def in ipairs(D.RESEARCH) do
            local y = -18 - (i - 1) * 25.5
            local row = {}
            row.icon = f:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(22, 22)
            row.icon:SetPoint("TOPLEFT", 2, y)
            UI.SetIcon(row.icon, def.icon)
            row.name = UI.Text(f, 11, "", "OVERLAY")
            row.name:SetPoint("TOPLEFT", 30, y - 4)
            row.effect = UI.Text(f, 10, "", "OVERLAY")
            row.effect:SetPoint("TOPLEFT", 138, y - 5)
            row.btn = UI.Button(f, 62, 22, "연구", function()
                local active = ns.db.research.active
                if active and active.key == def.key then
                    if (ns.db.cur.speedup or 0) > 0 then
                        ns.Research:SpeedUp()
                    else
                        ns.Research:GemFinish()
                    end
                else
                    local ok, reason = ns.Research:Start(def.key)
                    if not ok then
                        if reason == "busy" then UI.Toast("이미 다른 연구가 진행 중입니다.")
                        elseif reason == "ore" then UI.Toast("광석이 부족합니다.") end
                    end
                end
                refreshResearch(f)
            end, "green")
            row.btn:SetPoint("TOPRIGHT", -2, y)
            row.btn.label:SetFont(STANDARD_TEXT_FONT, 10, "")
            f.rows[i] = row
        end
    end,
    refresh = refreshResearch,
    tick = refreshResearch,
})

ns:On("RESEARCH", function() UI.RefreshPanel("research") end)

-- ================================================================ 상점
local function refreshShop(f)
    ns.Shop:CheckDaily()
    f.cur:SetText(UI.CurText("gold", ns.db.cur.gold) .. "   " .. UI.CurText("gem", ns.db.cur.gem))
    for i, item in ipairs(D.SHOP) do
        local row = f.rows[i]
        local bought = ns.Shop:Bought(item.key)
        local limit = item.daily and string.format("  |cffaaaaaa(%d/%d)|r", bought, item.daily) or ""
        row.name:SetText(item.name .. limit)
        if item.reward then
            row.reward:SetText(UI.RewardText(item.reward))
        else
            row.reward:SetText("모든 던전 입장권 +1")
        end
        local cur, price = ns.Shop:Price(item)
        local ok, reason = ns.Shop:CanBuy(item)
        if reason == "limit" then
            row.btn:SetLabel("매진")
        elseif not cur then
            row.btn:SetLabel("무료")
        else
            row.btn:SetLabel((cur == "gem" and "보석 " or "골드 ") .. U.Num(price))
        end
        row.btn:SetOn(ok)
    end
end

UI.RegisterPanel({
    key = "shop", title = "상점",
    build = function(f)
        f.cur = UI.Text(f, 11, "", "OVERLAY")
        f.cur:SetPoint("TOPRIGHT", -4, -1)
        f.cur:SetJustifyH("RIGHT")
        local note = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
        note:SetPoint("TOPLEFT", 4, -2)
        note:SetText("모든 재화는 게임 안에서만 얻습니다. 구매 제한은 매일 초기화됩니다.")
        f.rows = {}
        for i, item in ipairs(D.SHOP) do
            local y = -18 - (i - 1) * 28
            local row = {}
            row.icon = f:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(24, 24)
            row.icon:SetPoint("TOPLEFT", 2, y)
            UI.SetIcon(row.icon, item.icon)
            row.name = UI.Text(f, 11, "", "OVERLAY")
            row.name:SetPoint("TOPLEFT", 32, y - 5)
            row.reward = UI.Text(f, 11, "", "OVERLAY")
            row.reward:SetPoint("TOPLEFT", 196, y - 5)
            row.btn = UI.Button(f, 92, 24, "", function()
                local ok, reason = ns.Shop:Buy(item.key)
                if not ok then
                    if reason == "gem" then UI.Toast("보석이 부족합니다.")
                    elseif reason == "gold" then UI.Toast("골드가 부족합니다.")
                    elseif reason == "limit" then UI.Toast("오늘은 더 구매할 수 없습니다.") end
                end
                refreshShop(f)
            end, "green")
            row.btn:SetPoint("TOPRIGHT", -2, y)
            row.btn.label:SetFont(STANDARD_TEXT_FONT, 10, "")
            f.rows[i] = row
        end
    end,
    refresh = refreshShop,
    tick = refreshShop,
})

ns:On("SHOP", function() UI.RefreshPanel("shop") end)
