-- 저장 데이터, 재화, 보상 지급
local _, ns = ...
local U, D = ns.U, ns.Data

local DEFAULTS = {
    version = 1,
    hero = { level = 1, xp = 0, rank = 0, class = "adventurer" },
    cur = {
        gold = 0, gem = 100, key = 80, skillTicket = 5, petTicket = 5, mountTicket = 0,
        shard = 0, ore = 0, pick = 20, speedup = 10,
    },
    gear = {},
    chest = {
        level = 1,
        auto = { on = false, sellQ = 0, equip = true, keep = {} },
    },
    stage = { cur = 1, best = 0, auto = true },
    skill = { owned = {}, slots = {}, pulls = 0 },
    pet = { owned = {}, slots = {}, pulls = 0 },
    mount = { owned = {}, slots = {}, pulls = 0 },
    relic = {},
    research = { levels = {} },
    dungeon = { day = 0, tickets = {}, best = {} },
    tower = { floor = 0 },
    mine = { depth = 1, pickAt = 0 },
    quest = {
        main = 1, base = {},
        daily = { day = 0, prog = {}, claimed = {}, chests = {} },
        ach = {},
    },
    shop = { day = 0, bought = {} },
    stats = { kills = 0, chestOpened = 0, bossKills = 0, gachaPulls = 0, dungeonRuns = 0, sold = 0, mined = 0, afk = 0 },
    offline = { last = 0 },
    settings = { scale = 1.0, sound = true, speed = 1, dmgText = true, minimap = true, minimapAngle = 205 },
}

function ns:InitDB()
    if type(AzerothIdleDB) ~= "table" then
        AzerothIdleDB = {}
    end
    self.db = U.Defaults(AzerothIdleDB, DEFAULTS)
    if self.db.offline.last == 0 then
        self.db.offline.last = U.Now()
    end
end

function ns:ResetDB()
    for k in pairs(AzerothIdleDB) do AzerothIdleDB[k] = nil end
    self.db = U.Defaults(AzerothIdleDB, DEFAULTS)
    self.db.offline.last = U.Now()
end

-- ---------------------------------------------------------------- 재화
function ns:Has(kind, amount)
    return (self.db.cur[kind] or 0) >= amount
end

function ns:Give(kind, amount)
    if not amount or amount == 0 then return end
    local cur = self.db.cur
    cur[kind] = (cur[kind] or 0) + amount
    if kind ~= "gold" then
        cur[kind] = math.floor(cur[kind] + 0.5)
    end
    self:Fire("CURRENCY", kind)
end

function ns:Spend(kind, amount)
    local cur = self.db.cur
    if (cur[kind] or 0) < amount then return false end
    cur[kind] = cur[kind] - amount
    self:Fire("CURRENCY", kind)
    return true
end

-- reward = { gold = n, gem = n, xp = n, ... }
-- silent 가 아니면 화면에 획득 알림을 띄운다
function ns:GiveRewards(reward, title, silent)
    if not reward then return end
    for kind, amount in pairs(reward) do
        if kind == "xp" then
            self:AddXP(amount)
        elseif D.CURRENCY[kind] then
            self:Give(kind, amount)
        end
    end
    if not silent then
        self:Fire("REWARD", reward, title)
    end
end

function ns:RewardText(reward)
    local parts = {}
    for _, kind in ipairs(D.CURRENCY_ORDER) do
        if reward[kind] and reward[kind] > 0 then
            parts[#parts + 1] = D.CURRENCY[kind].name .. " " .. U.Num(reward[kind])
        end
    end
    if reward.xp and reward.xp > 0 then
        parts[#parts + 1] = "경험치 " .. U.Num(reward.xp)
    end
    return table.concat(parts, ", ")
end

-- ---------------------------------------------------------------- 통계 / 진행도
function ns:AddStat(key, amount)
    local stats = self.db.stats
    stats[key] = (stats[key] or 0) + (amount or 1)
    self:Fire("PROGRESS", key, amount or 1)
end

-- 업적/퀘스트 판정용 누적 수치
function ns:GetStat(key)
    local db = self.db
    if key == "bestStage" then return db.stage.best end
    if key == "heroLevel" then return db.hero.level end
    if key == "towerFloor" then return db.tower.floor end
    if key == "chestLevel" then return db.chest.level end
    return db.stats[key] or 0
end

function ns:Sound(kit)
    if not self.db.settings.sound then return end
    if kit and PlaySound then
        PlaySound(kit, "SFX")
    end
end
