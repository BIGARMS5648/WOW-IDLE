-- 주문 / 동료 / 탈것 / 유물 데이터
-- fx 의 숫자는 주문 효과 모델의 FileDataID, d 는 CreatureDisplayID
local _, ns = ...
local D = ns.Data

local I = "Interface\\Icons\\"

-- ---------------------------------------------------------------- 주문
-- kind: single(단일) / multi(여러 번, 무작위 대상) / aoe(전체) / buff / heal
-- coef: 공격력 대비 피해(%) , own: 보유 효과 { 능력치, 레벨당 수치 }
D.SKILLS = {
    { id = "heroic", name = "영웅의 일격", r = 1, icon = "Ability_Rogue_Ambush", kind = "single", coef = 240, cd = 6,
      fx = { impact = 166890 }, own = { "atkp", 1 }, desc = "가장 가까운 적을 강하게 내리칩니다." },
    { id = "fireball", name = "화염구", r = 1, icon = "Spell_Fire_FlameBolt", kind = "single", coef = 280, cd = 7,
      fx = { missile = 166128, impact = 166115 }, own = { "atkp", 1 }, desc = "화염구를 날려 적 하나를 불태웁니다." },
    { id = "frostbolt", name = "얼음 화살", r = 1, icon = "Spell_Frost_FrostBolt02", kind = "single", coef = 220, cd = 7, stun = 1.0,
      fx = { missile = 166214, impact = 166368 }, own = { "hpp", 1 }, desc = "얼음 화살로 적을 얼려 잠시 기절시킵니다." },

    { id = "smite", name = "성스러운 일격", r = 2, icon = "Spell_Holy_HolySmite", kind = "single", coef = 300, cd = 8, heal = 4,
      fx = { missile = 166330, impact = 166325 }, own = { "hpp", 1.5 }, desc = "신성한 힘으로 적을 강타하고 생명력을 회복합니다." },
    { id = "lightning", name = "번개 화살", r = 2, icon = "Spell_Nature_Lightning", kind = "multi", hits = 2, coef = 230, cd = 7,
      fx = { missile = 166497, impact = 166496 }, own = { "atkp", 1.5 }, desc = "번개 화살 두 발을 연달아 쏩니다." },
    { id = "shadowbolt", name = "어둠의 화살", r = 2, icon = "Spell_Shadow_ShadowBolt", kind = "single", coef = 420, cd = 9,
      fx = { missile = 166815, impact = 166814 }, own = { "atkp", 1.5 }, desc = "어둠의 힘을 응축해 큰 피해를 줍니다." },

    { id = "whirlwind", name = "소용돌이", r = 3, icon = "Ability_Whirlwind", kind = "aoe", coef = 200, cd = 8,
      fx = { self = 167199 }, own = { "defp", 2 }, desc = "무기를 휘둘러 모든 적을 벱니다." },
    { id = "multishot", name = "일제 사격", r = 3, icon = "Ability_UpgradeMoonGlaive", kind = "multi", hits = 3, coef = 190, cd = 7,
      fx = { missile = 166598, impact = 166597 }, own = { "atkp", 2 }, desc = "무작위 적에게 화살 세 발을 쏩니다." },
    { id = "arcane", name = "신비한 화살", r = 3, icon = "Spell_Nature_StarFall", kind = "multi", hits = 5, coef = 100, cd = 8,
      fx = { missile = 165569, impact = 165578 }, own = { "skill", 1.5 }, desc = "신비한 화살 다섯 발을 연사합니다." },
    { id = "heal", name = "치유의 손길", r = 3, icon = "Spell_Holy_Heal", kind = "heal", heal = 22, cd = 14,
      fx = { self = 166292 }, own = { "hpp", 2 }, desc = "최대 생명력의 일부를 즉시 회복합니다." },

    { id = "chain", name = "연쇄 번개", r = 4, icon = "Spell_Nature_ChainLightning", kind = "aoe", coef = 300, cd = 9,
      fx = { impact = 165780 }, own = { "atkp", 3 }, desc = "모든 적에게 번개가 튀어 오릅니다." },
    { id = "blizzard", name = "눈보라", r = 4, icon = "Spell_Frost_IceStorm", kind = "aoe", hits = 3, coef = 130, cd = 11, stun = 0.4,
      fx = { impact = 165716 }, own = { "hpp", 3 }, desc = "얼음 폭풍이 세 차례 몰아칩니다." },
    { id = "flamestrike", name = "불기둥", r = 4, icon = "Spell_Fire_SelfDestruct", kind = "aoe", coef = 380, cd = 10,
      fx = { impact = 166190 }, own = { "atkp", 3 }, desc = "불기둥을 일으켜 모든 적을 태웁니다." },
    { id = "bloodlust", name = "피의 욕망", r = 4, icon = "Spell_Nature_BloodLust", kind = "buff", cd = 18,
      buff = { aspd = 50, atkp = 20, dur = 6 },
      fx = { self = 167120 }, own = { "defp", 3 }, desc = "6초 동안 공격 속도와 공격력이 크게 오릅니다." },

    { id = "starfall", name = "별똥별", r = 5, icon = "Spell_Arcane_StarFire", kind = "multi", hits = 8, coef = 130, cd = 12,
      fx = { impact = 166593 }, own = { "skill", 3 }, desc = "별빛이 여덟 번 쏟아져 내립니다." },
    { id = "pyro", name = "불덩이 작렬", r = 5, icon = "Spell_Fire_Fireball02", kind = "single", coef = 1100, cd = 12,
      fx = { missile = 166553, impact = 166554 }, own = { "atkp", 5 }, desc = "거대한 불덩이로 적 하나에게 막대한 피해를 줍니다." },
    { id = "hammer", name = "천벌의 망치", r = 5, icon = "Spell_Holy_FistOfJustice", kind = "single", coef = 800, cd = 11, stun = 2.0,
      fx = { missile = 166330, impact = 166435 }, own = { "hpp", 5 }, desc = "적을 심판해 큰 피해를 주고 2초 동안 기절시킵니다." },

    { id = "meteor", name = "유성우", r = 6, icon = "Spell_Fire_MeteorStorm", kind = "aoe", hits = 2, coef = 700, cd = 14, stun = 1.0,
      fx = { impact = 166554 }, own = { "atkp", 8 }, desc = "유성이 두 번 떨어져 모든 적을 초토화합니다." },
}

-- ---------------------------------------------------------------- 동료
-- coef: 한 번 공격 시 영웅 공격력 대비 피해(%), iv: 공격 주기(초)
D.PETS = {
    { id = "rabbit", name = "눈덧신 토끼", r = 1, icon = "INV_Misc_Rabbit", d = 328, h = 0.7, coef = 30, iv = 1.6, own = { "hpp", 1 } },
    { id = "prairie", name = "프레리도그", r = 1, icon = "INV_Box_PetCarrier_01", d = 1072, h = 0.6, coef = 32, iv = 1.5, own = { "atkp", 1 } },
    { id = "chicken", name = "앙코나 닭", r = 1, icon = "Spell_Magic_PolymorphChicken", d = 5369, h = 0.7, coef = 28, iv = 1.3, own = { "defp", 1 } },

    { id = "wolf", name = "숲 늑대", r = 2, icon = "Ability_Hunter_Pet_Wolf", d = 247, h = 1.2, coef = 45, iv = 1.5, own = { "atkp", 1.5 } },
    { id = "owl", name = "큰뿔 올빼미", r = 2, icon = "Ability_Hunter_Pet_Owl", d = 4615, h = 0.9, coef = 40, iv = 1.2, own = { "hpp", 1.5 } },
    { id = "cat", name = "봄베이 고양이", r = 2, icon = "Ability_Hunter_Pet_Cat", d = 5556, h = 0.7, coef = 42, iv = 1.1, own = { "defp", 1.5 } },

    { id = "mechchicken", name = "기계 닭", r = 3, icon = "INV_Misc_Gear_01", d = 7920, h = 0.8, coef = 55, iv = 1.3, own = { "atkp", 2 } },
    { id = "imp", name = "임프", r = 3, icon = "Spell_Shadow_SummonImp", d = 4449, h = 1.0, coef = 70, iv = 1.8, missile = 166135, own = { "skill", 2 } },
    { id = "spider", name = "새끼 불그물거미", r = 3, icon = "Ability_Hunter_Pet_Spider", d = 9997, h = 0.7, coef = 58, iv = 1.2, own = { "hpp", 2 } },

    { id = "whelp_red", name = "진홍 새끼용", r = 4, icon = "INV_Misc_Head_Dragon_Red", d = 6290, h = 1.1, coef = 95, iv = 1.8, missile = 166129, own = { "atkp", 3 } },
    { id = "whelp_blue", name = "하늘빛 새끼용", r = 4, icon = "INV_Misc_Head_Dragon_Blue", d = 6293, h = 1.1, coef = 90, iv = 1.8, missile = 166214, own = { "hpp", 3 } },
    { id = "voidwalker", name = "보이드워커", r = 4, icon = "Spell_Shadow_SummonVoidWalker", d = 1132, h = 1.8, coef = 80, iv = 1.6, own = { "defp", 4 } },

    { id = "murky", name = "머키", r = 5, icon = "INV_Misc_Head_Murloc_01", d = 15369, h = 1.0, coef = 130, iv = 1.4, own = { "atkp", 5 } },
    { id = "waterele", name = "물의 정령", r = 5, icon = "Spell_Frost_SummonWaterElemental_2", d = 525, h = 2.0, coef = 150, iv = 2.0, missile = 166214, own = { "hpp", 5 } },

    { id = "diablo", name = "꼬마 디아블로", r = 6, icon = "Spell_Shadow_SummonInfernal", d = 10992, h = 1.3, coef = 220, iv = 1.6, own = { "atkp", 8 } },
    { id = "panda", name = "판다 새끼", r = 6, icon = "INV_Misc_Bag_10", d = 10990, h = 1.0, coef = 200, iv = 1.4, own = { "hpp", 8 } },
}

-- ---------------------------------------------------------------- 탈것
-- ride: 탑승(장착) 효과 { 능력치 = 레벨 1 수치 } (레벨당 +10%)
D.MOUNTS = {
    { id = "horse", name = "갈색 말", r = 1, icon = "Ability_Mount_RidingHorse", d = 2404, own = { "hpp", 1 }, ride = { aspd = 4, dodge = 2 } },
    { id = "ram", name = "회색 숫양", r = 1, icon = "Ability_Mount_MountainRam", d = 2736, own = { "defp", 1 }, ride = { aspd = 3, hpp = 6 } },

    { id = "direwolf", name = "흉포한 늑대", r = 2, icon = "Ability_Mount_BlackDireWolf", d = 2327, own = { "atkp", 1.5 }, ride = { aspd = 6, crit = 2 } },
    { id = "saber", name = "줄무늬 서리호랑이", r = 2, icon = "Ability_Mount_WhiteTiger", d = 6080, own = { "atkp", 1.5 }, ride = { aspd = 6, dodge = 3 } },
    { id = "strider", name = "푸른 기계타조", r = 2, icon = "Ability_Mount_MechaStrider", d = 6569, own = { "hpp", 1.5 }, ride = { aspd = 7, gold = 5 } },

    { id = "raptor", name = "에메랄드 랩터", r = 3, icon = "Ability_Mount_Raptor", d = 4806, own = { "atkp", 2 }, ride = { aspd = 9, combo = 3 } },
    { id = "kodo", name = "큰 갈색 코도", r = 3, icon = "Ability_Mount_Kodo_01", d = 14578, own = { "hpp", 2.5 }, ride = { aspd = 6, hpp = 15 } },
    { id = "skeletal", name = "붉은 해골마", r = 3, icon = "Ability_Mount_Undeadhorse", d = 10670, own = { "defp", 2.5 }, ride = { aspd = 9, lifesteal = 1 } },

    { id = "felsteed", name = "지옥마", r = 4, icon = "Ability_Mount_NightmareHorse", d = 2346, own = { "atkp", 3 }, ride = { aspd = 12, skill = 10 } },
    { id = "charger", name = "군마", r = 4, icon = "Ability_Mount_Charger", d = 14584, own = { "hpp", 3 }, ride = { aspd = 12, counter = 5 } },

    { id = "zulian", name = "줄구룹 호랑이", r = 5, icon = "Ability_Mount_JungleTiger", d = 15290, own = { "atkp", 5 }, ride = { aspd = 16, dodge = 6, crit = 3 } },
    { id = "deathcharger", name = "죽음의 군마", r = 5, icon = "Ability_Mount_Dreadsteed", d = 10718, own = { "hpp", 5 }, ride = { aspd = 16, lifesteal = 2, boss = 10 } },

    { id = "qiraji", name = "검은 퀴라지 전차", r = 6, icon = "INV_Misc_QirajiCrystal_05", d = 15676, own = { "atkp", 8 }, ride = { aspd = 22, dodge = 8, atkp = 10 } },
}

-- 인덱스
local function index(list)
    local map = {}
    for i, v in ipairs(list) do
        v.index = i
        v.iconPath = I .. v.icon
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
    { id = "thunderfury", name = "썬더퓨리 - 바람추적자의 성검", icon = "INV_Sword_39", stat = "aspd", val = 2 },
    { id = "sulfuras", name = "설퍼라스 - 라그나로스의 손", icon = "INV_Hammer_Unique_Sulfuras", stat = "atkp", val = 4 },
    { id = "atiesh", name = "아티쉬 - 수호자의 지팡이", icon = "INV_Staff_Medivh", stat = "skill", val = 5 },
    { id = "ashbringer", name = "파멸의 인도자", icon = "INV_Sword_48", stat = "boss", val = 5 },
    { id = "onyxiacloak", name = "오닉시아 비늘 망토", icon = "INV_Misc_Cape_05", stat = "hpp", val = 4 },
    { id = "hakkarheart", name = "학카르의 심장", icon = "INV_Misc_Organ_03", stat = "lifesteal", val = 0.4 },
    { id = "sands", name = "시간의 모래시계", icon = "INV_Misc_PocketWatch_01", stat = "offline", val = 5 },
    { id = "goblincoin", name = "고블린 무역왕의 금화", icon = "INV_Misc_Coin_02", stat = "gold", val = 6 },
    { id = "tome", name = "달라란의 지혜서", icon = "INV_Misc_Book_09", stat = "xp", val = 4 },
    { id = "scarab", name = "스카라베 군주의 징", icon = "INV_Misc_AhnQirajTrinket_04", stat = "critdmg", val = 6 },
}
D.RELIC_BY_ID = index(D.RELICS)
D.RELIC_MAX_LEVEL = 20
function D.RelicCost(level)       -- level: 현재 레벨 (0 = 미보유)
    return 20 + level * 15
end
