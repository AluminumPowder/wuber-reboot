-- Mock just the WoW API surface. All view and protocol logic comes from the TOC.
now=100
player="Ashveil"
class="WARLOCK"
zone="Ratchet"
party={"Brunna","Mistleaf"}
guild={"Brunna","Ashveil","Mistleaf"}
shards=12
sent={}
UISpecialFrames={}
GameTooltip={
    SetOwner=function(self,o) self.owner=o self.lines={} end,
    AddLine=function(self,t) table.insert(self.lines,t) end,
    Show=function(self) self.shown=true end,
    Hide=function(self) self.shown=false end,
}
SlashCmdList={}
STANDARD_TEXT_FONT="FRIZQT"
function GetServerTime() return 1798716000+math.floor(now) end
function GetTime() return now end
function GetNormalizedRealmName() return "CAMWOWEU4Realm7" end
function UnitName(unit)
    if unit=="player" then return player end
    if unit=="target" then return targetName end
    if unit=="NPC" then return tradeName end
    return party[tonumber(unit:match("%d+"))]
end
function UnitClass() return class,class end
function UnitFactionGroup() return "Horde" end
function GetNumGroupMembers() return #party>0 and #party+1 or 0 end
function IsInGroup() return #party>0 end
function IsInRaid() return raid or false end
function IsInGuild() return #guild>0 end
function GetNumGuildMembers() return #guild end
function GetGuildRosterInfo(i) return guild[i] end
function GetSubZoneText() return zone end
function GetZoneText() return "The Barrens" end
function GetRealZoneText() return GetZoneText() end
function GetLocale() return "enUS" end
C_SpellBook={IsSpellKnown=function(id) assert(id==698) return not untrained end}
function InCombatLockdown() return combat or false end
C_Item={GetItemCount=function(item) assert(item==6265) return shards end}
function GetTargetTradeMoney() return theirs end
function GetPlayerTradeMoney() return mine end
function GetChannelName(name)
    assert(name=="WuberReboot")
    if joined then return 7,name end
    return 0
end
function JoinTemporaryChannel(name)
    assert(name=="WuberReboot")
    if refused then return false end
    if not delayed then joined=true end
    return true
end
function LeaveChannelByName(name)
    assert(name=="WuberReboot")
    joined=false
end
C_ChatInfo={
    RegisterAddonMessagePrefix=function(prefix) registered=prefix return 0 end,
    IsAddonMessagePrefixRegistered=function(prefix) return registered==prefix end,
    SendAddonMessage=function(prefix,text,route,target)
        assert(prefix==registered and #text<=240)
        if sendError then return sendError end
        table.insert(sent,{prefix,text,route,target})
        return 0
    end
}
local frames={}
local mt={}
mt.__index=mt
local function node(kind,name,parent,layer)
    local o=setmetatable({kind=kind,name=name,parent=parent,children={},layer=layer,
        w=0,h=0,x=0,y=0,shown=true,enabled=true,scripts={},events={},text="",level=1,scale=1},mt)
    if parent then table.insert(parent.children,o) end
    if name then _G[name]=o end
    return o
end
function CreateFrame(kind,name,parent,template)
    local o=node(kind,name,parent)
    o.template=template
    if template=="PanelTabButtonTemplate" then
        o.scripts.OnShow=function(t) t.w=40+#t.text*7 end
        o.scripts.OnEvent=o.scripts.OnShow
    elseif template=="PortraitFrameTemplate" then
        o.CloseButton=node("Button",nil,o)
        o.CloseButton.template="UIPanelCloseButton"
        o.CloseButton.scripts.OnClick=function() o:Hide() end
    elseif template=="SearchBoxTemplate" then
        o.Instructions=node("Instructions",nil,nil)
        o.ClearButton=node("Button",nil,o)
        o.ClearButton.scripts.OnClick=function() o:SetText("") end
    end
    table.insert(frames,o)
    return o
end
function mt:CreateTexture(name,layer) return node("Texture",name,self,layer) end
function mt:CreateFontString(name,layer,font)
    local t=node("FontString",name,self,layer)
    t.font=font
    t.size=({GameFontNormalLarge=16,GameFontHighlightSmall=11,GameFontHighlight=13})[font] or 12
    return t
end
function mt:SetTitle(s) self.title=s end
function mt:SetPortraitTextureRaw(s) self.portrait=s end
function mt:SetNormalTexture(s) self.normal=s end
function mt:SetDisabledTexture(s) self.disabled=s end
function mt:SetPushedTexture(s) self.pushed=s end
function mt:SetHighlightTexture(s) self.highlight=s end
function mt:SetChecked(v) self.checked=v end
function mt:RegisterForClicks(...) self.clicks={...} end
function mt:SetID(id) self.id=id end
function mt:SetClampRectInsets() end
function mt:SetHitRectInsets() end
function mt:SetBlendMode() end
function mt:HookScript(name,fn)
    local old=self.scripts[name]
    self.scripts[name]=function(...) if old then old(...) end fn(...) end
end
function PanelTemplates_TabResize(b,_,width) b.w=width end
function PanelTemplates_SelectTab(b) b.selected=true b.enabled=false end
function PanelTemplates_DeselectTab(b) b.selected=false b.enabled=true end
function mt:SetSize(w,h) self.w,self.h=w,h end
function mt:SetPoint(point,parent,anchor,x,y)
    assert(parent==self.parent)
    self.x=x+(anchor=="CENTER" and parent.w/2 or 0)-(point=="CENTER" and self.w/2 or 0)
    self.y=-y+(anchor=="CENTER" and parent.h/2 or anchor=="BOTTOMLEFT" and parent.h or 0)-(point=="CENTER" and self.h/2 or 0)
end
function mt:SetAllPoints(p) self:SetSize(p.w,p.h) end
function mt:SetParent(p) self.parent=p end
function mt:GetParent() return self.parent end
function mt:SetScale(v) self.scale=v end
function mt:GetEffectiveScale() return self.scale*(self.parent and self.parent:GetEffectiveScale() or 1) end
function mt:GetWidth() return self.w end
function mt:SetWidth(w) self.w=w end
function mt:GetHeight() return self.h end
function mt:GetFrameLevel() return self.level end
function mt:SetFrameLevel(n) self.level=n end
function mt:SetTexture(tex) self.tex=tex end
function mt:SetColorTexture(...) self.color={...} end
function mt:SetTextColor(...) self.color={...} end
function mt:SetFont(font,size) self.font=font self.size=size end
function mt:SetJustifyH(align) self.align=align end
function mt:SetScript(name,cb) self.scripts[name]=cb end
function mt:RegisterEvent(event) self.events[event]=true end
function mt:UnregisterAllEvents() self.events={} end
function mt:Run(event,...) if self.scripts[event] then self.scripts[event](self,...) end end
function mt:SetShown(v)
    v=not not v
    if v~=self.shown then self.shown=v self:Run(v and "OnShow" or "OnHide") end
end
function mt:Show() self:SetShown(true) end
function mt:Hide() self:SetShown(false) end
function mt:IsShown() return self.shown end
function mt:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function mt:SetEnabled(v) self.enabled=v end
function mt:Click()
    assert(self:IsVisible(),"hidden button")
    if not self.enabled then return end
    if self.kind=="CheckButton" then self.checked=not self.checked end
    self:Run("OnClick")
end
function mt:SetText(text,user)
    self.text=tostring(text)
    if self.kind=="EditBox" then self:Run("OnTextChanged",user) end
end
function mt:GetText() return self.text end
function mt:HasFocus() return self.focus end
function mt:ClearFocus() self.focus=false self:Run("OnEditFocusLost") end
function mt:Type(t)
    assert(self:IsVisible())
    self.focus=true self:Run("OnEditFocusGained")
    self:SetText(t,true)
    self:Run("OnEnterPressed")
end
function mt:GetMapID() return self.mapID end
for name in ("SetFrameStrata SetClampedToScreen SetMovable EnableMouse RegisterForDrag SetJustifyV SetShadowColor SetShadowOffset SetWordWrap SetAutoFocus SetMaxLetters EnableMouseWheel StartMoving StopMovingOrSizing SetVertexColor SetAlpha ClearAllPoints"):gmatch("%S+") do
    mt[name]=function() end
end
function Fire(event,...)
    for _,f in ipairs(frames) do if f.events[event] then f:Run("OnEvent",event,...) end end
end
function Advance(dt)
    now=now+dt
    for _,f in ipairs(frames) do if f:IsVisible() then f:Run("OnUpdate",dt) end end
end
UIParent=CreateFrame("Frame")
UIParent:SetSize(1920,1080)
Minimap=CreateFrame("Frame",nil,UIParent)
Minimap:SetSize(144,144)
WorldMapFrame=CreateFrame("Frame",nil,UIParent)
WorldMapFrame:Hide()
local canvas=CreateFrame("Frame",nil,WorldMapFrame)
canvas:SetSize(1000,700)
WorldMapFrame.ScrollContainer={Child=canvas}
C_Map={OpenWorldMap=function(id) WorldMapFrame.mapID=id or 1413 WorldMapFrame:Show() end}
function Open(arg) SlashCmdList.WUBERREBOOT(arg or "") end
