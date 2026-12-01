-- 수집: 주문 / 동료 / 탈것 뽑기와 장착, 유물 강화
local _, ns = ...
local U, D = ns.U, ns.Data

local Collect = {}
ns.Collect = Collect

local random = math.random

-- ---------------------------------------------------------------- 뽑기
-- 반환: 뽑기 레벨, 현재 누적, 다음 레벨 필요 누적(없으면 nil)
function Collect:GachaLevel(kind)
    local pulls = ns.db[kind].pulls
    local level = 1
    for i, need in ipairs(D.GACHA_LEVEL_PULLS) do
        if pulls >= need then level = i end
    end
    return level, pulls, D.GACHA_LEVEL_PULLS[level + 1]
end

local function pickByRarity(cfg, rarity)
    local pool = {}
    for _, def in ipairs(cfg.list) do
        if def.r == rarity then pool[#pool + 1] = def end
    end
    while #pool == 0 and rarity > 1 do
        rarity = rarity - 1
        for _, def in ipairs(cfg.list) do
            if def.r == rarity then pool[#pool + 1] = def end
        end
    end
    return pool[random(1, #pool)]
end

function Collect:SlotCount(kind)
    if kind == "mount" then return 1 end
    return ns.Stage:UnlockedSlots()
end

function Collect:IsEquipped(kind, id)
    local slots = ns.db[kind].slots
    for i = 1, D.COLLECTION[kind].slots do
        if slots[i] == id then return i end
    end
    return nil
end

-- 획득 처리. 반환: isNew, leveled
function Collect:Add(kind, id)
    local data = ns.db[kind]
    local own = data.owned[id]
    if not own then
        data.owned[id] = { lv = 1, cnt = 0 }
        -- 빈 슬롯이 있으면 자동 장착
        if not self:IsEquipped(kind, id) then
            for slot = 1, self:SlotCount(kind) do
                if not data.slots[slot] then
                    data.slots[slot] = id
                    break
                end
            end
        end
        return true, false
    end
    own.cnt = own.cnt + 1
    local leveled = false
    while own.lv < D.COLLECT_MAX_LEVEL and own.cnt >= D.CollectNeed(own.lv) do
        own.cnt = own.cnt - D.CollectNeed(own.lv)
        own.lv = own.lv + 1
        leveled = true
    end
    return false, leveled
end

-- pay: "ticket" 또는 "gem"
function Collect:PullCost(kind, count, pay)
    local cfg = D.COLLECTION[kind]
    if pay == "gem" then return "gem", cfg.gem * count end
    return cfg.ticket, count
end

function Collect:Pull(kind, count, pay)
    local cfg = D.COLLECTION[kind]
    local cur, cost = self:PullCost(kind, count, pay)
    if not ns:Spend(cur, cost) then return nil, cur end
    local results = {}
    for i = 1, count do
        local level = self:GachaLevel(kind)
        local rarity = U.WeightedPick(D.GACHA_RATES[level])
        local def = pickByRarity(cfg, rarity)
        local isNew, leveled = self:Add(kind, def.id)
        results[i] = { def = def, isNew = isNew, leveled = leveled }
        ns.db[kind].pulls = ns.db[kind].pulls + 1
    end
    ns:AddStat("gachaPulls", count)
    ns:Recalc()
    ns:Fire("COLLECTION", kind)
    ns:Fire("LOADOUT")
    return results
end

function Collect:Equip(kind, id, slot)
    local data = ns.db[kind]
    if not data.owned[id] then return false end
    if slot > self:SlotCount(kind) then return false end
    local prev = self:IsEquipped(kind, id)
    local other = data.slots[slot]
    data.slots[slot] = id
    if prev and prev ~= slot then
        data.slots[prev] = other     -- 자리 맞바꾸기
    end
    ns:Recalc()
    ns:Fire("COLLECTION", kind)
    ns:Fire("LOADOUT")
    return true
end

-- 가장 앞의 빈 슬롯에 장착. 빈 슬롯이 없으면 마지막 슬롯을 교체
function Collect:EquipAuto(kind, id)
    local data = ns.db[kind]
    local n = self:SlotCount(kind)
    if n <= 0 then return false end
    if self:IsEquipped(kind, id) then return true end
    for slot = 1, n do
        if not data.slots[slot] then return self:Equip(kind, id, slot) end
    end
    return self:Equip(kind, id, n)
end

function Collect:Unequip(kind, id)
    local data = ns.db[kind]
    local slot = self:IsEquipped(kind, id)
    if not slot then return false end
    data.slots[slot] = nil
    ns:Recalc()
    ns:Fire("COLLECTION", kind)
    ns:Fire("LOADOUT")
    return true
end

-- 스테이지 진행으로 슬롯이 늘어나면 보유 중인 것 중 좋은 것을 자동으로 채운다
function Collect:FillEmptySlots()
    local changed = false
    for kind, cfg in pairs(D.COLLECTION) do
        local data = ns.db[kind]
        for slot = 1, self:SlotCount(kind) do
            if not data.slots[slot] then
                local best
                for id in pairs(data.owned) do
                    local def = cfg.byId[id]
                    if def and not self:IsEquipped(kind, id) and (not best or def.r > best.r) then
                        best = def
                    end
                end
                if best then
                    data.slots[slot] = best.id
                    changed = true
                end
            end
        end
    end
    if changed then
        ns:Recalc()
        ns:Fire("LOADOUT")
    end
end

ns:On("STAGE_CHANGED", function()
    Collect:FillEmptySlots()
end)

-- ---------------------------------------------------------------- 유물
function Collect:RelicLevel(id)
    return ns.db.relic[id] or 0
end

function Collect:RelicUpgrade(id)
    local lv = self:RelicLevel(id)
    if lv >= D.RELIC_MAX_LEVEL then return false end
    if not ns:Spend("shard", D.RelicCost(lv)) then return false end
    ns.db.relic[id] = lv + 1
    ns:Recalc()
    ns:Fire("RELIC", id)
    return true
end
