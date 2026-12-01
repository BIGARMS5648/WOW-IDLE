-- 퀘스트: 메인(안내) 퀘스트, 일일 임무, 업적
local _, ns = ...
local U, D = ns.U, ns.Data

local floor, min = math.floor, math.min

local Quests = {}
ns.Quests = Quests

-- ================================================================ 메인 퀘스트
-- 8종류가 순환하며 목표치가 점점 커진다.
-- rel = true 면 수락 시점부터의 증가량, 아니면 누적 수치 기준
local KINDS = {
    { stat = "chestOpened", rel = true, text = "상자 %d회 열기", target = function(t) return min(200, 10 + 10 * t) end },
    { stat = "bestStage", text = "스테이지 %d 돌파", target = function(t) return 3 * (t + 1) end },
    { stat = "kills", rel = true, text = "몬스터 %d마리 처치", target = function(t) return min(500, 30 + 20 * t) end },
    { stat = "heroLevel", text = "영웅 레벨 %d 달성", target = function(t) return 5 * (t + 1) end,
      reward = { skillTicket = 5, petTicket = 5 } },
    { stat = "sold", rel = true, text = "장비 %d개 판매", target = function(t) return min(200, 10 + 10 * t) end },
    { stat = "chestLevel", text = "상자 레벨 %d 달성", target = function(t) return min(ns.C.CHEST_MAX, 2 + t) end,
      reward = { speedup = 10 } },
    { stat = "gachaPulls", rel = true, text = "주문/동료 뽑기 %d회", target = function(t) return min(50, 5 + 5 * t) end,
      reward = { skillTicket = 3, petTicket = 3 } },
    { stat = "bossKills", rel = true, text = "보스 %d회 처치", target = function(t) return min(10, 2 + t) end },
}

function Quests:MainInfo()
    local q = ns.db.quest
    local i = q.main
    local kind = KINDS[(i - 1) % #KINDS + 1]
    local tier = floor((i - 1) / #KINDS)
    local target = kind.target(tier)
    local value = ns:GetStat(kind.stat)
    if kind.rel then
        if q.baseIndex ~= i then
            q.baseIndex = i
            q.baseValue = value
        end
        value = value - (q.baseValue or 0)
    end
    local reward = { gem = min(60, 20 + 2 * tier), key = min(60, 10 + 2 * tier) }
    if kind.reward then
        for k, v in pairs(kind.reward) do reward[k] = v end
    end
    return {
        index = i,
        text = string.format(kind.text, target),
        value = min(value, target), target = target,
        done = value >= target,
        reward = reward,
    }
end

function Quests:ClaimMain()
    local info = self:MainInfo()
    if not info.done then return false end
    local q = ns.db.quest
    q.main = q.main + 1
    q.baseIndex = nil
    ns:GiveRewards(info.reward, "퀘스트 완료")
    ns:Fire("QUEST")
    return true
end

-- ================================================================ 일일 임무
local DAILY_STAT = {
    chestOpened = "chest", kills = "kill", sold = "sell", bossTry = "boss",
    gachaPulls = "gacha", dungeonRuns = "dungeon", mined = "mine", afk = "afk",
}

function Quests:CheckDaily()
    local daily = ns.db.quest.daily
    local day = U.DayKey()
    if daily.day ~= day then
        daily.day = day
        daily.prog = {}
        daily.claimed = {}
        daily.chests = {}
        daily.points = 0
        ns:Fire("QUEST")
    end
    daily.points = daily.points or 0
end

function Quests:DailyInfo(def)
    local daily = ns.db.quest.daily
    local value = min(daily.prog[def.key] or 0, def.n)
    return value, def.n, value >= def.n, daily.claimed[def.key]
end

function Quests:ClaimDaily(key)
    local daily = ns.db.quest.daily
    for _, def in ipairs(D.DAILY) do
        if def.key == key then
            local _, _, done, claimed = self:DailyInfo(def)
            if not done or claimed then return false end
            daily.claimed[key] = true
            daily.points = (daily.points or 0) + def.pts
            ns:GiveRewards({ gem = 10 }, "일일 임무 완료")
            ns:Fire("QUEST")
            return true
        end
    end
    return false
end

function Quests:ClaimDailyChest(index)
    local daily = ns.db.quest.daily
    local chest = D.DAILY_CHESTS[index]
    if not chest or daily.chests[index] or (daily.points or 0) < chest.pts then return false end
    daily.chests[index] = true
    ns:GiveRewards(chest.reward, "일일 활약도 보상")
    ns:Fire("QUEST")
    return true
end

-- ================================================================ 업적
function Quests:AchInfo(def)
    local claimed = ns.db.quest.ach[def.key] or 0
    local nextTier = def.tiers[claimed + 1]
    local value = ns:GetStat(def.stat)
    return {
        claimed = claimed,
        target = nextTier,
        value = value,
        done = nextTier ~= nil and value >= nextTier,
        complete = nextTier == nil,
        reward = { gem = 50 * (claimed + 1) },
    }
end

function Quests:ClaimAch(key)
    for _, def in ipairs(D.ACHIEVEMENTS) do
        if def.key == key then
            local info = self:AchInfo(def)
            if not info.done then return false end
            ns.db.quest.ach[key] = info.claimed + 1
            ns:GiveRewards(info.reward, "업적 달성: " .. def.name)
            ns:Fire("QUEST")
            return true
        end
    end
    return false
end

-- 받을 수 있는 보상이 있는지 (알림 점 표시용)
function Quests:HasClaimable()
    local daily = ns.db.quest.daily
    for _, def in ipairs(D.DAILY) do
        local _, _, done, claimed = self:DailyInfo(def)
        if done and not claimed then return true end
    end
    for i, chest in ipairs(D.DAILY_CHESTS) do
        if not daily.chests[i] and (daily.points or 0) >= chest.pts then return true end
    end
    for _, def in ipairs(D.ACHIEVEMENTS) do
        if self:AchInfo(def).done then return true end
    end
    return false
end

-- ---------------------------------------------------------------- 진행도 수집
ns:On("PROGRESS", function(key, amount)
    local dkey = DAILY_STAT[key]
    if dkey and amount then
        local daily = ns.db.quest.daily
        daily.prog[dkey] = (daily.prog[dkey] or 0) + amount
    end
    ns:Fire("QUEST_PROGRESS")
end)

ns:RegisterInit(function()
    Quests:CheckDaily()
end)
