-- 모험(스테이지) 진행: 웨이브 반복 사냥과 보스 도전
local _, ns = ...
local U, D, C, F = ns.U, ns.Data, ns.C, ns.F

local Stage = { wavesCleared = 0, bossCooldown = 0 }
ns.Stage = Stage

local random = math.random

local function mobSpec(s, zone)
    local m = U.Pick(zone.mobs)
    local hp, atk, def = F.MobStats(s, false)
    return {
        name = m.name, s = m.s, tint = m.tint, k = m.k, ranged = m.ranged,
        hp = hp * U.Rand(0.9, 1.1), atk = atk, def = def, aps = 0.6,
        gold = F.KillGold(s), xp = F.KillXP(s), key = true,
    }
end

local function bossSpec(s, info)
    local hp, atk, def = F.MobStats(s, true)
    local spec
    if info.sub == C.STAGES_PER_ZONE then
        local b = info.zone.boss
        spec = { name = b.name, s = b.s, tint = b.tint, k = b.k }
        hp = hp * 1.5
    else
        -- 중간 스테이지의 보스는 지역 몬스터의 정예 개체
        local m = info.zone.mobs[(s - 1) % #info.zone.mobs + 1]
        spec = { name = "정예 " .. m.name, s = m.s, tint = m.tint, k = (m.k or 1) * 1.4, elite = true }
    end
    spec.hp, spec.atk, spec.def = hp, atk, def
    spec.aps = 0.8
    spec.boss = true
    spec.gold = F.KillGold(s) * 15
    spec.xp = F.KillXP(s) * 15
    return spec
end

local function onKill(e)
    local stats = ns.stats
    if e.gold then ns:Give("gold", e.gold * (1 + stats.gold / 100)) end
    if e.xp then ns:AddXP(e.xp) end
    if e.key and U.Chance(C.KEY_DROP * (1 + stats.keydrop / 100)) then
        ns:Give("key", 1)
        ns:Fire("B_LOOT", e, "key")
    end
    ns:AddStat("kills", 1)
end

-- 현재 스테이지에서 웨이브를 끝없이 반복한다
function Stage:Farm()
    local db = ns.db
    local s = db.stage.cur
    local info = D.StageInfo(s)
    ns.Battle:Start({
        mode = "stage", stage = s, label = D.StageLabel(s), zone = info.zone,
        nextWave = function()
            local list = {}
            for i = 1, random(3, 4) do
                list[i] = mobSpec(s, info.zone)
            end
            return list
        end,
        onKill = onKill,
        onWaveClear = function()
            Stage.wavesCleared = Stage.wavesCleared + 1
            if Stage.bossCooldown > 0 then Stage.bossCooldown = Stage.bossCooldown - 1 end
            ns:Fire("STAGE_PROGRESS")
            if db.stage.auto and Stage:BossReady() and Stage.bossCooldown <= 0 then
                Stage:ChallengeBoss()
            end
        end,
        onLose = function()
            -- 사냥 중 쓰러지면 한 스테이지 물러나 힘을 기른다
            Stage.wavesCleared = 0
            Stage.bossCooldown = 20
            if db.stage.cur > 1 then
                db.stage.cur = db.stage.cur - 1
                ns:Fire("TOAST", "영웅이 쓰러져 이전 스테이지로 물러납니다.")
                ns:Fire("STAGE_CHANGED", db.stage.cur)
            end
        end,
    })
    ns:Fire("STAGE_PROGRESS")
end

function Stage:BossReady()
    return self.wavesCleared >= C.WAVES_PER_STAGE
end

function Stage:CanChallenge()
    local enc = ns.Battle.enc
    return enc and enc.mode == "stage" and ns.Battle.state ~= "end"
end

function Stage:ChallengeBoss()
    if not self:CanChallenge() then return false end
    local db = ns.db
    local s = db.stage.cur
    local info = D.StageInfo(s)
    ns:AddStat("bossTry", 1)
    ns.Battle:Start({
        mode = "boss", stage = s, label = D.StageLabel(s), zone = info.zone,
        timeLimit = C.BOSS_TIME, fullHeal = true, intro = 1.2,
        nextWave = function(wave)
            if wave == 1 then return { bossSpec(s, info) } end
        end,
        onKill = function(e)
            onKill(e)
            ns:AddStat("bossKills", 1)
        end,
        onWin = function()
            Stage:Advance()
        end,
        onLose = function(reason)
            Stage.wavesCleared = 0
            Stage.bossCooldown = 5
            if reason == "timeout" then
                ns:Fire("TOAST", "제한 시간 초과! 더 강해져서 다시 도전하세요.")
            else
                ns:Fire("TOAST", "보스에게 패배했습니다. 장비를 강화해 다시 도전하세요.")
            end
        end,
    })
    return true
end

function Stage:Advance()
    local db = ns.db
    local s = db.stage.cur
    local info = D.StageInfo(s)
    db.stage.cur = s + 1
    self.wavesCleared = 0
    self.bossCooldown = 0
    if s > db.stage.best then
        db.stage.best = s
        local reward = { gem = 10, key = 5 }
        if info.sub == C.STAGES_PER_ZONE then
            reward.gem = 60
            reward.key = 20
        end
        ns:GiveRewards(reward, D.StageLabel(s) .. " 최초 돌파")
        ns:Fire("PROGRESS", "bestStage")
    end
    ns:Fire("STAGE_CHANGED", db.stage.cur)
end

-- 이미 돌파한 스테이지로 되돌아가거나 최고 스테이지로 복귀
function Stage:Goto(s)
    local db = ns.db
    s = U.Clamp(s, 1, db.stage.best + 1)
    if s == db.stage.cur then return end
    db.stage.cur = s
    self.wavesCleared = 0
    self.bossCooldown = 0
    if ns.Battle.enc and (ns.Battle.enc.mode == "stage" or ns.Battle.enc.mode == "boss") then
        self:Farm()
    end
    ns:Fire("STAGE_CHANGED", s)
end

function Stage:SetAuto(on)
    ns.db.stage.auto = on and true or false
    if on then self.bossCooldown = 0 end
    ns:Fire("STAGE_PROGRESS")
end

-- 슬롯 해금 수 (주문/동료)
function Stage:UnlockedSlots()
    local best = ns.db.stage.best
    local n = 0
    for i, need in ipairs(C.SLOT_UNLOCK_STAGE) do
        if best + 1 >= need then n = i end
    end
    return n
end

function Stage:MaxSpeed()
    local best = ns.db.stage.best
    local n = 1
    for i, need in ipairs(C.SPEED_UNLOCK) do
        if best + 1 >= need then n = i end
    end
    return n
end
