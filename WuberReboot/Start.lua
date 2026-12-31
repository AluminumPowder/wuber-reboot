-- Wuber Reboot, 2026-12-31. GPL-3.0-only.
local _,W=...
local events=CreateFrame("Frame")
local elapsed,mapTime=0,0
local function update(_,dt)
    elapsed,mapTime=elapsed+dt,mapTime+dt
    if elapsed>=1 then elapsed=0 W.Tick() end
    if mapTime>=.35 then
        mapTime=0
        if W.returnToList or W.MapShown() then W.PaintPins() end
    end
end
local function event(_,name,...)
    if name=="CHAT_MSG_ADDON" then W.Receive(...)
    elseif name=="PLAYER_REGEN_ENABLED" then W.PaintPins()
    elseif name=="GROUP_ROSTER_UPDATE" or name=="PLAYER_GUILD_UPDATE" then
        W.Tick()
        W.Draw()
    elseif W.S.tab=="serve" then W.Draw() end
end
events:SetScript("OnEvent",event)
function W.Open(demo)
    if not W.Mode(demo) then W.window:Show() W.Draw() return end
    if not demo and not W.registered and C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        local ok,v=pcall(C_ChatInfo.RegisterAddonMessagePrefix,W.PREFIX)
        W.registered=ok and v~=false
    end
    W.S.listening=not demo and W.registered or false
    if not demo and not W.registered then W.S.note="Addon messages unavailable. Try Demo." end
    for _,name in ipairs({"CHAT_MSG_ADDON","BAG_UPDATE_DELAYED","ZONE_CHANGED","ZONE_CHANGED_NEW_AREA",
        "GROUP_ROSTER_UPDATE","PLAYER_GUILD_UPDATE","PLAYER_REGEN_ENABLED"}) do events:RegisterEvent(name) end
    events:SetScript("OnUpdate",update)
    W.window:Show()
    W.Draw()
end
SLASH_WUBERREBOOT1="/wrb"
SlashCmdList.WUBERREBOOT=function(arg)
    arg=(arg or ""):lower():match("^%s*(.-)%s*$")
    if arg=="off" then
        if InCombatLockdown() then W.Note("Leave combat before turning off map pins.") return end
        if not W.Mode(true) then W.window:Show() W.Draw() return end
        W.Mode(false)
        W.returnToList=nil
        events:UnregisterAllEvents()
        events:SetScript("OnUpdate",nil)
        W.window:Hide()
        W.PaintPins()
    elseif arg=="demo" then W.Open(true)
    elseif arg=="live" then W.Open(false)
    elseif W.window:IsShown() then W.window:Hide()
    else W.Open(W.S.demo) end
end
