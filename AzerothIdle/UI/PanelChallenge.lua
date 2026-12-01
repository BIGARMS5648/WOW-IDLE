-- 도전 패널: 일일 던전, 첨탑, 광산
local _, ns = ...
local U, D, C = ns.U, ns.Data, ns.C
local UI = ns.UI

local floor = math.floor
local I = "Interface\\Icons\\"

local function enterResult(ok, reason)
    if ok then
        UI.ClosePanel()
        UI.ClosePopups()
        return
    end
    if reason == "ticket" then
        UI.Toast("입장권이 없습니다. 내일 다시 충전됩니다.")
    elseif reason == "busy" then
        UI.Toast("이미 도전이 진행 중입니다.")
    elseif reason == "locked" then
        UI.Toast("아직 해금되지 않았습니다.")
    elseif reason == "best" then
        UI.Toast("한 번 이상 돌파해야 소탕할 수 있습니다.")
    end
end

-- ---------------------------------------------------------------- 목록 줄
local function makeRow(f, index)
    local row = {}
    local y = -2 - (index - 1) * 39
    row.bg = UI.Tex(f, "BACKGROUND", UI.C.panel2[1], UI.C.panel2[2], UI.C.panel2[3], 1)
    row.bg:SetPoint("TOPLEFT", 0, y)
    row.bg:SetSize(428, 36)
    row.icon = UI.IconButton(f, 32)
    row.icon:SetPoint("TOPLEFT", 2, y - 2)
    row.icon:EnableMouse(false)
    row.name = UI.Text(f, 12, "OUTLINE", "OVERLAY")
    row.name:SetPoint("TOPLEFT", 40, y - 4)
    row.sub = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
    row.sub:SetPoint("TOPLEFT", 40, y - 20)
    row.go = UI.Button(f, 58, 26, "입장", nil, "red")
    row.go:SetPoint("TOPRIGHT", -4, y - 5)
    row.sweep = UI.Button(f, 58, 26, "소탕", nil, "flat")
    row.sweep:SetPoint("RIGHT", row.go, "LEFT", -4, 0)
    row.info = UI.Text(f, 10, "", "OVERLAY")
    row.info:SetPoint("RIGHT", row.sweep, "LEFT", -6, 0)
    row.info:SetJustifyH("RIGHT")
    return row
end

local function refresh(f)
    ns.Challenge:CheckDaily()
    for i, def in ipairs(D.DUNGEONS) do
        local row = f.rows[i]
        local unlocked = ns.Challenge:Unlocked(def)
        local best = ns.Challenge:DungeonBest(def.key)
        local tickets = ns.Challenge:Tickets(def.key)
        row.icon:SetDim(not unlocked)
        if unlocked then
            row.name:SetText(def.name .. "  |cffffd100" .. (best + 1) .. "단계|r")
            row.sub:SetText("보상: " .. def.reward)
            row.info:SetText("입장권 " .. tickets .. "/" .. D.DUNGEON_TICKETS)
            row.go:SetOn(tickets > 0)
            row.sweep:SetOn(tickets > 0 and best > 0)
        else
            row.name:SetText("|cff888888" .. def.name .. "|r")
            row.sub:SetText("스테이지 " .. def.unlock .. " 도달 시 해금")
            row.info:SetText("")
            row.go:SetOn(false)
            row.sweep:SetOn(false)
        end
    end
    -- 첨탑
    local tower = f.rows[#D.DUNGEONS + 1]
    local towerOpen = ns.db.stage.best + 1 >= D.TOWER.unlock
    tower.icon:SetDim(not towerOpen)
    if towerOpen then
        tower.name:SetText(D.TOWER.name .. "  |cffffd100" .. (ns.db.tower.floor + 1) .. "층|r")
        tower.sub:SetText("보상: 보석 · 유물 조각 (횟수 제한 없음)")
        tower.go:SetOn(true)
    else
        tower.name:SetText("|cff888888" .. D.TOWER.name .. "|r")
        tower.sub:SetText("스테이지 " .. D.TOWER.unlock .. " 도달 시 해금")
        tower.go:SetOn(false)
    end
    -- 광산
    local mine = f.rows[#D.DUNGEONS + 2]
    local mineOpen = ns.Mine:Unlocked()
    mine.icon:SetDim(not mineOpen)
    if mineOpen then
        mine.name:SetText("광산  |cffffd100" .. ns.db.mine.depth .. "층|r")
        mine.sub:SetText("곡괭이로 땅을 파서 광석과 보물을 얻습니다.")
        mine.info:SetText("곡괭이 " .. ns.db.cur.pick .. "/" .. ns.Mine:PickCap())
        mine.go:SetOn(true)
    else
        mine.name:SetText("|cff888888광산|r")
        mine.sub:SetText("스테이지 " .. D.MINE.unlock .. " 도달 시 해금")
        mine.info:SetText("")
        mine.go:SetOn(false)
    end
end

UI.RegisterPanel({
    key = "challenge", title = "도전",
    build = function(f)
        f.rows = {}
        for i, def in ipairs(D.DUNGEONS) do
            local row = makeRow(f, i)
            row.icon:SetIconTexture(def.icon)
            row.icon:SetQuality(5)
            row.go.onClick = function() enterResult(ns.Challenge:EnterDungeon(def.key)) end
            row.go.tip = function(tip)
                UI.TipTitle(tip, def.name .. " " .. (ns.Challenge:DungeonBest(def.key) + 1) .. "단계")
                UI.TipLine(tip, "보스: " .. def.boss.name)
                UI.TipLine(tip, "돌파 보상: " .. ns:RewardText(ns.Challenge:DungeonReward(def.key, ns.Challenge:DungeonBest(def.key) + 1)))
                UI.TipLine(tip, "실패하면 입장권이 소모되지 않습니다.", 0.6, 0.6, 0.6)
            end
            row.sweep.onClick = function()
                local ok, reason = ns.Challenge:Sweep(def.key)
                if not ok then enterResult(false, reason) end
            end
            row.sweep.tip = function(tip)
                local best = ns.Challenge:DungeonBest(def.key)
                UI.TipTitle(tip, "소탕")
                if best > 0 then
                    UI.TipLine(tip, best .. "단계 보상을 전투 없이 받습니다: " .. ns:RewardText(ns.Challenge:DungeonReward(def.key, best)))
                else
                    UI.TipLine(tip, "한 번 이상 돌파해야 합니다.")
                end
            end
            f.rows[i] = row
        end
        local tower = makeRow(f, #D.DUNGEONS + 1)
        tower.icon:SetIconTexture(I .. "INV_Banner_03")
        tower.icon:SetQuality(6)
        tower.sweep:Hide()
        tower.go:SetLabel("도전")
        tower.go.onClick = function() enterResult(ns.Challenge:EnterTower()) end
        tower.go.tip = function(tip)
            local floorNo = ns.db.tower.floor + 1
            UI.TipTitle(tip, D.TOWER.name .. " " .. floorNo .. "층")
            UI.TipLine(tip, "돌파 보상: " .. ns:RewardText(ns.Challenge:TowerReward(floorNo)))
        end
        f.rows[#D.DUNGEONS + 1] = tower

        local mine = makeRow(f, #D.DUNGEONS + 2)
        mine.icon:SetIconTexture(I .. "Trade_Mining")
        mine.icon:SetQuality(4)
        mine.sweep:Hide()
        mine.go:SetLabel("입장")
        mine.go:SetStyle(UI.C.btn, UI.C.btnHot)
        mine.go.onClick = function() UI.ShowMine() end
        f.rows[#D.DUNGEONS + 2] = mine
    end,
    refresh = refresh,
    tick = refresh,
})

ns:On("DUNGEON", function() UI.RefreshPanel("challenge") end)

-- ---------------------------------------------------------------- 광산
local TILE_ICON = {
    ore = I .. "INV_Ore_Mithril_02",
    gold = I .. "INV_Misc_Coin_01",
    key = I .. "INV_Misc_Key_03",
    gem = I .. "INV_Misc_Gem_Diamond_01",
    speedup = I .. "INV_Misc_PocketWatch_01",
    exit = I .. "INV_Misc_Shovel_01",
}

local function refreshMine(f)
    local board = ns.Mine:Board()
    local nextIn = ns.Mine:NextPickIn()
    f.info:SetText(string.format("%d층  ·  곡괭이 |cffffd100%d/%d|r%s  ·  %s", ns.db.mine.depth, ns.db.cur.pick, ns.Mine:PickCap(),
        nextIn and (" (+1 " .. U.Time(nextIn) .. ")") or "", UI.CurText("ore", ns.db.cur.ore or 0)))
    for i, tile in ipairs(board.tiles) do
        local b = f.tiles[i]
        if tile.open then
            b.bg:SetColorTexture(0.05, 0.04, 0.03, 1)
            local icon = TILE_ICON[tile.kind]
            b:SetIconTexture(icon)
            b.icon:SetAlpha(tile.kind == "exit" and 1 or 0.55)
            b.count:SetText("")
            b:SetQuality(tile.kind == "exit" and 6 or nil)
        else
            b:SetIconTexture(nil)
            local can = ns.Mine:CanDig(i)
            if tile.hp >= 2 then
                b.bg:SetColorTexture(0.30, 0.30, 0.33, 1)
                b.count:SetText("2")
            else
                b.bg:SetColorTexture(0.36, 0.26, 0.15, 1)
                b.count:SetText("")
            end
            if can then
                b.border:SetColor(1, 0.82, 0, 1)
            else
                b.border:SetColor(0.12, 0.10, 0.08, 1)
            end
        end
    end
    f.descend:SetOn(board.exit and true or false)
end

function UI.ShowMine()
    if not ns.Mine:Unlocked() then return end
    local cfg = D.MINE
    local f = UI.GetPopup("mine", 356, 330, "광산", function(f)
        f.info = UI.Text(f, 11, "", "OVERLAY")
        f.info:SetPoint("TOP", 0, -34)
        f.info:SetJustifyH("CENTER")
        f.tiles = {}
        local size, gap = 52, 3
        local left = (356 - (cfg.cols * size + (cfg.cols - 1) * gap)) / 2
        for i = 1, cfg.cols * cfg.rows do
            local col, row = (i - 1) % cfg.cols, floor((i - 1) / cfg.cols)
            local b = UI.IconButton(f, size, function()
                local ok, reward = ns.Mine:Dig(i)
                if ok == false and reward == "pick" then
                    UI.Toast("곡괭이가 부족합니다.")
                elseif ok and reward then
                    UI.Toast("채광: " .. UI.RewardText(reward))
                end
            end)
            b:SetPoint("TOPLEFT", left + col * (size + gap), -54 - row * (size * 0.72 + gap))
            b:SetHeight(size * 0.72)
            f.tiles[i] = b
        end
        f.descend = UI.Button(f, 200, 28, "다음 층으로 내려가기", function()
            ns.Mine:Descend()
        end, "green")
        f.descend:SetPoint("BOTTOM", 0, 10)
        f.descend.tip = function(tip) UI.TipLine(tip, "맨 아랫줄 어딘가에 있는 갱도를 찾으면 내려갈 수 있습니다.") end
    end, -90)
    UI.minePopup = f
    ns.Mine:UpdatePicks()
    refreshMine(f)
    UI.HidePopupsExcept("mine")
    f:Show()
end
UI.popupTickers.mine = refreshMine

ns:On("MINE", function()
    local f = UI.minePopup
    if f and f:IsShown() then refreshMine(f) end
end)
