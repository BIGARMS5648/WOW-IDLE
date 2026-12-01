-- 테스트 실행기
--   lua5.1 tests/run.lua            : 전체 (로직 시뮬 + UI 몽키 테스트)
--   lua5.1 tests/run.lua sim 6      : 봇이 6시간 플레이하는 밸런스 시뮬레이션만
--   lua5.1 tests/run.lua ui         : UI 몽키 테스트만
local root = (arg and arg[0] or "tests/run.lua"):match("^(.*)tests/run%.lua$") or "./"
local mock = dofile(root .. "tests/wowmock.lua")
mock.install()

local mode = arg and arg[1] or "all"
local hours = tonumber(arg and arg[2]) or 3

math.randomseed(tonumber(os.getenv("SEED")) or 12345)

-- ---------------------------------------------------------------- 애드온 로드
local ns = {}
local ADDON = "AzerothIdle"
local dir = root .. ADDON .. "/"

mock.strictGlobals({ AzerothIdleDB = true, AzerothIdle = true })

local loaded, missing = 0, 0
for line in io.lines(dir .. ADDON .. ".toc") do
    line = line:gsub("\r", "")
    if line ~= "" and not line:match("^#") then
        local path = dir .. line:gsub("\\", "/")
        local f = io.open(path, "r")
        if f then
            f:close()
            local chunk, err = loadfile(path)
            if not chunk then error(err) end
            chunk(ADDON, ns)
            loaded = loaded + 1
        else
            print("  (missing) " .. line)
            missing = missing + 1
        end
    end
end
print(string.format("loaded %d files (%d missing)", loaded, missing))

mock.fireEvent("ADDON_LOADED", ADDON)
mock.fireEvent("PLAYER_LOGIN")
assert(ns.started, "addon did not start")

local U, D, C, F = ns.U, ns.Data, ns.C, ns.F
local db = ns.db

-- ---------------------------------------------------------------- 봇 (플레이어 흉내)
local bot = { openTimer = 0, slowTimer = 0, towerTimer = 0, deaths = 0, bossFails = 0 }

ns:On("B_END", function(win, enc)
    if not win then
        if enc.mode == "stage" then bot.deaths = bot.deaths + 1 else bot.bossFails = bot.bossFails + 1 end
    end
end)

local function botStep(dt)
    -- 대기 중인 장비 처리
    if db.pending then
        local better = ns.Gear:PowerWith(db.pending) > ns.stats.power
        ns.Gear:Resolve(better and "equip" or "sell")
    end
    bot.openTimer = bot.openTimer + dt
    if bot.openTimer >= 0.35 then
        bot.openTimer = 0
        if ns:Has("key", 1) then ns.Gear:Open() end
    end

    bot.slowTimer = bot.slowTimer + dt
    if bot.slowTimer < 5 then return end
    bot.slowTimer = 0

    -- 상자 강화
    if not db.chest.upgradeEnd then
        ns.Gear:StartUpgrade()
    elseif (db.cur.speedup or 0) > 0 then
        ns.Gear:SpeedUp()
    end
    -- 전직
    local rank, ready = ns:NextRank()
    if rank and ready then
        if rank.choose == "class" then ns:Advance("warrior")
        elseif rank.choose == "spec" then ns:Advance("arms")
        else ns:Advance() end
    end
    -- 뽑기
    for _, kind in ipairs({ "skill", "pet", "mount" }) do
        local ticket = D.COLLECTION[kind].ticket
        if (db.cur[ticket] or 0) >= 1 then
            ns.Collect:Pull(kind, db.cur[ticket], "ticket")
        end
    end
    if db.cur.gem >= 600 then
        ns.Collect:Pull("skill", 10, "gem")
        ns.Collect:Pull("pet", 10, "gem")
    end
    -- 퀘스트
    while ns.Quests:MainInfo().done do ns.Quests:ClaimMain() end
    for _, def in ipairs(D.DAILY) do ns.Quests:ClaimDaily(def.key) end
    for i = 1, #D.DAILY_CHESTS do ns.Quests:ClaimDailyChest(i) end
    for _, def in ipairs(D.ACHIEVEMENTS) do
        while ns.Quests:ClaimAch(def.key) do end
    end
    -- 유물 / 연구 / 광산
    for _, r in ipairs(D.RELICS) do
        while ns.Collect:RelicUpgrade(r.id) do end
    end
    if not db.research.active then
        local best
        for _, r in ipairs(D.RESEARCH) do
            local lv = ns.Research:Level(r.key)
            if lv < r.max and (not best or lv < ns.Research:Level(best.key)) then best = r end
        end
        if best then ns.Research:Start(best.key) end
    end
    if ns.Mine:Unlocked() then
        local guard = 0
        while db.cur.pick > 0 and guard < 40 do
            guard = guard + 1
            local dug = false
            for i = 1, D.MINE.cols * D.MINE.rows do
                if ns.Mine:CanDig(i) and db.cur.pick > 0 then
                    ns.Mine:Dig(i)
                    dug = true
                    break
                end
            end
            if ns.Mine:Board().exit then ns.Mine:Descend() end
            if not dug then break end
        end
    end
    -- 던전 / 첨탑
    if ns.Battle.enc and ns.Battle.enc.mode == "stage" then
        local entered = false
        for _, d in ipairs(D.DUNGEONS) do
            if not entered and ns.Challenge:Unlocked(d) and ns.Challenge:Tickets(d.key) > 0 then
                if (bot["fail_" .. d.key] or 0) < 2 then
                    entered = ns.Challenge:EnterDungeon(d.key)
                    bot["fail_" .. d.key] = (bot["fail_" .. d.key] or 0) + 1
                elseif ns.Challenge:DungeonBest(d.key) > 0 then
                    ns.Challenge:Sweep(d.key)
                end
            end
        end
        bot.towerTimer = bot.towerTimer + 5
        if not entered and bot.towerTimer >= 600 then
            bot.towerTimer = 0
            ns.Challenge:EnterTower()
        end
    end
    -- 상점 / 방치 보상
    ns.Shop:Buy("free")
    if ns.Offline:Minutes() >= 30 then ns.Offline:Claim() end
end

ns:On("DUNGEON", function()
    for _, d in ipairs(D.DUNGEONS) do bot["fail_" .. d.key] = 0 end
end)

local function report(t)
    local s = ns.stats
    print(string.format("%5.1fh | Lv %3d | %-28s | 상자 %2d | 전투력 %-9s | 공 %-8s 생 %-8s | 열쇠 %-6d 골드 %-8s 보석 %-5d | 사망 %d 보스실패 %d | 탑 %d",
        t / 3600, db.hero.level, D.StageLabel(db.stage.cur):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), db.chest.level,
        U.Num(s.power), U.Num(s.atk), U.Num(s.hp), db.cur.key, U.Num(db.cur.gold), db.cur.gem, bot.deaths, bot.bossFails, db.tower.floor))
end

local function simulate(simHours, withBot)
    local total = simHours * 3600
    local t, nextReport = 0, 0
    local dt = 0.25
    while t < total do
        mock.frame(dt)
        if withBot then botStep(dt) end
        t = t + dt
        if t >= nextReport then
            report(t)
            nextReport = nextReport + math.max(1800, total / 12)
        end
    end
    report(t)
end

-- ---------------------------------------------------------------- UI 몽키 테스트
-- 모든 패널/팝업을 한 번씩 연다 (무작위 클릭만으로는 놓칠 수 있는 화면 포함)
local function tour()
    local UI = ns.UI
    if not mock.visible(UI.main) then UI.Toggle() end
    for _, key in ipairs({ "hero", "skill", "pet", "mount", "relic", "challenge", "research", "shop" }) do
        UI.OpenPanel(key)
        assert(UI.activePanel == key, "panel did not open: " .. key)
        for _ = 1, 15 do mock.frame(0.1) end
    end
    UI.ClosePanel()
    db.cur.gem = db.cur.gem + 5000
    db.cur.skillTicket = 20
    db.stage.best = math.max(db.stage.best, 60)
    for _, fn in ipairs({ "ShowQuests", "ShowSettings", "ShowOffline", "ShowChestUpgrade", "ShowAutoSettings", "ShowMine" }) do
        assert(UI[fn], "missing UI." .. fn)
        UI[fn]()
        for _ = 1, 15 do mock.frame(0.1) end
    end
    local results = ns.Collect:Pull("skill", 10, "ticket")
    UI.ShowGachaResult("skill", results)
    for _ = 1, 15 do mock.frame(0.1) end
    UI.ClosePopups()
    -- 도전 콘텐츠 진입 (특수 전투 연출 경로)
    ns.Challenge:CheckDaily()
    ns.Challenge:EnterDungeon("deadmines")
    for _ = 1, 200 do mock.frame(0.1) end
    ns.Challenge:EnterTower()
    for _ = 1, 200 do mock.frame(0.1) end
    ns.Challenge:Leave()
    -- 창을 닫았다 다시 열기
    UI.Toggle(); mock.frame(0.1); UI.Toggle(); mock.frame(0.1)
    print("tour: all panels and popups opened")
end

local function monkey(iterations)
    local UI = ns.UI
    assert(UI.Toggle, "UI.Toggle missing")
    if not mock.visible(UI.main) then UI.Toggle() end
    mock.frame(0.05)
    local clicks, enters = 0, 0
    for i = 1, iterations do
        mock.frame(0.1)
        botStep(0.1)
        -- 보이는 버튼 중 하나를 무작위로 누른다
        local candidates = {}
        for _, o in ipairs(mock.objects) do
            if (o.__scripts.OnClick or o.__scripts.OnMouseUp or o.__scripts.OnMouseDown) and mock.visible(o) and o.__disabled ~= true then
                candidates[#candidates + 1] = o
            end
        end
        if #candidates > 0 then
            local o = candidates[math.random(1, #candidates)]
            if o.__scripts.OnEnter then o.__scripts.OnEnter(o, true); enters = enters + 1 end
            if o.__scripts.OnMouseDown then o.__scripts.OnMouseDown(o, "LeftButton") end
            if o.__scripts.OnClick then o.__scripts.OnClick(o, math.random() < 0.9 and "LeftButton" or "RightButton", false) end
            if o.__scripts.OnMouseUp then o.__scripts.OnMouseUp(o, "LeftButton") end
            if o.__scripts.OnLeave then o.__scripts.OnLeave(o, true) end
            clicks = clicks + 1
        end
        -- 휠/드래그 등 기타 스크립트
        if i % 50 == 0 then
            for _, o in ipairs(mock.objects) do
                if mock.visible(o) then
                    if o.__scripts.OnMouseWheel then o.__scripts.OnMouseWheel(o, math.random() < 0.5 and 1 or -1) end
                    if o.__scripts.OnSizeChanged then o.__scripts.OnSizeChanged(o, o:GetWidth(), o:GetHeight()) end
                end
            end
        end
        if not mock.visible(UI.main) then UI.Toggle() end
    end
    print(string.format("monkey: %d clicks, %d hovers, %d widgets", clicks, enters, #mock.objects))
end

-- ---------------------------------------------------------------- 실행
if mode == "sim" then
    simulate(hours, true)
elseif mode == "ui" then
    tour()
    monkey(tonumber(arg[2]) or 6000)
else
    simulate(1, true)
    tour()
    monkey(4000)
    mock.fireEvent("PLAYER_LOGOUT")
end
if os.getenv("CALLS") then
    local names = {}
    for k in pairs(mock.calls) do names[#names + 1] = k end
    table.sort(names)
    for _, k in ipairs(names) do print(string.format("  %-52s %d", k, mock.calls[k])) end
end
print("OK")
