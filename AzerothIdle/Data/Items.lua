-- 장비 부위, 이름, 아이콘
local _, ns = ...
local D, A = ns.Data, ns.Assets

-- w = { 공격력, 생명력, 방어력 } 가중치
-- prefix: 아이콘 아틀라스에서 이 이름으로 시작하는 아이콘들을 등급 순서대로 쓴다. icons: 직접 지정
D.SLOTS = {
    { key = "weapon", name = "무기", base = "검", w = { 2.6, 0.3, 0.2 }, prefix = { "W_Sword" } },
    { key = "offhand", name = "보조무기", base = "단검", w = { 1.6, 0.4, 0.3 }, prefix = { "W_Dagger" } },
    { key = "shield", name = "방패", base = "방패", w = { 0.2, 1.8, 1.9 }, prefix = { "E_Wood", "E_Metal", "E_Gold" } },
    { key = "head", name = "투구", base = "투구", w = { 0.5, 1.2, 1.2 }, icons = { "C_Elm01", "C_Hat01", "C_Elm03", "C_Hat02", "C_Elm04" } },
    { key = "chest", name = "갑옷", base = "갑옷", w = { 0.4, 1.6, 1.4 }, icons = { "A_Armour01", "A_Armor04", "A_Armour02", "A_Armor05", "A_Armour03" } },
    { key = "back", name = "의복", base = "의복", w = { 0.6, 1.1, 1.1 }, icons = { "A_Clothing01", "A_Clothing02" } },
    { key = "hands", name = "장갑", base = "장갑", w = { 1.2, 0.7, 0.8 }, prefix = { "W_Fist" } },
    { key = "feet", name = "신발", base = "장화", w = { 0.7, 1.0, 1.0 }, prefix = { "A_Shoes" } },
    { key = "neck", name = "목걸이", base = "목걸이", w = { 1.1, 0.9, 0.5 }, prefix = { "Ac_Necklace" } },
    { key = "ring", name = "반지", base = "반지", w = { 1.3, 0.7, 0.5 }, prefix = { "Ac_Ring" } },
    { key = "medal", name = "훈장", base = "훈장", w = { 0.6, 0.9, 1.3 }, prefix = { "Ac_Medal" } },
    { key = "tome", name = "마법서", base = "마법서", w = { 0.6, 1.1, 0.9 }, prefix = { "W_Book" } },
}

-- 부위별 아이콘 목록을 아틀라스에서 모은다
for _, slot in ipairs(D.SLOTS) do
    if not slot.icons then
        local list = {}
        for _, prefix in ipairs(slot.prefix) do
            local found = {}
            for name in pairs(A.ICONS.map) do
                if name:sub(1, #prefix) == prefix then found[#found + 1] = name end
            end
            table.sort(found)
            for _, name in ipairs(found) do list[#list + 1] = name end
        end
        slot.icons = list
    end
end

-- 등급별 접두어
D.ITEM_PREFIX = {
    "낡은", "견습생의", "모험가의", "정예병의", "용사의",
    "군주의", "고대 왕의", "용군단의", "티탄의", "영원의",
}

-- 무기는 높은 등급에서 고유 이름을 쓴다
D.WEAPON_NAMES = {
    [6] = { "썬더퓨리", "설퍼라스", "아티쉬" },
    [7] = { "쿠엘세라", "히아킨스의 송곳니", "대장군의 검" },
    [8] = { "아쉬칸디", "용의 숨결", "크롬의 손길" },
    [9] = { "타락한 파멸의 인도자", "쑨의 분노", "죽음의 낫" },
    [10] = { "파멸의 인도자", "서리한", "아제로스의 심장" },
}

-- 등급이 높을수록 목록 뒤쪽 아이콘
function D.ItemIcon(slot, q)
    local icons = D.SLOTS[slot].icons
    local n = #icons
    if n == 0 then return "I_Chest01" end
    return icons[math.max(1, math.min(n, math.ceil(q / 10 * n)))]
end

function D.ItemName(item)
    if item.s == 1 and item.v and D.WEAPON_NAMES[item.q] then
        local list = D.WEAPON_NAMES[item.q]
        return list[(item.v - 1) % #list + 1]
    end
    return D.ITEM_PREFIX[item.q] .. " " .. D.SLOTS[item.s].base
end
