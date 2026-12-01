-- 배치 미리보기: 모의 환경에서 UI 를 띄운 뒤 화면 요소의 위치를 계산해 JSON 으로 내보낸다.
-- 실제 게임 화면이 아니라 "어디에 무엇이 놓이는지" 확인하기 위한 도구다.
--   lua5.1 tests/render.lua <시나리오> <출력.json>
local root = (arg and arg[0] or "tests/render.lua"):match("^(.*)tests/render%.lua$") or "./"
local mock = dofile(root .. "tests/wowmock.lua")
mock.install()
math.randomseed(4242)

local scenario = arg[1] or "home"
local outPath = arg[2] or "layout.json"

local ns = {}
local ADDON = "AzerothIdle"
local dir = root .. ADDON .. "/"
mock.strictGlobals({ AzerothIdleDB = true, AzerothIdle = true })
for line in io.lines(dir .. ADDON .. ".toc") do
    line = line:gsub("\r", "")
    if line ~= "" and not line:match("^#") then
        local chunk, err = loadfile(dir .. line:gsub("\\", "/"))
        if not chunk then error(err) end
        chunk(ADDON, ns)
    end
end
mock.fireEvent("ADDON_LOADED", ADDON)
mock.fireEvent("PLAYER_LOGIN")

local db, D, UI = ns.db, ns.Data, ns.UI

-- 어느 정도 진행된 상태를 만든다
local function progress()
    db.hero.level = 34
    db.hero.rank = 2
    db.hero.class = "warrior"
    db.stage.cur, db.stage.best = 23, 62
    db.chest.level = 7
    db.cur.gold, db.cur.gem, db.cur.key = 1234567, 2480, 213
    db.cur.skillTicket, db.cur.petTicket, db.cur.mountTicket = 14, 9, 3
    db.cur.shard, db.cur.ore = 120, 340
    for slot = 1, #D.SLOTS do
        if slot ~= 11 then
            db.gear[slot] = ns.Gear:Roll(34, 7, math.random(2, 6), slot)
        end
    end
    ns:Recalc()
    ns.Collect:Pull("skill", 40, "gem")
    ns.Collect:Pull("pet", 40, "gem")
    ns.Collect:Pull("mount", 12, "gem")
    db.cur.gem = 2480
    db.relic.thunderfury, db.relic.sulfuras = 3, 1
    db.mount.slots[1] = next(db.mount.owned)
    db.research.levels.blacksmith, db.research.levels.leather = 4, 2
    ns.Challenge:CheckDaily()
    ns.Stage:Farm()
end
progress()
UI.Toggle()
for _ = 1, 60 do mock.frame(0.1) end

if scenario == "gear" then
    db.pending = ns.Gear:Roll(34, 9, 5, 1)
    UI.ShowGearPopup()
elseif scenario == "home" then
    -- 기본 화면
elseif scenario == "chest" then
    UI.ShowChestUpgrade()
elseif scenario == "auto" then
    UI.ShowAutoSettings()
elseif scenario == "quests" then
    UI.ShowQuests()
elseif scenario == "settings" then
    UI.ShowSettings()
elseif scenario == "offline" then
    UI.ShowOffline()
elseif scenario == "mine" then
    UI.ShowMine()
elseif scenario == "gacha" then
    UI.ShowGachaResult("skill", ns.Collect:Pull("skill", 10, "gem"))
elseif scenario == "boss" then
    ns.Stage:ChallengeBoss()
    for _ = 1, 30 do mock.frame(0.1) end
else
    UI.OpenPanel(scenario)
end
for _ = 1, 8 do mock.frame(0.1) end

-- ---------------------------------------------------------------- 배치 계산
local SW, SH = 1366, 768
local rectCache = {}

local function textWidth(o)
    local size = o.__fontSize or 12
    local text = (o.__text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "@@")
    local w = 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
        local lw = 0
        local i = 1
        while i <= #line do
            local b = line:byte(i)
            if b < 128 then lw = lw + size * 0.55; i = i + 1
            elseif b < 224 then lw = lw + size * 0.6; i = i + 2
            elseif b < 240 then lw = lw + size; i = i + 3
            else lw = lw + size; i = i + 4 end
        end
        if lw > w then w = lw end
    end
    return w
end

local rect
local POINTS = {
    TOPLEFT = { "l", "t" }, TOP = { "cx", "t" }, TOPRIGHT = { "r", "t" },
    LEFT = { "l", "cy" }, CENTER = { "cx", "cy" }, RIGHT = { "r", "cy" },
    BOTTOMLEFT = { "l", "b" }, BOTTOM = { "cx", "b" }, BOTTOMRIGHT = { "r", "b" },
}
local function pointOf(R, name)
    local p = POINTS[name]
    local function get(k)
        if k == "l" then return R.l elseif k == "r" then return R.r
        elseif k == "t" then return R.t elseif k == "b" then return R.b
        elseif k == "cx" then return (R.l + R.r) / 2 else return (R.b + R.t) / 2 end
    end
    return get(p[1]), get(p[2])
end

local function constraints(o)
    local c = {}
    for point, a in pairs(o.__pts or {}) do
        local target = a.relTo or o.__parent
        if type(target) == "string" then target = _G[target] end
        local R = target and rect(target)
        if R then
            local px, py = pointOf(R, a.relPoint)
            local keys = POINTS[point]
            c[keys[1]] = px + a.x
            c[keys[2]] = py + a.y
        end
    end
    return c
end

rect = function(o)
    if rectCache[o] ~= nil then return rectCache[o] or nil end
    rectCache[o] = false
    local R
    if o == UIParent then
        R = { l = 0, b = 0, r = SW, t = SH }
    elseif o.__all then
        local target = o.__all == true and o.__parent or o.__all
        local T = target and rect(target)
        if T then R = { l = T.l, b = T.b, r = T.r, t = T.t } end
    else
        local c = constraints(o)
        local w, h = o.__w, o.__h
        if o.__type == "FontString" then
            w = w and w > 0 and w or textWidth(o)
            local lines = 1
            for _ in (o.__text or ""):gmatch("\n") do lines = lines + 1 end
            h = (o.__fontSize or 12) * 1.25 * lines
        end
        local l, r, b, t
        if c.l and c.r then l, r = c.l, c.r
        elseif c.l then l, r = c.l, c.l + (w or 0)
        elseif c.r then l, r = c.r - (w or 0), c.r
        elseif c.cx then l, r = c.cx - (w or 0) / 2, c.cx + (w or 0) / 2 end
        if c.b and c.t then b, t = c.b, c.t
        elseif c.t then b, t = c.t - (h or 0), c.t
        elseif c.b then b, t = c.b, c.b + (h or 0)
        elseif c.cy then b, t = c.cy - (h or 0) / 2, c.cy + (h or 0) / 2 end
        if l and b then R = { l = l, b = b, r = r, t = t, c = c } end
    end
    rectCache[o] = R or false
    return R
end

local function level(o)
    if o.__type == "Texture" or o.__type == "FontString" then return level(o.__parent) end
    if o.__level then return o.__level end
    if o.__parent then return level(o.__parent) + 1 end
    return 1
end
local function alpha(o)
    local a = 1
    while o do a = a * (o.__alpha or 1); o = o.__parent end
    return a
end

-- 가장 가까운 "자식 잘라내기" 조상의 영역
local function clipRect(o)
    local p = o.__parent
    while p do
        if p.__clips then return rect(p) end
        p = p.__parent
    end
    return nil
end

local LAYER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4, HIGHLIGHT = 5 }
local items = {}
local function esc(s)
    return (tostring(s):gsub('[%c"\\]', function(ch)
        if ch == '"' then return '\\"' elseif ch == "\\" then return "\\\\" elseif ch == "\n" then return "\\n" end
        return " "
    end))
end

local mainRect = rect(UI.main)
for _, o in ipairs(mock.objects) do
    if (o.__type == "Texture" or o.__type == "FontString") and mock.visible(o) and (o.__layer ~= "HIGHLIGHT") then
        local R = rect(o)
        local a = alpha(o)
        if R and a > 0.01 then
            local it = {
                kind = o.__type, l = R.l, b = R.b, r = R.r, t = R.t, a = a,
                z = level(o.__parent) * 1e7 + (LAYER[o.__layer] or 3) * 1e6 + ((o.__sub or 0) + 8) * 1e5 + o.__order,
            }
            it.clip = clipRect(o)
            if o.__type == "Texture" then
                it.color = o.__color
                it.tex = o.__texture
                it.vertex = o.__vertex
                it.grad = o.__grad
                it.coords = o.__coords
                it.desat = o.__desat
                it.filter = o.__filter
            else
                it.text = o.__text or ""
                it.size = o.__fontSize or 12
                it.color = o.__textColor
                it.justify = o.__justify or "LEFT"
                it.outline = o.__fontFlags and o.__fontFlags:find("OUTLINE") and true or false
                it.w = o.__w
                it.c = R.c
            end
            if it.kind == "Texture" or it.text ~= "" then items[#items + 1] = it end
        end
    elseif o.__type == "Actor" and o.__model and o.__shown and mock.visible(o.__parent) and (o.__alpha or 1) > 0.05 then
        local scene = o.__parent
        local S = rect(scene)
        local p = o.__pos or { 0, 0, 0 }
        local sc = o.__scale or 1
        local x, y = scene:Project3DPointTo2D(p[1] * sc, p[2] * sc, p[3] * sc)
        local _, top = scene:Project3DPointTo2D(p[1] * sc, p[2] * sc, p[3] * sc + 2.0 * sc)
        if S and x then
            local hh = top - y
            items[#items + 1] = { kind = "Actor", l = S.l + x - hh * 0.28, r = S.l + x + hh * 0.28, b = S.b + y, t = S.b + top,
                a = 1, z = level(scene) * 1e7 + 5e6 + o.__order, label = tostring(o.__model) }
        end
    end
end
table.sort(items, function(x, y) return x.z < y.z end)

local out = { '{"main":{"l":' .. mainRect.l .. ',"b":' .. mainRect.b .. ',"r":' .. mainRect.r .. ',"t":' .. mainRect.t .. '},"items":[' }
local function col(c) return c and string.format("[%.3f,%.3f,%.3f,%.3f]", c[1] or c.r, c[2] or c.g, c[3] or c.b, c[4] or c.a or 1) or "null" end
for i, it in ipairs(items) do
    local parts = { string.format('"kind":"%s","l":%.1f,"b":%.1f,"r":%.1f,"t":%.1f,"a":%.2f', it.kind, it.l, it.b, it.r or it.l, it.t or it.b, it.a) }
    if it.clip then
        parts[#parts + 1] = string.format('"clip":[%.1f,%.1f,%.1f,%.1f]', it.clip.l, it.clip.b, it.clip.r, it.clip.t)
    end
    if it.kind == "Texture" then
        parts[#parts + 1] = '"color":' .. col(it.color)
        parts[#parts + 1] = '"vertex":' .. col(it.vertex)
        parts[#parts + 1] = '"tex":' .. (it.tex and ('"' .. esc(it.tex) .. '"') or "null")
        if it.grad then parts[#parts + 1] = '"grad":[' .. col(it.grad[1]) .. "," .. col(it.grad[2]) .. "]" end
        if it.coords then parts[#parts + 1] = '"coords":[' .. table.concat(it.coords, ",") .. "]" end
        if it.desat then parts[#parts + 1] = '"desat":true' end
        if it.filter then parts[#parts + 1] = '"filter":"' .. it.filter .. '"' end
    elseif it.kind == "FontString" then
        parts[#parts + 1] = '"text":"' .. esc(it.text) .. '"'
        parts[#parts + 1] = '"size":' .. it.size
        parts[#parts + 1] = '"color":' .. col(it.color)
        parts[#parts + 1] = '"justify":"' .. it.justify .. '"'
        parts[#parts + 1] = '"outline":' .. tostring(it.outline)
        parts[#parts + 1] = '"w":' .. (it.w and it.w > 0 and it.w or "null")
        local c = it.c or {}
        parts[#parts + 1] = string.format('"c":{"l":%s,"r":%s,"cx":%s,"t":%s,"b":%s,"cy":%s}', c.l or "null", c.r or "null", c.cx or "null", c.t or "null", c.b or "null", c.cy or "null")
    else
        parts[#parts + 1] = '"label":"' .. esc(it.label) .. '"'
    end
    out[#out + 1] = (i > 1 and "," or "") .. "{" .. table.concat(parts, ",") .. "}"
end
out[#out + 1] = "]}"
local f = assert(io.open(outPath, "w"))
f:write(table.concat(out, "\n"))
f:close()
print("wrote " .. outPath .. " (" .. #items .. " items)")
