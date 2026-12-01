-- 지역(챕터), 몬스터, 보스 데이터
-- s = 스프라이트 이름(Assets.lua), tint = 색조(같은 그림을 색만 바꿔 다른 몬스터로), k = 크기 배율
local _, ns = ...
local D = ns.Data

-- 자주 쓰는 색조
local RED, ORANGE, SAND = { 1.00, 0.62, 0.55 }, { 1.00, 0.78, 0.50 }, { 1.00, 0.90, 0.66 }
local ICE, BLUE, PURPLE = { 0.72, 0.90, 1.00 }, { 0.55, 0.70, 1.00 }, { 0.78, 0.60, 1.00 }
local DARK, GREEN, PLAGUE = { 0.58, 0.58, 0.68 }, { 0.65, 1.00, 0.62 }, { 0.80, 0.86, 0.50 }
local GOLD = { 1.00, 0.88, 0.45 }

D.ZONES = {
    {
        name = "엘윈 숲", bg = "forest", sky = { 1, 1, 1 },
        mobs = {
            { name = "숲 쥐", s = "rat" },
            { name = "동굴 박쥐", s = "bat" },
            { name = "초록 수액괴물", s = "slime" },
            { name = "고블린 약탈자", s = "goblin" },
            { name = "데피아즈단 불량배", s = "bandit" },
        },
        boss = { name = "들창코", s = "goblin", tint = ORANGE, k = 1.8 },
    },
    {
        name = "서부 몰락지대", bg = "forest", sky = { 1.0, 0.95, 0.72 },
        mobs = {
            { name = "들쥐 떼", s = "rat", tint = SAND },
            { name = "데피아즈단 약탈자", s = "rogue" },
            { name = "데피아즈단 칼잡이", s = "bandit", tint = RED },
            { name = "썩은 버섯 괴물", s = "mushroom" },
        },
        boss = { name = "에드윈 밴클리프", s = "samurai", k = 1.25 },
    },
    {
        name = "불모의 땅", bg = "mountain", sky = { 1.0, 0.82, 0.62 },
        mobs = {
            { name = "가시덩굴 버섯", s = "mushroom", tint = SAND },
            { name = "모래 고블린", s = "goblin", tint = SAND },
            { name = "평원 박쥐", s = "bat", tint = ORANGE },
            { name = "콜카르 약탈자", s = "rogue", tint = ORANGE },
        },
        boss = { name = "걸신들린 무타누스", s = "worm", tint = GREEN, k = 1.7 },
    },
    {
        name = "그늘숲", bg = "forest", sky = { 0.42, 0.48, 0.78 },
        mobs = {
            { name = "해골 전사", s = "skeleton" },
            { name = "밤그늘 박쥐", s = "bat", tint = DARK },
            { name = "감시하는 눈", s = "eye" },
            { name = "역병 수액괴물", s = "slime", tint = PURPLE },
        },
        boss = { name = "스티치", s = "mimic", tint = PLAGUE, k = 2.2 },
    },
    {
        name = "가시덤불 골짜기", bg = "forest", sky = { 0.72, 1.0, 0.72 },
        mobs = {
            { name = "정글 버섯", s = "mushroom", tint = GREEN },
            { name = "붉은머리 고블린", s = "goblin", tint = RED },
            { name = "정글 박쥐", s = "bat", tint = GREEN },
            { name = "늪지 수액괴물", s = "slime", tint = SAND },
        },
        boss = { name = "족장 간줄라", s = "goblin", tint = RED, k = 2.0 },
    },
    {
        name = "타나리스", bg = "mountain", sky = { 1.0, 0.92, 0.66 },
        mobs = {
            { name = "모래 쥐", s = "rat", tint = SAND },
            { name = "황무지 도적", s = "bandit", tint = SAND },
            { name = "황무지 암살자", s = "rogue", tint = SAND },
            { name = "사막 박쥐", s = "bat", tint = SAND },
        },
        boss = { name = "가즈릴라", s = "worm", tint = ICE, k = 1.9 },
    },
    {
        name = "운고로 분화구", bg = "forest", sky = { 0.80, 1.0, 0.60 },
        mobs = {
            { name = "포자 버섯", s = "mushroom", tint = PURPLE },
            { name = "타르 수액괴물", s = "slime", tint = DARK },
            { name = "분화구 박쥐", s = "bat", tint = RED },
            { name = "불꽃 눈알", s = "eye", tint = ORANGE },
        },
        boss = { name = "왕 모쉬", s = "worm", tint = ORANGE, k = 2.1 },
    },
    {
        name = "여명의 설원", bg = "mountain", sky = { 0.70, 0.88, 1.0 },
        mobs = {
            { name = "서리 해골", s = "skeleton", tint = ICE },
            { name = "눈박쥐", s = "bat", tint = ICE },
            { name = "얼음 수액괴물", s = "slime", tint = ICE },
            { name = "설원 고블린", s = "goblin", tint = ICE },
        },
        boss = { name = "아주어고스", s = "worm", tint = BLUE, k = 2.2 },
    },
    {
        name = "동부 역병지대", bg = "forest", sky = { 0.78, 0.66, 0.46 },
        mobs = {
            { name = "스컬지 해골", s = "skeleton", tint = PLAGUE },
            { name = "역병 박쥐", s = "bat", tint = PLAGUE },
            { name = "역병 수액괴물", s = "slime", tint = PLAGUE },
            { name = "강령술사 수습생", s = "necro", k = 0.85, ranged = true },
        },
        boss = { name = "남작 리븐데어", s = "knight", tint = DARK, k = 1.3 },
    },
    {
        name = "검은바위 산", bg = "mountain", sky = { 0.95, 0.50, 0.40 },
        mobs = {
            { name = "검은무쇠 약탈자", s = "bandit", tint = DARK },
            { name = "불꽃 박쥐", s = "bat", tint = RED },
            { name = "용암 수액괴물", s = "slime", tint = ORANGE },
            { name = "검은바위 해골", s = "skeleton", tint = RED },
        },
        boss = { name = "사령관 드라키사스", s = "knight", tint = RED, k = 1.4 },
    },
    {
        name = "화산 심장부", bg = "mountain", sky = { 1.0, 0.42, 0.28 },
        mobs = {
            { name = "용암 벌레", s = "worm", k = 0.9 },
            { name = "불의 눈", s = "eye", tint = ORANGE },
            { name = "화염 수액괴물", s = "slime", tint = RED },
            { name = "화염 숭배자", s = "firemage", k = 0.8, ranged = true },
        },
        boss = { name = "라그나로스", s = "firemage", k = 1.7 },
    },
    {
        name = "오닉시아의 둥지", bg = "mountain", sky = { 0.62, 0.36, 0.60 },
        mobs = {
            { name = "용굴 박쥐", s = "bat", tint = PURPLE },
            { name = "둥지 감시자", s = "skeleton", tint = DARK },
            { name = "새끼 용암 벌레", s = "worm", tint = PURPLE, k = 0.8 },
        },
        boss = { name = "오닉시아", s = "worm", tint = PURPLE, k = 2.4 },
    },
    {
        name = "검은날개 둥지", bg = "mountain", sky = { 0.70, 0.30, 0.34 },
        mobs = {
            { name = "검은날개 기술병", s = "goblin", tint = DARK },
            { name = "검은날개 수호병", s = "bandit", tint = RED },
            { name = "타락한 눈", s = "eye", tint = PURPLE },
            { name = "검은날개 주문술사", s = "darkmage", k = 0.55, ranged = true },
        },
        boss = { name = "네파리안", s = "darkmage", k = 1.05 },
    },
    {
        name = "줄구룹", bg = "forest", sky = { 0.55, 0.95, 0.80 },
        mobs = {
            { name = "구루바시 광전사", s = "rogue", tint = GREEN },
            { name = "학카리 사제", s = "necro", tint = GREEN, k = 0.85, ranged = true },
            { name = "줄리안 박쥐", s = "bat", tint = GREEN },
            { name = "맹독 수액괴물", s = "slime", tint = GREEN },
        },
        boss = { name = "학카르", s = "worm", tint = GREEN, k = 2.4 },
    },
    {
        name = "안퀴라즈", bg = "mountain", sky = { 0.90, 0.70, 0.95 },
        mobs = {
            { name = "퀴라지 감시자", s = "eye", tint = SAND },
            { name = "퀴라지 검투사", s = "samurai", tint = SAND, k = 0.9 },
            { name = "모래 벌레", s = "worm", tint = SAND, k = 0.9 },
            { name = "흑요석 파괴자", s = "mimic", tint = DARK, k = 1.3 },
        },
        boss = { name = "쑨", s = "eye", tint = PURPLE, k = 2.4 },
    },
    {
        name = "낙스라마스", bg = "mountain", sky = { 0.45, 0.72, 0.78 },
        mobs = {
            { name = "스컬지 해골", s = "skeleton", tint = ICE },
            { name = "죽음의 기사", s = "knight", tint = BLUE, k = 0.9 },
            { name = "역병 박쥐", s = "bat", tint = PLAGUE },
            { name = "누더기 괴물", s = "mimic", tint = PLAGUE, k = 1.3 },
        },
        boss = { name = "켈투자드", s = "necro", tint = ICE, k = 1.6 },
    },
}
D.TINT = { RED = RED, ORANGE = ORANGE, SAND = SAND, ICE = ICE, BLUE = BLUE, PURPLE = PURPLE, DARK = DARK, GREEN = GREEN,
    PLAGUE = PLAGUE, GOLD = GOLD }

-- 스프라이트마다 그림 크기가 달라 기본 배율을 따로 둔다 (1 = 원본 1픽셀을 화면 2단위로)
D.SPRITE_BASE = { hero_mage = 0.5, darkmage = 0.9 }

-- 난이도 (모든 지역을 돌파하면 다음 난이도로 순환)
D.DIFFICULTY = {
    { name = "일반", hex = "ffffff" },
    { name = "영웅", hex = "3d9bff" },
    { name = "신화", hex = "b24dff" },
    { name = "지옥", hex = "ff8000" },
    { name = "심연", hex = "ff3b3b" },
    { name = "종말", hex = "ff7ff0" },
}

-- 스테이지 번호(1부터) -> 지역/챕터 정보
function D.StageInfo(s)
    local perZone = ns.C.STAGES_PER_ZONE
    local zoneCount = #D.ZONES
    local idx = s - 1
    local diff = math.floor(idx / (perZone * zoneCount))
    local zoneIdx = math.floor(idx / perZone) % zoneCount + 1
    local sub = idx % perZone + 1
    local diffIdx = math.min(diff + 1, #D.DIFFICULTY)
    return {
        stage = s,
        zone = D.ZONES[zoneIdx],
        zoneIdx = zoneIdx,
        sub = sub,
        diff = diff,
        diffName = D.DIFFICULTY[diffIdx].name,
        diffHex = D.DIFFICULTY[diffIdx].hex,
    }
end

function D.StageLabel(s)
    local info = D.StageInfo(s)
    local label = string.format("%s %d-%d", info.zone.name, info.zoneIdx, info.sub)
    if info.diff > 0 then
        label = "|cff" .. info.diffHex .. "[" .. info.diffName .. (info.diff >= #D.DIFFICULTY and ("+" .. (info.diff - #D.DIFFICULTY + 1)) or "") .. "]|r " .. label
    end
    return label
end
