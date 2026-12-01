-- 도전 콘텐츠: 일일 던전, 첨탑
local _, ns = ...
local U, D, F = ns.U, ns.Data, ns.F

local floor = math.floor

local Challenge = {}
ns.Challenge = Challenge

-- ---------------------------------------------------------------- 공통
function Challenge:InSpecial()
    local enc = ns.Battle.enc
    return enc and (enc.mode == "dungeon" or enc.mode == "tower")
end

function Challenge:CheckDaily()
    local data = ns.db.dungeon
    local day = U.DayKey()
    if data.day ~= day then
        data.day = day
        for _, d in ipairs(D.DUNGEONS) do
            data.tickets[d.key] = D.DUNGEON_TICKETS
        end
        ns:Fire("DUNGEON")
    end
end

function Challenge:Tickets(key)
    return ns.db.dungeon.tickets[key] or 0
end

function Challenge:Unlocked(def)
    return ns.db.stage.best + 1 >= def.unlock
end

-- ---------------------------------------------------------------- 던전
function Challenge:DungeonBest(key)
    return ns.db.dungeon.best[key] or 0
end

function Challenge:DungeonReward(key, lv)
    local level = ns.db.hero.level
    if key == "deadmines" then
        return { gold = F.SellGold(level, 3) * 150 * (1 + 0.1 * lv) }
    elseif key == "brd" then
        return { key = 50 + 5 * lv, speedup = 10 + lv }
    elseif key == "scholo" then
        return { skillTicket = 6 + floor(lv / 2), gem = 40 + 2 * lv }
    elseif key == "zf" then
        return { petTicket = 6 + floor(lv / 2), mountTicket = 1 + floor(lv / 4) }
    elseif key == "strat" then
        return { shard = 20 + 5 * lv }
    end
end

local function dungeonStage(def, lv)
    return def.unlock + (lv - 1) * 5
end

function Challenge:EnterDungeon(key)
    local def = D.DUNGEON_BY_KEY[key]
    if not def or not self:Unlocked(def) then return false, "locked" end
    if self:InSpecial() then return false, "busy" end
    if self:Tickets(key) <= 0 then return false, "ticket" end
    local lv = self:DungeonBest(key) + 1
    local s = dungeonStage(def, lv)
    local zoneMobs = D.StageInfo(s).zone.mobs
    ns:AddStat("bossTry", 1)
    ns.Battle:Start({
        mode = "dungeon", label = def.name .. " " .. lv .. "단계", zone = def,
        timeLimit = 45, fullHeal = true, intro = 1.2,
        nextWave = function(wave)
            if wave == 1 then
                local hp, atk, mdef = F.MobStats(s, false)
                local list = {}
                for i = 1, 3 do
                    local m = zoneMobs[(i - 1) % #zoneMobs + 1]
                    list[i] = { name = m.name, s = m.s, tint = m.tint, k = m.k, ranged = m.ranged, hp = hp * 1.5, atk = atk, def = mdef, aps = 0.6 }
                end
                return list
            elseif wave == 2 then
                local hp, atk, mdef = F.MobStats(s, true)
                return { { name = def.boss.name, s = def.boss.s, tint = def.boss.tint, k = def.boss.k, hp = hp * 1.4, atk = atk, def = mdef, aps = 0.8, boss = true } }
            end
        end,
        onWin = function()
            local data = ns.db.dungeon
            data.best[key] = lv
            data.tickets[key] = math.max(0, (data.tickets[key] or 0) - 1)
            ns:AddStat("dungeonRuns", 1)
            ns:GiveRewards(Challenge:DungeonReward(key, lv), def.name .. " " .. lv .. "단계 돌파")
            ns:Fire("DUNGEON")
        end,
        onLose = function()
            ns:Fire("TOAST", def.name .. " 공략 실패. 입장권은 소모되지 않았습니다.")
        end,
    })
    return true
end

-- 소탕: 가장 높이 돌파한 단계의 보상을 즉시 획득
function Challenge:Sweep(key)
    local def = D.DUNGEON_BY_KEY[key]
    local best = self:DungeonBest(key)
    if not def or best <= 0 then return false, "best" end
    if self:Tickets(key) <= 0 then return false, "ticket" end
    local data = ns.db.dungeon
    data.tickets[key] = data.tickets[key] - 1
    ns:AddStat("dungeonRuns", 1)
    ns:GiveRewards(self:DungeonReward(key, best), def.name .. " 소탕")
    ns:Fire("DUNGEON")
    return true
end

-- ---------------------------------------------------------------- 첨탑
function Challenge:TowerReward(f)
    local reward = { gem = 20, shard = 6 + floor(f / 5) }
    if f % 5 == 0 then
        reward.skillTicket = 5
        reward.petTicket = 5
    end
    if f % 10 == 0 then
        reward.mountTicket = 2
        reward.gem = 100
    end
    return reward
end

function Challenge:EnterTower()
    local def = D.TOWER
    if ns.db.stage.best + 1 < def.unlock then return false, "locked" end
    if self:InSpecial() then return false, "busy" end
    local f = ns.db.tower.floor + 1
    local s = def.unlock + (f - 1) * 4
    local boss = def.bosses[(f - 1) % #def.bosses + 1]
    ns:AddStat("bossTry", 1)
    ns.Battle:Start({
        mode = "tower", label = def.name .. " " .. f .. "층", zone = def,
        timeLimit = 30, fullHeal = true, intro = 1.2,
        nextWave = function(wave)
            if wave == 1 then
                local hp, atk, mdef = F.MobStats(s, true)
                return { { name = boss.name, s = boss.s, tint = boss.tint, k = boss.k, hp = hp * 1.3, atk = atk * 1.1, def = mdef, aps = 0.8, boss = true } }
            end
        end,
        onWin = function()
            ns.db.tower.floor = f
            ns:GiveRewards(Challenge:TowerReward(f), def.name .. " " .. f .. "층 돌파")
            ns:Fire("PROGRESS", "towerFloor")
            ns:Fire("DUNGEON")
        end,
        onLose = function()
            ns:Fire("TOAST", def.name .. " " .. f .. "층 공략 실패.")
        end,
    })
    return true
end

-- 진행 중인 도전을 포기하고 모험으로 복귀
function Challenge:Leave()
    if self:InSpecial() then
        ns.Stage:Farm()
    end
end

ns:RegisterInit(function()
    Challenge:CheckDaily()
end)
