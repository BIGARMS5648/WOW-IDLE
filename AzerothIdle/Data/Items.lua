-- 장비 부위, 이름, 아이콘
local _, ns = ...
local D = ns.Data

local I = "Interface\\Icons\\"

-- w = { 공격력, 생명력, 방어력 } 가중치
-- icons: 등급 1-2, 3-4, 5-6, 7-8, 9-10 순서
D.SLOTS = {
    { key = "weapon", name = "무기", base = "검", w = { 2.6, 0.3, 0.2 },
      icons = { "INV_Sword_04", "INV_Sword_27", "INV_Sword_20", "INV_Sword_39", "INV_Sword_48" } },
    { key = "head", name = "머리", base = "투구", w = { 0.5, 1.2, 1.2 },
      icons = { "INV_Helmet_01", "INV_Helmet_03", "INV_Helmet_09", "INV_Helmet_25", "INV_Helmet_74" } },
    { key = "shoulder", name = "어깨", base = "견갑", w = { 0.6, 1.0, 1.2 },
      icons = { "INV_Shoulder_01", "INV_Shoulder_09", "INV_Shoulder_14", "INV_Shoulder_23", "INV_Shoulder_30" } },
    { key = "chest", name = "가슴", base = "흉갑", w = { 0.4, 1.6, 1.4 },
      icons = { "INV_Chest_Chain", "INV_Chest_Plate01", "INV_Chest_Plate03", "INV_Chest_Chain_15", "INV_Chest_Plate16" } },
    { key = "wrist", name = "손목", base = "손목보호구", w = { 0.8, 0.8, 0.9 },
      icons = { "INV_Bracer_01", "INV_Bracer_07", "INV_Bracer_13", "INV_Bracer_19", "INV_Bracer_19" } },
    { key = "hands", name = "손", base = "장갑", w = { 1.2, 0.7, 0.8 },
      icons = { "INV_Gauntlets_01", "INV_Gauntlets_04", "INV_Gauntlets_10", "INV_Gauntlets_26", "INV_Gauntlets_29" } },
    { key = "waist", name = "허리", base = "허리띠", w = { 0.6, 1.1, 1.0 },
      icons = { "INV_Belt_01", "INV_Belt_03", "INV_Belt_13", "INV_Belt_22", "INV_Belt_27" } },
    { key = "legs", name = "다리", base = "다리보호구", w = { 0.5, 1.4, 1.3 },
      icons = { "INV_Pants_01", "INV_Pants_03", "INV_Pants_04", "INV_Pants_Mail_15", "INV_Pants_Plate_17" } },
    { key = "feet", name = "발", base = "장화", w = { 0.7, 1.0, 1.0 },
      icons = { "INV_Boots_01", "INV_Boots_05", "INV_Boots_Plate_01", "INV_Boots_Chain_05", "INV_Boots_Plate_08" } },
    { key = "neck", name = "목", base = "목걸이", w = { 1.3, 0.9, 0.5 },
      icons = { "INV_Jewelry_Necklace_01", "INV_Jewelry_Necklace_07", "INV_Jewelry_Necklace_12", "INV_Jewelry_Necklace_17", "INV_Jewelry_Necklace_21" } },
    { key = "ring", name = "반지", base = "반지", w = { 1.5, 0.7, 0.5 },
      icons = { "INV_Jewelry_Ring_01", "INV_Jewelry_Ring_03", "INV_Jewelry_Ring_15", "INV_Jewelry_Ring_27", "INV_Jewelry_Ring_36" } },
    { key = "back", name = "등", base = "망토", w = { 0.7, 1.0, 1.1 },
      icons = { "INV_Misc_Cape_01", "INV_Misc_Cape_05", "INV_Misc_Cape_11", "INV_Misc_Cape_18", "INV_Misc_Cape_20" } },
}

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

function D.ItemIcon(slot, q)
    local def = D.SLOTS[slot]
    return I .. def.icons[math.ceil(q / 2)]
end

function D.ItemName(item)
    if item.s == 1 and item.v and D.WEAPON_NAMES[item.q] then
        local list = D.WEAPON_NAMES[item.q]
        return list[(item.v - 1) % #list + 1]
    end
    return D.ITEM_PREFIX[item.q] .. " " .. D.SLOTS[item.s].base
end
