-- 지역(챕터), 몬스터, 보스 데이터
-- d = CreatureDisplayID (오리지널 시절 ID), h = 화면상 목표 키(월드 단위, 영웅 ≈ 2.0)
local _, ns = ...
local D = ns.Data

local LS = "Interface\\Glues\\LoadingScreens\\"

D.ZONES = {
    {
        name = "엘윈 숲",
        sky = { 0.36, 0.62, 0.86, 0.72, 0.86, 0.80 }, ground = { 0.30, 0.50, 0.20, 0.16, 0.30, 0.12 },
        mobs = {
            { name = "코볼트 일꾼", d = 373, h = 1.5 },
            { name = "숲 늑대", d = 247, h = 1.3 },
            { name = "멀록 약탈자", d = 441, h = 1.5 },
            { name = "데피아즈단 불량배", d = 5035, h = 1.9 },
            { name = "돌엄니 멧돼지", d = 503, h = 1.2 },
        },
        boss = { name = "들창코", d = 384, h = 2.9 },
    },
    {
        name = "서부 몰락지대",
        sky = { 0.55, 0.66, 0.80, 0.90, 0.82, 0.60 }, ground = { 0.62, 0.52, 0.24, 0.36, 0.28, 0.12 },
        mobs = {
            { name = "수확의 감시자", d = 378, h = 2.4 },
            { name = "데피아즈단 약탈자", d = 2338, h = 1.9, ranged = true },
            { name = "리버포 놀", d = 175, h = 2.0 },
            { name = "살점뜯는 독수리", d = 2305, h = 1.6 },
        },
        boss = { name = "에드윈 밴클리프", d = 2029, h = 2.6 },
        art = LS .. "LoadScreenDeadmines",
    },
    {
        name = "불모의 땅",
        sky = { 0.50, 0.68, 0.88, 0.96, 0.84, 0.62 }, ground = { 0.72, 0.52, 0.28, 0.44, 0.28, 0.14 },
        mobs = {
            { name = "서슬갈기 가시멧돼지", d = 1218, h = 1.9 },
            { name = "태양비늘 랩터", d = 1744, h = 1.8 },
            { name = "콜카르 켄타우로스", d = 9442, h = 2.4 },
            { name = "킬킬대는 하이에나", d = 2710, h = 1.3 },
        },
        boss = { name = "걸신들린 무타누스", d = 4088, h = 3.2 },
        art = LS .. "LoadScreenWailingCaverns",
    },
    {
        name = "그늘숲",
        sky = { 0.06, 0.08, 0.16, 0.20, 0.22, 0.34 }, ground = { 0.14, 0.18, 0.16, 0.05, 0.07, 0.07 },
        mobs = {
            { name = "해골 전사", d = 200, h = 1.9 },
            { name = "밤그늘 늑대인간", d = 657, h = 2.2 },
            { name = "독그물 거미", d = 955, h = 1.4 },
            { name = "역병 전파자", d = 519, h = 1.9 },
        },
        boss = { name = "스티치", d = 1693, h = 3.4 },
    },
    {
        name = "가시덤불 골짜기",
        sky = { 0.30, 0.60, 0.70, 0.70, 0.86, 0.66 }, ground = { 0.18, 0.44, 0.18, 0.08, 0.24, 0.10 },
        mobs = {
            { name = "가시덤불 호랑이", d = 320, h = 1.4 },
            { name = "안개계곡 고릴라", d = 843, h = 2.2 },
            { name = "붉은머리 트롤 전사", d = 4570, h = 2.3 },
            { name = "정글 추적자", d = 11317, h = 1.8 },
        },
        boss = { name = "왕 방갈라쉬", d = 616, h = 2.4 },
    },
    {
        name = "타나리스",
        sky = { 0.42, 0.66, 0.92, 0.98, 0.90, 0.68 }, ground = { 0.86, 0.72, 0.42, 0.56, 0.42, 0.22 },
        mobs = {
            { name = "전갈 사냥꾼", d = 2414, h = 1.3 },
            { name = "유리가죽 바실리스크", d = 141, h = 1.4 },
            { name = "모래언덕 오우거", d = 11545, h = 2.9 },
            { name = "황무지 도적", d = 5568, h = 1.9 },
        },
        boss = { name = "가즈릴라", d = 7271, h = 3.6 },
        art = LS .. "LoadScreenZulFarrak",
    },
    {
        name = "운고로 분화구",
        sky = { 0.36, 0.60, 0.62, 0.74, 0.84, 0.60 }, ground = { 0.24, 0.42, 0.14, 0.10, 0.22, 0.08 },
        mobs = {
            { name = "라바사우루스", d = 5242, h = 2.0 },
            { name = "이글거리는 정령", d = 1070, h = 2.4 },
            { name = "고리쉬 말벌", d = 11090, h = 1.6 },
            { name = "운고로 고릴라", d = 5294, h = 2.4 },
            { name = "데빌사우루스", d = 5239, h = 3.4 },
        },
        boss = { name = "왕 모쉬", d = 5305, h = 4.2 },
    },
    {
        name = "여명의 설원",
        sky = { 0.30, 0.38, 0.62, 0.78, 0.84, 0.94 }, ground = { 0.86, 0.90, 0.96, 0.56, 0.62, 0.74 },
        mobs = {
            { name = "얼음엉겅퀴 설인", d = 10579, h = 2.6 },
            { name = "서리표범", d = 9953, h = 1.5 },
            { name = "달빛 올빼미야수", d = 12237, h = 2.6 },
            { name = "코발트 용혈족", d = 6761, h = 2.4 },
            { name = "눈사태일족 주술사", d = 6830, h = 2.1, ranged = true },
        },
        boss = { name = "아주어고스", d = 11460, h = 4.6 },
    },
    {
        name = "동부 역병지대",
        sky = { 0.30, 0.20, 0.12, 0.62, 0.42, 0.22 }, ground = { 0.34, 0.26, 0.14, 0.16, 0.12, 0.07 },
        mobs = {
            { name = "역병박쥐", d = 7894, h = 1.5 },
            { name = "스컬지 병사", d = 5231, h = 1.9 },
            { name = "누더기 괴물", d = 1693, h = 2.8 },
            { name = "돌가죽 가고일", d = 14710, h = 2.2 },
        },
        boss = { name = "남작 리븐데어", d = 10729, h = 3.2 },
        art = LS .. "LoadScreenStrathome",
    },
    {
        name = "검은바위 산",
        sky = { 0.10, 0.05, 0.04, 0.46, 0.18, 0.08 }, ground = { 0.26, 0.16, 0.12, 0.10, 0.06, 0.05 },
        mobs = {
            { name = "모루분노 보병", d = 8718, h = 1.7 },
            { name = "화염수호 정령", d = 2172, h = 2.5 },
            { name = "흉터방패 군단병", d = 9629, h = 2.2 },
            { name = "분노발톱 용혈족", d = 2554, h = 2.5 },
        },
        boss = { name = "사령관 드라키사스", d = 10115, h = 3.6 },
        art = LS .. "LoadScreenBlackrockSpire",
    },
    {
        name = "화산 심장부",
        sky = { 0.14, 0.03, 0.02, 0.70, 0.24, 0.06 }, ground = { 0.36, 0.14, 0.06, 0.12, 0.04, 0.02 },
        mobs = {
            { name = "용암 거인", d = 8269, h = 3.2 },
            { name = "심장부 사냥개", d = 12168, h = 2.6 },
            { name = "불의 군주", d = 12231, h = 2.8 },
            { name = "화염 임프", d = 12190, h = 1.2, ranged = true },
        },
        boss = { name = "라그나로스", d = 11121, h = 5.0 },
        art = LS .. "LoadScreenMoltenCore",
    },
    {
        name = "오닉시아의 둥지",
        sky = { 0.08, 0.04, 0.06, 0.40, 0.16, 0.12 }, ground = { 0.24, 0.14, 0.12, 0.08, 0.05, 0.05 },
        mobs = {
            { name = "오닉시아 새끼용", d = 397, h = 1.4 },
            { name = "오닉시아 감시자", d = 8711, h = 2.6 },
            { name = "분노발톱 용혈족", d = 2554, h = 2.5 },
        },
        boss = { name = "오닉시아", d = 8570, h = 4.8 },
    },
    {
        name = "검은날개 둥지",
        sky = { 0.08, 0.03, 0.03, 0.44, 0.12, 0.08 }, ground = { 0.22, 0.12, 0.10, 0.08, 0.04, 0.04 },
        mobs = {
            { name = "검은날개 기술병", d = 13991, h = 1.4 },
            { name = "죽음의발톱 고룡수호병", d = 14308, h = 2.8 },
            { name = "코발트 용혈족", d = 6761, h = 2.4 },
            { name = "크로마구스의 새끼", d = 14367, h = 3.0 },
        },
        boss = { name = "네파리안", d = 11380, h = 5.0 },
        art = LS .. "LoadScreenBlackWingLair",
    },
    {
        name = "줄구룹",
        sky = { 0.14, 0.34, 0.30, 0.56, 0.74, 0.50 }, ground = { 0.16, 0.36, 0.16, 0.06, 0.18, 0.08 },
        mobs = {
            { name = "구루바시 도끼투척병", d = 11074, h = 2.2, ranged = true },
            { name = "학카리 사제", d = 11758, h = 2.2, ranged = true },
            { name = "줄리안 호랑이", d = 11031, h = 1.5 },
            { name = "피의추적자 박쥐", d = 14562, h = 1.5 },
            { name = "라자쉬 뱀", d = 15182, h = 1.5 },
        },
        boss = { name = "학카르", d = 15295, h = 4.6 },
        art = LS .. "LoadScreenZulGurub",
    },
    {
        name = "안퀴라즈",
        sky = { 0.24, 0.14, 0.30, 0.86, 0.62, 0.40 }, ground = { 0.70, 0.56, 0.34, 0.36, 0.26, 0.16 },
        mobs = {
            { name = "퀴라지 검투사", d = 15741, h = 2.6 },
            { name = "아누비사스 감시병", d = 15347, h = 3.4 },
            { name = "베크니스 전사", d = 15334, h = 1.9 },
            { name = "흑요석 파괴자", d = 15346, h = 3.2 },
        },
        boss = { name = "쑨", d = 15787, h = 5.0 },
        art = LS .. "LoadScreenAhnQiraj40man",
    },
    {
        name = "낙스라마스",
        sky = { 0.05, 0.10, 0.16, 0.22, 0.40, 0.50 }, ground = { 0.16, 0.22, 0.26, 0.05, 0.08, 0.10 },
        mobs = {
            { name = "맹독 추적자", d = 15939, h = 1.8 },
            { name = "누더기골렘", d = 16174, h = 3.2 },
            { name = "돌가죽 가고일", d = 14710, h = 2.2 },
            { name = "스컬지 병사", d = 5231, h = 1.9 },
        },
        boss = { name = "켈투자드", d = 15945, h = 3.8 },
        art = LS .. "LoadScreenNaxxramas",
    },
}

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
