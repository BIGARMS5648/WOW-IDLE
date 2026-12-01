-- 자동 전투 시뮬레이션
-- 화면 표시와 분리되어 있으며, UI\Scene.lua 가 B_* 이벤트를 받아 3D 모델로 연출한다.
--
-- 전투 묶음(encounter) 형식:
--   { mode = "stage"|"boss"|"dungeon"|"tower", label = "...", zone = 배경 정보,
--     timeLimit = 초(선택), fullHeal = bool,
--     nextWave = function(waveIndex) -> 적 목록 또는 nil(승리),
--     onKill = function(enemy), onWaveClear = function(waveIndex),
--     onWin = function(), onLose = function(reason) }
local _, ns = ...
local U, D, C, F = ns.U, ns.Data, ns.C, ns.F

local min, max, random = math.min, math.max, math.random

local Battle = {
    enemies = {},
    pending = {},
    pets = {},
    skills = {},
    state = "idle",
    wave = 0,
}
ns.Battle = Battle

local hero = { x = C.HERO_X, hp = 1, maxhp = 1, alive = true, atkTimer = 0, buffs = {}, isHero = true }
Battle.hero = hero

local nextId = 0
local gcd = 0

-- ---------------------------------------------------------------- 보조
local function buffSum(key)
    local total = 0
    for i = 1, #hero.buffs do
        total = total + (hero.buffs[i][key] or 0)
    end
    return total
end

function Battle:After(delay, fn)
    self.pending[#self.pending + 1] = { t = delay, fn = fn }
end

-- 가장 앞(영웅과 가까운)에 있는 살아있는 적
function Battle:FrontEnemy()
    local best
    for i = 1, #self.enemies do
        local e = self.enemies[i]
        if e.alive and (not best or e.x < best.x) then best = e end
    end
    return best
end

function Battle:RandomEnemy()
    local alive = {}
    for i = 1, #self.enemies do
        if self.enemies[i].alive then alive[#alive + 1] = self.enemies[i] end
    end
    if #alive == 0 then return nil end
    return alive[random(1, #alive)]
end

function Battle:AliveCount()
    local n = 0
    for i = 1, #self.enemies do
        if self.enemies[i].alive then n = n + 1 end
    end
    return n
end

function Battle:HealHero(amount)
    if not hero.alive or amount <= 0 then return end
    local before = hero.hp
    hero.hp = min(hero.maxhp, hero.hp + amount)
    return hero.hp - before
end

-- ---------------------------------------------------------------- 편성
-- 장착한 주문/동료 구성을 전투용 목록으로 만든다
function Battle:RefreshLoadout()
    local db = ns.db
    local oldCd = {}
    for _, s in ipairs(self.skills) do oldCd[s.def.id] = s.cd end

    local skills = {}
    local class = D.CLASSES[db.hero.class]
    if class and class.skill then
        local mult = db.hero.rank >= 4 and 1.5 or 1
        if db.hero.rank >= 5 then mult = 2 end
        if db.hero.rank >= 6 then mult = 3 end
        skills[#skills + 1] = { def = class.skill, lv = 1, mult = mult, cd = oldCd.class or 2, isClass = true }
    end
    for slot = 1, C.SKILL_SLOTS do
        local id = db.skill.slots[slot]
        local own = id and db.skill.owned[id]
        local def = id and D.SKILL_BY_ID[id]
        if own and def then
            skills[#skills + 1] = { def = def, lv = own.lv, mult = 1 + 0.1 * (own.lv - 1), cd = oldCd[id] or (1.5 + slot), slot = slot }
        end
    end
    self.skills = skills

    local oldTimer = {}
    for _, p in ipairs(self.pets) do oldTimer[p.def.id] = p.timer end
    local pets = {}
    for slot = 1, C.PET_SLOTS do
        local id = db.pet.slots[slot]
        local own = id and db.pet.owned[id]
        local def = id and D.PET_BY_ID[id]
        if own and def then
            pets[#pets + 1] = { def = def, lv = own.lv, mult = 1 + 0.1 * (own.lv - 1), timer = oldTimer[id] or (0.5 + 0.3 * slot), slot = slot }
        end
    end
    self.pets = pets
    ns:Fire("B_LOADOUT")
end

local function syncHeroHP()
    local stats = ns.stats
    if not stats then return end
    local ratio = hero.maxhp > 0 and hero.hp / hero.maxhp or 1
    hero.maxhp = stats.hp
    hero.hp = min(hero.maxhp, max(1, hero.maxhp * ratio))
end

-- ---------------------------------------------------------------- 시작 / 종료
function Battle:Start(enc)
    self.enc = enc
    self.enemies = {}
    self.pending = {}
    self.wave = 0
    self.timeLeft = enc.timeLimit
    self.result = nil
    hero.buffs = {}
    hero.stun = 0
    syncHeroHP()
    if enc.fullHeal or not hero.alive then
        hero.hp = hero.maxhp
    end
    hero.alive = true
    hero.atkTimer = 0.3
    if enc.fullHeal then
        for i, s in ipairs(self.skills) do s.cd = 0.6 + 0.5 * i end
    end
    self.nextSpecs = enc.nextWave(1)
    self.state = "travel"
    self.stateTimer = enc.intro or 0.9
    ns:Fire("B_START", enc)
end

function Battle:Finish(win, reason)
    if self.state == "end" then return end
    self.state = "end"
    self.result = win
    self.reason = reason
    self.stateTimer = win and 0.9 or 1.8
    ns:Fire("B_END", win, self.enc, reason)
end

function Battle:SpawnWave()
    local specs = self.nextSpecs
    self.nextSpecs = nil
    self.wave = self.wave + 1
    self.enemies = {}
    for i, spec in ipairs(specs) do
        nextId = nextId + 1
        -- 덩치가 클수록 영웅에게서 조금 더 떨어져 선다
        local reach = 9 + (spec.boss and 4 or 0) + max(0, (spec.k or 1) - 1) * 5
        local e = {
            id = nextId, index = i,
            name = spec.name, s = spec.s, tint = spec.tint, k = spec.k or 1,
            hp = spec.hp, maxhp = spec.hp, atk = spec.atk, def = spec.def,
            aps = spec.aps or 0.6, boss = spec.boss, elite = spec.elite, ranged = spec.ranged,
            range = spec.ranged and 55 or (reach + 2),
            reach = reach,
            speed = spec.speed or 24,
            x = C.SPAWN_X + (i - 1) * 9,
            timer = 0.4 + 0.25 * i, stun = 0, alive = true,
            gold = spec.gold, xp = spec.xp, key = spec.key,
        }
        self.enemies[i] = e
        ns:Fire("B_SPAWN", e)
    end
    self.state = "fight"
    ns:Fire("B_WAVE", self.wave)
end

-- ---------------------------------------------------------------- 피해 처리
function Battle:StunEnemy(e, dur)
    if not e.alive then return end
    if e.boss then dur = dur * 0.5 end
    if dur > e.stun then e.stun = dur end
    ns:Fire("B_STUN", e, dur)
end

function Battle:DamageEnemy(e, dmg, kind)
    if not e.alive then return end
    e.hp = e.hp - dmg
    ns:Fire("B_HIT", e, dmg, kind)
    if e.hp <= 0 then
        e.hp = 0
        e.alive = false
        ns:Fire("B_DEATH", e)
        local enc = self.enc
        if enc and enc.onKill then enc.onKill(e) end
    end
end

local function heroAtk()
    return ns.stats.atk * (1 + buffSum("atkp") / 100)
end

-- kind: basic / combo / counter
function Battle:HeroStrike(target, kind)
    if not hero.alive then return end
    if not target or not target.alive then
        target = self:FrontEnemy()
        if not target then return end
    end
    local s = ns.stats
    local atk = heroAtk()
    local dmg = atk * U.Rand(0.94, 1.06) * (1 + s.basic / 100)
    local crit = U.Chance(s.crit)
    if crit then dmg = dmg * s.critdmg / 100 end
    if target.boss then dmg = dmg * (1 + s.boss / 100) end
    dmg = F.Mitigate(dmg, atk, target.def)
    self:DamageEnemy(target, dmg, crit and "crit" or kind)
    if s.lifesteal > 0 then
        self:HealHero(min(dmg * s.lifesteal / 100, hero.maxhp * 0.08))
    end
    if kind ~= "counter" and target.alive and U.Chance(s.stun) then
        self:StunEnemy(target, 1.0)
    end
end

function Battle:HeroAttack(target)
    local s = ns.stats
    ns:Fire("B_HERO_ATTACK", target, s.ranged)
    self:HeroStrike(target, "basic")
    -- 연타: 최대 2회까지 이어진다
    if U.Chance(s.combo) then
        self:After(0.16, function()
            ns:Fire("B_HERO_ATTACK", target, s.ranged, true)
            Battle:HeroStrike(target, "combo")
            if U.Chance(s.combo * 0.5) then
                Battle:After(0.16, function()
                    ns:Fire("B_HERO_ATTACK", target, s.ranged, true)
                    Battle:HeroStrike(target, "combo")
                end)
            end
        end)
    end
end

function Battle:EnemyAttack(e)
    if not hero.alive then return end
    local s = ns.stats
    ns:Fire("B_ENEMY_ATTACK", e)
    if U.Chance(s.dodge) then
        ns:Fire("B_HIT", hero, 0, "miss")
        return
    end
    local dmg = F.Mitigate(e.atk * U.Rand(0.9, 1.1), e.atk, s.def)
    hero.hp = hero.hp - dmg
    ns:Fire("B_HIT", hero, dmg, "enemy")
    if hero.hp <= 0 then
        hero.hp = 0
        hero.alive = false
        ns:Fire("B_HERO_DEATH")
        self:Finish(false, "dead")
        return
    end
    if U.Chance(s.counter) then
        self:After(0.12, function()
            ns:Fire("B_HERO_ATTACK", e, false, true)
            Battle:HeroStrike(e, "counter")
        end)
    end
end

-- ---------------------------------------------------------------- 주문
local function skillDamage(skill, target)
    local s = ns.stats
    local atk = heroAtk()
    local dmg = atk * skill.def.coef / 100 * skill.mult * (1 + s.skill / 100) * U.Rand(0.95, 1.05)
    local crit = U.Chance(s.crit)
    if crit then dmg = dmg * s.critdmg / 100 end
    if target.boss then dmg = dmg * (1 + s.boss / 100) end
    return F.Mitigate(dmg, atk, target.def), crit
end

local function skillHit(skill, target)
    if not target or not target.alive or not hero.alive then return end
    local dmg, crit = skillDamage(skill, target)
    ns:Fire("B_SKILL_HIT", skill.def, target)
    Battle:DamageEnemy(target, dmg, crit and "skillcrit" or "skill")
    if skill.def.stun and target.alive then
        Battle:StunEnemy(target, skill.def.stun)
    end
    if skill.def.heal and skill.def.kind ~= "heal" then
        local healed = Battle:HealHero(hero.maxhp * skill.def.heal / 100)
        if healed and healed > 0 then ns:Fire("B_HIT", hero, healed, "heal") end
    end
end

function Battle:Cast(skill)
    local def = skill.def
    local target = self:FrontEnemy()
    ns:Fire("B_SKILL", def, target)
    if def.kind == "single" then
        local delay = def.fx and def.fx.missile and 0.28 or 0.12
        self:After(delay, function() skillHit(skill, target and target.alive and target or Battle:FrontEnemy()) end)
    elseif def.kind == "multi" then
        for i = 1, def.hits or 1 do
            self:After(0.15 * i, function() skillHit(skill, Battle:RandomEnemy()) end)
        end
    elseif def.kind == "aoe" then
        for i = 1, def.hits or 1 do
            self:After(0.2 + 0.4 * (i - 1), function()
                local list = {}
                for _, e in ipairs(Battle.enemies) do
                    if e.alive then list[#list + 1] = e end
                end
                for _, e in ipairs(list) do skillHit(skill, e) end
            end)
        end
    elseif def.kind == "heal" then
        local healed = self:HealHero(hero.maxhp * def.heal / 100 * (1 + 0.05 * (skill.lv - 1)))
        if healed and healed > 0 then ns:Fire("B_HIT", hero, healed, "heal") end
    elseif def.kind == "buff" then
        local b = def.buff
        hero.buffs[#hero.buffs + 1] = { aspd = b.aspd, atkp = b.atkp, t = b.dur * (1 + 0.03 * (skill.lv - 1)) }
    end
end

local function updateSkills(dt)
    gcd = gcd - dt
    local front = Battle:FrontEnemy()
    local inSight = front and front.x <= 96
    for i = 1, #Battle.skills do
        local skill = Battle.skills[i]
        if skill.cd > 0 then
            skill.cd = skill.cd - dt
        elseif gcd <= 0 and inSight then
            local def = skill.def
            local use = true
            if def.kind == "heal" then
                use = hero.hp < hero.maxhp * 0.7
            end
            if use then
                skill.cd = def.cd
                gcd = 0.4
                Battle:Cast(skill)
            end
        end
    end
end

-- ---------------------------------------------------------------- 동료
local function updatePets(dt)
    local s = ns.stats
    for i = 1, #Battle.pets do
        local pet = Battle.pets[i]
        pet.timer = pet.timer - dt
        if pet.timer <= 0 then
            local target = Battle:FrontEnemy()
            if target and target.x <= 92 then
                pet.timer = pet.def.iv
                local atk = heroAtk()
                local dmg = atk * pet.def.coef / 100 * pet.mult * (1 + s.pet / 100) * U.Rand(0.95, 1.05)
                if target.boss then dmg = dmg * (1 + s.boss / 100) end
                dmg = F.Mitigate(dmg, atk, target.def)
                ns:Fire("B_PET_ATTACK", pet, target)
                Battle:DamageEnemy(target, dmg, "pet")
            else
                pet.timer = 0.1
            end
        end
    end
end

-- ---------------------------------------------------------------- 영웅 / 적
local function updateHero(dt)
    local s = ns.stats
    if s.regen > 0 and hero.hp < hero.maxhp then
        hero.hp = min(hero.maxhp, hero.hp + hero.maxhp * s.regen / 100 * dt)
    end
    for i = #hero.buffs, 1, -1 do
        local b = hero.buffs[i]
        b.t = b.t - dt
        if b.t <= 0 then table.remove(hero.buffs, i) end
    end
    local target = Battle:FrontEnemy()
    if not target then return end
    local range = s.ranged and C.RANGED_RANGE or (target.reach + 2.5)
    if target.x - hero.x <= range then
        hero.atkTimer = hero.atkTimer - dt
        if hero.atkTimer <= 0 then
            local aps = min(6, s.aps * (1 + buffSum("aspd") / 100))
            hero.atkTimer = max(hero.atkTimer, -0.2) + 1 / aps
            Battle:HeroAttack(target)
        end
    elseif hero.atkTimer > 0.15 then
        hero.atkTimer = 0.15
    end
end

local function updateEnemies(dt)
    local rank = 0
    for i = 1, #Battle.enemies do
        local e = Battle.enemies[i]
        if e.alive then
            local stop = hero.x + e.reach + rank * 5
            rank = rank + 1
            if e.stun > 0 then
                e.stun = e.stun - dt
                e.moving = false
            else
                if e.x > stop then
                    e.x = max(stop, e.x - e.speed * dt)
                    e.moving = e.x > stop
                else
                    e.moving = false
                end
                local dist = e.x - hero.x
                if (e.ranged and dist <= e.range) or e.x <= stop + 0.5 then
                    e.timer = e.timer - dt
                    if e.timer <= 0 then
                        e.timer = 1 / e.aps
                        Battle:EnemyAttack(e)
                        if Battle.state ~= "fight" then return end
                    end
                end
            end
        end
    end
end

-- ---------------------------------------------------------------- 진행
function Battle:Step(dt)
    local enc = self.enc
    if not enc then return end

    -- 예약된 동작
    local pending = self.pending
    if #pending > 0 then
        local due
        for i = #pending, 1, -1 do
            local p = pending[i]
            p.t = p.t - dt
            if p.t <= 0 then
                table.remove(pending, i)
                due = due or {}
                due[#due + 1] = p
            end
        end
        if due then
            for i = #due, 1, -1 do
                due[i].fn()
                if self.enc ~= enc then return end
            end
        end
    end

    if self.state == "travel" then
        self.stateTimer = self.stateTimer - dt
        local s = ns.stats
        if hero.hp < hero.maxhp then
            hero.hp = min(hero.maxhp, hero.hp + hero.maxhp * (0.04 + s.regen / 100) * dt)
        end
        if self.stateTimer <= 0 then
            self:SpawnWave()
        end
        return
    elseif self.state == "end" then
        self.stateTimer = self.stateTimer - dt
        if self.stateTimer <= 0 then
            local win, reason = self.result, self.reason
            self.enc = nil
            self.state = "idle"
            if win then
                if enc.onWin then enc.onWin() end
            else
                if enc.onLose then enc.onLose(reason) end
            end
            if not self.enc then
                ns.Stage:Farm()
            end
        end
        return
    elseif self.state ~= "fight" then
        return
    end

    if self.timeLeft then
        self.timeLeft = self.timeLeft - dt
        if self.timeLeft <= 0 then
            self.timeLeft = 0
            self:Finish(false, "timeout")
            return
        end
    end

    updateHero(dt)
    if self.state ~= "fight" or self.enc ~= enc then return end
    updateEnemies(dt)
    if self.state ~= "fight" or self.enc ~= enc then return end
    updatePets(dt)
    updateSkills(dt)
    if self.state ~= "fight" or self.enc ~= enc then return end

    if self:AliveCount() == 0 then
        if enc.onWaveClear then
            enc.onWaveClear(self.wave)
            if self.enc ~= enc then return end
        end
        local specs = enc.nextWave(self.wave + 1)
        if specs then
            self.nextSpecs = specs
            self.state = "travel"
            self.stateTimer = 1.0
            ns:Fire("B_TRAVEL")
        else
            self:Finish(true)
        end
    end
end

function Battle:Update(dt)
    if not self.enc then
        if ns.Stage and ns.stats then ns.Stage:Farm() end
        return
    end
    dt = dt * (ns.db.settings.speed or 1)
    while dt > 0 do
        local step = min(dt, 0.1)
        self:Step(step)
        dt = dt - step
    end
end

ns:On("TICK", function(dt)
    Battle:Update(dt)
end)

ns:On("STATS", function()
    syncHeroHP()
end)

ns:On("LOADOUT", function()
    Battle:RefreshLoadout()
end)

ns:On("ADVANCE", function()
    Battle:RefreshLoadout()
end)

ns:RegisterInit(function()
    Battle:RefreshLoadout()
    hero.maxhp = ns.stats.hp
    hero.hp = hero.maxhp
end)
