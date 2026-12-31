-- Wuber Reboot, 2026-12-31. GPL-3.0-only.
-- Use the client's panel templates, font objects, sounds and control states.
local _,W=...
local gold,white,dim,green,purple="ffd100","fff4db","c6bca4","65e67a","c79cff"
local function rgb(c)
    return tonumber(c:sub(1,2),16)/255,tonumber(c:sub(3,4),16)/255,tonumber(c:sub(5,6),16)/255
end
local function at(o,p,x,y,w,h)
    o:SetSize(w,h)
    o:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
    return o
end
local function label(p,text,x,y,w,h,size,color,align)
    local font=size=="large" and "GameFontNormalLarge" or size=="small" and "GameFontHighlightSmall" or "GameFontHighlight"
    local t=at(p:CreateFontString(nil,"OVERLAY",font),p,x,y,w,h)
    t:SetJustifyH(align or "LEFT")
    t:SetJustifyV("MIDDLE")
    t:SetWordWrap(false)
    t:SetTextColor(rgb(color or white))
    t:SetText(text)
    return t
end
local function line(p,x,y,w)
    local l=at(p:CreateTexture(nil,"ARTWORK"),p,x,y,w,1)
    l:SetColorTexture(.49,.39,.25,.72)
end
local function click()
    if W.opt.clickSound then W.Sound("IG_MAINMENU_OPTION_CHECKBOX_ON") end
end
local coins={g="Gold",s="Silver",c="Copper"}
local function fareText(n)
    if n==0 then return "Free" end
    return (W.Money(n):gsub("([gsc])",function(k)
        return "|TInterface\\MoneyFrame\\UI-"..coins[k].."Icon:12:12:0:0|t"
    end))
end
local function tipFor(b,head,body)
    b:HookScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:AddLine(head,1,.82,0)
        GameTooltip:AddLine(body,1,1,1,true)
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave",function() GameTooltip:Hide() end)
end
local function button(p,text,x,y,w,fn)
    local b=at(CreateFrame("Button",nil,p,"UIPanelButtonTemplate"),p,x,y,w,22)
    b:SetText(text)
    b:SetScript("OnClick",function() click() fn() end)
    return b
end
local function arrow(p,x,y,prev,fn)
    local b=at(CreateFrame("Button",nil,p),p,x,y,26,26)
    local tex="Interface\\Buttons\\UI-SpellbookIcon-"..(prev and "Prev" or "Next").."Page-"
    b:SetNormalTexture(tex.."Up")
    b:SetPushedTexture(tex.."Down")
    b:SetDisabledTexture(tex.."Disabled")
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight","ADD")
    b:SetScript("OnClick",function() click() fn() end)
    return b
end
local function edit(p,x,y,w,search)
    local e=at(CreateFrame("EditBox",nil,p,search and "SearchBoxTemplate" or "InputBoxTemplate"),p,x,y,w,21)
    e:SetAutoFocus(false)
    e:SetMaxLetters(search and 48 or 16)
    if search and e.Instructions then e.Instructions:SetText("Search destinations") end
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    e:HookScript("OnTextChanged",function(self)
        local text=self:GetText() or ""
        if search and text~=W.S.filter then W.Search(text)
        elseif not search then W.S.price=text end
    end)
    return e
end
local function row(p,x,y,w,h,fn)
    local r=at(CreateFrame("Button",nil,p),p,x,y,w,h)
    r.bg=at(r:CreateTexture(nil,"BACKGROUND"),r,0,0,w,h-1)
    r.selection=at(r:CreateTexture(nil,"BORDER"),r,0,0,w,h-1)
    r.selection:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    r.selection:SetBlendMode("ADD")
    r.selection:SetVertexColor(1,.83,.38,.72)
    r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
    r:SetScript("OnClick",fn)
    return r
end
local function fill(r,v,i,selected)
    r.value=v
    r:SetShown(v~=nil)
    if not v then return end
    r.bg:SetColorTexture(1,.84,.61,i%2==0 and .055 or .012)
    r.selection:SetShown(selected==true)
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

local f=CreateFrame("Frame","WuberRebootWindow",UIParent,"PortraitFrameTemplate")
W.window=f
f:SetSize(776,420)
f:SetPoint("CENTER",UIParent,"CENTER",0,0)
if f.SetTitle then f:SetTitle("Wuber Reboot")
elseif f.TitleText then f.TitleText:SetText("Wuber Reboot") end
local portal="Interface\\AddOns\\WuberReboot\\Art\\Gate"
if f.SetPortraitTextureRaw then f:SetPortraitTextureRaw(portal)
elseif f.portrait then f.portrait:SetTexture(portal) end
f:SetFrameStrata("DIALOG")
f:SetClampedToScreen(true)
f:SetClampRectInsets(-8,0,8,-35)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart",function(self) if not W.opt.locked then self:StartMoving() end end)
f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
f:HookScript("OnShow",function(self)
    self:SetScale(math.min(W.opt.scale/100,(UIParent:GetWidth()-24)/776,(UIParent:GetHeight()-56)/420))
end)
f:Hide()
table.insert(UISpecialFrames,"WuberRebootWindow")
local ui={places={},rows={}}
W.ui=ui
local function tab(which,text,x,w,id)
    local b=CreateFrame("Button",nil,f,"PanelTabButtonTemplate")
    b:SetSize(w,30)
    b:SetPoint("TOPLEFT",f,"BOTTOMLEFT",x,1)
    b:SetID(id)
    b:SetText(text)
    -- Restore the width after Blizzard remeasures the label on show or resize.
    local function resize() PanelTemplates_TabResize(b,0,w) end
    resize()
    b:HookScript("OnShow",resize)
    b:HookScript("OnEvent",resize)
    b:SetScript("OnClick",function()
        if W.opt.clickSound then W.Sound("IG_CHARACTER_INFO_TAB") end
        W.S.tab,W.S.first,W.S.note=which,0,""
        if (which=="find" or which=="serve") and not W.S.listening then W.Open("PUBLIC",which=="serve")
        elseif which=="find" and W.S.scope=="PUBLIC" and not W.S.asked and not W.S.ride then W.Public.refresh() end
        ui.search:ClearFocus()
        ui.price:ClearFocus()
        W.Draw()
    end)
    return b
end
ui.find=tab("find","Find Summon",11,133,1)
ui.serve=tab("serve","Summoner",145,116,2)
ui.refresh=button(f,"Refresh",397,33,92,function()
    if not W.registered then W.Open("PUBLIC",W.S.tab=="serve")
    elseif W.S.tab=="serve" then W.Public.enter() W.Draw()
    else W.Public.refresh() end
end)
tipFor(ui.refresh,"Find public summons","Ask online Warlocks for their locations and current fares.")
local network=label(f,"",501,33,251,22,nil,green,"RIGHT")
local locate=at(CreateFrame("Frame",nil,f),f,70,30,319,30)
ui.search=edit(locate,3,4,203,true)
ui.map=button(locate,"World Map",217,3,95,W.OpenMap)
tipFor(ui.map,"World Map","Select a portal and close the map. Large portals have offers.")
local banner=label(f,"Ritual of Summoning",74,31,299,27,"large",gold)
local left=at(CreateFrame("Frame",nil,f,"InsetFrameTemplate"),f,9,66,253,317)
local find=at(CreateFrame("Frame",nil,left),left,0,0,253,317)
local serve=at(CreateFrame("Frame",nil,left),left,0,0,253,317)
local right=at(CreateFrame("Frame",nil,f,"InsetFrameTemplate"),f,266,66,500,317)
local status=label(f,"",16,385,744,27,nil,dim,"CENTER")
label(find,"Destinations",15,7,160,26,nil,gold)
label(find,"Offers",172,7,62,26,nil,gold,"RIGHT")
line(find,10,34,233)
local move=scroll(find,"offset","places",8)
local range=label(find,"",16,275,137,29,"small",dim)
local prev=arrow(find,178,277,true,function() move(-8) end)
local nextP=arrow(find,209,277,false,function() move(8) end)
for i=1,8 do
    local r=row(find,7,40+(i-1)*28,239,28,function(self) W.Select(self.value.name) end)
    r.name=label(r,"",9,0,201,27)
    r.count=label(r,"",201,0,26,27,nil,green,"RIGHT")
    ui.places[i]=r
end
line(find,10,269,233)
label(serve,"Summon location",16,11,220,23,nil,gold)
local here=label(serve,"",16,34,221,29,"large")
line(serve,13,72,227)
label(serve,"Soul Shards",16,83,154,22,nil,dim)
label(serve,"Active group members",16,110,169,22,nil,dim)
local shards=label(serve,"",175,83,60,22,nil,green,"RIGHT")
local crew=label(serve,"",175,110,60,22,nil,green,"RIGHT")
line(serve,13,142,227)
local fare=at(CreateFrame("Frame",nil,serve),serve,0,153,253,64)
label(fare,"Public price",16,0,110,21,nil,gold)
label(fare,"Minimum 1g",128,0,107,21,"small",dim,"RIGHT")
ui.price=edit(fare,21,29,214,false)
local private=at(CreateFrame("Frame",nil,serve),serve,0,153,253,64)
label(private,"Private summon",16,0,220,22,nil,gold)
label(private,"Free for your group or guild.",16,27,220,22,nil,dim)
ui.share=button(serve,"Share listing",14,230,136,function() W.Share(W.S.price) end)
ui.stop=button(serve,"Stop",155,230,83,W.Stop)
tipFor(ui.share,"Share availability","Public online time is set in Settings. Group and guild shares last three minutes.")
tipFor(ui.stop,"Stop sharing","Remove your listing. Existing requests stay in your queue.")
local live=label(serve,"",10,266,233,30,nil,green,"CENTER")

local title=label(right,"",16,10,360,25,"large",gold)
local sub=label(right,"",17,35,387,19,nil,dim)
local badge=label(right,"",373,10,108,24,nil,green,"RIGHT")
line(right,11,60,478)
local who=label(right,"",21,62,186,24,nil,gold)
label(right,"Price",206,62,125,24,nil,gold,"RIGHT")
local wait=label(right,"",340,62,135,24,nil,gold,"RIGHT")
line(right,11,87,478)
local page=scroll(right,"first","total",5)
local up=arrow(right,426,31,true,function() page(-5) end)
local down=arrow(right,458,31,false,function() page(5) end)
for i=1,5 do
    local r=row(right,7,91+(i-1)*31,486,31,function(self)
        local s=W.S
        s.confirming=nil
        if s.tab=="find" then s.selected,s.quote=self.value,self.value.price else s.chosen=self.value end
        W.Note("")
    end)
    r.name=label(r,"",14,0,189,30)
    r.cost=label(r,"",200,0,124,30,nil,gold,"RIGHT")
    r.state=label(r,"",335,0,133,30,nil,green,"RIGHT")
    r:HookScript("OnEnter",function(self)
        local v=self.value
        if not v then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:AddLine(W.Display(v.name),1,.82,.2)
        if W.opt.showRank and v.rank then
            local _,name=W.RankOf(v.rank)
            GameTooltip:AddLine(name.."   /   "..W.Score(v.avg,v.votes),1,1,1)
            GameTooltip:AddLine("Reported by the Warlock's addon.",.8,.75,.65)
        end
        if W.opt.showNotes and v.note and v.note~="" then GameTooltip:AddLine(v.note,1,1,1,true) end
        GameTooltip:AddLine(v.place.."   -   "..W.Money(v.price),.8,.75,.65)
        GameTooltip:Show()
    end)
    r:HookScript("OnLeave",function() GameTooltip:Hide() end)
    ui.rows[i]=r
end
local empty=label(right,"",10,141,480,48,nil,dim,"CENTER")
line(right,11,251,478)
local summary=label(right,"",17,261,273,20,nil,white)
local help=label(right,"",17,282,283,20,"small",dim)
ui.main=button(right,"Request Summon",332,272,151,function()
    local s=W.S
    if s.tab=="find" then
        if s.ride then W.Cancel()
        elseif W.opt.confirm and s.selected and s.confirming~=s.selected then
            s.confirming=s.selected
            W.Note("Check the Warlock, location and price, then confirm.")
        else s.confirming=nil W.Request() end
    else W.Resolve(s.chosen,s.chosen and s.chosen.accepted and "F" or "A") end
end)
ui.decline=button(right,"Decline",227,272,99,function() W.Resolve(W.S.chosen,"N") end)


ui.star=button(right,"Favorite",278,32,94,function()
    local d=W.S.selected
    if not d then return end
    W.db.favs[d.key]=not W.db.favs[d.key] or nil
    if W.opt.favoritesOnly and not W.db.favs[d.key] then W.S.selected=nil end
    W.Draw()
end)
ui.block=button(right,"Block",378,32,100,function()
    local d=W.S.selected
    if not d then return end
    W.db.hidden[d.key]=true
    W.S.offers[d.key],W.S.selected=nil,nil
    W.Note("Warlock blocked. Manage blocks in Settings.")
end)
W.Controls={at=at,label=label,line=line,button=button,arrow=arrow,tip=tipFor,tab=tab,rgb=rgb,
    left=left,right=right,find=find,serve=serve,banner=banner,locate=locate,network=network,status=status}
local function set(e,text)
    if e:GetText()~=text then e:SetText(text) end
end
function W.Draw()
    if not f:IsShown() then return end
    local s=W.S
    if W.Screens and W.Screens() then return end
    local looking=s.tab=="find"
    find:SetShown(looking)
    serve:SetShown(not looking)
    locate:SetShown(looking)
    banner:SetShown(not looking)
    local public=s.scope=="PUBLIC"
    local now=GetTime()
    network:SetShown(true)
    local cooldown=math.max(0,math.ceil((s.asked or -12)+12-now))
    if public then
        local connected=W.Public.id()
        local total=#W.List()
        local result=total==1 and "1 Warlock found" or total.." Warlocks found"
        local caption=looking and (total>0 and result or (s.lookup and "Searching..." or "Connected")) or
            (s.live and "Online" or "Offline")
        network:SetText(connected and caption or (W.Public.joining and "Connecting..." or "Disconnected"))
        network:SetTextColor(rgb(connected and ((looking or s.live) and green or dim) or "ffac55"))
    else
        network:SetText(s.scope=="GUILD" and "Guild only" or (IsInRaid() and "Raid only" or "Party only"))
        network:SetTextColor(rgb(gold))
    end
    local reconnect=public and not W.Public.id()
    ui.refresh:SetShown(public and (looking or reconnect))
    ui.refresh:SetEnabled(not s.ride and not W.Public.joining and (reconnect or cooldown==0))
    ui.refresh:SetText(reconnect and "Reconnect" or (cooldown>0 and ("Refresh "..cooldown.."s") or "Refresh"))
    fare:SetShown(public)
    private:SetShown(not public)
    local list,sel
    if looking then
        set(ui.search,s.filter)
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
        prev:SetEnabled(s.offset>0)
        nextP:SetEnabled(s.offset+8<#places)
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
        if public and #places>0 then
            empty:SetText(s.lookup and "Waiting for Warlocks..." or
                (s.ride and "Your summon is in progress." or "Click Refresh to check for public summons."))
        end
        local ride=s.ride
        local d=ride or sel
        summary:SetText(d and (W.Display(d.name).."   -   "..W.Money(d.price)) or "Select a Warlock")
        help:SetText(ride and ((ride.accepted and "Accepted" or "Waiting").."  /  "..ride.place) or
            (public and (sel and ("Fare expires in "..math.ceil(math.max(0,sel.expires-now)).."s") or "Public minimum 1g.") or "Free private summons only."))
        ui.main:SetText(ride and "Cancel request" or (sel and s.confirming==sel and "Confirm summon" or "Request Summon"))
        if sel and W.opt.showRank and sel.rank and not ride then
            local _,name=W.RankOf(sel.rank)
            sub:SetText(name.."   /   "..W.Score(sel.avg,sel.votes))
        end
        ui.main:SetEnabled(d~=nil)
    else
        set(ui.price,s.price)
        local p=W.Here()
        local amount,n,isLock=W.Ready()
        here:SetText(p and p.name or "Unknown location")
        shards:SetText(amount or "?")
        crew:SetText(n.." / 2")
        shards:SetTextColor(rgb((amount or 0)>W.opt.lowShards and green or "ff8761"))
        crew:SetTextColor(rgb(n>=2 and green or "ff8761"))
        ui.share:SetText(public and (s.live and "Update fare" or "Go online") or (s.live and "Refresh" or "Share listing"))
        ui.share:SetEnabled(W.registered and (not public or W.Public.id()~=nil))
        ui.stop:SetEnabled(s.live~=nil)
        local remaining=s.live and math.max(0,math.ceil(s.live.expires-GetTime()))
        live:SetText(s.live and ("Listed for "..W.Money(s.live.price).."   /   "..string.format("%d:%02d",math.floor(remaining/60),remaining%60)) or (isLock and "Listing inactive" or "Warlock required"))
        list,sel=s.queue,s.chosen
        title:SetText("Summon queue")
        local waitingCrew=public and W.opt.crewOnly and not W.CrewPresent()
        sub:SetText(waitingCrew and "Waiting for saved assistants." or "Check both assistants are nearby.")
        if public and s.live and (InCombatLockdown() or #s.queue>=W.opt.cap or not W.Public.ready(s.live)) then
            network:SetText("Paused")
            network:SetTextColor(rgb("ffac55"))
            if InCombatLockdown() then sub:SetText("Offers resume after combat.")
            elseif #s.queue>=W.opt.cap then sub:SetText("Queue full. Finish or decline a request.")
            elseif not waitingCrew then sub:SetText("Check location, crew, AFK status and shards.") end
        end
        badge:SetText(#list.." / "..W.opt.cap)
        who:SetText("Player")
        wait:SetText("Status")
        empty:SetText("New requests will appear here.")
        summary:SetText(sel and W.Display(sel.name) or "Select a player")
        help:SetText(sel and sel.place or "Choose a request above.")
        ui.main:SetText(sel and sel.accepted and "Mark complete" or "Accept request")
        ui.main:SetEnabled(sel~=nil)
    end
    local manage=looking and sel and not s.ride
    ui.star:SetShown(not not manage)
    ui.block:SetShown(not not manage)
    if manage then
        local x=#list>5 and 214 or 278
        ui.star:ClearAllPoints() ui.block:ClearAllPoints()
        at(ui.star,right,x,32,94,22)
        at(ui.block,right,x+100,32,100,22)
        ui.star:SetText(W.db.favs[sel.key] and "Unfavorite" or "Favorite")
    end
    sub:SetWidth(manage and (#list>5 and 194 or 250) or 387)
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
            r.name:SetText((W.db.favs[v.key] and "* " or "")..W.Display(v.name))
            r.name:SetTextColor(rgb(looking and purple or white))
            r.cost:SetText(fareText(v.price))
            local ready=looking and v.wait==0 or v.accepted
            r.state:SetTextColor(rgb(ready and green or dim))
            r.state:SetText(looking and (ready and "Ready" or v.wait.." waiting") or (v.arrived and "Arrived" or (ready and "Accepted" or "Pending")))
        end
    end
    local tip=looking and "Choose a destination and a Warlock. Each shared listing lasts 3 minutes." or
        "Invite and summon manually. Sharing never casts a spell."
    if public then
        tip=looking and "Choose a Warlock. Trade the agreed fare in person after arrival." or
            "Respond to rider searches for "..W.opt.shift.." minutes. Summon and trade manually."
    end
    if not W.opt.tipsOn then tip="" end
    if s.note~="" then tip=s.note end
    if s.tradeLine then tip=s.tradeLine end
    if not W.registered then tip=W.registrationError or "Addon messages are unavailable." end
    status:SetText(tip)
end
