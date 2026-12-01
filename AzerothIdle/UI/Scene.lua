-- 3D 전투 화면
-- 클라이언트 내장 모델을 ModelScene 액터로 띄워 전투(Systems\Battle.lua)를 연출한다.
--   영웅  : 플레이어 자신의 캐릭터 모델 (SetModelByUnit)
--   적/동료: CreatureDisplayID 로 불러온 생물 모델
--   주문  : 주문 효과 모델(FileDataID) 을 날아가는 투사체 / 타격 효과로 사용
-- 카메라는 화면 크기에 맞춰 스스로 보정한다 (Project3DPointTo2D 로 실제 투영을 측정).
local _, ns = ...
local U, D, C = ns.U, ns.Data, ns.C
local UI = ns.UI
local Battle = ns.Battle

local PI = math.pi
local abs, max, min, floor, random = math.abs, math.max, math.min, math.floor, math.random

local Scene = {
    enemyVis = {},      -- [enemy.id] = vis
    petVis = {},
    visPool = {},
    fx = {}, fxPool = {},
    texts = {}, textPool = {},
    shadows = {},
    ySign = 1, ppu = 38, groundY = 50, halfW = 5.6,
    scroll = 0,
}
UI.Scene = Scene

local ANIM = {
    Stand = 0, Death = 1, Walk = 4, Run = 5, Wound = 9, Stun = 14,
    AttackUnarmed = 16, Attack1H = 17, Attack2H = 18, Ready1H = 26,
    CastDirected = 53, CastOmni = 54, Roar = 55,
}
local PITCH = 0.10
local FOV = 0.5
local FALLBACK_HERO_DISPLAY = 3167       -- 스톰윈드 경비병
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

-- 바닥에 깔리는(Base) 효과 모델: 발밑에 배치
local GROUND_FX = {
    [166190] = true, [165716] = true, [166554] = true, [166593] = true, [167199] = true,
    [166292] = true, [167120] = true, [166464] = true,
}

-- 블리자드 UI 와 같은 방식으로 액터를 만든다 (이름 없음 + 기본 액터 템플릿).
-- 템플릿을 쓸 수 없는 환경이면 템플릿 없이 만든다.
local function createActor(ms)
    local ok, actor = pcall(ms.CreateActor, ms, nil, "ModelSceneActorTemplate")
    if ok and actor then return actor end
    return ms:CreateActor()
end

-- ---------------------------------------------------------------- 좌표
function Scene:LaneToWorld(x)
    return (x - 50) / 50 * self.halfW * self.ySign
end

-- 월드 좌표 -> 화면 프레임 기준(BOTTOMLEFT) 좌표
function Scene:Project(x, y, z)
    if self.projOK then
        local px, py = self.ms:Project3DPointTo2D(x, y, z)
        if px and py then
            return px / self.es, py / self.es
        end
    end
    return self.w / 2 + self.ySign * y * self.ppu, self.groundY + z * self.ppu
end

-- 카메라 거리/높이를 조정해 "월드 1단위 = 화면 높이의 15%", "지면 = 아래에서 20%" 가 되도록 맞춘다
function Scene:Calibrate()
    local ms = self.ms
    local w, h = self.frame:GetWidth(), self.frame:GetHeight()
    if not w or not h or w < 10 or h < 10 then return end
    self.w, self.h = w, h
    local es = ms:GetEffectiveScale()
    if not es or es <= 0 then es = 1 end
    self.es = es

    local wantPPU = h * 0.150
    local wantGround = h * 0.20
    local dist, camZ = self.camDist or 15, self.camZ or 2.2
    local ok = false
    for iter = 1, 5 do
        ms:SetCameraPosition(dist, 0, camZ)
        ms:SetCameraOrientationByYawPitchRoll(PI, PITCH, 0)
        local x0, y0 = ms:Project3DPointTo2D(0, 0, 0)
        local x1 = ms:Project3DPointTo2D(0, 1, 0)
        local _, y2 = ms:Project3DPointTo2D(0, 0, 1)
        if not (x0 and y0 and x1 and y2) then ok = false break end
        x0, y0, x1, y2 = x0 / es, y0 / es, x1 / es, y2 / es
        local ppuH, ppuV = x1 - x0, y2 - y0
        if ppuV ~= ppuV or abs(ppuV) < 0.5 or abs(ppuV) > h * 5 or x0 < -w or x0 > 2 * w then
            ok = false
            break
        end
        ok = true
        self.ySign = ppuH >= 0 and 1 or -1
        self.ppu = abs(ppuV)
        self.groundY = y0
        if iter < 5 then
            dist = U.Clamp(dist * self.ppu / wantPPU, 3, 90)
            camZ = U.Clamp(camZ + (y0 - wantGround) / self.ppu, -10, 40)
        end
    end
    if not ok then
        -- 투영 값을 얻지 못하면 수직 시야각 기준으로 계산한 값을 쓴다
        dist = (h / 2) / (wantPPU * math.tan(FOV / 2))
        camZ = (h / 2 - wantGround) / wantPPU + dist * math.tan(PITCH)
        ms:SetCameraPosition(dist, 0, camZ)
        ms:SetCameraOrientationByYawPitchRoll(PI, PITCH, 0)
        self.ySign = 1
        self.ppu = wantPPU
        self.groundY = wantGround
    end
    self.projOK = ok
    self.camDist, self.camZ = dist, camZ
    self.halfW = (w / 2) / self.ppu
    self.calibrated = true
end

function Scene:FacingYaw(side)
    -- side = 1: 오른쪽(적)을 바라봄, -1: 왼쪽(영웅)을 바라봄. 카메라 쪽으로 살짝 튼다
    local flip = ns.db.settings.flipFacing and -1 or 1
    return side * self.ySign * flip * (PI / 2 - 0.38)
end

-- ---------------------------------------------------------------- 유닛 표시 객체
local function makeBar(parent, w, h)
    local bar = UI.Bar(parent, w, h, 0.85, 0.15, 0.12)
    bar.text:Hide()
    bar:Hide()
    return bar
end

function Scene:NewVis()
    local vis = table.remove(self.visPool)
    if not vis then
        vis = { actor = createActor(self.ms) }
        vis.bar = makeBar(self.overlay, 40, 5)
        vis.shadow = self.frame:CreateTexture(nil, "BACKGROUND", nil, 2)
        vis.shadow:SetTexture(CIRCLE)
        vis.shadow:SetVertexColor(0, 0, 0, 0.42)
        vis.status = UI.Text(self.overlay, 10, "OUTLINE", "OVERLAY", UI.C.gold)
        vis.status:SetJustifyH("CENTER")
    end
    vis.loaded, vis.loadWait, vis.boxTries = false, 0, 0
    vis.scale, vis.alpha, vis.anim, vis.animLock = 1, 1, nil, 0
    vis.dying, vis.unit, vis.depth, vis.laneX = nil, nil, 0, 50
    vis.actor:SetScale(1)
    vis.actor:SetAlpha(0)
    vis.status:SetText("")
    return vis
end

function Scene:FreeVis(vis)
    vis.actor:ClearModel()
    vis.actor:Hide()
    vis.bar:Hide()
    vis.shadow:Hide()
    vis.status:Hide()
    vis.unit = nil
    self.visPool[#self.visPool + 1] = vis
end

local function setAnim(vis, anim, speed, lock)
    if vis.anim ~= anim or lock then
        vis.anim = anim
        vis.actor:SetAnimation(anim, 0, speed or 1, 0)
    end
    if lock then vis.animLock = lock end
end

function Scene:SetModel(vis, kind, id, height, side)
    vis.kind, vis.h, vis.side = kind, height, side
    vis.loaded, vis.loadWait, vis.boxTries = false, 0, 0
    vis.anim = nil
    local ok
    if kind == "player" then
        ok = vis.actor:SetModelByUnit("player", false, true, false, true)
        if ok == false then
            ok = vis.actor:SetModelByCreatureDisplayID(FALLBACK_HERO_DISPLAY)
        end
    else
        ok = vis.actor:SetModelByCreatureDisplayID(id)
    end
    vis.actor:SetYaw(self:FacingYaw(side))
    vis.actor:SetAlpha(0)
    vis.actor:Show()
    return ok
end

-- 모델이 불려오면 경계 상자로 크기를 맞춘다
local function tryFinishLoad(vis, dt)
    local actor = vis.actor
    if not actor:IsLoaded() then
        vis.loadWait = vis.loadWait + dt
        return
    end
    local x1, y1, z1, x2, y2, z2 = actor:GetActiveBoundingBox()
    if type(x1) == "table" and type(y1) == "table" then
        -- 벡터 객체 두 개(아래/위 꼭짓점)로 돌려주는 경우
        local lo, hi = x1, y1
        x1, y1, z1 = lo.x, lo.y, lo.z
        x2, y2, z2 = hi.x, hi.y, hi.z
    end
    if type(z1) ~= "number" or type(z2) ~= "number" or type(x1) ~= "number" or type(x2) ~= "number"
        or type(y1) ~= "number" or type(y2) ~= "number" then
        z1, z2 = nil, nil
    end
    local scale
    if z2 and z1 and (z2 - z1) > 0.01 then
        local height = z2 - z1
        local length = max(x2 - x1, y2 - y1)
        scale = vis.h / height
        if length * scale > vis.h * 2.4 then
            scale = vis.h * 2.4 / length
        end
    else
        vis.boxTries = vis.boxTries + 1
        if vis.boxTries < 20 then return end
        scale = vis.h / 2
    end
    vis.scale = U.Clamp(scale, 0.02, 40)
    actor:SetScale(vis.scale)
    actor:SetAlpha(vis.alpha)
    vis.loaded = true
    vis.anim = nil
end

function Scene:PlaceVis(vis)
    local wy = self:LaneToWorld(vis.laneX)
    local wx = vis.depth or 0
    local s = vis.scale
    vis.actor:SetPosition(wx / s, wy / s, 0)
    vis.wx, vis.wy = wx, wy
    local sx, sy = self:Project(wx, wy, 0)
    vis.sx, vis.sy = sx, sy
    local sw = max(18, vis.h * self.ppu * 0.62)
    vis.shadow:SetSize(sw, sw * 0.26)
    vis.shadow:ClearAllPoints()
    vis.shadow:SetPoint("CENTER", self.frame, "BOTTOMLEFT", sx, sy)
    vis.shadow:SetShown(not vis.dying)
    local _, top = self:Project(wx, wy, vis.h + 0.25)
    vis.topY = top
    if vis.bar:IsShown() then
        vis.bar:ClearAllPoints()
        vis.bar:SetPoint("CENTER", self.frame, "BOTTOMLEFT", sx, top)
    end
    if vis.status:IsShown() then
        vis.status:ClearAllPoints()
        vis.status:SetPoint("BOTTOM", self.frame, "BOTTOMLEFT", sx, top + 6)
    end
end

-- ---------------------------------------------------------------- 효과 (투사체 / 타격)
function Scene:NewFx(fileID)
    local fx = table.remove(self.fxPool)
    if not fx then
        fx = { actor = createActor(self.ms) }
    end
    local ok = fx.actor:SetModelByFileID(fileID)
    if ok == false then
        self.fxPool[#self.fxPool + 1] = fx
        return nil
    end
    fx.actor:SetScale(1)
    fx.actor:SetAlpha(1)
    fx.actor:Show()
    fx.t = 0
    self.fx[#self.fx + 1] = fx
    return fx
end

-- 레인 좌표 fromX -> toX 로 날아가는 투사체
function Scene:Missile(fileID, fromX, fromZ, toX, toZ, dur, depth)
    if not fileID or #self.fx > 24 then return end
    local fx = self:NewFx(fileID)
    if not fx then return end
    fx.kind = "missile"
    fx.x0, fx.z0, fx.x1, fx.z1 = fromX, fromZ, toX, toZ
    fx.dur = dur or 0.25
    fx.depth = depth or 0
    -- 투사체는 진행 방향을 정면으로 바라본다
    local flip = ns.db.settings.flipFacing and -1 or 1
    fx.actor:SetYaw((toX >= fromX and 1 or -1) * self.ySign * flip * PI / 2)
    fx.actor:SetPosition(fx.depth, self:LaneToWorld(fromX), fromZ)
end

function Scene:Impact(fileID, laneX, z, dur, depth, scale)
    if not fileID or #self.fx > 24 then return end
    local fx = self:NewFx(fileID)
    if not fx then return end
    fx.kind = "impact"
    fx.dur = dur or 0.9
    local s = scale or 1
    fx.actor:SetScale(s)
    fx.actor:SetPosition((depth or 0) / s, self:LaneToWorld(laneX) / s, (z or 0) / s)
end

local function updateFx(self, dt)
    for i = #self.fx, 1, -1 do
        local fx = self.fx[i]
        fx.t = fx.t + dt
        local p = fx.t / fx.dur
        if p >= 1 then
            fx.actor:ClearModel()
            fx.actor:Hide()
            table.remove(self.fx, i)
            self.fxPool[#self.fxPool + 1] = fx
        elseif fx.kind == "missile" then
            local x = fx.x0 + (fx.x1 - fx.x0) * p
            local z = fx.z0 + (fx.z1 - fx.z0) * p
            fx.actor:SetPosition(fx.depth, self:LaneToWorld(x), z)
        elseif p > 0.75 then
            fx.actor:SetAlpha((1 - p) * 4)
        end
    end
end

function Scene:ClearFx()
    for i = #self.fx, 1, -1 do
        local fx = self.fx[i]
        fx.actor:ClearModel()
        fx.actor:Hide()
        self.fxPool[#self.fxPool + 1] = fx
        self.fx[i] = nil
    end
end

-- ---------------------------------------------------------------- 떠오르는 숫자
local TEXT_STYLE = {
    basic     = { 1.00, 1.00, 1.00, 13 },
    combo     = { 1.00, 0.90, 0.60, 13 },
    counter   = { 0.70, 0.85, 1.00, 13 },
    crit      = { 1.00, 0.85, 0.10, 18 },
    skill     = { 1.00, 0.55, 0.20, 15 },
    skillcrit = { 1.00, 0.40, 0.10, 19 },
    pet       = { 0.60, 1.00, 0.60, 12 },
    enemy     = { 1.00, 0.30, 0.30, 13 },
    heal      = { 0.30, 1.00, 0.40, 14 },
    miss      = { 0.80, 0.80, 0.80, 12 },
    info      = { 1.00, 0.82, 0.00, 13 },
}

function Scene:FloatText(text, sx, sy, style)
    if not ns.db.settings.dmgText then return end
    if #self.texts > 40 then return end
    local st = TEXT_STYLE[style] or TEXT_STYLE.basic
    local t = table.remove(self.textPool)
    if not t then
        t = { fs = UI.Text(self.overlay, 13, "OUTLINE", "OVERLAY") }
        t.fs:SetJustifyH("CENTER")
    end
    t.fs:SetFont(STANDARD_TEXT_FONT, st[4], "OUTLINE")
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
function Scene:SetBackdrop(zone)
    if self.zone == zone then return end
    self.zone = zone
    local s, g = zone.sky, zone.ground
    UI.Gradient(self.sky, s[4], s[5], s[6], 1, s[1], s[2], s[3], 1)
    UI.Gradient(self.ground, g[4], g[5], g[6], 1, g[1], g[2], g[3], 1)
    self.haze:SetColorTexture(s[4], s[5], s[6], 0.55)
    if zone.art then
        local ok = self.art:SetTexture(zone.art)
        if ok == false then
            self.art:Hide()
        else
            self.art:SetTexCoord(0.04, 0.96, 0.10, 0.72)
            self.art:SetVertexColor(0.85, 0.85, 0.9, 1)
            self.art:SetAlpha(0.42)
            self.art:Show()
        end
    else
        self.art:Hide()
    end
    for _, b in ipairs(self.blotches) do
        b.tex:SetVertexColor(g[4] * 0.5, g[5] * 0.5, g[6] * 0.5, 0.5)
    end
end

local function updateBlotches(self, dt, moving)
    if moving then
        self.scroll = self.scroll + dt * 150
    end
    local w = self.w
    for _, b in ipairs(self.blotches) do
        local x = (b.x - self.scroll * b.speed) % (w + 120) - 60
        b.tex:ClearAllPoints()
        b.tex:SetPoint("CENTER", self.frame, "BOTTOMLEFT", x, b.y)
    end
end

-- ---------------------------------------------------------------- 구성
function Scene:Build(parent, w, h)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(w, h)
    f:SetClipsChildren(true)
    self.frame, self.w, self.h = f, w, h

    local groundH = floor(h * 0.30)
    self.sky = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    self.sky:SetPoint("TOPLEFT")
    self.sky:SetPoint("TOPRIGHT")
    self.sky:SetHeight(h - groundH)
    self.art = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    self.art:SetPoint("TOPLEFT")
    self.art:SetPoint("TOPRIGHT")
    self.art:SetHeight(h - groundH)
    self.art:Hide()
    self.ground = f:CreateTexture(nil, "BACKGROUND", nil, -6)
    self.ground:SetPoint("BOTTOMLEFT")
    self.ground:SetPoint("BOTTOMRIGHT")
    self.ground:SetHeight(groundH)
    self.haze = UI.Tex(f, "BACKGROUND", 1, 1, 1, 0.5, -5)
    self.haze:SetPoint("BOTTOMLEFT", 0, groundH - 1)
    self.haze:SetPoint("BOTTOMRIGHT", 0, groundH - 1)
    self.haze:SetHeight(2)

    -- 이동감을 주는 바닥 얼룩
    self.blotches = {}
    for i = 1, 9 do
        local tex = f:CreateTexture(nil, "BACKGROUND", nil, -4)
        tex:SetTexture(CIRCLE)
        local bw = random(36, 90)
        tex:SetSize(bw, bw * 0.16)
        self.blotches[i] = { tex = tex, x = i * 61 + random(0, 30), y = 6 + (i * 37) % (groundH - 12), speed = 0.7 + (i % 3) * 0.25 }
    end

    local ms = CreateFrame("ModelScene", nil, f)
    ms:SetAllPoints(f)
    ms:SetCameraNearClip(0.3)
    ms:SetCameraFarClip(300)
    ms:SetCameraFieldOfView(FOV)
    ms:SetLightVisible(true)
    ms:SetLightDirection(-0.75, 0.25, -0.6)
    ms:SetLightAmbientColor(0.72, 0.72, 0.74)
    ms:SetLightDiffuseColor(1, 0.98, 0.94)
    self.ms = ms

    local overlay = CreateFrame("Frame", nil, f)
    overlay:SetAllPoints(f)
    overlay:SetFrameLevel(ms:GetFrameLevel() + 5)
    self.overlay = overlay

    -- 영웅 생명력 막대
    self.heroBar = UI.Bar(overlay, 58, 7, 0.25, 0.85, 0.25)
    self.heroBar.text:Hide()

    -- 보스 정보 (상단 중앙)
    local boss = CreateFrame("Frame", nil, overlay)
    boss:SetSize(230, 34)
    boss:SetPoint("TOP", 0, -26)
    boss.name = UI.Text(boss, 12, "OUTLINE", "OVERLAY", UI.C.gold)
    boss.name:SetPoint("TOP", 0, 0)
    boss.name:SetJustifyH("CENTER")
    boss.bar = UI.Bar(boss, 230, 12, 0.80, 0.12, 0.10)
    boss.bar:SetPoint("TOP", 0, -15)
    boss:Hide()
    self.bossFrame = boss

    -- 제한 시간
    self.timer = UI.Text(overlay, 13, "OUTLINE", "OVERLAY", UI.C.bad)
    self.timer:SetPoint("TOP", 0, -62)
    self.timer:SetJustifyH("CENTER")

    -- 중앙 알림 (승리/패배/보스 등장)
    self.banner = UI.Text(overlay, 26, "THICKOUTLINE", "OVERLAY", UI.C.gold)
    self.banner:SetPoint("CENTER", 0, 24)
    self.banner:SetJustifyH("CENTER")
    self.banner:Hide()
    self.bannerTime = 0

    -- 주문 시전 알림
    self.castText = UI.Text(overlay, 13, "OUTLINE", "OVERLAY", UI.C.blue)
    self.castText:SetJustifyH("CENTER")
    self.castText:Hide()
    self.castTime = 0

    self.heroVis = self:NewVis()
    self.heroVis.laneX = C.HERO_X

    f:SetScript("OnShow", function() Scene:Sync() end)
    f:SetScript("OnHide", function() Scene:Clear() end)
    f:SetScript("OnSizeChanged", function() Scene.calibrated = false end)
    f:SetScript("OnUpdate", function(_, dt) Scene:Update(dt) end)
    return f
end

function Scene:Active()
    return self.frame and self.frame:IsVisible()
end

function Scene:Banner(text, r, g, b, dur)
    self.banner:SetText(text)
    self.banner:SetTextColor(r or 1, g or 0.82, b or 0, 1)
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
    vis.laneX = e.x
    vis.depth = ((e.index % 3) - 1) * 0.55
    self:SetModel(vis, "creature", e.d, e.h, -1)
    if e.boss then
        self.bossFrame.name:SetText(e.name)
        self.bossFrame.bar:SetValue(1)
        self.bossFrame:Show()
        self.bossUnit = e
    else
        vis.bar:SetSize(U.Clamp(e.h * 20, 30, 64), 5)
        vis.bar.barWidth = vis.bar:GetWidth() - 2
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
        -- 영웅 뒤에 두 줄(앞/뒤)로 선다
        vis.laneX = C.HERO_X - 7.5 - math.floor((i - 1) / 2) * 6.5
        vis.depth = (i % 2 == 1) and 0.85 or -0.85
        self:SetModel(vis, "creature", pet.def.d, pet.def.h, 1)
        self.petVis[i] = vis
    end
end

-- 장착한 탈것은 영웅 뒤편에 서 있다가 이동할 때 함께 달린다
function Scene:RebuildMount()
    if self.mountVis then
        self:FreeVis(self.mountVis)
        self.mountVis = nil
    end
    local id = ns.db.mount.slots[1]
    local def = id and D.MOUNT_BY_ID[id]
    if not def or not ns.db.mount.owned[id] then return end
    local vis = self:NewVis()
    vis.laneX = C.HERO_X - 3
    vis.depth = -1.7
    self:SetModel(vis, "creature", def.d, 2.3, 1)
    self.mountVis = vis
end

function Scene:Sync()
    if not self.frame then return end
    self:Clear()
    self.calibrated = false
    self.calibFrames = 0
    local enc = Battle.enc
    if enc and enc.zone then self:SetBackdrop(enc.zone) end
    -- 영웅
    local hv = self.heroVis
    hv.dying = nil
    hv.alpha = 1
    self:SetModel(hv, "player", nil, 2.0, 1)
    self:RebuildPets()
    self:RebuildMount()
    self.bossUnit = nil
    for _, e in ipairs(Battle.enemies) do
        if e.alive then self:AddEnemy(e) end
    end
end

-- ---------------------------------------------------------------- 프레임 갱신
local function updateUnitVis(self, vis, dt, baseAnim, baseSpeed)
    if not vis.loaded then
        tryFinishLoad(vis, dt)
    end
    if vis.animLock > 0 then
        vis.animLock = vis.animLock - dt
    elseif vis.loaded and not vis.dying then
        setAnim(vis, baseAnim, baseSpeed)
    end
    self:PlaceVis(vis)
end

function Scene:Update(dt)
    if not self.calibrated or (self.calibFrames or 0) < 12 then
        -- 표시 직후 몇 프레임은 다시 보정한다 (첫 프레임에는 투영 값이 준비되지 않을 수 있음)
        self.calibFrames = (self.calibFrames or 0) + 1
        if not self.calibrated or self.calibFrames == 3 or self.calibFrames == 12 then
            self:Calibrate()
            if self.calibrated then
                self.heroVis.actor:SetYaw(self:FacingYaw(1))
                for _, vis in ipairs(self.petVis) do vis.actor:SetYaw(self:FacingYaw(1)) end
                if self.mountVis then self.mountVis.actor:SetYaw(self:FacingYaw(1)) end
                for _, vis in pairs(self.enemyVis) do vis.actor:SetYaw(self:FacingYaw(-1)) end
            end
        end
        if not self.calibrated then return end
    end

    local speed = ns.db.settings.speed or 1
    local sdt = dt * speed
    local state = Battle.state
    local hero = Battle.hero
    local traveling = state == "travel"

    -- 영웅
    local hv = self.heroVis
    local heroBase = traveling and ANIM.Run or ANIM.Ready1H
    if not hero.alive then
        if not hv.dying then
            hv.dying = true
            setAnim(hv, ANIM.Death, 1, 99)
        end
    elseif hv.dying then
        hv.dying = nil
        hv.animLock = 0
        hv.anim = nil
    end
    updateUnitVis(self, hv, sdt, heroBase)
    self.heroBar:SetValue(hero.maxhp > 0 and hero.hp / hero.maxhp or 0)
    self.heroBar:ClearAllPoints()
    self.heroBar:SetPoint("CENTER", self.frame, "BOTTOMLEFT", hv.sx or 0, (hv.topY or 0))

    -- 동료 / 탈것
    for _, vis in ipairs(self.petVis) do
        updateUnitVis(self, vis, sdt, traveling and ANIM.Run or ANIM.Stand)
    end
    if self.mountVis then
        updateUnitVis(self, self.mountVis, sdt, traveling and ANIM.Run or ANIM.Stand)
    end

    -- 적
    for id, vis in pairs(self.enemyVis) do
        local e = vis.unit
        if vis.dying then
            vis.dying = vis.dying + sdt
            if vis.dying > 1.1 then
                vis.alpha = max(0, 1 - (vis.dying - 1.1) / 0.5)
                if vis.loaded then vis.actor:SetAlpha(vis.alpha) end
            end
            if vis.dying > 1.6 then
                self:FreeVis(vis)
                self.enemyVis[id] = nil
            else
                updateUnitVis(self, vis, sdt, ANIM.Death)
            end
        else
            vis.laneX = e.x
            local base = ANIM.Stand
            if e.stun > 0 then
                base = ANIM.Stun
                vis.status:SetText("기절")
                vis.status:Show()
            else
                vis.status:Hide()
                if e.moving then base = ANIM.Run end
            end
            updateUnitVis(self, vis, sdt, base)
        end
    end

    -- 보스 막대 / 제한 시간
    local boss = self.bossUnit
    if boss and boss.alive then
        self.bossFrame.bar:SetValue(boss.hp / boss.maxhp)
    elseif self.bossFrame:IsShown() and (not boss or not boss.alive) then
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
    updateBlotches(self, sdt, traveling and hero.alive)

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
            self.castText:SetPoint("BOTTOM", self.frame, "BOTTOMLEFT", hv.sx or 0, (hv.topY or 0) + 10)
        end
    end
end

-- ---------------------------------------------------------------- 전투 이벤트
local function unitScreenPos(self, unit)
    if unit == Battle.hero then
        local hv = self.heroVis
        return hv.sx, (hv.sy or 0) + hv.h * self.ppu * 0.6, hv
    end
    local vis = unit and self.enemyVis[unit.id]
    if vis and vis.sx then
        return vis.sx, vis.sy + vis.h * self.ppu * 0.6, vis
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
        Scene:Banner("보스 등장!", 1, 0.3, 0.2, 1.3)
    elseif enc.mode == "dungeon" or enc.mode == "tower" then
        Scene:Banner(enc.label, 1, 0.82, 0, 1.5)
    end
end)

ns:On("B_SPAWN", function(e)
    if not Scene:Active() then return end
    Scene:AddEnemy(e)
end)

ns:On("B_LOADOUT", function()
    if not Scene:Active() then return end
    Scene:RebuildPets()
    Scene:RebuildMount()
end)

ns:On("B_HERO_ATTACK", function(target, ranged, extra)
    if not Scene:Active() then return end
    local hv = Scene.heroVis
    if not hv.loaded or hv.dying then return end
    local speed = ns.db.settings.speed or 1
    if ranged then
        setAnim(hv, ANIM.CastDirected, 1.6, 0.32)
        local class = D.CLASSES[ns.db.hero.class]
        local tv = target and Scene.enemyVis[target.id]
        if class and class.missile and tv then
            Scene:Missile(class.missile, hv.laneX + 3, hv.h * 0.6, tv.laneX, tv.h * 0.5, 0.2, tv.depth)
        end
    else
        Scene.swing = not Scene.swing
        setAnim(hv, Scene.swing and ANIM.Attack1H or ANIM.Attack2H, 1.5, 0.36 / speed + 0.05)
    end
end)

ns:On("B_ENEMY_ATTACK", function(e)
    if not Scene:Active() then return end
    local vis = Scene.enemyVis[e.id]
    if vis and vis.loaded and not vis.dying then
        setAnim(vis, ANIM.AttackUnarmed, 1.2, 0.6)
        if e.ranged and e.x - Battle.hero.x > 16 then
            Scene:Missile(166135, e.x - 2, e.h * 0.6, Battle.hero.x, 1.2, 0.3, vis.depth)
        end
    end
end)

ns:On("B_PET_ATTACK", function(pet, target)
    if not Scene:Active() then return end
    for _, vis in ipairs(Scene.petVis) do
        if vis.pet == pet and vis.loaded then
            setAnim(vis, ANIM.AttackUnarmed, 1.2, 0.5)
            local tv = target and Scene.enemyVis[target.id]
            if pet.def.missile and tv then
                Scene:Missile(pet.def.missile, vis.laneX + 2, vis.h * 0.7, tv.laneX, tv.h * 0.5, 0.25, tv.depth)
            end
        end
    end
end)

ns:On("B_HIT", function(unit, amount, kind)
    if not Scene:Active() then return end
    local sx, sy, vis = unitScreenPos(Scene, unit)
    if not sx then return end
    if unit ~= Battle.hero and vis and not unit.boss then
        vis.bar:SetValue(unit.hp / unit.maxhp)
    end
    local text
    if kind == "miss" then
        text = "회피"
    elseif kind == "heal" then
        text = "+" .. U.Num(amount)
    elseif kind == "crit" or kind == "skillcrit" then
        text = U.Num(amount) .. "!"
        if vis and vis.loaded and not vis.dying and vis.animLock <= 0 and unit ~= Battle.hero then
            setAnim(vis, ANIM.Wound, 1, 0.3)
        end
    else
        text = U.Num(amount)
    end
    Scene:FloatText(text, sx, sy, kind)
end)

ns:On("B_STUN", function(e)
    if not Scene:Active() then return end
    local vis = Scene.enemyVis[e.id]
    if vis then vis.animLock = 0 end
end)

ns:On("B_DEATH", function(e)
    if not Scene:Active() then return end
    local vis = Scene.enemyVis[e.id]
    if vis then
        vis.dying = 0
        vis.bar:Hide()
        vis.status:Hide()
        if vis.loaded then setAnim(vis, ANIM.Death, 1, 99) end
    end
    if e.boss then Scene.bossFrame:Hide() end
end)

ns:On("B_LOOT", function(e, kind)
    if not Scene:Active() then return end
    local sx, sy = unitScreenPos(Scene, e)
    if sx then
        Scene:FloatText("|T" .. D.CURRENCY[kind].icon .. ":14:14|t +1", sx, sy + 16, "info")
    end
end)

ns:On("B_SKILL", function(def, target)
    if not Scene:Active() then return end
    local hv = Scene.heroVis
    Scene.castText:SetText(def.name)
    Scene.castText:Show()
    Scene.castTime = 0.9
    if hv.loaded and not hv.dying then
        setAnim(hv, def.kind == "aoe" and ANIM.CastOmni or ANIM.CastDirected, 1.3, 0.45)
    end
    local fx = def.fx
    if not fx then return end
    if fx.self then
        Scene:Impact(fx.self, hv.laneX, GROUND_FX[fx.self] and 0 or hv.h * 0.5, 1.2, 0)
    end
    if fx.missile and def.kind == "single" then
        local tv = target and Scene.enemyVis[target.id]
        if tv then
            Scene:Missile(fx.missile, hv.laneX + 3, hv.h * 0.65, tv.laneX, tv.h * 0.5, 0.28, tv.depth)
        end
    end
end)

ns:On("B_SKILL_HIT", function(def, target)
    if not Scene:Active() then return end
    local fx = def.fx
    local tv = target and Scene.enemyVis[target.id]
    if not fx or not tv then return end
    if fx.missile and def.kind == "multi" then
        local hv = Scene.heroVis
        Scene:Missile(fx.missile, hv.laneX + 3, hv.h * 0.65, tv.laneX, tv.h * 0.5, 0.13, tv.depth)
    end
    if fx.impact then
        Scene:Impact(fx.impact, tv.laneX, GROUND_FX[fx.impact] and 0 or tv.h * 0.5, 0.9, tv.depth)
    end
end)

ns:On("B_END", function(win, enc, reason)
    if not Scene:Active() then return end
    if enc.mode ~= "stage" then
        if win then
            Scene:Banner("승리!", 1, 0.82, 0, 1.2)
        else
            Scene:Banner(reason == "timeout" and "시간 초과" or "패배", 1, 0.3, 0.3, 1.6)
        end
    elseif not win then
        Scene:Banner("후퇴...", 1, 0.3, 0.3, 1.6)
    end
end)

ns:On("LEVEL_UP", function(level)
    if not Scene:Active() then return end
    Scene:Banner("레벨 " .. level .. " 달성!", 0.5, 0.9, 1, 1.4)
    Scene:Impact(166464, Scene.heroVis.laneX, 0, 1.6, 0)
end)
