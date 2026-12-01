-- WoW 클라이언트 모의 환경 (Lua 5.1)
-- 위젯 메서드는 포에버 공식 API 문서에서 추출한 목록(api_methods.lua)에 있는 것만 허용한다.
-- 존재하지 않는 메서드를 호출하면 "attempt to call method" 오류가 나므로 오타/미지원 API 를 잡아낼 수 있다.
local M = {}

local here = debug.getinfo(1, "S").source:match("@(.*/)") or "./"
local API = dofile(here .. "api_methods.lua")

local function union(...)
    local set = {}
    for _, name in ipairs({ ... }) do
        local list = API[name]
        assert(list, "unknown API group " .. name)
        for _, fn in ipairs(list) do set[fn] = true end
    end
    return set
end

local COMMON = { "SimpleObjectAPI", "SimpleFrameScriptObjectAPI", "SimpleScriptRegionAPI", "SimpleScriptRegionResizingAPI", "SimpleAnimatableObjectAPI" }
local function with(base, ...)
    local list = {}
    for _, v in ipairs(base) do list[#list + 1] = v end
    for _, v in ipairs({ ... }) do list[#list + 1] = v end
    return list
end
local FRAME = with(COMMON, "SimpleFrameAPI")
local REGION = with(COMMON, "SimpleRegionAPI")

local TYPES = {
    Frame = union(unpack(FRAME)),
    Button = union(unpack(with(FRAME, "SimpleButtonAPI"))),
    CheckButton = union(unpack(with(FRAME, "SimpleButtonAPI", "SimpleCheckboxAPI"))),
    ScrollFrame = union(unpack(with(FRAME, "SimpleScrollFrameAPI"))),
    Slider = union(unpack(with(FRAME, "SimpleSliderAPI"))),
    StatusBar = union(unpack(with(FRAME, "SimpleStatusBarAPI"))),
    EditBox = union(unpack(with(FRAME, "SimpleEditBoxAPI", "SimpleFontAPI"))),
    ModelScene = union(unpack(with(FRAME, "FrameAPIModelSceneFrame"))),
    PlayerModel = union(unpack(with(FRAME, "SimpleModelAPI", "FrameAPICharacterModelBase"))),
    GameTooltip = union(unpack(with(FRAME, "FrameAPITooltip"))),
    Texture = union(unpack(with(REGION, "SimpleTextureBaseAPI", "SimpleTextureAPI"))),
    FontString = union(unpack(with(REGION, "SimpleFontStringAPI"))),
    AnimationGroup = union("SimpleObjectAPI", "SimpleFrameScriptObjectAPI", "SimpleAnimGroupAPI"),
    Animation = union("SimpleObjectAPI", "SimpleFrameScriptObjectAPI", "SimpleAnimAPI", "SimpleAnimAlphaAPI",
        "SimpleAnimTranslationAPI", "SimpleAnimScaleAPI", "SimpleAnimRotationAPI"),
    Actor = union("SimpleObjectAPI", "SimpleFrameScriptObjectAPI", "FrameAPIModelSceneFrameActorBase", "FrameAPIModelSceneFrameActor"),
}
-- 문서에는 빠져 있지만 블리자드 UI 소스(포에버 브랜치)에서 널리 쓰는 툴팁 메서드
for _, name in ipairs({ "SetOwner", "AddLine", "AddDoubleLine", "ClearLines", "NumLines", "IsOwned", "GetOwner" }) do
    TYPES.GameTooltip[name] = true
end
-- 액터는 스크립트를 가질 수 있다
TYPES.Actor.SetScript, TYPES.Actor.GetScript, TYPES.Actor.HookScript = true, true, true
M.TYPES = TYPES

local BACKDROP = { SetBackdrop = true, SetBackdropColor = true, SetBackdropBorderColor = true, ApplyBackdrop = true, ClearBackdrop = true }

M.now = 1000          -- GetTime
M.epoch = 1800000000  -- time()
M.objects = {}        -- 생성된 모든 위젯
M.calls = {}          -- 호출 통계

-- ---------------------------------------------------------------- 위젯 구현
local impl = {}

local function visible(o)
    while o do
        if not o.__shown then return false end
        o = o.__parent
    end
    return true
end

local function fireShow(o, script)
    local fn = o.__scripts[script]
    if fn then fn(o) end
    for _, child in ipairs(o.__children) do
        if child.__shown then fireShow(child, script) end
    end
end

function impl:Show()
    if self.__shown then return end
    self.__shown = true
    if visible(self) then fireShow(self, "OnShow") end
end
function impl:Hide()
    if not self.__shown then return end
    local was = visible(self)
    self.__shown = false
    if was then
        local fn = self.__scripts.OnHide
        if fn then fn(self) end
        for _, child in ipairs(self.__children) do
            if child.__shown then fireShow(child, "OnHide") end
        end
    end
end
function impl:SetShown(v) if v then impl.Show(self) else impl.Hide(self) end end
function impl:IsShown() return self.__shown end
function impl:IsVisible() return visible(self) end
function impl:SetScript(name, fn)
    assert(type(name) == "string", "SetScript: name")
    assert(fn == nil or type(fn) == "function", "SetScript: handler must be a function")
    self.__scripts[name] = fn
end
function impl:GetScript(name) return self.__scripts[name] end
function impl:HasScript() return true end
function impl:HookScript(name, fn)
    local old = self.__scripts[name]
    self.__scripts[name] = function(...)
        if old then old(...) end
        fn(...)
    end
end
function impl:SetSize(w, h)
    assert(type(w) == "number" and type(h) == "number", "SetSize expects numbers")
    self.__w, self.__h = w, h
end
function impl:SetWidth(w) assert(type(w) == "number", "SetWidth expects number"); self.__w = w end
function impl:SetHeight(h) assert(type(h) == "number", "SetHeight expects number"); self.__h = h end
function impl:GetWidth() return self.__w or 0 end
function impl:GetHeight() return self.__h or 0 end
function impl:GetSize() return self.__w or 0, self.__h or 0 end
function impl:GetLeft() return 100 end
function impl:GetRight() return 100 + (self.__w or 0) end
function impl:GetBottom() return 100 end
function impl:GetTop() return 100 + (self.__h or 0) end
function impl:GetCenter() return 100 + (self.__w or 0) / 2, 100 + (self.__h or 0) / 2 end
function impl:GetEffectiveScale() return 1 end
function impl:GetScale() return self.__scale or 1 end
function impl:SetScale(s) assert(type(s) == "number" and s > 0, "SetScale"); self.__scale = s end
function impl:GetAlpha() return self.__alpha or 1 end
function impl:SetAlpha(a) assert(type(a) == "number", "SetAlpha expects number"); self.__alpha = a end
function impl:SetParent(p) self.__parent = p end
function impl:GetParent() return self.__parent end
function impl:GetName() return self.__name end
function impl:GetObjectType() return self.__type end
function impl:SetPoint(point, ...)
    assert(type(point) == "string", "SetPoint: point must be a string")
    local args = { ... }
    for i = 1, #args do
        local a = args[i]
        assert(a ~= nil, "SetPoint: nil argument " .. i)
    end
    self.__points = (self.__points or 0) + 1
end
function impl:ClearAllPoints() self.__points = 0 end
function impl:GetNumPoints() return self.__points or 0 end
function impl:SetAllPoints() self.__points = 2 end
function impl:SetText(t)
    assert(t == nil or type(t) == "string" or type(t) == "number", "SetText expects string")
    self.__text = t and tostring(t) or ""
end
function impl:SetFormattedText(fmt, ...) self.__text = string.format(fmt, ...) end
function impl:GetText() return self.__text or "" end
function impl:GetStringWidth() return #(self.__text or "") * 5 end
function impl:GetStringHeight() return 12 end
function impl:GetFont() return "Fonts\\2002.TTF", 12, "" end
function impl:SetFont(path, size, flags)
    assert(type(path) == "string", "SetFont: path")
    assert(type(size) == "number", "SetFont: size")
    return true
end
function impl:SetTexture(tex) self.__texture = tex; return true end
function impl:GetTexture() return self.__texture end
function impl:SetColorTexture(r, g, b, a)
    assert(type(r) == "number" and type(g) == "number" and type(b) == "number", "SetColorTexture rgb")
end
function impl:SetVertexColor(r, g, b, a)
    assert(type(r) == "number" and type(g) == "number" and type(b) == "number", "SetVertexColor rgb")
end
function impl:SetTextColor(r, g, b, a)
    assert(type(r) == "number" and type(g) == "number" and type(b) == "number", "SetTextColor rgb")
end
function impl:SetGradient(orientation, c1, c2)
    assert(type(orientation) == "string", "SetGradient orientation")
    assert(type(c1) == "table" and type(c2) == "table", "SetGradient expects ColorMixin objects")
end
function impl:SetTexCoord(...)
    local n = select("#", ...)
    assert(n == 4 or n == 8, "SetTexCoord arg count")
end
function impl:GetFrameLevel() return self.__level or 1 end
function impl:SetFrameLevel(l) assert(type(l) == "number" and l >= 0, "SetFrameLevel"); self.__level = l end
function impl:GetFrameStrata() return self.__strata or "MEDIUM" end
function impl:SetFrameStrata(s) self.__strata = s end
function impl:GetID() return self.__id or 0 end
function impl:SetID(id) self.__id = id end
function impl:IsMouseOver() return false end
function impl:IsEnabled() return self.__disabled ~= true end
function impl:Enable() self.__disabled = false end
function impl:Disable() self.__disabled = true end
function impl:SetEnabled(v) self.__disabled = not v end
function impl:GetChecked() return self.__checked or false end
function impl:SetChecked(v) self.__checked = v and true or false end
function impl:SetMinMaxValues(a, b) self.__min, self.__max = a, b end
function impl:GetMinMaxValues() return self.__min or 0, self.__max or 1 end
function impl:GetValue() return self.__value or 0 end
function impl:SetValue(v)
    self.__value = v
    local fn = self.__scripts.OnValueChanged
    if fn then fn(self, v, false) end
end
function impl:GetVerticalScroll() return self.__vscroll or 0 end
function impl:SetVerticalScroll(v) assert(type(v) == "number"); self.__vscroll = v end
function impl:GetVerticalScrollRange() return 100 end
function impl:SetScrollChild(c) self.__scrollChild = c end
function impl:GetScrollChild() return self.__scrollChild end
function impl:RegisterEvent(e) self.__events[e] = true end
function impl:UnregisterEvent(e) self.__events[e] = nil end
function impl:IsEventRegistered(e) return self.__events[e] or false end
function impl:GetFontString() return self.__fontString end
function impl:SetFontString(fs) self.__fontString = fs end
function impl:Click(button)
    local fn = self.__scripts.OnClick
    if fn then fn(self, button or "LeftButton", false) end
end
function impl:IsPlaying() return false end
function impl:IsDone() return true end
function impl:Play()
    self.__played = (self.__played or 0) + 1
end
function impl:GetNumLines() return 1 end
function impl:IsUserPlaced() return false end
function impl:IsMovable() return true end
function impl:IsDragging() return false end
function impl:IsLoaded() return not os.getenv("MOCK_NOLOAD") end
function impl:IsGeoReady() return true end

-- 텍스처/폰트/애니메이션 생성
local newObject

function impl:CreateTexture(name, layer, template, sublevel)
    assert(layer == nil or type(layer) == "string", "CreateTexture layer")
    assert(sublevel == nil or (type(sublevel) == "number" and sublevel >= -8 and sublevel <= 7), "CreateTexture sublevel")
    local t = newObject("Texture", name, self)
    t.__layer, t.__sub = layer or "ARTWORK", sublevel or 0
    return t
end
function impl:CreateMaskTexture() return newObject("Texture", nil, self) end
function impl:CreateFontString(name, layer, template)
    assert(layer == nil or type(layer) == "string", "CreateFontString layer")
    assert(template == nil or type(template) == "string", "CreateFontString template")
    local t = newObject("FontString", name, self)
    t.__layer, t.__sub = layer or "ARTWORK", 0
    return t
end
function impl:CreateAnimationGroup() return newObject("AnimationGroup", nil, self) end
function impl:CreateAnimation(kind)
    assert(kind == "Alpha" or kind == "Translation" or kind == "Scale" or kind == "Rotation" or kind == "Animation",
        "unsupported animation type " .. tostring(kind))
    return newObject("Animation", nil, self)
end

-- ModelScene
function impl:CreateActor(name, template)
    assert(template == nil or template == "ModelSceneActorTemplate", "unknown actor template")
    local a = newObject("Actor", name, self)
    self.__actors = self.__actors or {}
    table.insert(self.__actors, a)
    return a
end
function impl:GetNumActors() return self.__actors and #self.__actors or 0 end
function impl:Project3DPointTo2D(x, y, z)
    assert(type(x) == "number" and type(y) == "number" and type(z) == "number", "Project3DPointTo2D args")
    if os.getenv("MOCK_NOPROJECT") then return end
    local w, h = self.__w or 400, self.__h or 240
    local cam = self.__cam or { 14, 0, 2.5 }
    local ppu = (h / 2) / (math.max(1, cam[1]) * math.tan((self.__fov or 0.6) / 2))
    return w / 2 + y * ppu, h / 2 + (z - cam[3]) * ppu, 0.9
end
function impl:SetCameraPosition(x, y, z)
    assert(type(x) == "number" and type(y) == "number" and type(z) == "number", "SetCameraPosition args")
    self.__cam = { x, y, z }
end
function impl:GetCameraPosition() local c = self.__cam or { 14, 0, 2.5 }; return c[1], c[2], c[3] end
function impl:GetCameraRight() return 0, 1, 0 end
function impl:GetCameraForward() return -1, 0, 0 end
function impl:GetCameraUp() return 0, 0, 1 end
function impl:SetCameraFieldOfView(f) assert(type(f) == "number"); self.__fov = f end
function impl:GetCameraFieldOfView() return self.__fov or 0.6 end
function impl:SetCameraOrientationByYawPitchRoll(a, b, c)
    assert(type(a) == "number" and type(b) == "number" and type(c) == "number", "yaw/pitch/roll")
end
-- Actor
function impl:SetModelByCreatureDisplayID(id)
    assert(type(id) == "number", "SetModelByCreatureDisplayID expects number")
    self.__model = id
    return true
end
function impl:SetModelByFileID(id)
    assert(type(id) == "number", "SetModelByFileID expects number")
    self.__model = id
    return true
end
function impl:SetModelByUnit(unit)
    assert(type(unit) == "string", "SetModelByUnit expects unit token")
    if os.getenv("MOCK_FAILMODEL") then return false end
    self.__model = unit
    return true
end
function impl:ClearModel() self.__model = nil end
function impl:GetModelFileID() return self.__model and 12345 or nil end
function impl:GetActiveBoundingBox()
    if os.getenv("MOCK_NOBOX") then return nil end
    return -0.6, -0.5, 0, 0.6, 0.5, 2.0
end
function impl:GetMaxBoundingBox() return -0.6, -0.5, 0, 0.6, 0.5, 2.0 end
function impl:SetPosition(x, y, z)
    assert(type(x) == "number" and type(y) == "number" and type(z) == "number", "SetPosition args")
    assert(x == x and y == y and z == z, "SetPosition NaN")
    self.__pos = { x, y, z }
end
function impl:GetPosition() local p = self.__pos or { 0, 0, 0 }; return p[1], p[2], p[3] end
function impl:SetYaw(v) assert(type(v) == "number", "SetYaw"); self.__yaw = v end
function impl:GetYaw() return self.__yaw or 0 end
function impl:SetAnimation(anim, variation, speed, offset)
    assert(type(anim) == "number", "SetAnimation expects animation id")
    assert(speed == nil or type(speed) == "number", "SetAnimation speed")
    self.__anim = anim
end
function impl:GetAnimation() return self.__anim or 0 end
function impl:AttachToMount() return true end
function impl:CalculateMountScale() return 1 end
function impl:DetachFromMount() return true end
-- 툴팁
function impl:SetOwner(owner, anchor) assert(owner ~= nil, "SetOwner: owner"); self.__lines = {} end
function impl:AddLine(text) assert(type(text) == "string" or type(text) == "number", "AddLine text") end
function impl:AddDoubleLine(a, b) assert(a ~= nil and b ~= nil, "AddDoubleLine") end
function impl:ClearLines() end


-- ---------------------------------------------------------------- 배치 미리보기용 기록 (tests/render.lua)
local oldSetPoint = impl.SetPoint
function impl:SetPoint(point, ...)
    oldSetPoint(self, point, ...)
    local n = select("#", ...)
    local a1, a2, a3, a4 = ...
    local relTo, relPoint, x, y
    if n > 0 then
        if type(a1) == "number" then
            x, y = a1, a2
        else
            relTo = a1
            if type(a2) == "string" then
                relPoint, x, y = a2, a3, a4
            else
                x, y = a2, a3
            end
        end
    end
    self.__pts = self.__pts or {}
    self.__pts[point] = { relTo = relTo, relPoint = relPoint or point, x = x or 0, y = y or 0 }
end
function impl:ClearAllPoints() self.__points = 0; self.__pts = {}; self.__all = nil end
function impl:SetAllPoints(target) self.__points = 2; self.__pts = {}; self.__all = target or true end
function impl:SetColorTexture(r, g, b, a)
    assert(type(r) == "number" and type(g) == "number" and type(b) == "number", "SetColorTexture rgb")
    self.__color = { r, g, b, a or 1 }
    self.__texture = nil
    self.__grad = nil
end
function impl:SetVertexColor(r, g, b, a)
    assert(type(r) == "number" and type(g) == "number" and type(b) == "number", "SetVertexColor rgb")
    self.__vertex = { r, g, b, a or 1 }
end
function impl:SetTextColor(r, g, b, a)
    assert(type(r) == "number" and type(g) == "number" and type(b) == "number", "SetTextColor rgb")
    self.__textColor = { r, g, b, a or 1 }
end
function impl:SetGradient(orientation, c1, c2)
    assert(type(orientation) == "string", "SetGradient orientation")
    assert(type(c1) == "table" and type(c2) == "table", "SetGradient expects ColorMixin objects")
    self.__grad = { c1, c2 }
end
function impl:SetFont(path, size, flags)
    assert(type(path) == "string", "SetFont: path")
    assert(type(size) == "number", "SetFont: size")
    self.__fontSize = size
    self.__fontFlags = flags
    return true
end
function impl:SetJustifyH(j) assert(j == "LEFT" or j == "CENTER" or j == "RIGHT", "SetJustifyH"); self.__justify = j end
function impl:SetWordWrap(v) self.__wrap = v end
function impl:SetClipsChildren(v) self.__clips = v end
function impl:SetScale(v) assert(type(v) == "number" and v > 0, "SetScale"); self.__scale = v end
function impl:SetDesaturated(v) self.__desat = v end
function impl:SetTexture(tex, wrapH, wrapV, filter)
    assert(tex == nil or type(tex) == "string" or type(tex) == "number", "SetTexture asset")
    assert(filter == nil or filter == "NEAREST" or filter == "LINEAR" or filter == "TRILINEAR", "SetTexture filter mode")
    self.__texture = tex
    self.__color = nil
    self.__grad = nil
    self.__filter = filter
    return true
end
function impl:SetTexCoord(...)
    local n = select("#", ...)
    assert(n == 4 or n == 8, "SetTexCoord arg count")
    for i = 1, n do
        local v = select(i, ...)
        assert(type(v) == "number" and v == v, "SetTexCoord expects numbers")
    end
    self.__coords = { ... }
end
function impl:SetDrawLayer(layer, sub)
    assert(type(layer) == "string", "SetDrawLayer layer")
    assert(sub == nil or (type(sub) == "number" and sub >= -8 and sub <= 7), "SetDrawLayer sublevel")
    self.__layer, self.__sub = layer, sub or 0
end
function impl:SetBlendMode(mode) assert(type(mode) == "string"); self.__blend = mode end

local function noop() end

newObject = function(objType, name, parent, template)
    local methods = TYPES[objType]
    assert(methods, "mock: unknown widget type " .. tostring(objType))
    local extra
    if template then
        for t in tostring(template):gmatch("[^,%s]+") do
            if t == "BackdropTemplate" then
                extra = BACKDROP
            else
                error("mock: template not allowed in tests: " .. t)
            end
        end
    end
    local o = {
        __type = objType, __name = name, __parent = parent, __shown = true,
        __scripts = {}, __children = {}, __events = {},
    }
    if objType == "GameTooltip" then o.__shown = false end
    setmetatable(o, {
        __index = function(_, key)
            if type(key) ~= "string" then return nil end
            if methods[key] or (extra and extra[key]) then
                M.calls[objType .. ":" .. key] = (M.calls[objType .. ":" .. key] or 0) + 1
                return impl[key] or noop
            end
            return nil
        end,
    })
    if parent and parent.__children then
        table.insert(parent.__children, o)
    end
    M.objects[#M.objects + 1] = o
    o.__order = #M.objects
    if name then _G[name] = o end
    return o
end
M.newObject = newObject

-- ---------------------------------------------------------------- 전역 API
function M.install()
    _G.CreateFrame = function(objType, name, parent, template)
        assert(type(objType) == "string", "CreateFrame type")
        return newObject(objType, name, parent, template)
    end
    _G.UIParent = newObject("Frame", "UIParent")
    UIParent.__w, UIParent.__h = 1366, 768
    _G.Minimap = newObject("Frame", "Minimap", UIParent)
    Minimap.__w, Minimap.__h = 140, 140
    _G.GameTooltip = newObject("GameTooltip", "GameTooltip", UIParent)
    _G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) M.lastMessage = msg end }
    _G.UISpecialFrames = {}
    _G.SlashCmdList = {}
    _G.STANDARD_TEXT_FONT = "Fonts\\2002.TTF"
    _G.DAMAGE_TEXT_FONT = "Fonts\\K_Damage.TTF"
    _G.SOUNDKIT = setmetatable({}, { __index = function(_, k) error("mock: unknown SOUNDKIT." .. tostring(k)) end })
    for _, k in ipairs({ "IG_MAINMENU_OPTION_CHECKBOX_ON", "IG_CHARACTER_INFO_TAB", "IG_BACKPACK_OPEN", "IG_BACKPACK_CLOSE",
        "LOOT_WINDOW_COIN_SOUND", "IG_QUEST_LIST_COMPLETE", "IG_MAINMENU_OPEN", "IG_MAINMENU_CLOSE", "ITEM_REPAIR",
        "UI_EPICLOOT_TOAST", "IG_ABILITY_PAGE_TURN", "READY_CHECK", "PUT_DOWN_SMALL_CHAIN", "GS_TITLE_OPTION_OK",
        "MONEY_FRAME_OPEN", "AUCTION_WINDOW_OPEN", "RAID_WARNING", "IG_SPELLBOOK_OPEN", "UI_LEGENDARY_LOOT_TOAST",
        "IG_PLAYER_INVITE", "IG_QUEST_LOG_ABANDON_QUEST" }) do
        rawset(SOUNDKIT, k, 1)
    end
    _G.PlaySound = function(kit, channel)
        assert(type(kit) == "number", "PlaySound expects a sound kit id")
    end
    _G.GetTime = function() return M.now end
    _G.GetServerTime = function() return M.epoch end
    _G.time = function() return M.epoch end
    _G.date = function(fmt, t) return os.date(fmt, t or M.epoch) end
    _G.UnitName = function() return "테스트용사", nil end
    _G.UnitClass = function() return "전사", "WARRIOR", 1 end
    _G.UnitExists = function() return true end
    _G.InCombatLockdown = function() return false end
    _G.GetCursorPosition = function() return 400, 300 end
    _G.GetLocale = function() return "koKR" end
    _G.CreateColor = function(r, g, b, a)
        assert(type(r) == "number" and type(g) == "number" and type(b) == "number", "CreateColor rgb")
        return { r = r, g = g, b = b, a = a or 1 }
    end
    _G.C_Timer = {
        After = function(delay, fn)
            assert(type(delay) == "number" and type(fn) == "function", "C_Timer.After args")
            M.timers[#M.timers + 1] = { at = M.now + delay, fn = fn }
        end,
    }
    M.timers = {}
    _G.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
    _G.tinsert, _G.tremove, _G.format = table.insert, table.remove, string.format
    _G.Enum = { ModelLightType = { Directional = 0, Point = 1 } }
    _G.WOW_PROJECT_ID = 18
end

-- 정의되지 않은 전역 접근을 오류로 만든다 (오타/없는 API 탐지)
function M.strictGlobals(allow)
    setmetatable(_G, {
        __index = function(_, k)
            if allow and allow[k] then return nil end
            error("mock: undefined global '" .. tostring(k) .. "'", 2)
        end,
    })
end

-- ---------------------------------------------------------------- 구동 보조
function M.fireEvent(event, ...)
    for _, o in ipairs(M.objects) do
        if o.__events[event] and o.__scripts.OnEvent then
            o.__scripts.OnEvent(o, event, ...)
        end
    end
end

-- 한 프레임 진행: 보이는 프레임들의 OnUpdate 호출
function M.frame(elapsed)
    M.now = M.now + elapsed
    M.epochFrac = (M.epochFrac or 0) + elapsed
    if M.epochFrac >= 1 then
        local whole = math.floor(M.epochFrac)
        M.epoch = M.epoch + whole
        M.epochFrac = M.epochFrac - whole
    end
    if #M.timers > 0 then
        local due = {}
        for i = #M.timers, 1, -1 do
            if M.timers[i].at <= M.now then
                due[#due + 1] = table.remove(M.timers, i)
            end
        end
        for i = #due, 1, -1 do due[i].fn() end
    end
    local n = #M.objects
    for i = 1, n do
        local o = M.objects[i]
        local fn = o.__scripts.OnUpdate
        if fn and visible(o) then fn(o, elapsed) end
    end
end

function M.visible(o) return visible(o) end

return M
