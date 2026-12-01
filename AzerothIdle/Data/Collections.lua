-- 주문 / 동료 / 탈것 / 유물 데이터
-- icon: 아이콘 아틀라스 이름, fx: 효과 스프라이트(Assets.lua 의 A.FX), s: 캐릭터 스프라이트
local _, ns = ...
local D = ns.Data
local T = D.TINT

-- ---------------------------------------------------------------- 주문
-- kind: single(단일) / multi(여러 번, 무작위 대상) / aoe(전체) / buff / heal
-- coef: 공격력 대비 피해(%) , own: 보유 효과 { 능력치, 레벨당 수치 }
-- fx = { missile = 날아가는 효과, mtint = 색조, impact = 적중 효과, itint, self = 영웅 위치 효과, k = 크기 }
D.SKILLS = {
    { id = "heroic", name = "영웅의 일격", r = 1, icon = "S_Sword01", kind = "single", coef = 240, cd = 6,
      fx = { impact = "hit", k = 1.3 }, own = { "atkp", 1 }, desc = "가장 가까운 적을 강하게 내리칩니다." },
    { id = "fireball", name = "화염구", r = 1, icon = "S_Fire05", kind = "single", coef = 280, cd = 7,
      fx = { missile = "fireball", impact = "fireball_hit", k = 1.6 }, own = { "atkp", 1 }, desc = "화염구를 날려 적 하나를 불태웁니다." },
    { id = "frostbolt", name = "얼음 화살", r = 1, icon = "S_Ice03", kind = "single", coef = 220, cd = 7, stun = 1.0,
      fx = { missile = "orb", mtint = T.ICE, impact = "ice", k = 0.8 }, own = { "hpp", 1 }, desc = "얼음 화살로 적을 얼려 잠시 기절시킵니다." },

    { id = "smite", name = "성스러운 일격", r = 2, icon = "S_Holy03", kind = "single", coef = 300, cd = 8, heal = 4,
      fx = { impact = "holy", itint = T.GOLD }, own = { "hpp", 1.5 }, desc = "신성한 힘으로 적을 강타하고 생명력을 회복합니다." },
    { id = "lightning", name = "번개 화살", r = 2, icon = "S_Thunder01", kind = "multi", hits = 2, coef = 230, cd = 7,
      fx = { impact = "bolt" }, own = { "atkp", 1.5 }, desc = "번개 두 줄기를 연달아 내리꽂습니다." },
    { id = "shadowbolt", name = "어둠의 화살", r = 2, icon = "S_Shadow02", kind = "single", coef = 420, cd = 9,
      fx = { missile = "orb", mtint = T.PURPLE, impact = "shadow" }, own = { "atkp", 1.5 }, desc = "어둠의 힘을 응축해 큰 피해를 줍니다." },

    { id = "whirlwind", name = "소용돌이", r = 3, icon = "S_Wind02", kind = "aoe", coef = 200, cd = 8,
      fx = { self = "buff", impact = "hit" }, own = { "defp", 2 }, desc = "무기를 휘둘러 모든 적을 벱니다." },
    { id = "multishot", name = "일제 사격", r = 3, icon = "S_Bow08", kind = "multi", hits = 3, coef = 190, cd = 7,
      fx = { missile = "arrow", impact = "hit" }, own = { "atkp", 2 }, desc = "무작위 적에게 화살 세 발을 쏩니다." },
    { id = "arcane", name = "신비한 화살", r = 3, icon = "S_Magic02", kind = "multi", hits = 5, coef = 100, cd = 8,
      fx = { missile = "orb", impact = "arcane", k = 0.7 }, own = { "skill", 1.5 }, desc = "신비한 화살 다섯 발을 연사합니다." },
    { id = "heal", name = "치유의 손길", r = 3, icon = "S_Holy01", kind = "heal", heal = 22, cd = 14,
      fx = { self = "heal" }, own = { "hpp", 2 }, desc = "최대 생명력의 일부를 즉시 회복합니다." },

    { id = "chain", name = "연쇄 번개", r = 4, icon = "S_Thunder05", kind = "aoe", coef = 300, cd = 9,
      fx = { impact = "bolt", k = 1.2 }, own = { "atkp", 3 }, desc = "모든 적에게 번개가 튀어 오릅니다." },
    { id = "blizzard", name = "눈보라", r = 4, icon = "S_Ice02", kind = "aoe", hits = 3, coef = 130, cd = 11, stun = 0.4,
      fx = { impact = "frost" }, own = { "hpp", 3 }, desc = "얼음 폭풍이 세 차례 몰아칩니다." },
    { id = "flamestrike", name = "불기둥", r = 4, icon = "S_Fire02", kind = "aoe", coef = 380, cd = 10,
      fx = { impact = "flame", k = 1.2 }, own = { "atkp", 3 }, desc = "불기둥을 일으켜 모든 적을 태웁니다." },
    { id = "bloodlust", name = "피의 욕망", r = 4, icon = "S_Buff08", kind = "buff", cd = 18,
      buff = { aspd = 50, atkp = 20, dur = 6 },
      fx = { self = "buff", k = 1.3 }, own = { "defp", 3 }, desc = "6초 동안 공격 속도와 공격력이 크게 오릅니다." },

    { id = "starfall", name = "별똥별", r = 5, icon = "S_Light02", kind = "multi", hits = 8, coef = 130, cd = 12,
      fx = { impact = "arcane", itint = T.ICE }, own = { "skill", 3 }, desc = "별빛이 여덟 번 쏟아져 내립니다." },
    { id = "pyro", name = "불덩이 작렬", r = 5, icon = "S_Fire06", kind = "single", coef = 1100, cd = 12,
      fx = { missile = "fireball", impact = "fire", k = 1.5 }, own = { "atkp", 5 }, desc = "거대한 불덩이로 적 하나에게 막대한 피해를 줍니다." },
    { id = "hammer", name = "천벌의 망치", r = 5, icon = "S_Holy08", kind = "single", coef = 800, cd = 11, stun = 2.0,
      fx = { impact = "holy", itint = T.GOLD, k = 1.5 }, own = { "hpp", 5 }, desc = "적을 심판해 큰 피해를 주고 2초 동안 기절시킵니다." },

    { id = "meteor", name = "유성우", r = 6, icon = "S_Fire07", kind = "aoe", hits = 2, coef = 700, cd = 14, stun = 1.0,
      fx = { impact = "fire", k = 1.6 }, own = { "atkp", 8 }, desc = "유성이 두 번 떨어져 모든 적을 초토화합니다." },
}

-- ---------------------------------------------------------------- 동료
-- coef: 한 번 공격 시 영웅 공격력 대비 피해(%), iv: 공격 주기(초)
D.PETS = {
    { id = "cat1", name = "노랑 고양이", r = 1, s = "cat1", coef = 30, iv = 1.6, own = { "hpp", 1 } },
    { id = "cat2", name = "검정 고양이", r = 1, s = "cat2", coef = 32, iv = 1.5, own = { "atkp", 1 } },
    { id = "akita", name = "아키타", r = 1, s = "dog_akita", coef = 28, iv = 1.3, own = { "defp", 1 } },

    { id = "cat3", name = "하양 고양이", r = 2, s = "cat3", coef = 45, iv = 1.5, own = { "atkp", 1.5 } },
    { id = "schnauzer", name = "슈나우저", r = 2, s = "dog_schnauzer", coef = 40, iv = 1.2, own = { "hpp", 1.5 } },
    { id = "ratling", name = "길들인 쥐", r = 2, s = "rat", k = 0.7, coef = 42, iv = 1.1, own = { "defp", 1.5 } },

    { id = "cat4", name = "얼룩 고양이", r = 3, s = "cat4", coef = 55, iv = 1.3, own = { "atkp", 2 } },
    { id = "retriever", name = "골든 리트리버", r = 3, s = "dog_retriever", coef = 70, iv = 1.8, own = { "skill", 2 } },
    { id = "batling", name = "아기 박쥐", r = 3, s = "bat", k = 0.6, coef = 58, iv = 1.2, own = { "hpp", 2 } },

    { id = "cat5", name = "회색 고양이", r = 4, s = "cat5", coef = 95, iv = 1.8, own = { "atkp", 3 } },
    { id = "husky", name = "시베리안 허스키", r = 4, s = "dog_husky", coef = 90, iv = 1.6, own = { "hpp", 3 } },
    { id = "slimeling", name = "꼬마 슬라임", r = 4, s = "slime", k = 0.6, tint = T.BLUE, coef = 80, iv = 1.6, own = { "defp", 4 } },

    { id = "cat6", name = "샴 고양이", r = 5, s = "cat6", coef = 130, iv = 1.4, own = { "atkp", 5 } },
    { id = "bernard", name = "세인트 버나드", r = 5, s = "dog_bernard", coef = 150, iv = 2.0, own = { "hpp", 5 } },

    { id = "dane", name = "그레이트 데인", r = 6, s = "dog_dane", coef = 220, iv = 1.6, own = { "atkp", 8 } },
    { id = "mimicling", name = "꼬마 미믹", r = 6, s = "mimic", k = 0.6, tint = T.GOLD, coef = 200, iv = 1.4, own = { "hpp", 8 } },
}

-- ---------------------------------------------------------------- 탈것
-- 전투 화면에서는 영웅 뒤를 따라다닌다. ride: 장착 효과 { 능력치 = 레벨 1 수치 } (레벨당 +10%)
D.MOUNTS = {
    { id = "packrat", name = "짐꾼 쥐", r = 1, s = "rat", k = 1.5, own = { "hpp", 1 }, ride = { aspd = 4, dodge = 2 } },
    { id = "cavebat", name = "동굴 박쥐", r = 1, s = "bat", k = 1.2, own = { "defp", 1 }, ride = { aspd = 3, hpp = 6 } },

    { id = "sledhusky", name = "썰매 허스키", r = 2, s = "dog_husky", k = 1.5, own = { "atkp", 1.5 }, ride = { aspd = 6, crit = 2 } },
    { id = "rescuedog", name = "구조견 버나드", r = 2, s = "dog_bernard", k = 1.5, own = { "atkp", 1.5 }, ride = { aspd = 6, dodge = 3 } },
    { id = "greenslime", name = "탱탱 슬라임", r = 2, s = "slime", k = 1.3, own = { "hpp", 1.5 }, ride = { aspd = 7, gold = 5 } },

    { id = "wardog", name = "전투 사냥개", r = 3, s = "dog_dane", k = 1.6, own = { "atkp", 2 }, ride = { aspd = 9, combo = 3 } },
    { id = "walkchest", name = "걷는 보물상자", r = 3, s = "mimic", k = 1.2, own = { "hpp", 2.5 }, ride = { aspd = 6, hpp = 15 } },
    { id = "bloodbat", name = "핏빛 박쥐", r = 3, s = "bat", k = 1.3, tint = T.RED, own = { "defp", 2.5 }, ride = { aspd = 9, lifesteal = 1 } },

    { id = "fireworm", name = "화염 벌레", r = 4, s = "worm", k = 1.2, own = { "atkp", 3 }, ride = { aspd = 12, skill = 10 } },
    { id = "toxicslime", name = "맹독 슬라임", r = 4, s = "slime", k = 1.5, tint = T.PURPLE, own = { "hpp", 3 }, ride = { aspd = 12, counter = 5 } },

    { id = "frostworm", name = "서리 벌레", r = 5, s = "worm", k = 1.3, tint = T.BLUE, own = { "atkp", 5 }, ride = { aspd = 16, dodge = 6, crit = 3 } },
    { id = "goldmimic", name = "황금 미믹", r = 5, s = "mimic", k = 1.3, tint = T.GOLD, own = { "hpp", 5 }, ride = { aspd = 16, lifesteal = 2, boss = 10 } },

    { id = "voideye", name = "심연의 눈", r = 6, s = "eye", k = 1.5, tint = T.PURPLE, own = { "atkp", 8 }, ride = { aspd = 22, dodge = 8, atkp = 10 } },
}

-- 인덱스. 스프라이트가 있는 것은 그 그림을 아이콘으로 쓴다
local function index(list)
    local map = {}
    for i, v in ipairs(list) do
        v.index = i
        if not v.icon and v.s then v.icon = "spr_" .. v.s end
        v.iconPath = v.icon
        map[v.id] = v
    end
    return map
end
D.SKILL_BY_ID = index(D.SKILLS)
D.PET_BY_ID = index(D.PETS)
D.MOUNT_BY_ID = index(D.MOUNTS)

-- 수집 종류 공통 설정
D.COLLECTION = {
    skill = { name = "주문", list = D.SKILLS, byId = D.SKILL_BY_ID, ticket = "skillTicket", gem = 30, slots = 5 },
    pet   = { name = "동료", list = D.PETS, byId = D.PET_BY_ID, ticket = "petTicket", gem = 30, slots = 5 },
    mount = { name = "탈것", list = D.MOUNTS, byId = D.MOUNT_BY_ID, ticket = "mountTicket", gem = 60, slots = 1 },
}

-- 뽑기 레벨: 누적 뽑기 횟수 기준
D.GACHA_LEVEL_PULLS = { 0, 40, 120, 300, 600, 1000, 1600, 2400 }
-- 뽑기 레벨별 희귀도 확률(%) : 일반/고급/희귀/영웅/전설/신화
D.GACHA_RATES = {
    { 70, 25, 5, 0, 0, 0 },
    { 60, 28, 10, 2, 0, 0 },
    { 50, 30, 15, 5, 0, 0 },
    { 42, 30, 19, 8, 1, 0 },
    { 35, 30, 22, 10.5, 2.5, 0 },
    { 28, 30, 24, 13, 4.7, 0.3 },
    { 22, 28, 26, 16, 7.2, 0.8 },
    { 16, 26, 28, 19, 9.5, 1.5 },
}
D.COLLECT_MAX_LEVEL = 30

-- 레벨 n -> n+1 에 필요한 중복 개수
function D.CollectNeed(level)
    return level + 1
end

-- ---------------------------------------------------------------- 유물
-- 유물 조각으로 해금/강화. val: 레벨당 수치
D.RELICS = {
    { id = "thunderfury", name = "썬더퓨리 - 바람추적자의 성검", icon = "W_Gold_Sword", stat = "aspd", val = 2 },
    { id = "sulfuras", name = "설퍼라스 - 라그나로스의 손", icon = "W_Gold_Mace", stat = "atkp", val = 4 },
    { id = "atiesh", name = "아티쉬 - 수호자의 지팡이", icon = "W_Gold_Spear", stat = "skill", val = 5 },
    { id = "ashbringer", name = "파멸의 인도자", icon = "W_Gold_Axe", stat = "boss", val = 5 },
    { id = "onyxiacloak", name = "오닉시아 비늘 망토", icon = "A_Clothing02", stat = "hpp", val = 4 },
    { id = "hakkarheart", name = "학카르의 심장", icon = "I_Ruby", stat = "lifesteal", val = 0.4 },
    { id = "sands", name = "시간의 모래시계", icon = "I_Clock", stat = "offline", val = 5 },
    { id = "goblincoin", name = "고블린 무역왕의 금화", icon = "I_GoldBar", stat = "gold", val = 6 },
    { id = "tome", name = "달라란의 지혜서", icon = "I_Book", stat = "xp", val = 4 },
    { id = "scarab", name = "스카라베 군주의 징", icon = "E_Gold01", stat = "critdmg", val = 6 },
}
D.RELIC_BY_ID = index(D.RELICS)
D.RELIC_MAX_LEVEL = 20
function D.RelicCost(level)       -- level: 현재 레벨 (0 = 미보유)
    return 20 + level * 15
end
