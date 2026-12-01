-- 전직, 연구(전문 기술), 던전, 탑, 광산, 일일 임무, 업적, 상점 데이터
local _, ns = ...
local D = ns.Data

local I = "Interface\\Icons\\"
local LS = "Interface\\Glues\\LoadingScreens\\"

-- ---------------------------------------------------------------- 직업
D.CLASSES = {
    adventurer = { name = "모험가", icon = I .. "INV_Sword_04", ranged = false, bonus = {} },
    warrior = {
        name = "전사", icon = I .. "Ability_Warrior_DefensiveStance", ranged = false,
        desc = "튼튼한 근접 직업. 생명력과 방어력이 높고 반격에 능합니다.",
        bonus = { hpp = 20, defp = 20, counter = 10 },
        skill = { id = "class", name = "필사의 일격", icon = I .. "Ability_Warrior_Savageblow", kind = "single", coef = 320, cd = 5, stun = 0.5,
                  fx = { impact = 165798 }, desc = "적을 강하게 베어 잠시 기절시킵니다." },
        specs = {
            { key = "arms", name = "무기 전사", icon = I .. "Ability_Rogue_Eviscerate",
              desc = "연타와 치명타 피해에 특화", bonus = { atkp = 25, combo = 15, critdmg = 30 } },
            { key = "prot", name = "방어 전사", icon = I .. "INV_Shield_06",
              desc = "생명력, 반격, 기절에 특화", bonus = { hpp = 35, counter = 20, stun = 8 } },
        },
    },
    hunter = {
        name = "사냥꾼", icon = I .. "INV_Weapon_Bow_07", ranged = true, missile = 166598,
        desc = "원거리 직업. 공격 속도가 빠르고 연타와 회피가 뛰어납니다.",
        bonus = { aspd = 15, combo = 10, dodge = 8 },
        skill = { id = "class", name = "조준 사격", icon = I .. "Ability_Hunter_AimedShot", kind = "single", coef = 360, cd = 5,
                  fx = { missile = 166598, impact = 165559 }, desc = "정확히 조준해 큰 피해를 줍니다." },
        specs = {
            { key = "mm", name = "사격 사냥꾼", icon = I .. "Ability_Marksmanship",
              desc = "치명타와 일반 공격에 특화", bonus = { crit = 10, critdmg = 50, basic = 30 } },
            { key = "bm", name = "야수 사냥꾼", icon = I .. "Ability_Hunter_BeastTaming",
              desc = "동료 피해와 공격 속도에 특화", bonus = { pet = 80, aspd = 15, atkp = 10 } },
        },
    },
    mage = {
        name = "마법사", icon = I .. "INV_Staff_13", ranged = true, missile = 166135,
        desc = "원거리 직업. 주문 피해와 치명타가 강력합니다.",
        bonus = { skill = 30, crit = 8, atkp = 10 },
        skill = { id = "class", name = "신비한 작렬", icon = I .. "Spell_Arcane_Blast", kind = "single", coef = 400, cd = 5,
                  fx = { missile = 165569, impact = 165578 }, desc = "비전 에너지를 폭발시킵니다." },
        specs = {
            { key = "fire", name = "화염 마법사", icon = I .. "Spell_Fire_FireBolt02",
              desc = "주문 피해와 치명타 피해에 특화", bonus = { skill = 50, critdmg = 40, crit = 5 } },
            { key = "frost", name = "냉기 마법사", icon = I .. "Spell_Frost_FrostBolt02",
              desc = "기절과 생존력에 특화", bonus = { stun = 10, skill = 30, hpp = 20 } },
        },
    },
}
D.CLASS_ORDER = { "warrior", "hunter", "mage" }

-- 전직 단계
D.RANKS = {
    { level = 15, name = "숙련된 모험가", bonus = { atkp = 10, hpp = 10, defp = 10 } },
    { level = 30, name = "직업 선택", choose = "class" },
    { level = 50, name = "전문화 선택", choose = "spec" },
    { level = 70, name = "정예", bonus = { atkp = 20, hpp = 20, defp = 20 } },
    { level = 100, name = "용사", bonus = { atkp = 40, hpp = 40, defp = 40, critdmg = 30 } },
    { level = 140, name = "전설의 용사", bonus = { atkp = 80, hpp = 80, defp = 80, critdmg = 50 } },
}

-- ---------------------------------------------------------------- 전문 기술 (연구)
D.RESEARCH = {
    { key = "blacksmith", name = "대장기술", icon = I .. "Trade_BlackSmithing", stat = "atkp", val = 4, max = 25 },
    { key = "leather", name = "가죽세공", icon = I .. "Trade_LeatherWorking", stat = "hpp", val = 4, max = 25 },
    { key = "tailor", name = "재봉술", icon = I .. "Trade_Tailoring", stat = "defp", val = 4, max = 25 },
    { key = "enchant", name = "마법부여", icon = I .. "Trade_Engraving", stat = "critdmg", val = 4, max = 25 },
    { key = "engineer", name = "기계공학", icon = I .. "Trade_Engineering", stat = "skill", val = 4, max = 25 },
    { key = "alchemy", name = "연금술", icon = I .. "Trade_Alchemy", stat = "regen", val = 0.1, max = 20 },
    { key = "herb", name = "약초채집", icon = I .. "Trade_Herbalism", stat = "gold", val = 5, max = 20 },
    { key = "cooking", name = "요리", icon = I .. "INV_Misc_Food_15", stat = "offline", val = 5, max = 20 },
    { key = "fishing", name = "낚시", icon = I .. "Trade_Fishing", stat = "keydrop", val = 4, max = 20 },
    { key = "mining", name = "채광", icon = I .. "Trade_Mining", special = "pick", max = 20,
      desc = "곡괭이 최대 보유량 +2, 회복 속도 +4%" },
}
for i, r in ipairs(D.RESEARCH) do r.index = i end

function D.ResearchCost(level)          -- level: 현재 레벨 -> 다음 레벨 비용(광석)
    return math.floor(15 * (level + 1) ^ 1.7)
end
function D.ResearchTime(level)          -- 초
    return math.floor(45 * (level + 1) ^ 1.6)
end

-- ---------------------------------------------------------------- 던전
-- unlock: 해금 스테이지, 입장권은 하루 2장
D.DUNGEONS = {
    { key = "deadmines", name = "죽음의 폐광", icon = I .. "INV_Misc_Coin_02", reward = "골드",
      unlock = 8, boss = { name = "에드윈 밴클리프", d = 2029, h = 2.8 }, art = LS .. "LoadScreenDeadmines",
      sky = { 0.10, 0.08, 0.06, 0.34, 0.24, 0.16 }, ground = { 0.30, 0.22, 0.14, 0.12, 0.08, 0.05 } },
    { key = "brd", name = "검은바위 나락", icon = I .. "INV_Misc_Key_04", reward = "열쇠 · 가속권",
      unlock = 15, boss = { name = "제왕 다그란 타우릿산", d = 8807, h = 2.4 }, art = LS .. "LoadScreenBlackrockDepths",
      sky = { 0.10, 0.04, 0.03, 0.50, 0.18, 0.06 }, ground = { 0.26, 0.14, 0.10, 0.10, 0.05, 0.04 } },
    { key = "scholo", name = "스칼로맨스", icon = I .. "INV_Scroll_03", reward = "주문서 · 보석",
      unlock = 25, boss = { name = "암흑스승 간들링", d = 11070, h = 2.4 }, art = LS .. "LoadScreenScholomance",
      sky = { 0.06, 0.10, 0.08, 0.20, 0.34, 0.26 }, ground = { 0.16, 0.22, 0.18, 0.05, 0.08, 0.06 } },
    { key = "zf", name = "줄파락", icon = I .. "INV_Scroll_05", reward = "동료 계약서 · 고삐",
      unlock = 35, boss = { name = "족장 우코르즈 샌드스칼프", d = 6439, h = 2.6 }, art = LS .. "LoadScreenZulFarrak",
      sky = { 0.42, 0.66, 0.92, 0.98, 0.90, 0.68 }, ground = { 0.86, 0.72, 0.42, 0.56, 0.42, 0.22 } },
    { key = "strat", name = "스트라솔름", icon = I .. "INV_Misc_Gem_Sapphire_02", reward = "유물 조각",
      unlock = 50, boss = { name = "남작 리븐데어", d = 10729, h = 3.2 }, art = LS .. "LoadScreenStrathome",
      sky = { 0.30, 0.20, 0.12, 0.62, 0.42, 0.22 }, ground = { 0.34, 0.26, 0.14, 0.16, 0.12, 0.07 } },
}
D.DUNGEON_BY_KEY = {}
for i, d in ipairs(D.DUNGEONS) do d.index = i; D.DUNGEON_BY_KEY[d.key] = d end
D.DUNGEON_TICKETS = 2

-- ---------------------------------------------------------------- 탑
D.TOWER = {
    name = "검은바위 첨탑", unlock = 20, art = LS .. "LoadScreenBlackrockSpire",
    sky = { 0.10, 0.05, 0.04, 0.46, 0.18, 0.08 }, ground = { 0.26, 0.16, 0.12, 0.10, 0.06, 0.05 },
    bosses = {
        { name = "대군주 오모크", d = 11565, h = 3.0 },
        { name = "어둠사냥꾼 보쉬가진", d = 9732, h = 2.4 },
        { name = "어미 스몰더웹", d = 9929, h = 2.8 },
        { name = "병참장교 지그리스", d = 9738, h = 2.4 },
        { name = "할리콘", d = 9567, h = 2.2 },
        { name = "불의수호자 엠버시어", d = 2172, h = 3.2 },
        { name = "기스", d = 9806, h = 3.6 },
        { name = "대족장 렌드 블랙핸드", d = 9778, h = 2.8 },
        { name = "괴수", d = 10193, h = 3.4 },
        { name = "대군주 웜타라크", d = 8711, h = 3.2 },
        { name = "사령관 드라키사스", d = 10115, h = 3.6 },
    },
}

-- ---------------------------------------------------------------- 광산
D.MINE = {
    unlock = 12, cols = 6, rows = 5,
    pickCap = 20, pickRegen = 300,      -- 5분에 1개
    -- 타일 보상 가중치
    tiles = {
        { kind = "ore", w = 46 },
        { kind = "gold", w = 22 },
        { kind = "key", w = 14 },
        { kind = "gem", w = 6 },
        { kind = "speedup", w = 6 },
        { kind = "empty", w = 6 },
    },
}

-- ---------------------------------------------------------------- 일일 임무
D.DAILY = {
    { key = "chest", name = "상자 %d회 열기", n = 100, pts = 20 },
    { key = "kill", name = "몬스터 %d마리 처치", n = 300, pts = 20 },
    { key = "sell", name = "장비 %d개 판매", n = 50, pts = 10 },
    { key = "boss", name = "보스 %d회 도전", n = 3, pts = 10 },
    { key = "gacha", name = "뽑기 %d회 하기", n = 10, pts = 10 },
    { key = "dungeon", name = "던전 %d회 입장", n = 2, pts = 20 },
    { key = "mine", name = "채광 %d회 하기", n = 10, pts = 10 },
    { key = "afk", name = "방치 보상 %d회 받기", n = 1, pts = 10 },
}
D.DAILY_CHESTS = {
    { pts = 20, reward = { gem = 30, key = 20 } },
    { pts = 40, reward = { gem = 40, skillTicket = 3 } },
    { pts = 60, reward = { gem = 50, petTicket = 3 } },
    { pts = 80, reward = { gem = 60, speedup = 30 } },
    { pts = 100, reward = { gem = 100, mountTicket = 1, shard = 20 } },
}

-- ---------------------------------------------------------------- 업적
D.ACHIEVEMENTS = {
    { key = "chest", name = "상자 사냥꾼", stat = "chestOpened", fmt = "상자 %s회 열기", tiers = { 100, 500, 2000, 5000, 10000, 30000, 100000 } },
    { key = "kill", name = "학살자", stat = "kills", fmt = "몬스터 %s마리 처치", tiers = { 500, 2000, 10000, 50000, 200000, 1000000 } },
    { key = "stage", name = "모험가의 길", stat = "bestStage", fmt = "스테이지 %s 돌파", tiers = { 10, 30, 60, 100, 160, 240, 320, 480 } },
    { key = "level", name = "성장의 증표", stat = "heroLevel", fmt = "영웅 레벨 %s 달성", tiers = { 10, 30, 50, 70, 100, 140, 180 } },
    { key = "boss", name = "보스 사냥꾼", stat = "bossKills", fmt = "보스 %s회 처치", tiers = { 10, 50, 150, 400, 1000 } },
    { key = "gacha", name = "수집가", stat = "gachaPulls", fmt = "뽑기 %s회", tiers = { 30, 150, 500, 1500, 4000 } },
    { key = "tower", name = "첨탑의 정복자", stat = "towerFloor", fmt = "첨탑 %s층 돌파", tiers = { 5, 15, 30, 50, 80, 120 } },
    { key = "dungeon", name = "던전 탐험가", stat = "dungeonRuns", fmt = "던전 %s회 완료", tiers = { 5, 30, 100, 300, 1000 } },
}

-- ---------------------------------------------------------------- 상점
-- cost: gem 또는 gold(영웅 레벨 비례 배율), daily: 하루 구매 제한
D.SHOP = {
    { key = "free", name = "일일 무료 보급", icon = I .. "INV_Misc_Gift_01", free = true, daily = 1, reward = { gem = 50, key = 30 } },
    { key = "keys_gold", name = "열쇠 꾸러미", icon = I .. "INV_Misc_Key_03", gold = 12, daily = 10, reward = { key = 20 } },
    { key = "keys_gem", name = "열쇠 상자", icon = I .. "INV_Misc_Key_04", gem = 100, daily = 5, reward = { key = 100 } },
    { key = "skill10", name = "주문서 묶음", icon = I .. "INV_Scroll_03", gem = 280, reward = { skillTicket = 10 } },
    { key = "pet10", name = "동료 계약서 묶음", icon = I .. "INV_Scroll_05", gem = 280, reward = { petTicket = 10 } },
    { key = "mount5", name = "고삐 묶음", icon = I .. "Ability_Mount_RidingHorse", gem = 280, reward = { mountTicket = 5 } },
    { key = "speed60", name = "가속권 60분", icon = I .. "INV_Misc_PocketWatch_01", gem = 100, daily = 5, reward = { speedup = 60 } },
    { key = "pick10", name = "곡괭이 10개", icon = I .. "INV_Pick_02", gem = 80, daily = 5, reward = { pick = 10 } },
    { key = "ticket", name = "던전 입장권 (전체 +1)", icon = I .. "INV_Misc_Ticket_Darkmoon_01", gem = 150, daily = 2, special = "ticket" },
}
