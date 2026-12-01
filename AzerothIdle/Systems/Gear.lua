-- 보물 상자: 장비 뽑기, 장착/판매, 자동 열기, 상자 강화
local _, ns = ...
local U, D, C, F = ns.U, ns.Data, ns.C, ns.F

local Gear = {}
ns.Gear = Gear

local floor, max, random = math.floor, math.max, math.random

-- ---------------------------------------------------------------- 장비 생성
function Gear:Roll(heroLevel, chestLevel, forcedQ, forcedSlot)
    local q = forcedQ or U.WeightedPick(F.ChestWeights(chestLevel))
    local slot = forcedSlot or random(1, #D.SLOTS)
    local level = max(1, heroLevel + random(-3, 0))
    local def = D.SLOTS[slot]
    local base = F.G(level) * D.QMUL[q]
    local item = {
        s = slot, q = q, l = level, v = random(1, 99),
        atk = C.ITEM_BASE.atk * base * def.w[1] * U.Rand(0.92, 1.08),
        hp = C.ITEM_BASE.hp * base * def.w[2] * U.Rand(0.92, 1.08),
        def = C.ITEM_BASE.def * base * def.w[3] * U.Rand(0.92, 1.08),
        sub = {},
    }
    local count = D.AFFIX_COUNT[q]
    if count > 0 then
        local used = {}
        local scale = 0.5 + 0.2 * q
        for _ = 1, count do
            local idx
            repeat idx = random(1, #D.AFFIX) until not used[idx]
            used[idx] = true
            local a = D.AFFIX[idx]
            local value = U.Rand(a.lo, a.hi) * scale
            value = floor(value * 100 + 0.5) / 100
            item.sub[#item.sub + 1] = { a.k, value }
        end
    end
    return item
end

-- 이 장비를 착용했을 때의 전투력
function Gear:PowerWith(item)
    return ns:ComputeStats({ [item.s] = item }).power
end

function Gear:SellValue(item)
    local stats = ns.stats
    local gold = F.SellGold(item.l, item.q)
    if stats then gold = gold * (1 + stats.gold / 100) end
    return gold, F.SellXP(item.l, item.q)
end

-- ---------------------------------------------------------------- 열기 / 처리
function Gear:CanOpen()
    local db = ns.db
    if db.pending then return false, "pending" end
    if not ns:Has("key", 1) then return false, "nokey" end
    return true
end

-- 상자를 한 번 연다. 결과 장비는 db.pending 에 들어간다.
function Gear:Open()
    local ok, reason = self:CanOpen()
    if not ok then return nil, reason end
    local db = ns.db
    ns:Spend("key", 1)
    local item = self:Roll(db.hero.level, db.chest.level)
    db.pending = item
    ns:AddStat("chestOpened", 1)
    ns:Fire("CHEST_OPENED", item)
    return item
end

function Gear:Sell(item, silent)
    local gold, xp = self:SellValue(item)
    ns:Give("gold", gold)
    ns:AddXP(xp)
    ns:AddStat("sold", 1)
    if not silent then ns:Fire("ITEM_SOLD", item, gold, xp) end
    return gold, xp
end

-- action: "equip" 또는 "sell"
function Gear:Resolve(action)
    local db = ns.db
    local item = db.pending
    if not item then return end
    db.pending = nil
    if action == "equip" then
        local old = db.gear[item.s]
        db.gear[item.s] = item
        if old then self:Sell(old, true) end
        ns:Recalc()
        ns:Fire("ITEM_EQUIPPED", item, old)
        ns:Fire("PROGRESS", "equip")
    else
        self:Sell(item)
    end
    ns:Fire("PENDING_CLEARED")
end

-- 자동 처리 규칙. 처리했으면 true, 사용자의 결정을 기다려야 하면 false
function Gear:AutoResolve(item)
    local db = ns.db
    local auto = db.chest.auto
    if item.q <= auto.sellQ then
        self:Resolve("sell")
        return true
    end
    local better = self:PowerWith(item) > ns.stats.power
    if better then
        if auto.equip then
            self:Resolve("equip")
            return true
        end
        return false
    end
    -- 보관 옵션에 해당하는 부가 옵션이 있으면 멈춘다
    for i = 1, #item.sub do
        if auto.keep[item.sub[i][1]] then return false end
    end
    self:Resolve("sell")
    return true
end

function Gear:AutoUnlocked()
    return ns.db.hero.level >= C.AUTO_UNLOCK_LEVEL
end

function Gear:SetAuto(on)
    local auto = ns.db.chest.auto
    auto.on = on and self:AutoUnlocked() or false
    ns:Fire("AUTO_CHANGED", auto.on)
end

-- ---------------------------------------------------------------- 상자 강화
function Gear:UpgradeInfo()
    local chest = ns.db.chest
    if chest.level >= C.CHEST_MAX then return nil end
    return F.ChestCost(chest.level), F.ChestTime(chest.level)
end

function Gear:StartUpgrade()
    local chest = ns.db.chest
    if chest.upgradeEnd or chest.level >= C.CHEST_MAX then return false end
    local cost, duration = self:UpgradeInfo()
    if not ns:Spend("gold", cost) then return false, "gold" end
    chest.upgradeEnd = U.Now() + duration
    ns:Fire("CHEST_UPGRADE")
    return true
end

function Gear:UpgradeRemaining()
    local chest = ns.db.chest
    if not chest.upgradeEnd then return nil end
    return max(0, chest.upgradeEnd - U.Now())
end

-- 가속권 사용 (보유한 만큼, 남은 시간까지만)
function Gear:SpeedUp()
    local chest = ns.db.chest
    local remain = self:UpgradeRemaining()
    if not remain or remain <= 0 then return false end
    local need = math.ceil(remain / 60)
    local use = math.min(need, ns.db.cur.speedup or 0)
    if use <= 0 then return false end
    ns:Spend("speedup", use)
    chest.upgradeEnd = chest.upgradeEnd - use * 60
    self:CheckUpgrade()
    ns:Fire("CHEST_UPGRADE")
    return true
end

-- 보석으로 즉시 완료 (남은 1분당 보석 2개)
function Gear:GemFinishCost()
    local remain = self:UpgradeRemaining()
    if not remain then return 0 end
    return math.ceil(remain / 60) * 2
end

function Gear:GemFinish()
    local chest = ns.db.chest
    if not chest.upgradeEnd then return false end
    if not ns:Spend("gem", self:GemFinishCost()) then return false end
    chest.upgradeEnd = U.Now()
    self:CheckUpgrade()
    return true
end

function Gear:CheckUpgrade()
    local chest = ns.db.chest
    if chest.upgradeEnd and U.Now() >= chest.upgradeEnd then
        chest.upgradeEnd = nil
        chest.level = chest.level + 1
        ns:Fire("CHEST_LEVEL", chest.level)
        ns:Fire("PROGRESS", "chestLevel")
        ns:Fire("CHEST_UPGRADE")
    end
end

-- ---------------------------------------------------------------- 틱
local autoTimer, secondTimer = 0, 0

ns:On("TICK", function(dt)
    secondTimer = secondTimer + dt
    if secondTimer >= 1 then
        secondTimer = 0
        Gear:CheckUpgrade()
    end

    local db = ns.db
    local auto = db.chest.auto
    if not auto.on then return end
    autoTimer = autoTimer + dt
    if autoTimer < F.AutoInterval(db.chest.level) then return end
    autoTimer = 0
    if db.pending then
        -- 이전에 멈춘 장비: 사용자가 처리할 때까지 대기
        return
    end
    local item, reason = Gear:Open()
    if not item then
        if reason == "nokey" then
            Gear:SetAuto(false)
            ns:Fire("TOAST", "열쇠가 부족해 자동 열기를 멈췄습니다.")
        end
        return
    end
    if not Gear:AutoResolve(item) then
        ns:Fire("PENDING_WAIT", item)
    end
end)
