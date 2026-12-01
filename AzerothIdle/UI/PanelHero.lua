-- 영웅 패널: 직업/전직, 전체 능력치
local _, ns = ...
local U, D = ns.U, ns.Data
local UI = ns.UI

local function bonusText(bonus)
    local parts = {}
    for _, key in ipairs(D.STAT_ORDER) do
        if bonus[key] then parts[#parts + 1] = D.STAT[key].name .. " +" .. D.StatText(key, bonus[key]) end
    end
    for _, key in ipairs({ "atkp", "hpp", "defp" }) do
        if bonus[key] then parts[#parts + 1] = D.STAT[key].name .. " +" .. D.StatText(key, bonus[key]) end
    end
    return table.concat(parts, ", ")
end
UI.BonusText = bonusText

-- ---------------------------------------------------------------- 직업 / 전문화 선택
local function showChoice(mode)
    local hero = ns.db.hero
    local options = {}
    if mode == "class" then
        for _, key in ipairs(D.CLASS_ORDER) do
            local c = D.CLASSES[key]
            options[#options + 1] = { key = key, name = c.name, icon = c.icon, desc = c.desc, bonus = c.bonus }
        end
    else
        local class = D.CLASSES[hero.class]
        for _, spec in ipairs(class.specs or {}) do
            options[#options + 1] = { key = spec.key, name = spec.name, icon = spec.icon, desc = spec.desc, bonus = spec.bonus }
        end
    end
    local f = UI.GetPopup("choice", 420, 270, "", function(f)
        f.cards = {}
        for i = 1, 3 do
            local card = UI.Panel(f, 128, 222, UI.C.panel2)
            card.icon = UI.IconButton(card, 44)
            card.icon:SetPoint("TOP", 0, -8)
            card.icon:EnableMouse(false)
            card.name = UI.Text(card, 13, "OUTLINE", "OVERLAY", UI.C.gold)
            card.name:SetPoint("TOP", 0, -56)
            card.name:SetJustifyH("CENTER")
            card.desc = UI.Text(card, 10, "", "OVERLAY")
            card.desc:SetPoint("TOP", 0, -76)
            card.desc:SetWidth(116)
            card.desc:SetJustifyH("CENTER")
            card.bonus = UI.Text(card, 10, "", "OVERLAY", UI.C.good)
            card.bonus:SetPoint("TOP", 0, -126)
            card.bonus:SetWidth(116)
            card.bonus:SetJustifyH("CENTER")
            card.pick = UI.Button(card, 110, 26, "선택", nil, "green")
            card.pick:SetPoint("BOTTOM", 0, 8)
            f.cards[i] = card
        end
    end, -80)
    f.title:SetText(mode == "class" and "직업 선택" or "전문화 선택")
    local n = #options
    for i = 1, 3 do
        local card = f.cards[i]
        local opt = options[i]
        if opt then
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", (420 - n * 132) / 2 + (i - 1) * 132 + 2, -34)
            card.icon:SetIconTexture(opt.icon)
            card.icon:SetQuality(6)
            card.name:SetText(opt.name)
            card.desc:SetText(opt.desc or "")
            card.bonus:SetText((bonusText(opt.bonus):gsub(", ", "\n")))
            card.pick.onClick = function()
                if ns:Advance(opt.key) then
                    f:Hide()
                    UI.Toast("|cffffd100" .. opt.name .. "|r(으)로 전직했습니다!")
                    ns:Sound(SOUNDKIT.UI_EPICLOOT_TOAST)
                    UI.RefreshPanel("hero")
                end
            end
            card:Show()
        else
            card:Hide()
        end
    end
    UI.HidePopupsExcept("choice")
    f:Show()
end

-- ---------------------------------------------------------------- 패널
local function refresh(f)
    local hero = ns.db.hero
    local class = D.CLASSES[hero.class]
    local s = ns.stats
    f.icon:SetIconTexture(class.icon)
    f.icon:SetQuality(math.min(10, 2 + hero.rank))
    local specName
    if hero.spec and class.specs then
        for _, spec in ipairs(class.specs) do
            if spec.key == hero.spec then specName = spec.name end
        end
    end
    f.name:SetText(specName or class.name)
    local rankName = hero.rank > 0 and D.RANKS[hero.rank].name or "초보 모험가"
    if D.RANKS[hero.rank] and D.RANKS[hero.rank].choose then rankName = class.name end
    f.rank:SetText(string.format("Lv.%d · 전직 %d단계", hero.level, hero.rank))
    f.power:SetText("전투력 |cffffd100" .. U.Num(s.power) .. "|r")

    local rank, ready = ns:NextRank()
    if not rank then
        f.next:SetText("모든 전직을 마쳤습니다.")
        f.advance:Hide()
    else
        local what = rank.name
        if rank.bonus then what = what .. "\n|cff59e659" .. bonusText(rank.bonus) .. "|r" end
        f.next:SetText(string.format("다음 전직 (Lv.%d)\n|cffffd100%s|r", rank.level, what))
        f.advance:Show()
        f.advance:SetOn(ready)
        f.advance:SetLabel(ready and "전직하기" or ("레벨 " .. rank.level .. " 필요"))
    end

    if class.skill then
        f.skill:SetText("|cff8fd0ff직업 주문: " .. class.skill.name .. "|r\n" .. class.skill.desc)
    else
        f.skill:SetText("|cffaaaaaaLv.30 에 직업을 선택하면 직업 주문을 얻습니다.|r")
    end

    for i, key in ipairs(D.STAT_ORDER) do
        local row = f.rows[i]
        local value
        if key == "aspd" then
            value = string.format("%.2f/초", s.aps)
        else
            value = D.StatText(key, s[key] or 0)
        end
        row.value:SetText(value)
    end
end

UI.RegisterPanel({
    key = "hero", title = "영웅",
    build = function(f)
        f.icon = UI.IconButton(f, 48)
        f.icon:SetPoint("TOPLEFT", 4, -4)
        f.icon:EnableMouse(false)
        f.name = UI.Text(f, 14, "OUTLINE", "OVERLAY", UI.C.gold)
        f.name:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 8, -2)
        f.rank = UI.Text(f, 11, "", "OVERLAY", UI.C.dim)
        f.rank:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 8, -20)
        f.power = UI.Text(f, 11, "", "OVERLAY")
        f.power:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 8, -35)

        f.next = UI.Text(f, 11, "", "OVERLAY")
        f.next:SetPoint("TOPLEFT", 6, -64)
        f.next:SetWidth(176)
        f.advance = UI.Button(f, 170, 28, "전직하기", function()
            local rank, ready = ns:NextRank()
            if not rank or not ready then return end
            if rank.choose then
                showChoice(rank.choose)
            elseif ns:Advance() then
                UI.Toast("|cffffd100" .. rank.name .. "|r 전직 완료!")
                ns:Sound(SOUNDKIT.UI_EPICLOOT_TOAST)
                refresh(f)
            end
        end, "green")
        f.advance:SetPoint("TOPLEFT", 6, -150)
        f.skill = UI.Text(f, 10, "", "OVERLAY")
        f.skill:SetPoint("TOPLEFT", 6, -188)
        f.skill:SetWidth(176)

        local sep = UI.Tex(f, "ARTWORK", UI.C.border[1], UI.C.border[2], UI.C.border[3], 0.6)
        sep:SetPoint("TOPLEFT", 190, -2)
        sep:SetSize(1, 268)

        f.rows = {}
        for i, key in ipairs(D.STAT_ORDER) do
            local col = (i - 1) % 2
            local row = math.floor((i - 1) / 2)
            local x, y = 200 + col * 116, -4 - row * 26
            local label = UI.Text(f, 10, "", "OVERLAY", UI.C.dim)
            label:SetPoint("TOPLEFT", x, y)
            label:SetText(D.STAT[key].name)
            local value = UI.Text(f, 12, "OUTLINE", "OVERLAY")
            value:SetPoint("TOPLEFT", x, y - 11)
            f.rows[i] = { value = value }
        end
    end,
    refresh = refresh,
    tick = refresh,
})

ns:On("STATS", function() UI.RefreshPanel("hero") end)
