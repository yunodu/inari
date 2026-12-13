-- Keeps the position of every visible Ellesmere party frame in a CVar.
-- Read-only: nothing here moves or changes a frame.
--
-- The CVar holds "1;" (the format) and then one "unit:left,bottom,width,height;" per visible
-- frame, in the 768-high screen space GetScaledRect answers in. "1;" alone means inari is
-- running and no party frame is shown. It is emptied on logout and reload, so a value left in
-- the client's config can never pass for a running inari.
local CVAR = "inariUI"
local FORMAT = "1;"
local INTERVAL = 0.5

local published

local function IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

local function Describe(button)
    if not button or not button.GetScaledRect or not button:IsVisible() then return "" end
    local unit = button:GetAttribute("unit")
    if IsSecret(unit) or type(unit) ~= "string" then return "" end
    local left, bottom, width, height = button:GetScaledRect()
    if IsSecret(left) or IsSecret(bottom) or IsSecret(width) or IsSecret(height) then return "" end
    if not (left and bottom and width and height) then return "" end
    return ("%s:%.1f,%.1f,%.1f,%.1f;"):format(unit, left, bottom, width, height)
end

local function Publish(text)
    if text == published then return end
    if pcall(C_CVar.SetCVar, CVAR, text) then published = text end
end

local function Refresh()
    local text = FORMAT .. Describe(_G.ERFPartySelfButton)
    for i = 1, 5 do
        text = text .. Describe(_G["ERFPartyHeaderUnitButton" .. i])
    end
    Publish(text)
end

if not (C_CVar and C_CVar.RegisterCVar and C_CVar.SetCVar and C_Timer and C_Timer.NewTicker) then return end

local ticker
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        C_CVar.RegisterCVar(CVAR, "")
        Refresh()
        -- Polled, not event driven: frames also move with unlock mode, UI scale, layout swaps
        -- and roster sorting, and a write only happens when something really changed.
        ticker = C_Timer.NewTicker(INTERVAL, Refresh)
    else
        if ticker then ticker:Cancel() end
        Publish("")
    end
end)
