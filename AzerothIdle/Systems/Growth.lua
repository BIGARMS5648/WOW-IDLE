-- 전문 기술(연구)과 광산
local _, ns = ...
local U, D, F = ns.U, ns.Data, ns.F

local floor, max, min, random = math.floor, math.max, math.min, math.random

-- ================================================================ 전문 기술
local Research = {}
ns.Research = Research

function Research:Level(key)
    return ns.db.research.levels[key] or 0
end

function Research:Start(key)
    local data = ns.db.research
    if data.active then return false, "busy" end
    local def
    for _, r in ipairs(D.RESEARCH) do
        if r.key == key then def = r end
    end
    if not def then return false end
    local lv = self:Level(key)
    if lv >= def.max then return false, "max" end
    if not ns:Spend("ore", D.ResearchCost(lv)) then return false, "ore" end
    data.active = { key = key, finish = U.Now() + D.ResearchTime(lv) }
    ns:Fire("RESEARCH")
    return true
end

function Research:Remaining()
    local active = ns.db.research.active
    if not active then return nil end
    return max(0, active.finish - U.Now())
end

function Research:Check()
    local data = ns.db.research
    local active = data.active
    if active and U.Now() >= active.finish then
        data.levels[active.key] = (data.levels[active.key] or 0) + 1
        data.active = nil
        ns:Recalc()
        ns:Fire("RESEARCH")
        ns:Fire("TOAST", "전문 기술 연구가 완료되었습니다.")
    end
end

function Research:SpeedUp()
    local active = ns.db.research.active
    local remain = self:Remaining()
    if not active or remain <= 0 then return false end
    local use = min(math.ceil(remain / 60), ns.db.cur.speedup or 0)
    if use <= 0 then return false end
    ns:Spend("speedup", use)
    active.finish = active.finish - use * 60
    self:Check()
    ns:Fire("RESEARCH")
    return true
end

function Research:GemFinishCost()
    local remain = self:Remaining()
    if not remain then return 0 end
    return math.ceil(remain / 60) * 2
end

function Research:GemFinish()
    local active = ns.db.research.active
    if not active then return false end
    if not ns:Spend("gem", self:GemFinishCost()) then return false end
    active.finish = U.Now()
    self:Check()
    return true
end

-- ================================================================ 광산
local Mine = {}
ns.Mine = Mine

function Mine:Unlocked()
    return ns.db.stage.best + 1 >= D.MINE.unlock
end

function Mine:PickCap()
    return D.MINE.pickCap + 2 * Research:Level("mining")
end

function Mine:RegenTime()
    return D.MINE.pickRegen / (1 + 0.04 * Research:Level("mining"))
end

-- 시간 경과에 따른 곡괭이 회복
function Mine:UpdatePicks()
    local db = ns.db
    local now = U.Now()
    local cap = self:PickCap()
    if db.mine.pickAt == 0 then db.mine.pickAt = now end
    if db.cur.pick >= cap then
        db.mine.pickAt = now
        return
    end
    local regen = self:RegenTime()
    local n = floor((now - db.mine.pickAt) / regen)
    if n > 0 then
        local add = min(n, cap - db.cur.pick)
        db.mine.pickAt = db.mine.pickAt + n * regen
        ns:Give("pick", add)
        if db.cur.pick >= cap then db.mine.pickAt = now end
    end
end

function Mine:NextPickIn()
    local db = ns.db
    if db.cur.pick >= self:PickCap() then return nil end
    return max(0, self:RegenTime() - (U.Now() - db.mine.pickAt))
end

function Mine:NewBoard()
    local cfg = D.MINE
    local weights = {}
    for i, t in ipairs(cfg.tiles) do weights[i] = t.w end
    local tiles = {}
    local total = cfg.cols * cfg.rows
    for i = 1, total do
        local kind = cfg.tiles[U.WeightedPick(weights)].kind
        tiles[i] = { kind = kind, hp = random(1, 100) <= 30 and 2 or 1 }
    end
    -- 맨 아랫줄 어딘가에 다음 층으로 가는 갱도
    local exit = total - random(0, cfg.cols - 1)
    tiles[exit].kind = "exit"
    tiles[exit].hp = 2
    ns.db.mine.board = { tiles = tiles }
    ns:Fire("MINE")
end

function Mine:Board()
    if not ns.db.mine.board then self:NewBoard() end
    return ns.db.mine.board
end

function Mine:CanDig(i)
    local cfg = D.MINE
    local board = self:Board()
    local tile = board.tiles[i]
    if not tile or tile.open then return false end
    local col = (i - 1) % cfg.cols
    local row = floor((i - 1) / cfg.cols)
    if row == 0 then return true end
    local function open(c, r)
        if c < 0 or c >= cfg.cols or r < 0 or r >= cfg.rows then return false end
        local t = board.tiles[r * cfg.cols + c + 1]
        return t and t.open
    end
    return open(col - 1, row) or open(col + 1, row) or open(col, row - 1) or open(col, row + 1)
end

local function tileReward(kind, depth)
    local level = ns.db.hero.level
    if kind == "ore" then
        return { ore = random(6, 10) + depth * 2 }
    elseif kind == "gold" then
        return { gold = F.SellGold(level, 3) * (8 + depth) }
    elseif kind == "key" then
        return { key = 3 + floor(depth / 4) }
    elseif kind == "gem" then
        return { gem = 5 + floor(depth / 3) }
    elseif kind == "speedup" then
        return { speedup = 5 + floor(depth / 5) }
    end
    return nil
end

-- 반환: ok, 보상(타일이 열렸을 때)
function Mine:Dig(i)
    if not self:CanDig(i) then return false end
    if not ns:Spend("pick", 1) then return false, "pick" end
    local board = self:Board()
    local tile = board.tiles[i]
    tile.hp = tile.hp - 1
    ns:AddStat("mined", 1)
    local reward
    if tile.hp <= 0 then
        tile.open = true
        if tile.kind == "exit" then
            board.exit = true
        else
            reward = tileReward(tile.kind, ns.db.mine.depth)
            if reward then ns:GiveRewards(reward, nil, true) end
        end
    end
    ns:Fire("MINE", i, reward)
    return true, reward
end

function Mine:Descend()
    local board = self:Board()
    if not board.exit then return false end
    ns.db.mine.depth = ns.db.mine.depth + 1
    self:NewBoard()
    ns:GiveRewards({ ore = 20 + ns.db.mine.depth * 5 }, "광산 " .. ns.db.mine.depth .. "층 도달")
    return true
end

-- ---------------------------------------------------------------- 틱
local timer = 0
ns:On("TICK", function(dt)
    timer = timer + dt
    if timer < 1 then return end
    timer = 0
    Research:Check()
    Mine:UpdatePicks()
end)
