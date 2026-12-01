-- 아제로스 키우기 (Azeroth Idle)
-- 네임스페이스, 이벤트 버스, 구동 프레임
local ADDON, ns = ...
ns = ns or {}
AzerothIdle = ns

ns.ADDON = ADDON or "AzerothIdle"
ns.VERSION = "1.0.0"
ns.Data = {}
ns.UI = {}

-- ---------------------------------------------------------------- 이벤트 버스
local handlers = {}

function ns:On(event, fn)
    local list = handlers[event]
    if not list then
        list = {}
        handlers[event] = list
    end
    list[#list + 1] = fn
end

function ns:Fire(event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do
        list[i](...)
    end
end

-- 로그인 시 한 번 실행할 초기화 함수 (등록 순서대로)
local inits = {}
function ns:RegisterInit(fn)
    inits[#inits + 1] = fn
end

function ns:Print(msg)
    local frame = DEFAULT_CHAT_FRAME
    if frame and frame.AddMessage then
        frame:AddMessage("|cffffd100[아제로스 키우기]|r " .. tostring(msg))
    end
end

-- ---------------------------------------------------------------- 구동
local driver = CreateFrame("Frame")
ns.driver = driver
driver:RegisterEvent("ADDON_LOADED")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("PLAYER_LOGOUT")

driver:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ns.ADDON then
            ns:InitDB()
        end
    elseif event == "PLAYER_LOGIN" then
        if not ns.db then ns:InitDB() end
        for i = 1, #inits do
            inits[i]()
        end
        ns.started = true
        ns:Fire("START")
        ns:Print("불러오기 완료. |cff66ccff/아제|r 또는 |cff66ccff/azi|r 로 열 수 있습니다.")
    elseif event == "PLAYER_LOGOUT" then
        if ns.started then
            ns:Fire("LOGOUT")
        end
    end
end)

-- 프레임마다 TICK. 끊김으로 인한 과도한 건너뛰기를 막기 위해 상한을 둔다.
driver:SetScript("OnUpdate", function(_, elapsed)
    if not ns.started then return end
    if elapsed > 0.5 then elapsed = 0.5 end
    ns:Fire("TICK", elapsed)
end)
