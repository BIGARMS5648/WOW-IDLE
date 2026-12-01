-- 공식 모음(ns.F)과 영웅 능력치 계산
local _, ns = ...
local U, D, C = ns.U, ns.Data, ns.C

local floor, min, max = math.floor, math.min, math.max

local F = {}
ns.F = F

-- ---------------------------------------------------------------- 성장 공식
function F.G(level)
    return C.GROWTH ^ (level - 1)
end

function F.XPNeed(level)
    return floor((8 + 1.2 * level + 0.06 * level * level) * 10 * 1.05 ^ level)
end

function F.SellXP(level, q)
    return 10 * 1.05 ^ level * (1 + 0.3 * (q - 1))
end

function F.SellGold(level, q)
    return 8 * 1.05 ^ level * (1 + 0.3 * (q - 1))
end

function F.StageLevel(s)
    return 1 + (s - 1) * C.STAGE_LEVEL
end

function F.MobStats(s, boss)
    local p = C.GROWTH ^ (F.StageLevel(s) - 1)
    local hp = C.MOB_BASE.hp * p * C.MOB_EXTRA_HP ^ (s - 1)
    local atk = C.MOB_BASE.atk * p * C.MOB_EXTRA_ATK ^ (s - 1)
    local def = C.MOB_BASE.def * p * C.MOB_EXTRA_ATK ^ (s - 1)
    if boss then
        hp = hp * C.BOSS_HP
        atk = atk * C.BOSS_ATK
    end
    return hp, atk, def
end

function F.KillGold(s)
    return 3 * 1.05 ^ F.StageLevel(s)
end

function F.KillXP(s)
    return 0.4 * 1.05 ^ F.StageLevel(s)
end

-- 피해 감소: 공격자의 공격력 대비 방어력
function F.Mitigate(dmg, atk, def)
    if atk <= 0 then return 0 end
    return dmg * (2 * atk) / (def + 2 * atk)
end

-- ---------------------------------------------------------------- 상자
-- 상자 레벨별 등급 해금
local Q_UNLOCK = { 1, 1, 1, 2, 5, 9, 13, 18, 23, 28 }

function F.ChestWeights(c)
    local mu = 0.9 + 0.23 * (c - 1)
    local w = {}
    for q = 1, 10 do
        if c >= Q_UNLOCK[q] then
            w[q] = math.exp(-((q - mu) ^ 2) / 1.445)
            if w[q] < 0.00002 then w[q] = 0 end
        else
            w[q] = 0
        end
    end
    return w
end

function F.ChestRates(c)
    local w = F.ChestWeights(c)
    local total = 0
    for q = 1, 10 do total = total + w[q] end
    local rates = {}
    for q = 1, 10 do rates[q] = w[q] / total * 100 end
    return rates
end

-- 상자 레벨 c -> c+1 강화 비용/시간
function F.ChestCost(c)
    return floor(4000 * 1.5 ^ (c - 1))
end

function F.ChestTime(c)
    return min(8 * 3600, floor(120 * c ^ 1.55))
end

-- 자동 열기 간격(초)
function F.AutoInterval(c)
    return max(0.12, 0.55 - 0.014 * c)
end

-- ---------------------------------------------------------------- 능력치 합산
local function add(s, key, value)
    s[key] = (s[key] or 0) + value
end

local function addBonus(s, bonus, mult)
    if not bonus then return end
    for k, v in pairs(bonus) do
        add(s, k, v * (mult or 1))
    end
end

-- gearOverride: { [slot] = item } 로 특정 부위만 바꿔서 계산 (비교용)
function ns:ComputeStats(gearOverride)
    local db = self.db
    local L = db.hero.level
    local g = F.G(L)
    local s = {
        atk = 0, hp = 0, def = 0, aspd = 0, crit = 5, critdmg = 150, combo = 0, counter = 0, stun = 0,
        dodge = 0, regen = 0, lifesteal = 0, skill = 0, pet = 0, boss = 0, basic = 0,
        atkp = 0, hpp = 0, defp = 0, gold = 0, xp = 0, keydrop = 0, offline = 0,
    }
    local atk, hp, def = C.HERO_BASE.atk * g, C.HERO_BASE.hp * g, C.HERO_BASE.def * g

    -- 장비
    for slot = 1, #D.SLOTS do
        local item = db.gear[slot]
        if gearOverride and gearOverride[slot] ~= nil then
            item = gearOverride[slot] or nil
        end
        if item then
            atk = atk + item.atk
            hp = hp + item.hp
            def = def + item.def
            if item.sub then
                for i = 1, #item.sub do
                    add(s, item.sub[i][1], item.sub[i][2])
                end
            end
        end
    end

    -- 수집품 보유 효과
    for kind, cfg in pairs(D.COLLECTION) do
        for id, own in pairs(db[kind].owned) do
            local def2 = cfg.byId[id]
            if def2 and def2.own then
                add(s, def2.own[1], def2.own[2] * own.lv)
            end
        end
    end

    -- 탑승 효과
    local mountId = db.mount.slots[1]
    if mountId and db.mount.owned[mountId] then
        local mdef = D.MOUNT_BY_ID[mountId]
        if mdef then
            addBonus(s, mdef.ride, 1 + 0.1 * (db.mount.owned[mountId].lv - 1))
        end
    end

    -- 유물
    for id, lv in pairs(db.relic) do
        local rdef = D.RELIC_BY_ID[id]
        if rdef and lv > 0 then
            add(s, rdef.stat, rdef.val * lv)
        end
    end

    -- 전문 기술
    for _, r in ipairs(D.RESEARCH) do
        local lv = db.research.levels[r.key] or 0
        if lv > 0 and r.stat then
            add(s, r.stat, r.val * lv)
        end
    end

    -- 전직
    for i = 1, db.hero.rank do
        local rank = D.RANKS[i]
        if rank and rank.bonus then addBonus(s, rank.bonus) end
    end
    local class = D.CLASSES[db.hero.class] or D.CLASSES.adventurer
    addBonus(s, class.bonus)
    if db.hero.spec and class.specs then
        for _, spec in ipairs(class.specs) do
            if spec.key == db.hero.spec then addBonus(s, spec.bonus) end
        end
    end

    -- 상한
    for key, def2 in pairs(D.STAT) do
        if def2.cap and s[key] > def2.cap then s[key] = def2.cap end
    end

    s.atk = atk * (1 + s.atkp / 100)
    s.hp = hp * (1 + s.hpp / 100)
    s.def = def * (1 + s.defp / 100)
    s.aps = min(5, 1 + s.aspd / 100)          -- 초당 공격 횟수
    s.ranged = class.ranged and true or false
    s.power = F.Power(s)
    return s
end

function F.Power(s)
    local offense = s.atk * (1 + s.crit / 100 * (s.critdmg / 100 - 1)) * s.aps * (1 + s.combo / 100 * 0.8)
        * (1 + (s.basic * 0.5 + s.skill * 0.3 + s.pet * 0.2 + s.boss * 0.2) / 100)
    local defense = (s.hp * 0.25 + s.def * 2.5) * (1 + s.dodge / 100)
        * (1 + s.regen * 0.05 + s.lifesteal / 100 + s.counter / 100 * 0.3 + s.stun / 100 * 0.5)
    return offense * 3 + defense
end

function ns:Recalc()
    self.stats = self:ComputeStats()
    self:Fire("STATS", self.stats)
end

-- ---------------------------------------------------------------- 경험치
function ns:AddXP(amount)
    local hero = self.db.hero
    local stats = self.stats
    if stats then amount = amount * (1 + stats.xp / 100) end
    hero.xp = hero.xp + amount
    local leveled = false
    local need = F.XPNeed(hero.level)
    while hero.xp >= need do
        hero.xp = hero.xp - need
        hero.level = hero.level + 1
        leveled = true
        need = F.XPNeed(hero.level)
    end
    if leveled then
        self:Recalc()
        self:Fire("LEVEL_UP", hero.level)
        self:Fire("PROGRESS", "heroLevel")
    end
    self:Fire("XP")
end

-- ---------------------------------------------------------------- 전직
-- 다음 전직 단계 정보 (없으면 nil)
function ns:NextRank()
    local hero = self.db.hero
    local rank = D.RANKS[hero.rank + 1]
    if not rank then return nil end
    return rank, hero.level >= rank.level
end

-- choice: 직업 키 또는 전문화 키 (선택이 필요한 단계에서만)
function ns:Advance(choice)
    local hero = self.db.hero
    local rank, ready = self:NextRank()
    if not rank or not ready then return false end
    if rank.choose == "class" then
        if not D.CLASSES[choice] or choice == "adventurer" then return false end
        hero.class = choice
    elseif rank.choose == "spec" then
        local class = D.CLASSES[hero.class]
        local ok = false
        for _, spec in ipairs(class.specs or {}) do
            if spec.key == choice then ok = true end
        end
        if not ok then return false end
        hero.spec = choice
    end
    hero.rank = hero.rank + 1
    self:Recalc()
    self:Fire("ADVANCE", hero.rank)
    return true
end

ns:RegisterInit(function()
    ns:Recalc()
end)
