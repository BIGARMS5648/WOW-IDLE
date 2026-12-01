-- 방치 보상, 상점, 일일 초기화
local _, ns = ...
local U, D, C, F = ns.U, ns.Data, ns.C, ns.F

local floor, min, max = math.floor, math.min, math.max

-- ================================================================ 방치 보상
local Offline = {}
ns.Offline = Offline

function Offline:Minutes()
    local last = ns.db.offline.last
    local minutes = (U.Now() - last) / 60
    return U.Clamp(minutes, 0, C.OFFLINE_CAP_MIN)
end

-- 분당 획득량 (현재 스테이지 기준, 실제 사냥의 절반 효율)
function Offline:Rates()
    local s = max(1, ns.db.stage.cur)
    local stats = ns.stats
    local mult = 1 + (stats and stats.offline or 0) / 100
    local goldMult = 1 + (stats and stats.gold or 0) / 100
    return {
        gold = F.KillGold(s) * 12 * mult * goldMult,
        xp = F.KillXP(s) * 12 * mult,
        key = 1.5 * mult,
    }
end

function Offline:Pending()
    local minutes = self:Minutes()
    local rates = self:Rates()
    return {
        gold = rates.gold * minutes,
        xp = rates.xp * minutes,
        key = floor(rates.key * minutes),
    }, minutes
end

function Offline:Claim()
    local reward, minutes = self:Pending()
    if minutes < 1 then return false end
    ns.db.offline.last = U.Now()
    ns:AddStat("afk", 1)
    ns:GiveRewards(reward, "방치 보상 (" .. U.Time(minutes * 60) .. ")")
    ns:Fire("OFFLINE")
    return true
end

-- ================================================================ 상점
local Shop = {}
ns.Shop = Shop

function Shop:CheckDaily()
    local shop = ns.db.shop
    local day = U.DayKey()
    if shop.day ~= day then
        shop.day = day
        shop.bought = {}
        ns:Fire("SHOP")
    end
end

function Shop:Bought(key)
    return ns.db.shop.bought[key] or 0
end

-- 반환: 재화 종류, 가격 (무료면 nil)
function Shop:Price(item)
    if item.free then return nil, 0 end
    if item.gem then return "gem", item.gem end
    local bought = self:Bought(item.key)
    return "gold", floor(item.gold * F.SellGold(ns.db.hero.level, 2) * (1 + 0.5 * bought))
end

function Shop:CanBuy(item)
    if item.daily and self:Bought(item.key) >= item.daily then return false, "limit" end
    local cur, price = self:Price(item)
    if cur and not ns:Has(cur, price) then return false, cur end
    return true
end

function Shop:Buy(key)
    local item
    for _, it in ipairs(D.SHOP) do
        if it.key == key then item = it end
    end
    if not item then return false end
    local ok, reason = self:CanBuy(item)
    if not ok then return false, reason end
    local cur, price = self:Price(item)
    if cur then ns:Spend(cur, price) end
    ns.db.shop.bought[key] = self:Bought(key) + 1
    if item.special == "ticket" then
        local tickets = ns.db.dungeon.tickets
        for _, d in ipairs(D.DUNGEONS) do
            tickets[d.key] = (tickets[d.key] or 0) + 1
        end
        ns:Fire("DUNGEON")
        ns:Fire("TOAST", "모든 던전 입장권 +1")
    else
        ns:GiveRewards(item.reward, item.name)
    end
    ns:Fire("SHOP")
    return true
end

-- ================================================================ 일일 초기화 / 저장
local timer = 0
ns:On("TICK", function(dt)
    timer = timer + dt
    if timer < 30 then return end
    timer = 0
    Shop:CheckDaily()
    ns.Challenge:CheckDaily()
    ns.Quests:CheckDaily()
end)

ns:RegisterInit(function()
    Shop:CheckDaily()
end)
