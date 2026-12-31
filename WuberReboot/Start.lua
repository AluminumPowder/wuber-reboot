-- Wuber Reboot, 2026-12-31. GPL-3.0-only.
local _,W=...
local events=CreateFrame("Frame")
local elapsed,mapTime=0,0
local function update(_,dt)
    elapsed,mapTime=elapsed+dt,mapTime+dt
    if elapsed>=1 then elapsed=0 W.Tick() end
    local live=W.S.live
    if live and live.pending and #live.pending>0 then W.Public.flush(live) end
    if mapTime>=.35 then
        mapTime=0
        if W.returnToList or W.MapShown() then W.PaintPins() end
    end
end
local function event(_,name,...)
    if name=="PLAYER_LOGIN" then W.Init()
    elseif name=="UNIT_SPELLCAST_SENT" then W.CastSent(...)
    elseif name=="UNIT_SPELLCAST_SUCCEEDED" then W.Cast(...)
    elseif name=="CHAT_MSG_ADDON" then W.Receive(...)
    elseif name:match("^TRADE_") then W.Trade(name)
    elseif name=="PLAYER_REGEN_ENABLED" then W.PaintPins() if W.S.review then W.window:Show() W.Draw() end
    elseif name=="GROUP_ROSTER_UPDATE" or name=="PLAYER_GUILD_UPDATE" then
        W.Tick()
        W.Draw()
    elseif W.S.tab=="serve" then W.Draw() end
end
events:SetScript("OnEvent",event)
events:RegisterEvent("PLAYER_LOGIN")
local function register()
    local ci=C_ChatInfo
    if not (ci and ci.RegisterAddonMessagePrefix and ci.SendAddonMessage) then return false end
    local ok,result=pcall(ci.RegisterAddonMessagePrefix,W.PREFIX)
    if not ok then return false end
    result=W.Plain(result)
    if result==3 then
        W.registrationError="Too many addons registered for messages. Disable unused addons and reload."
        return false
    end
    if result==false or (type(result)=="number" and result~=0 and result~=1) then return false end
    if ci.IsAddonMessagePrefixRegistered then
        local checked,yes=pcall(ci.IsAddonMessagePrefixRegistered,W.PREFIX)
        if checked then return W.Plain(yes)==true end
    end
    return result==true or result==0 or result==1
end
function W.Open(scope,serve)
    W.Init()
    if not W.registered then
        W.registrationError=nil
        W.registered=register()
    end
    W.S.listening=W.registered or false
    if not W.registered then W.S.note="Addon messages unavailable. Check account permissions." end
    for _,name in ipairs({"CHAT_MSG_ADDON","UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_SUCCEEDED","BAG_UPDATE_DELAYED","ZONE_CHANGED","ZONE_CHANGED_NEW_AREA",
        "TRADE_SHOW","TRADE_CLOSED","TRADE_MONEY_CHANGED","GROUP_ROSTER_UPDATE","PLAYER_GUILD_UPDATE",
        "PLAYER_REGEN_ENABLED"}) do events:RegisterEvent(name) end
    events:SetScript("OnUpdate",update)
    W.window:Show()
    if not W.Switch(scope) then
        if W.S.scope==scope then W.S.tab=serve and "serve" or "find" end
        W.Draw()
        return
    end
    if serve then W.S.tab="serve" elseif W.S.tab~="serve" then W.S.tab="find" end
    if W.registered and scope=="PUBLIC" and W.S.tab=="find" and not W.S.ride and not W.S.review and
        (not W.S.asked or GetTime()-W.S.asked>=12) then
        if W.Public.id() then W.Public.refresh()
        elseif W.Public.joining then W.S.onJoin=true
        else W.Public.refresh() W.S.onJoin=true end
    end
    W.Draw()
end
BINDING_HEADER_WUBERREBOOT="Wuber Reboot"
BINDING_NAME_WUBERREBOOT_TOGGLE="Open or close Wuber Reboot"
BINDING_NAME_WUBERREBOOT_SERVE="Open Summoner"
BINDING_NAME_WUBERREBOOT_PROFILE="Open profile"
BINDING_NAME_WUBERREBOOT_SETTINGS="Open settings"
SLASH_WUBERREBOOT1="/wrb"
SlashCmdList.WUBERREBOOT=function(arg)
    arg=(arg or ""):lower():match("^%s*(.-)%s*$")
    if arg=="status" then
        -- A local chat line. No network join, lookup or player names.
        local s=W.S
        local version=C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("WuberReboot","Version")
        local mode=s.listening and s.scope or "off"
        local channel=mode=="PUBLIC" and (W.Public.id() or "disconnected") or "unused"
        local map=W.MyPosition()
        local msg=string.format("Wuber Reboot %s   %s   Channel %s   Map %s   Offers %d   Queue %d",
            version or "",mode,tostring(channel),tostring(map or "unavailable"),s.listening and #W.List() or 0,#s.queue)
        if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(W.registrationError or msg) end
    elseif arg=="off" then
        if InCombatLockdown() then W.Note("Leave combat before turning off map pins.") return end
        if not W.Reset() then W.window:Show() W.Draw() return end
        W.returnToList=nil
        events:UnregisterAllEvents()
        events:SetScript("OnUpdate",nil)
        W.window:Hide()
        W.PaintPins()
    elseif arg=="settings" or arg=="profile" or arg=="history" then
        W.Init()
        W.S.tab=arg
        W.window:Show()
        W.Draw()
    elseif arg=="group" then W.Open("PARTY")
    elseif arg=="guild" then W.Open("GUILD")
    elseif arg=="serve" then W.Open("PUBLIC",true)
    elseif arg=="public" then W.Open("PUBLIC")
    elseif W.window:IsShown() then W.window:Hide()
    else W.Open(W.S.listening and W.S.scope or "PUBLIC") end
end
