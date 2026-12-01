-- 공용 유틸리티
local _, ns = ...
local U = {}
ns.U = U

local floor, random, format = math.floor, math.random, string.format

-- ---------------------------------------------------------------- 숫자 표기 (만/억/조 ...)
local UNITS = { "만", "억", "조", "경", "해", "자", "양", "구", "간", "정", "재", "극" }

function U.Num(n)
    if not n or n ~= n then return "0" end
    local neg = n < 0
    if neg then n = -n end
    local s
    if n < 10000 then
        s = tostring(floor(n + 0.5))
    else
        local idx = 0
        while n >= 10000 and idx < #UNITS do
            n = n / 10000
            idx = idx + 1
        end
        if n >= 1000 then
            s = format("%d", floor(n))
        elseif n >= 100 then
            s = format("%.1f", floor(n * 10) / 10)
        else
            s = format("%.2f", floor(n * 100) / 100)
        end
        s = s .. UNITS[idx]
    end
    return neg and ("-" .. s) or s
end

-- 퍼센트 표기: 12.5 -> "12.5%"
function U.Pct(v)
    if floor(v * 10 + 0.5) % 10 == 0 then
        return format("%d%%", floor(v + 0.5))
    end
    return format("%.1f%%", v)
end

function U.Time(sec)
    sec = floor(sec + 0.5)
    if sec < 0 then sec = 0 end
    if sec >= 86400 then
        return format("%d일 %d시간", floor(sec / 86400), floor(sec % 86400 / 3600))
    elseif sec >= 3600 then
        return format("%d시간 %d분", floor(sec / 3600), floor(sec % 3600 / 60))
    elseif sec >= 60 then
        return format("%d분 %d초", floor(sec / 60), sec % 60)
    end
    return format("%d초", sec)
end

function U.Clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function U.Rand(lo, hi)
    return lo + (hi - lo) * random()
end

function U.RandInt(lo, hi)
    return random(lo, hi)
end

function U.Chance(pct)
    return random() * 100 < pct
end

-- weights: 배열. 가중치에 비례해 인덱스를 고른다.
function U.WeightedPick(weights)
    local total = 0
    for i = 1, #weights do total = total + weights[i] end
    if total <= 0 then return 1 end
    local r = random() * total
    for i = 1, #weights do
        r = r - weights[i]
        if r < 0 then return i end
    end
    return #weights
end

function U.Pick(list)
    return list[random(1, #list)]
end

function U.Copy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = U.Copy(v) end
    return out
end

-- 저장 데이터에 빠진 기본값을 채운다 (기존 값은 유지)
function U.Defaults(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            U.Defaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end

function U.Color(hex, text)
    return "|cff" .. hex .. tostring(text) .. "|r"
end

function U.Hex(r, g, b)
    return format("%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5))
end

function U.Now()
    if GetServerTime then return GetServerTime() end
    return time()
end

-- 일일 초기화 기준 키 (오전 5시 기준)
function U.DayKey()
    return tonumber(date("%Y%m%d", time() - 5 * 3600))
end

function U.Count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end
