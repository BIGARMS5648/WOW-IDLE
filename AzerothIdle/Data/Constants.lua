-- 등급, 능력치, 밸런스 상수
local _, ns = ...
local D = ns.Data

local function rgb(hex)
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

-- ---------------------------------------------------------------- 장비 등급 (10단계)
D.QUALITY = {
    { name = "하급", hex = "9d9d9d" },
    { name = "일반", hex = "ffffff" },
    { name = "고급", hex = "1eff00" },
    { name = "희귀", hex = "3d9bff" },
    { name = "영웅", hex = "b24dff" },
    { name = "전설", hex = "ff8000" },
    { name = "유물", hex = "e6cc80" },
    { name = "계승", hex = "00ccff" },
    { name = "신화", hex = "ff3b3b" },
    { name = "불멸", hex = "ff7ff0" },
}
for _, q in ipairs(D.QUALITY) do
    q.r, q.g, q.b = rgb(q.hex)
end

-- 등급별 기본 능력치 배율
D.QMUL = { 1.0, 1.3, 1.7, 2.2, 2.9, 3.8, 5.0, 6.6, 8.7, 11.5 }

-- 수집품(주문/동료/탈것) 희귀도 -> 장비 등급 색상 인덱스
D.RARITY = {
    { name = "일반", q = 2 },
    { name = "고급", q = 3 },
    { name = "희귀", q = 4 },
    { name = "영웅", q = 5 },
    { name = "전설", q = 6 },
    { name = "신화", q = 9 },
}

function D.QColor(q)
    local t = D.QUALITY[q] or D.QUALITY[1]
    return t.r, t.g, t.b
end

function D.QText(q, text)
    local t = D.QUALITY[q] or D.QUALITY[1]
    return "|cff" .. t.hex .. (text or t.name) .. "|r"
end

function D.RColor(rarity)
    return D.QColor(D.RARITY[rarity].q)
end

function D.RText(rarity, text)
    return D.QText(D.RARITY[rarity].q, text or D.RARITY[rarity].name)
end

-- ---------------------------------------------------------------- 능력치 정의
-- pct = true 이면 % 로 표기
D.STAT = {
    atk       = { name = "공격력" },
    hp        = { name = "생명력" },
    def       = { name = "방어력" },
    aspd      = { name = "공격 속도", pct = true },
    crit      = { name = "치명타", pct = true, cap = 80 },
    critdmg   = { name = "치명타 피해", pct = true },
    combo     = { name = "연타", pct = true, cap = 75 },
    counter   = { name = "반격", pct = true, cap = 75 },
    stun      = { name = "기절", pct = true, cap = 40 },
    dodge     = { name = "회피", pct = true, cap = 60 },
    regen     = { name = "재생", pct = true, cap = 8 },
    lifesteal = { name = "흡혈", pct = true, cap = 30 },
    skill     = { name = "주문 피해", pct = true },
    pet       = { name = "동료 피해", pct = true },
    boss      = { name = "보스 피해", pct = true },
    basic     = { name = "일반 공격 피해", pct = true },
    atkp      = { name = "공격력 증가", pct = true },
    hpp       = { name = "생명력 증가", pct = true },
    defp      = { name = "방어력 증가", pct = true },
    gold      = { name = "골드 획득", pct = true },
    xp        = { name = "경험치 획득", pct = true },
    keydrop   = { name = "열쇠 획득", pct = true },
    offline   = { name = "방치 보상", pct = true },
}
D.STAT_ORDER = {
    "atk", "hp", "def", "aspd", "crit", "critdmg", "combo", "counter", "stun", "dodge",
    "regen", "lifesteal", "basic", "skill", "pet", "boss", "gold", "xp", "keydrop", "offline",
}

-- 장비 부가 옵션 풀: 값 = rand(lo, hi) * (0.5 + 0.2 * 등급)
D.AFFIX = {
    { k = "crit", lo = 1.0, hi = 2.0 },
    { k = "critdmg", lo = 4.0, hi = 8.0 },
    { k = "combo", lo = 1.0, hi = 2.0 },
    { k = "counter", lo = 1.0, hi = 2.0 },
    { k = "stun", lo = 0.5, hi = 1.0 },
    { k = "dodge", lo = 0.7, hi = 1.4 },
    { k = "regen", lo = 0.04, hi = 0.10 },
    { k = "lifesteal", lo = 0.3, hi = 0.6 },
    { k = "aspd", lo = 1.0, hi = 2.0 },
    { k = "skill", lo = 3.0, hi = 6.0 },
    { k = "pet", lo = 3.0, hi = 6.0 },
    { k = "boss", lo = 3.0, hi = 6.0 },
    { k = "basic", lo = 3.0, hi = 6.0 },
}
-- 등급별 부가 옵션 개수
D.AFFIX_COUNT = { 0, 0, 1, 1, 2, 2, 2, 3, 3, 3 }

function D.StatText(key, value)
    local def = D.STAT[key]
    if not def then return tostring(value) end
    if def.pct then
        if value < 1 and value > 0 then
            return string.format("%.2f%%", value)
        end
        return ns.U.Pct(value)
    end
    return ns.U.Num(value)
end

-- ---------------------------------------------------------------- 밸런스 상수
ns.C = {
    GROWTH = 1.06,                 -- 레벨당 능력치 성장률
    HERO_BASE = { atk = 10, hp = 130, def = 4 },
    ITEM_BASE = { atk = 5, hp = 42, def = 3 },

    -- 몬스터: 스테이지 s 의 권장 레벨 = 1 + (s-1) * STAGE_LEVEL
    STAGE_LEVEL = 1.0,
    MOB_BASE = { atk = 22, hp = 260, def = 6 },
    MOB_EXTRA_HP = 1.022,          -- 스테이지당 추가 성장 (장비 등급/수집 요소 요구치)
    MOB_EXTRA_ATK = 1.012,
    BOSS_HP = 14, BOSS_ATK = 2.4,
    BOSS_TIME = 30,                -- 보스 제한 시간(초)
    WAVES_PER_STAGE = 3,
    STAGES_PER_ZONE = 10,

    -- 상자
    CHEST_MAX = 30,
    AUTO_UNLOCK_LEVEL = 5,         -- 자동 열기 해금 레벨
    KEY_DROP = 22,                 -- 일반 몬스터 열쇠 드랍 확률(%)
    KEY_CAP = 99999,

    -- 방치 보상
    OFFLINE_CAP_MIN = 480,

    -- 전투 좌표 (0 = 화면 왼쪽 끝, 100 = 오른쪽 끝)
    HERO_X = 24,
    SPAWN_X = 112,
    MELEE_RANGE = 11,
    RANGED_RANGE = 62,

    SKILL_SLOTS = 5,
    PET_SLOTS = 5,
    SLOT_UNLOCK_STAGE = { 1, 6, 16, 31, 51 },     -- 주문/동료 슬롯 해금 스테이지

    SPEED_UNLOCK = { 1, 11, 41 },  -- x1, x2, x3 배속 해금 스테이지
}

-- 재화 정의
D.CURRENCY = {
    gold        = { name = "골드", icon = "Interface\\Icons\\INV_Misc_Coin_01" },
    gem         = { name = "보석", icon = "Interface\\Icons\\INV_Misc_Gem_Diamond_01" },
    key         = { name = "열쇠", icon = "Interface\\Icons\\INV_Misc_Key_03" },
    skillTicket = { name = "주문서", icon = "Interface\\Icons\\INV_Scroll_03" },
    petTicket   = { name = "동료 계약서", icon = "Interface\\Icons\\INV_Scroll_05" },
    mountTicket = { name = "고삐", icon = "Interface\\Icons\\Ability_Mount_RidingHorse" },
    shard       = { name = "유물 조각", icon = "Interface\\Icons\\INV_Misc_Gem_Sapphire_02" },
    ore         = { name = "광석", icon = "Interface\\Icons\\INV_Ore_Mithril_02" },
    pick        = { name = "곡괭이", icon = "Interface\\Icons\\INV_Pick_02" },
    speedup     = { name = "가속권(분)", icon = "Interface\\Icons\\INV_Misc_PocketWatch_01" },
}
D.CURRENCY_ORDER = { "gold", "gem", "key", "skillTicket", "petTicket", "mountTicket", "shard", "ore", "pick", "speedup" }
