-- 2D 전투 화면
-- 스프라이트 시트(외부 무료 에셋)를 프레임 단위로 잘라 보여 주며 전투(Systems\Battle.lua)를 연출한다.
--   영웅  : 직업별 스프라이트 (대기/달리기/공격/피격/사망)
--   적/동료/탈것: 몬스터·동물 스프라이트, 같은 그림에 색조를 입혀 여러 종류로 쓴다
--   주문  : 효과 스프라이트를 투사체 / 적중 효과로 사용
--   배경  : 여러 겹의 그림이 서로 다른 속도로 흐른다 (이동 중)
local _, ns = ...
local U, D, C, A = ns.U, ns.Data, ns.C, ns.Assets
local UI = ns.UI
local Battle = ns.Battle

local abs, max, min, floor, random = math.abs, math.max, math.min, math.floor, math.random

local Scene = {
    enemyVis = {}, petVis = {}, visPool = {},
    fx = {}, fxPool = {},
    texts = {}, textPool = {},
    layers = {},
    scroll = 0,
}
UI.Scene = Scene

local PX = 2            -- 원본 1픽셀을 화면 2단위로 그린다
local GROUND = 47       -- 발이 닿는 높이 (화면 아래에서부터)
local CELL_PAD = 2      -- 아틀라스 칸 사이 여백 (tools/build_assets.py 의 PAD)
-- 효과별 기본 배율 (작게 그려진 투사체는 2배)
local FX_BASE = { fireball = 2, fireball_hit = 2, orb = 2, orb_hit = 2, arrow = 2 }

-- ---------------------------------------------------------------- 좌표 / 프레임
function Scene:LaneX(x)
    return x / 100 * self.w
end

local function frameCoords(def, index)
    local col, row = index % def.cols, floor(index / def.cols)
    local x0, y0 = col * (def.cw + CELL_PAD), row * (def.ch + CELL_PAD)
    return x0 / def.w, (x0 + def.cw) / def.w, y0 / def.h, (y0 + def.ch) / def.h
end

-- ---------------------------------------------------------------- 유닛 표시 객체
function Scene:NewVis()
    local vis = table.remove(self.visPool)
    if not vis then
        vis = {}
        vis.tex = self.frame:CreateTexture(nil, "ARTWORK", nil, 0)
        vis.shadow = self.frame:CreateTexture(nil, "BACKGROUND", nil, 6)
        UI.SetPart(vis.shadow, "shadow")
        vis.bar = UI.Bar(self.overlay, 40, 5, 0.90, 0.22, 0.17)
        vis.bar.text:Hide()
        vis.status = UI.Text(self.overlay, 10, "OUTLINE", "OVERLAY", UI.C.gold)
        vis.status:SetJustifyH("CENTER")
    end
    vis.unit, vis.pet, vis.dying, vis.alpha = nil, nil, nil, 1
    vis.anim, vis.t, vis.once, vis.speed = nil, 0, false, 1
    vis.x, vis.yOff, vis.layer = 50, 0, 0
    vis.tex:SetAlpha(1)
    vis.tex:Show()
    vis.shadow:Show()
    vis.bar:Hide()
    vis.status:SetText("")
    vis.status:Hide()
    return vis
end

function Scene:FreeVis(vis)
    vis.tex:Hide()
    vis.shadow:Hide()
    vis.bar:Hide()
    vis.status:Hide()
    vis.unit, vis.pet = nil, nil
    self.visPool[#self.visPool + 1] = vis
end

-- key: A.SPRITES 의 이름, k: 크기 배율, tint: 색조, flip: 왼쪽을 보게 뒤집기
function Scene:SetSprite(vis, key, k, tint, flip, layer)
    local def = A.SPRITES[key] or A.SPRITES.slime
    vis.key, vis.def = key, def
    vis.scale = PX * (D.SPRITE_BASE[key] or 1) * (k or 1)
    vis.flip = flip and true or false
    vis.layer = layer or 0
    vis.tex:SetTexture(UI.TexPath(def.tex), nil, nil, "NEAREST")
    vis.tex:SetDrawLayer("ARTWORK", U.Clamp(vis.layer, -8, 7))
    if tint then
        vis.tex:SetVertexColor(tint[1], tint[2], tint[3], 1)
    else
        vis.tex:SetVertexColor(1, 1, 1, 1)
    end
    vis.tex:SetSize(def.cw * vis.scale, def.ch * vis.scale)
    vis.height = def.bh * vis.scale
    vis.lift = def.fly * vis.scale
    vis.anim = nil
    self:Play(vis, "idle")
end

-- 애니메이션 재생. once 면 한 번 재생한 뒤 기본 동작으로 돌아간다
function Scene:Play(vis, name, once, speed)
    local anims = vis.def.anims
    if not anims[name] then
        if name == "attack2" then name = "attack" end
        if not anims[name] then
            if once then return end
            name = "idle"
        end
    end
    if vis.anim == name and not once then return end
    vis.anim, vis.t, vis.once, vis.speed = name, 0, once and true or false, speed or 1
end

-- 반환: 한 번 재생이 끝났으면 true
local function stepVis(self, vis, dt, base)
    local def = vis.def
    if not vis.once and not vis.dying and vis.anim ~= base then
        self:Play(vis, base)
    end
    local a = def.anims[vis.anim] or def.anims.idle
    vis.t = vis.t + dt * vis.speed
    local n = floor(vis.t * a[3])
    local finished = false
    if vis.once then
        if n >= a[2] then
            n = a[2] - 1
            finished = true
        end
    else
        n = n % a[2]
    end
    local u0, u1, v0, v1 = frameCoords(def, a[1] + n)
    if vis.flip then u0, u1 = u1, u0 end
    vis.tex:SetTexCoord(u0, u1, v0, v1)

    -- 위치: 발 중심을 (레인 위치, 지면) 에 맞춘다
    local s = vis.scale
    local sx = self:LaneX(vis.x)
    local left = vis.flip and (sx - (def.cw - def.ax) * s) or (sx - def.ax * s)
    local bottom = GROUND + vis.yOff + vis.lift - (def.ch - def.ay) * s
    vis.tex:ClearAllPoints()
    vis.tex:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", left, bottom)
    vis.sx = sx
    vis.sy = GROUND + vis.yOff + vis.lift
    vis.topY = vis.sy + vis.height

    local sw = max(14, def.bw * s * (vis.lift > 0 and 0.6 or 0.95))
    vis.shadow:SetSize(sw, max(5, sw * 0.26))
    vis.shadow:ClearAllPoints()
    vis.shadow:SetPoint("CENTER", self.frame, "BOTTOMLEFT", sx, GROUND + vis.yOff - 1)
    if vis.bar:IsShown() then
        vis.bar:ClearAllPoints()
        vis.bar:SetPoint("BOTTOM", self.frame, "BOTTOMLEFT", sx, vis.topY + 5)
    end
    if vis.status:IsShown() then
        vis.status:ClearAllPoints()
        vis.status:SetPoint("BOTTOM", self.frame, "BOTTOMLEFT", sx, vis.topY + 12)
    end
    if finished and not vis.dying then
        vis.once = false
        vis.speed = 1
        vis.anim = nil
        self:Play(vis, base)
    end
    return finished
end

-- ---------------------------------------------------------------- 효과
local function newFx(self, key)
    local def = A.FX[key]
    if not def or #self.fx > 28 then return nil end
    local fx = table.remove(self.fxPool)
    if not fx then
        fx = { tex = self.overlay:CreateTexture(nil, "ARTWORK", nil, 2) }
    end
    fx.def, fx.t = def, 0
    fx.tex:SetTexture(UI.TexPath(def.tex), nil, nil, "NEAREST")
    fx.tex:SetVertexColor(1, 1, 1, 1)
    fx.tex:SetAlpha(1)
    fx.tex:Show()
    self.fx[#self.fx + 1] = fx
    return fx
end

-- 한 자리에서 한 번 재생되는 효과 (sx, sy 는 화면 좌표, 효과의 중심)
function Scene:Fx(key, sx, sy, k, tint)
    local fx = newFx(self, key)
    if not fx then return end
    local s = (FX_BASE[key] or 0.9) * (k or 1)
    fx.kind, fx.s, fx.flip = "once", s, false
    fx.x0, fx.y0 = sx, sy
    fx.dur = fx.def.n / fx.def.fps
    fx.tex:SetSize(fx.def.cw * s, fx.def.ch * s)
    if tint then fx.tex:SetVertexColor(tint[1], tint[2], tint[3], 1) end
end

-- 날아가는 효과
function Scene:Missile(key, x0, y0, x1, y1, dur, tint, k)
    local fx = newFx(self, key)
    if not fx then return end
    local s = (FX_BASE[key] or 0.9) * (k or 1)
    fx.kind, fx.s, fx.flip = "missile", s, x1 < x0
    fx.x0, fx.y0, fx.x1, fx.y1 = x0, y0, x1, y1
    fx.dur = dur or 0.25
    fx.tex:SetSize(fx.def.cw * s, fx.def.ch * s)
    if tint then fx.tex:SetVertexColor(tint[1], tint[2], tint[3], 1) end
end

local function updateFx(self, dt)
    for i = #self.fx, 1, -1 do
        local fx = self.fx[i]
        fx.t = fx.t + dt
        local p = fx.t / fx.dur
        if p >= 1 then
            fx.tex:Hide()
            table.remove(self.fx, i)
            self.fxPool[#self.fxPool + 1] = fx
        else
            local def = fx.def
            local n = floor(fx.t * def.fps)
            local x, y = fx.x0, fx.y0
            if fx.kind == "missile" then
                n = n % def.n
                x = fx.x0 + (fx.x1 - fx.x0) * p
                y = fx.y0 + (fx.y1 - fx.y0) * p
            else
                n = min(n, def.n - 1)
            end
            local u0, u1, v0, v1 = frameCoords(def, n)
            if fx.flip then u0, u1 = u1, u0 end
            fx.tex:SetTexCoord(u0, u1, v0, v1)
            fx.tex:ClearAllPoints()
            fx.tex:SetPoint("CENTER", self.frame, "BOTTOMLEFT", x, y)
        end
    end
end

function Scene:ClearFx()
    for i = #self.fx, 1, -1 do
        self.fx[i].tex:Hide()
        self.fxPool[#self.fxPool + 1] = self.fx[i]
        self.fx[i] = nil
    end
end

-- ---------------------------------------------------------------- 떠오르는 숫자
local TEXT_STYLE = {
    basic     = { 1.00, 1.00, 1.00, 14 },
    combo     = { 1.00, 0.90, 0.60, 14 },
    counter   = { 0.70, 0.85, 1.00, 14 },
    crit      = { 1.00, 0.84, 0.12, 20 },
    skill     = { 1.00, 0.60, 0.25, 16 },
    skillcrit = { 1.00, 0.45, 0.12, 21 },
    pet       = { 0.62, 1.00, 0.62, 13 },
    enemy     = { 1.00, 0.36, 0.32, 14 },
    heal      = { 0.40, 1.00, 0.45, 15 },
    miss      = { 0.85, 0.85, 0.85, 13 },
    info      = { 1.00, 0.84, 0.29, 14 },
}

function Scene:FloatText(text, sx, sy, style)
    if not ns.db.settings.dmgText then return end
    if #self.texts > 40 then return end
    local st = TEXT_STYLE[style] or TEXT_STYLE.basic
    local t = table.remove(self.textPool)
    if not t then
        t = { fs = UI.Text(self.overlay, 14, "OUTLINE", "OVERLAY") }
        t.fs:SetJustifyH("CENTER")
    end
    UI.SetFontSize(t.fs, st[4], "OUTLINE")
    t.fs:SetTextColor(st[1], st[2], st[3], 1)
    t.fs:SetText(text)
    t.fs:SetAlpha(1)
    t.fs:Show()
    t.x = sx + random(-14, 14)
    t.y = sy + random(-4, 8)
    t.t = 0
    t.dur = 0.85
    self.texts[#self.texts + 1] = t
end

local function updateTexts(self, dt)
    for i = #self.texts, 1, -1 do
        local t = self.texts[i]
        t.t = t.t + dt
        local p = t.t / t.dur
        if p >= 1 then
            t.fs:Hide()
            table.remove(self.texts, i)
            self.textPool[#self.textPool + 1] = t
        else
            t.fs:ClearAllPoints()
            t.fs:SetPoint("CENTER", self.frame, "BOTTOMLEFT", t.x, t.y + 34 * p)
            t.fs:SetAlpha(p < 0.6 and 1 or (1 - p) / 0.4)
        end
    end
end

-- ---------------------------------------------------------------- 배경
-- zone = { bg = 배경 이름, sky = 색조 }
function Scene:SetBackdrop(zone)
    if self.zone == zone then return end
    self.zone = zone
    local set = A.BG[zone.bg] or A.BG.forest
    local tint = zone.sky or { 1, 1, 1 }
    for i, layer in ipairs(self.layers) do
        local def = set[i]
        layer.def = def
        for _, tex in ipairs(layer.tex) do
            if def then
                tex:SetTexture(UI.TexPath(def.tex), nil, nil, "NEAREST")
                tex:SetTexCoord(0, def.cw / def.w, 0, def.ch / def.h)
                tex:SetVertexColor(tint[1], tint[2], tint[3], 1)
                tex:Show()
            else
                tex:Hide()
            end
        end
        if def then
            -- 화면 높이에 맞춰 늘린다
            layer.width = def.cw * (self.h / def.ch)
            for _, tex in ipairs(layer.tex) do tex:SetSize(layer.width, self.h) end
        end
    end
    local g = 0.55
    for _, tex in ipairs(self.ground.tex) do
        tex:SetVertexColor(1 - (1 - tint[1]) * g, 1 - (1 - tint[2]) * g, 1 - (1 - tint[3]) * g, 1)
    end
end

local function placeStrip(self, layer, y)
    local width = layer.width
    local offset = -((self.scroll * layer.def.speed) % width)
    for i, tex in ipairs(layer.tex) do
        tex:ClearAllPoints()
        tex:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", offset + (i - 1) * width, y)
    end
end

local function updateBackdrop(self, dt, moving)
    if moving then
        self.scroll = self.scroll + dt * 120
    end
    for _, layer in ipairs(self.layers) do
        if layer.def then placeStrip(self, layer, 0) end
    end
    placeStrip(self, self.ground, GROUND + 6 - self.ground.def.ch)
end

-- ---------------------------------------------------------------- 구성
function Scene:Build(parent, w, h)
    -- 바깥 틀이 화면 밖으로 나가는 그림(흐르는 배경, 큰 스프라이트)을 잘라낸다
    local clip = CreateFrame("Frame", nil, parent)
    clip:SetSize(w, h)
    clip:SetClipsChildren(true)
    local f = CreateFrame("Frame", nil, clip)
    f:SetAllPoints(clip)
    self.clip, self.frame, self.w, self.h = clip, f, w, h

    f.sky = UI.Tex(f, "BACKGROUND", 0.10, 0.08, 0.07, 1, -8)
    f.sky:SetAllPoints()

    -- 배경 레이어: 최대 4겹, 각 2장을 이어 붙여 흐르게 한다
    for i = 1, 4 do
        local layer = { tex = {} }
        for j = 1, 3 do
            layer.tex[j] = f:CreateTexture(nil, "BACKGROUND", nil, -8 + i)
        end
        self.layers[i] = layer
    end
    local gdef = A.BG.ground
    self.ground = { def = gdef, width = gdef.cw, tex = {} }
    for j = 1, 3 do
        local tex = f:CreateTexture(nil, "BACKGROUND", nil, 4)
        tex:SetTexture(UI.TexPath(gdef.tex), nil, nil, "NEAREST")
        tex:SetTexCoord(0, gdef.cw / gdef.w, 0, gdef.ch / gdef.h)
        tex:SetSize(gdef.cw, gdef.ch)
        self.ground.tex[j] = tex
    end
    -- 위아래를 살짝 어둡게 해서 글자가 잘 보이게 한다
    f.shade = f:CreateTexture(nil, "BACKGROUND", nil, 7)
    f.shade:SetPoint("TOPLEFT")
    f.shade:SetPoint("TOPRIGHT")
    f.shade:SetHeight(70)
    UI.Gradient(f.shade, 0, 0, 0, 0, 0, 0, 0, 0.45)

    local overlay = CreateFrame("Frame", nil, clip)
    overlay:SetAllPoints(clip)
    overlay:SetFrameLevel(f:GetFrameLevel() + 3)
    self.overlay = overlay

    -- 영웅 생명력 막대
    self.heroBar = UI.Bar(overlay, 58, 7, 0.31, 0.85, 0.31)
    self.heroBar.text:Hide()

    -- 보스 정보 (상단 중앙)
    -- 왼쪽의 스테이지 표시와 오른쪽의 보스 도전 버튼 사이에 둔다
    local boss = CreateFrame("Frame", nil, overlay)
    boss:SetSize(156, 30)
    boss:SetPoint("TOP", 38, -6)
    boss.name = UI.Text(boss, 12, "OUTLINE", "OVERLAY", UI.C.gold)
    boss.name:SetPoint("TOP", 0, 0)
    boss.name:SetJustifyH("CENTER")
    boss.bar = UI.Bar(boss, 156, 11, 0.90, 0.22, 0.17)
    boss.bar:SetPoint("TOP", 0, -15)
    boss:Hide()
    self.bossFrame = boss

    -- 제한 시간
    self.timer = UI.Text(overlay, 12, "OUTLINE", "OVERLAY", UI.C.bad)
    self.timer:SetPoint("TOP", 38, -34)
    self.timer:SetJustifyH("CENTER")

    -- 중앙 알림 (승리/패배/보스 등장)
    self.banner = UI.Text(overlay, 28, "THICKOUTLINE", "OVERLAY", UI.C.gold)
    self.banner:SetPoint("CENTER", 0, 20)
    self.banner:SetJustifyH("CENTER")
    self.banner:Hide()
    self.bannerTime = 0

    -- 주문 시전 알림
    self.castText = UI.Text(overlay, 13, "OUTLINE", "OVERLAY", UI.C.blue)
    self.castText:SetJustifyH("CENTER")
    self.castText:Hide()
    self.castTime = 0

    self.heroVis = self:NewVis()
    self.heroVis.x = C.HERO_X

    f:SetScript("OnShow", function() Scene:Sync() end)
    f:SetScript("OnHide", function() Scene:Clear() end)
    f:SetScript("OnUpdate", function(_, dt) Scene:Update(dt) end)
    return clip
end

function Scene:Active()
    return self.frame and self.frame:IsVisible()
end

function Scene:Banner(text, r, g, b, dur)
    self.banner:SetText(text)
    self.banner:SetTextColor(r or 1, g or 0.84, b or 0.29, 1)
    self.banner:SetAlpha(1)
    self.banner:Show()
    self.bannerTime = dur or 1.4
end

-- ---------------------------------------------------------------- 동기화
function Scene:Clear()
    for id, vis in pairs(self.enemyVis) do
        self:FreeVis(vis)
        self.enemyVis[id] = nil
    end
    for i = #self.petVis, 1, -1 do
        self:FreeVis(self.petVis[i])
        self.petVis[i] = nil
    end
    if self.mountVis then
        self:FreeVis(self.mountVis)
        self.mountVis = nil
    end
    self:ClearFx()
    for i = #self.texts, 1, -1 do
        self.texts[i].fs:Hide()
        self.textPool[#self.textPool + 1] = self.texts[i]
        self.texts[i] = nil
    end
    self.bossFrame:Hide()
    self.banner:Hide()
    self.castText:Hide()
end

function Scene:AddEnemy(e)
    if self.enemyVis[e.id] then return end
    local vis = self:NewVis()
    vis.unit = e
    vis.x = e.x
    vis.yOff = ((e.index % 3) - 1) * 3
    self:SetSprite(vis, e.s, e.k, e.tint, true, 4 - (e.index % 3))
    if e.boss then
        self.bossFrame.name:SetText(e.name)
        self.bossFrame.bar:SetValue(1)
        self.bossFrame:Show()
        self.bossUnit = e
    else
        local bw = U.Clamp(vis.def.bw * vis.scale * 0.6, 28, 60)
        vis.bar:SetSize(bw, 5)
        vis.bar.barWidth = bw - 2
        vis.bar:SetValue(e.hp / e.maxhp)
        vis.bar:Show()
    end
    self.enemyVis[e.id] = vis
end

function Scene:RebuildPets()
    for i = #self.petVis, 1, -1 do
        self:FreeVis(self.petVis[i])
        self.petVis[i] = nil
    end
    for i, pet in ipairs(Battle.pets) do
        local vis = self:NewVis()
        vis.pet = pet
        local back = i % 2 == 0
        vis.x = C.HERO_X - 8 - (i - 1) * 3.6
        vis.yOff = back and 7 or -2
        self:SetSprite(vis, pet.def.s, pet.def.k, pet.def.tint, false, back and -3 or -1)
        self.petVis[i] = vis
    end
end

-- 장착한 탈것은 영웅 뒤를 따라다닌다
function Scene:RebuildMount()
    if self.mountVis then
        self:FreeVis(self.mountVis)
        self.mountVis = nil
    end
    local id = ns.db.mount.slots[1]
    local def = id and D.MOUNT_BY_ID[id]
    if not def or not ns.db.mount.owned[id] then return end
    local vis = self:NewVis()
    vis.x = C.HERO_X - 4
    vis.yOff = 10
    self:SetSprite(vis, def.s, def.k, def.tint, false, -5)
    self.mountVis = vis
end

function Scene:RefreshHero()
    local class = D.CLASSES[ns.db.hero.class] or D.CLASSES.adventurer
    local hv = self.heroVis
    if hv.key ~= class.sprite then
        self:SetSprite(hv, class.sprite, 1, nil, false, 0)
    end
end

function Scene:Sync()
    if not self.frame then return end
    self:Clear()
    local enc = Battle.enc
    self.zone = nil
    self:SetBackdrop(enc and enc.zone or D.ZONES[1])
    local hv = self.heroVis
    hv.dying = nil
    hv.key = nil
    hv.tex:SetAlpha(1)
    self:RefreshHero()
    self:RebuildPets()
    self:RebuildMount()
    self.bossUnit = nil
    for _, e in ipairs(Battle.enemies) do
        if e.alive then self:AddEnemy(e) end
    end
end

-- ---------------------------------------------------------------- 프레임 갱신
function Scene:Update(dt)
    local speed = ns.db.settings.speed or 1
    local sdt = dt * speed
    local hero = Battle.hero
    local traveling = Battle.state == "travel"
    local base = traveling and "run" or "idle"

    updateBackdrop(self, sdt, traveling and hero.alive)

    -- 영웅
    local hv = self.heroVis
    if not hero.alive then
        if not hv.dying then
            hv.dying = true
            self:Play(hv, "death", true)
        end
    elseif hv.dying then
        hv.dying = nil
        hv.once = false
        hv.anim = nil
    end
    stepVis(self, hv, sdt, base)
    self.heroBar:SetValue(hero.maxhp > 0 and hero.hp / hero.maxhp or 0)
    self.heroBar:ClearAllPoints()
    self.heroBar:SetPoint("BOTTOM", self.frame, "BOTTOMLEFT", hv.sx, hv.topY + 5)

    -- 동료 / 탈것
    for _, vis in ipairs(self.petVis) do
        stepVis(self, vis, sdt, base)
    end
    if self.mountVis then
        stepVis(self, self.mountVis, sdt, base)
    end

    -- 적
    for id, vis in pairs(self.enemyVis) do
        local e = vis.unit
        if vis.dying then
            vis.dying = vis.dying + sdt
            stepVis(self, vis, sdt, "death")
            if vis.dying > 0.9 then
                vis.tex:SetAlpha(max(0, 1 - (vis.dying - 0.9) / 0.5))
            end
            if vis.dying > 1.4 then
                self:FreeVis(vis)
                self.enemyVis[id] = nil
            end
        else
            vis.x = e.x
            if e.stun > 0 then
                vis.status:SetText("기절")
                vis.status:Show()
            else
                vis.status:Hide()
            end
            stepVis(self, vis, e.stun > 0 and 0 or sdt, e.moving and "run" or "idle")
        end
    end

    -- 보스 막대 / 제한 시간
    local boss = self.bossUnit
    if boss and boss.alive then
        self.bossFrame.bar:SetValue(boss.hp / boss.maxhp)
    elseif self.bossFrame:IsShown() then
        self.bossFrame.bar:SetValue(0)
    end
    if Battle.timeLeft and Battle.enc then
        self.timer:SetText(string.format("남은 시간 %d초", math.ceil(Battle.timeLeft)))
        self.timer:Show()
    else
        self.timer:Hide()
    end

    updateFx(self, sdt)
    updateTexts(self, dt)

    if self.bannerTime > 0 then
        self.bannerTime = self.bannerTime - dt
        if self.bannerTime <= 0 then
            self.banner:Hide()
        elseif self.bannerTime < 0.4 then
            self.banner:SetAlpha(self.bannerTime / 0.4)
        end
    end
    if self.castTime > 0 then
        self.castTime = self.castTime - dt
        if self.castTime <= 0 then
            self.castText:Hide()
        else
            self.castText:ClearAllPoints()
            self.castText:SetPoint("BOTTOM", self.frame, "BOTTOMLEFT", hv.sx, hv.topY + 16)
        end
    end
end

-- ---------------------------------------------------------------- 전투 이벤트
-- 유닛의 몸통 가운데 화면 좌표
local function bodyPos(self, unit)
    local vis
    if unit == Battle.hero then
        vis = self.heroVis
    elseif unit then
        vis = self.enemyVis[unit.id]
    end
    if vis and vis.sx then
        return vis.sx, vis.sy + vis.height * 0.5, vis
    end
    return nil
end

ns:On("B_START", function(enc)
    if not Scene:Active() then return end
    for id, vis in pairs(Scene.enemyVis) do
        Scene:FreeVis(vis)
        Scene.enemyVis[id] = nil
    end
    Scene:ClearFx()
    Scene.bossUnit = nil
    Scene.bossFrame:Hide()
    if enc.zone then Scene:SetBackdrop(enc.zone) end
    if enc.mode == "boss" then
        Scene:Banner("보스 등장!", 1, 0.36, 0.25, 1.3)
    elseif enc.mode == "dungeon" or enc.mode == "tower" then
        Scene:Banner(enc.label, 1, 0.84, 0.29, 1.5)
    end
end)

ns:On("B_SPAWN", function(e)
    if not Scene:Active() then return end
    Scene:AddEnemy(e)
end)

ns:On("B_LOADOUT", function()
    if not Scene:Active() then return end
    Scene:RefreshHero()
    Scene:RebuildPets()
    Scene:RebuildMount()
end)

ns:On("B_HERO_ATTACK", function(target, ranged)
    if not Scene:Active() then return end
    local hv = Scene.heroVis
    if hv.dying then return end
    Scene.swing = not Scene.swing
    Scene:Play(hv, Scene.swing and "attack" or "attack2", true, max(1, ns.stats.aps * 0.9))
    if ranged then
        local class = D.CLASSES[ns.db.hero.class]
        local tx, ty = bodyPos(Scene, target)
        if class and class.missile and tx then
            Scene:Missile(class.missile, hv.sx + 14, hv.sy + hv.height * 0.6, tx, ty, 0.18)
        end
    end
end)

ns:On("B_ENEMY_ATTACK", function(e)
    if not Scene:Active() then return end
    local vis = Scene.enemyVis[e.id]
    if vis and not vis.dying then
        Scene:Play(vis, "attack", true, 1.2)
        if e.ranged and e.x - Battle.hero.x > 16 then
            local hv = Scene.heroVis
            Scene:Missile("orb", vis.sx - 10, vis.sy + vis.height * 0.6, hv.sx, hv.sy + hv.height * 0.5, 0.3, e.tint or D.TINT.PURPLE)
        end
    end
end)

ns:On("B_PET_ATTACK", function(pet)
    if not Scene:Active() then return end
    for _, vis in ipairs(Scene.petVis) do
        if vis.pet == pet then
            Scene:Play(vis, "attack", true)
        end
    end
end)

ns:On("B_HIT", function(unit, amount, kind)
    if not Scene:Active() then return end
    local sx, sy, vis = bodyPos(Scene, unit)
    if not sx then return end
    if unit ~= Battle.hero and not unit.boss then
        vis.bar:SetValue(unit.hp / unit.maxhp)
    end
    local text
    if kind == "miss" then
        text = "회피"
    elseif kind == "heal" then
        text = "+" .. U.Num(amount)
    elseif kind == "crit" or kind == "skillcrit" then
        text = U.Num(amount) .. "!"
    else
        text = U.Num(amount)
    end
    -- 피격 동작: 다른 동작(공격 등) 중이 아닐 때만
    if kind ~= "miss" and kind ~= "heal" and vis and not vis.dying and not vis.once then
        Scene:Play(vis, "hit", true, 1.4)
    end
    if kind == "basic" or kind == "combo" or kind == "counter" or kind == "crit" then
        Scene:Fx("hit", sx + random(-6, 6), sy + random(-6, 6), kind == "crit" and 0.9 or 0.6)
    end
    Scene:FloatText(text, sx, sy + vis.height * 0.3, kind)
end)

ns:On("B_DEATH", function(e)
    if not Scene:Active() then return end
    local vis = Scene.enemyVis[e.id]
    if vis then
        vis.dying = 0
        vis.bar:Hide()
        vis.status:Hide()
        vis.shadow:Hide()
        vis.once = false
        Scene:Play(vis, "death", true)
    end
    if e.boss then Scene.bossFrame:Hide() end
end)

ns:On("B_LOOT", function(e, kind)
    if not Scene:Active() then return end
    local sx, sy = bodyPos(Scene, e)
    if sx then
        Scene:FloatText(UI.IconText(D.CURRENCY[kind].icon, 16) .. " +1", sx, sy + 26, "info")
    end
end)

ns:On("B_SKILL", function(def, target)
    if not Scene:Active() then return end
    local hv = Scene.heroVis
    Scene.castText:SetText(def.name)
    Scene.castText:Show()
    Scene.castTime = 0.9
    if not hv.dying then
        Scene:Play(hv, "attack2", true, 1.2)
    end
    local fx = def.fx
    if not fx then return end
    if fx.self then
        Scene:Fx(fx.self, hv.sx, hv.sy + hv.height * 0.5, fx.k)
    end
    if fx.missile and def.kind == "single" then
        local tx, ty = bodyPos(Scene, target)
        if tx then
            Scene:Missile(fx.missile, hv.sx + 14, hv.sy + hv.height * 0.6, tx, ty, 0.26, fx.mtint, fx.k)
        end
    end
end)

ns:On("B_SKILL_HIT", function(def, target)
    if not Scene:Active() then return end
    local fx = def.fx
    local tx, ty = bodyPos(Scene, target)
    if not fx or not tx then return end
    if fx.missile and def.kind == "multi" then
        local hv = Scene.heroVis
        Scene:Missile(fx.missile, hv.sx + 14, hv.sy + hv.height * 0.6, tx, ty, 0.12, fx.mtint, fx.k)
    end
    if fx.impact then
        Scene:Fx(fx.impact, tx, ty, fx.k, fx.itint)
    end
end)

ns:On("B_END", function(win, enc, reason)
    if not Scene:Active() then return end
    if enc.mode ~= "stage" then
        if win then
            Scene:Banner("승리!", 1, 0.84, 0.29, 1.2)
        else
            Scene:Banner(reason == "timeout" and "시간 초과" or "패배", 1, 0.36, 0.32, 1.6)
        end
    elseif not win then
        Scene:Banner("후퇴...", 1, 0.36, 0.32, 1.6)
    end
end)

ns:On("LEVEL_UP", function(level)
    if not Scene:Active() then return end
    local hv = Scene.heroVis
    Scene:Banner("레벨 " .. level .. " 달성!", 0.55, 0.9, 1, 1.4)
    if hv.sx then Scene:Fx("heal", hv.sx, hv.sy + hv.height * 0.5, 1.4) end
end)

ns:On("ADVANCE", function()
    if Scene:Active() then Scene:RefreshHero() end
end)
