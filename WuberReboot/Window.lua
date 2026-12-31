-- Wuber Reboot, 2026-12-31. GPL-3.0-only.
local _, W = ...
local gold,white,dim,green,purple="ffda80","fff3de","c2b7a4","77df8b","caabff"
local path="Interface\\AddOns\\WuberReboot\\Art\\"
local function rgb(c)
    return tonumber(c:sub(1,2),16)/255,tonumber(c:sub(3,4),16)/255,tonumber(c:sub(5,6),16)/255
end
local function at(o,p,x,y,w,h)
    o:SetSize(w,h)
    o:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    return o
end
local function pic(p,name,x,y,w,h,layer)
    local o=at(p:CreateTexture(nil,layer or "BACKGROUND"),p,x,y,w,h)
    if #name==6 and name:match("^%x+$") then o:SetColorTexture(rgb(name))
    else o:SetTexture(path..name) end
    return o
end
local function label(p,text,x,y,w,h,size,color,align)
    local t=at(p:CreateFontString(nil,"OVERLAY"),p,x,y,w,h)
    t:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",size)
    t:SetJustifyH(align or "LEFT")
    t:SetJustifyV("MIDDLE")
    t:SetShadowColor(0,0,0,1)
    t:SetShadowOffset(1,-1)
    t:SetWordWrap(false)
    t:SetTextColor(rgb(color or white))
    t:SetText(text)
    return t
end
local function button(p,text,x,y,w,h,fn,skin)
    local b=at(CreateFrame("Button",nil,p),p,x,y,w,h)
    b.skin=pic(b,skin or "Bronze",0,0,w,h)
    b.caption=label(b,text,3,0,w-6,h,h>32 and 16 or 14,gold,"CENTER")
    b:SetScript("OnClick",fn)
    b:SetScript("OnEnter",function(self) self.skin:SetVertexColor(1,.87,.55) end)
    b:SetScript("OnLeave",function(self) self.skin:SetVertexColor(1,1,1) end)
    return b
end
local function style(b,skin,enabled)
    b:SetEnabled(enabled~=false)
    b.skin:SetTexture(path..(enabled==false and "Off" or skin))
    b.caption:SetTextColor(rgb(enabled==false and "999590" or gold))
end
local function edit(p,x,y,w,search)
    pic(p,"Input",x,y,w,32,"BORDER")
    local pad=search and 32 or 10
    local e=at(CreateFrame("EditBox",nil,p),p,x+pad,y,w-pad-8,32)
    e:SetAutoFocus(false)
    e:SetMaxLetters(search and 48 or 16)
    e:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",15)
    e:SetTextColor(rgb(white))
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    e:SetScript("OnTextChanged",function(self,user)
        if not user then return end
        if search then W.Search(self:GetText()) else W.S.price=self:GetText() end
    end)
    return e
end
local function row(p,x,y,w,h,fn)
    local r=at(CreateFrame("Button",nil,p),p,x,y,w,h)
    r.bg=pic(r,"292626",0,0,w,h-1)
    r.line=pic(r,"edb544",0,0,3,h-1,"BORDER")
    r:SetScript("OnClick",fn)
    r:SetScript("OnEnter",function(self) self.bg:SetColorTexture(rgb("56432a")) end)
    r:SetScript("OnLeave",function(self) self.bg:SetColorTexture(rgb(self.fill)) end)
    return r
end
local function fill(r,v,i,selected)
    r.value=v
    r:SetShown(v~=nil)
    if not v then return end
    r.fill=selected and "66451c" or (i%2==1 and "2c2826" or "211f1f")
    r.bg:SetColorTexture(rgb(r.fill))
    r.line:SetShown(selected)
end
local function scroll(p,field,total,step)
    local function move(d)
        local s=W.S
        s[field]=math.max(0,math.min(math.max(0,(s[total] or 0)-step),s[field]+d))
        W.Draw()
    end
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel",function(_,d) move(-d) end)
    return move
end

local f=CreateFrame("Frame","WuberRebootWindow",UIParent)
W.window=f
f:SetSize(832,484)
f:SetPoint("CENTER",UIParent,"CENTER",0,0)
f:SetFrameStrata("DIALOG")
f:SetClampedToScreen(true)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart",function(self) self:StartMoving() end)
f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
f:SetScript("OnShow",function(self)
    self:SetScale(math.min(1,(UIParent:GetWidth()-22)/832,(UIParent:GetHeight()-18)/484))
end)
f:Hide()
table.insert(UISpecialFrames,"WuberRebootWindow")
pic(f,"Frame",0,0,832,484)
pic(f,"Gate",-11,-12,85,85,"ARTWORK")
label(f,"Wuber Reboot",240,8,352,36,21,gold,"CENTER")
button(f,"X",788,12,29,29,function() f:Hide() end,"Action")
local ui={places={},rows={}}
W.ui=ui
local function tab(which)
    W.S.tab,W.S.first,W.S.note=which,0,""
    ui.search:ClearFocus()
    ui.price:ClearFocus()
    W.Draw()
end
ui.find=button(f,"Find Summon",76,56,152,31,function() tab("find") end)
ui.serve=button(f,"Summoner",230,56,132,31,function() tab("serve") end)
ui.mode=button(f,"Demo",572,56,94,31,function() W.Open(not W.S.demo) end)
ui.scope=button(f,"Group",670,56,139,31,function() W.ChangeScope() end)
local offline=label(f,"Public preview",664,56,145,31,15,purple,"CENTER")
local left=at(CreateFrame("Frame",nil,f),f,18,100,277,333)
pic(left,"Inset",0,0,277,333)
local find=at(CreateFrame("Frame",nil,left),left,0,0,277,333)
local serve=at(CreateFrame("Frame",nil,left),left,0,0,277,333)
local right=at(CreateFrame("Frame",nil,f),f,302,100,512,333)
pic(right,"Inset",0,0,512,333)
local status=label(f,"",22,441,788,30,14,dim,"CENTER")
label(find,"Destination",14,8,145,28,17,gold)
ui.map=button(find,"World Map",156,8,110,28,W.OpenMap)
ui.search=edit(find,12,44,216,true)
pic(find,"Search",21,52,16,16,"ARTWORK")
local hint=label(find,"Search a place or alias",44,44,177,32,14,"a2988b")
ui.clear=button(find,"X",232,44,33,32,function() W.Search("") end)
local move=scroll(find,"offset","places",8)
local range=label(find,"",16,295,155,28,13,dim)
local prev=button(find,"<",191,295,35,27,function() move(-8) end)
local nextP=button(find,">",230,295,35,27,function() move(8) end)
for i=1,8 do
    local r=row(find,10,83+(i-1)*26,257,26,function(self) W.Select(self.value.name) end)
    r.name=label(r,"",10,0,218,26,14)
    r.count=label(r,"",229,0,19,26,14,green,"RIGHT")
    ui.places[i]=r
end
label(serve,"Summon location",16,11,243,24,16,gold)
local here=label(serve,"",16,39,243,28,17)
pic(serve,"735837",15,77,247,1,"ARTWORK")
label(serve,"Soul Shards",16,86,167,24,15,dim)
label(serve,"Other group members",16,113,185,24,14,dim)
local shards=label(serve,"",185,86,74,24,15,green,"RIGHT")
local crew=label(serve,"",190,113,69,24,15,green,"RIGHT")
pic(serve,"735837",15,148,247,1,"ARTWORK")
local fare=at(CreateFrame("Frame",nil,serve),serve,0,155,277,70)
label(fare,"Public price",16,3,125,24,16,gold)
label(fare,"Minimum 1g",141,3,118,24,14,dim,"RIGHT")
ui.price=edit(fare,14,31,247,false)
local private=at(CreateFrame("Frame",nil,serve),serve,0,155,277,70)
label(private,"Private summon",16,3,245,24,16,gold)
label(private,"Free for your group or guild.",16,32,245,24,14,dim)
ui.share=button(serve,"Share listing",14,232,157,35,function() W.Share(W.S.price) end,"Action")
ui.stop=button(serve,"Stop",175,232,86,35,W.Stop)
local live=label(serve,"",10,276,257,42,14,green,"CENTER")

local title=label(right,"",17,9,376,33,20,gold)
local sub=label(right,"",18,40,476,23,14,dim)
local badge=label(right,"",371,11,124,29,14,green,"RIGHT")
pic(right,"473a29",10,71,492,25,"BORDER")
local who=label(right,"",25,71,189,25,14,gold)
label(right,"Price",219,71,125,25,14,gold,"RIGHT")
local wait=label(right,"",352,71,129,25,14,gold,"RIGHT")
local page=scroll(right,"first","total",5)
local up=button(right,"<",420,37,36,26,function() page(-5) end)
local down=button(right,">",459,37,36,26,function() page(5) end)
for i=1,5 do
    local r=row(right,10,98+(i-1)*31,492,31,function(self)
        local s=W.S
        if s.tab=="find" then s.selected,s.quote=self.value,self.value.price else s.chosen=self.value end
        W.Note("")
    end)
    r.name=label(r,"",15,0,191,31,15)
    r.cost=label(r,"",207,0,127,31,15,gold,"RIGHT")
    r.state=label(r,"",341,0,130,31,14,green,"RIGHT")
    ui.rows[i]=r
end
local empty=label(right,"",13,143,486,52,16,dim,"CENTER")
pic(right,"795f39",13,260,486,1,"ARTWORK")
local summary=label(right,"",18,270,278,24,16,white)
local help=label(right,"",18,295,297,22,13,dim)
ui.main=button(right,"Request Summon",309,274,187,39,function()
    local s=W.S
    if s.tab=="find" then
        if s.ride then W.Cancel() else W.Request() end
    else W.Resolve(s.chosen,s.chosen and s.chosen.accepted and "F" or "A") end
end,"Action")
ui.decline=button(right,"Decline",208,274,94,39,function() W.Resolve(W.S.chosen,"N") end)

local function set(e,text)
    if e:GetText()~=text then e:SetText(text) end
end
function W.Draw()
    if not f:IsShown() then return end
    local s=W.S
    local looking=s.tab=="find"
    local scope=s.scope=="GUILD" and "Guild" or (IsInRaid() and "Raid" or "Group")
    find:SetShown(looking)
    serve:SetShown(not looking)
    style(ui.find,looking and "On" or "Bronze")
    style(ui.serve,looking and "Bronze" or "On")
    ui.mode.caption:SetText(s.demo and "Exit demo" or "Demo")
    ui.scope.caption:SetText(scope.." only  >")
    ui.scope:SetShown(not s.demo)
    offline:SetShown(s.demo)
    fare:SetShown(s.demo)
    private:SetShown(not s.demo)
    local list,sel
    if looking then
        set(ui.search,s.filter)
        hint:SetShown(s.filter=="" and not ui.search:HasFocus())
        local places,counts=W.Destinations()
        s.places=#places
        s.offset=math.min(s.offset,math.max(0,#places-8))
        for i,r in ipairs(ui.places) do
            local p=places[s.offset+i]
            fill(r,p,i,p and p.name==s.place)
            if p then
                r.name:SetText(p.name)
                r.count:SetText(counts[p.name] or "")
            end
        end
        range:SetText(#places==0 and "No matches" or (s.offset+1).." - "..math.min(#places,s.offset+8).." of "..#places)
        style(prev,"Bronze",s.offset>0)
        style(nextP,"Bronze",s.offset+8<#places)
        list=s.place and W.List(s.place) or {}
        if s.selected and (s.offers[s.selected.key]~=s.selected or s.selected.price~=s.quote) then
            s.selected=nil
            s.note="Listing changed. Review the new offer."
        end
        sel=s.selected
        local p=W.ByName[s.place]
        title:SetText(s.place or "Choose a destination")
        sub:SetText(p and (p.zone or "Azeroth") or "Search by name or select a portal on your World Map.")
        badge:SetText(#list==1 and "1 offer" or #list.." offers")
        who:SetText("Warlock")
        wait:SetText("Queue")
        empty:SetText(#places==0 and "Try another name or abbreviation." or "No active offers here.")
        local ride=s.ride
        local d=ride or sel
        summary:SetText(d and (W.SplitName(d.name).."   -   "..W.Money(d.price)) or "Select a Warlock")
        help:SetText(ride and ((ride.accepted and "Accepted" or "Waiting").."  /  "..ride.place) or
            (s.demo and "Trade in person after arrival." or "Free private summons only."))
        ui.main.caption:SetText(ride and "Cancel request" or "Request Summon")
        style(ui.main,"Action",d~=nil)
    else
        set(ui.price,s.price)
        local p=W.Here()
        local amount,n,isLock=W.Ready()
        here:SetText(p and p.name or "Unknown location")
        shards:SetText(amount or "?")
        crew:SetText(n.." / 2")
        shards:SetTextColor(rgb((amount or 0)>0 and green or "ff8761"))
        crew:SetTextColor(rgb(n>=2 and green or "ff8761"))
        ui.share.caption:SetText(s.live and "Refresh" or "Share listing")
        style(ui.stop,"Bronze",s.live~=nil)
        local remaining=s.live and math.max(0,math.ceil(s.live.expires-GetTime()))
        live:SetText(s.live and ("Listed for "..W.Money(s.live.price).."   /   "..remaining.."s left") or (isLock and "Listing inactive" or "Warlock required"))
        list,sel=s.queue,s.chosen
        title:SetText("Summon queue")
        sub:SetText("Check both assistants are nearby.")
        badge:SetText(#list.." / 10")
        who:SetText("Player")
        wait:SetText("Status")
        empty:SetText("New requests will appear here.")
        summary:SetText(sel and W.SplitName(sel.name) or "Select a player")
        help:SetText(sel and sel.place or "Choose a request above.")
        ui.main.caption:SetText(sel and sel.accepted and "Mark complete" or "Accept request")
        style(ui.main,"Action",sel~=nil)
    end
    summary:SetWidth(looking and 278 or 182)
    help:SetWidth(looking and 285 or 182)
    ui.decline:SetShown(not looking and sel~=nil)
    empty:SetShown(#list==0)
    s.total=#list
    s.first=math.min(s.first,math.max(0,#list-5))
    up:SetShown(s.first>0)
    down:SetShown(s.first+5<#list)
    for i,r in ipairs(ui.rows) do
        local v=list[i+s.first]
        fill(r,v,i,v==sel)
        if v then
            r.name:SetText(W.SplitName(v.name))
            r.name:SetTextColor(rgb(looking and purple or white))
            r.cost:SetText(W.Money(v.price))
            local ready=looking and v.wait==0 or v.accepted
            r.state:SetTextColor(rgb(ready and green or dim))
            r.state:SetText(looking and (ready and "Ready" or v.wait.." waiting") or (ready and "Accepted" or "Pending"))
        end
    end
    local tip=looking and "Choose a destination and a Warlock. Each shared listing lasts 3 minutes." or
        "Invite and summon manually. Sharing never casts a spell."
    if s.note~="" then tip=s.note end
    if s.demo then tip="DEMO    /    "..tip end
    status:SetText(tip)
end
ui.search:SetScript("OnEditFocusGained",function() hint:Hide() end)
ui.search:SetScript("OnEditFocusLost",function() hint:SetShown(W.S.filter=="") end)
