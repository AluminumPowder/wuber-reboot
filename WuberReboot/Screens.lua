-- Wuber Reboot 1.0.1, GPL-3.0-only.
local _,W=...
local c,f,u=W.Controls,W.window,W.ui
local at,label,line,button,arrow=c.at,c.label,c.line,c.button,c.arrow
local gold,dim,green="ffd100","c6bca4","65e67a"
u.profile=c.tab("profile","Profile",262,100,3)
u.history=c.tab("history","Trips",363,94,4)
u.medals=c.tab("medals","Medals",458,102,5)
u.settings=c.tab("settings","Settings",561,117,6)
local tabs={"find","serve","profile","history","medals","settings"}
local function panel(parent,x,y,w,h)
    return at(CreateFrame("Frame",nil,parent,"InsetFrameTemplate"),parent,x,y,w,h)
end
local function layer()
    local frame=at(CreateFrame("Frame",nil,f),f,0,0,776,420)
    frame:Hide()
    return frame
end
local function heading(p,name)
    return label(p,name,73,29,660,31,"large",gold)
end
local function toggle(p,text,x,y,w,fn)
    local b=at(CreateFrame("CheckButton",nil,p,"UICheckButtonTemplate"),p,x,y,24,24)
    b.caption=label(b,text,25,0,w-25,24,nil,gold)
    b:SetHitRectInsets(0,24-w,0,0)
    b:SetScript("OnClick",fn)
    return b
end
function W.Minimap()
    if not Minimap then return end
    if not u.mini then
        local b=CreateFrame("Button","WuberRebootMini",Minimap)
        b:SetSize(32,32)
        b:SetFrameStrata("MEDIUM")
        b:SetFrameLevel(Minimap:GetFrameLevel()+6)
        b:SetNormalTexture("Interface\\AddOns\\WuberReboot\\Art\\Gate")
        b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight","ADD")
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnClick",function(_,key) SlashCmdList.WUBERREBOOT(key=="RightButton" and "settings" or "") end)
        c.tip(b,"Wuber Reboot","Click to open. Right-click for settings.")
        u.mini=b
    end
    local r=Minimap:GetWidth()/2
    local a=math.rad(W.opt.minimapAngle)
    u.mini:ClearAllPoints()
    u.mini:SetPoint("CENTER",Minimap,"CENTER",math.cos(a)*r,math.sin(a)*r)
    u.mini:SetShown(W.opt.minimap)
end

local profile=layer()
heading(profile,"Your profile")
local bio=panel(profile,9,66,316,317)
local log=panel(profile,330,66,436,317)
local character=label(bio,"",17,12,278,31,"large","c79cff")
local title=label(bio,"",17,45,284,22,nil,gold)
line(bio,14,78,288)
local rank=label(bio,"",17,87,284,25,nil,green)
local progress=label(bio,"",17,114,284,24,nil,dim)
local score=label(bio,"",17,144,284,24,nil,gold)
line(bio,14,181,288)
label(bio,"Rider tier",17,190,281,25,nil,gold)
local tier=label(bio,"",17,218,284,25,"large")
local nextTier=label(bio,"",17,249,284,29,nil,dim)
local totals={}
for i,k in ipairs({"Trips taken","Summons completed","Agreed fares as rider","Agreed fares as Warlock",
    "Destinations visited","Best daily streak","Summons this shift","Medals earned"}) do
    local y=15+(i-1)*36
    label(log,k,18,y,222,26,nil,dim)
    totals[i]=label(log,"",236,y,181,26,nil,gold,"RIGHT")
    if i%2==0 and i<8 then line(log,16,y+31,404) end
end
local function drawProfile()
    local db=W.db
    character:SetText(W.Display(W.UnitName("player")))
    local i,name,n=W.RankOf(db.rank)
    title:SetText(name.."   /   Rank "..i.." of "..#W.RANKS)
    rank:SetText(db.rank.." credited summons")
    progress:SetText(n and (n-db.rank).." until "..W.RANKS[i+1].title or "Highest rank")
    score:SetText("Ratings     "..W.Score(W.Average()))
    local t=W.Tier()
    tier:SetText(W.TierName(t))
    local step=W.TIERS[t+1]
    nextTier:SetText(step and (step.at-db.rides).." rides until "..step.name or "Highest rider tier")
    local nmedals=0
    for _,k in ipairs(W.medals) do if db.medals[k] then nmedals=nmedals+1 end end
    local values={db.rides,db.driven,W.Money(db.spent),W.Money(db.fares),db.different,
        db.best.." days",W.S.shiftCount or 0,nmedals.." / "..#W.medals}
    for j,v in ipairs(values) do totals[j]:SetText(v) end
    return "Rank counts each rider once per UTC day. Totals show agreed fares."
end

local listing=layer()
local listTitle=heading(listing,"Recent trips")
local list=panel(listing,9,66,757,317)
local rows,offset={},0
local function move(delta)
    offset=math.max(0,offset+delta)
    W.Draw()
end
local prev=arrow(list,670,279,true,function() move(-8) end)
local nextPage=arrow(list,703,279,false,function() move(8) end)
local pages=label(list,"",17,279,284,26,"small",dim)
local blank=label(list,"",18,118,720,38,nil,dim,"CENTER")
list:EnableMouseWheel(true)
list:SetScript("OnMouseWheel",function(_,d) move(-d) end)
for i=1,8 do
    local y=12+(i-1)*33
    rows[i]={label(list,"",18,y,217,25,nil,gold),label(list,"",237,y,215,25),
        label(list,"",456,y,131,25,nil,dim),label(list,"",590,y,145,25,nil,green,"RIGHT")}
end
line(list,13,275,731)
local function drawList(medals)
    local items=medals and W.medals or W.db.trips
    listTitle:SetText(medals and "Medals" or "Recent trips")
    offset=math.min(offset,math.max(0,#items-8))
    blank:SetText(#items==0 and "Completed trips will appear here." or "")
    prev:SetEnabled(offset>0)
    nextPage:SetEnabled(offset+8<#items)
    pages:SetText(#items==0 and "" or (offset+1).." - "..math.min(#items,offset+8).." of "..#items)
    for i,row in ipairs(rows) do
        local v=items[offset+i]
        local values={}
        if v and medals then values={v,"","",W.db.medals[v] and "Earned" or "Locked"}
        elseif v then
            local person=v.name~="" and W.Display(v.name) or "Player"
            values={v.place,person,v.role.."  "..W.Money(v.price),v.stars and v.stars.." / 5" or (date and date("%b %d  %H:%M",v.at) or "")}
        end
        for j,t in ipairs(row) do t:SetText(values[j] or "") end
    end
    return medals and "Earn medals by riding and summoning." or (W.opt.history and "Your last 100 completed trips." or "Trip history is off. Enable it in Settings > Privacy.")
end

local options=layer()
heading(options,"Settings")
local rail=panel(options,9,66,208,317)
local controls=panel(options,222,66,544,317)
local data={
    {"Riding",{"ratings","Ask for stars after a summon"},{"confirm","Confirm before booking"},
        {"sortWait","Sort by shortest queue first"},{"favoritesOnly","Show favorites only"},
        {"showRank","Show rank and ratings"},{"showNotes","Show Warlock notes"},
        {"rememberSearch","Remember last search"},{"bookMaxGold","Maximum fare in gold",{0,1,2,3,5,10,20,50,100}}},
    {"Summoning",{"saveFare","Remember fare"},{"shift","Online time in minutes",{5,10,15,30,60}},
        {"cap","Queue limit",{1,2,3,4,5,6,7,8,9,10}},{"awayGuard","Pause offers while away"},
        {"autoPause","Pause below shard reserve"},{"minShards","Shard reserve",{1,2,3,5,10,15,20}},
        {"lowShards","Low shard warning",{0,1,2,3,5,10,15,20}},{"tradeCheck","Check trade amount"}},
    {"Map & layout",{"mapPins","World Map pins"},{"offerPinsOnly","Only active and selected pins"},
        {"pinSize","Pin size (%)",{75,85,100,115,125,150}},{"minimap","Minimap button"},
        {"minimapAngle","Minimap position",{0,45,90,135,180,215,225,270,315}},
        {"locked","Lock window"},{"scale","Window scale (%)",{75,85,90,100,110,125,150}},
        {"tipsOn","Show tips"}},
    {"Alerts",{"sound","Enable sounds"},{"clickSound","Button sounds"},{"soundMaster","Use master sound channel"},
        {"leadSound","New request sound"},{"driverSounds","Request sounds",{"All","Hidden","None"}},
        {"notify","Show new request when closed"},{"alertWindow","Flash game window for a request"}},
    {"Privacy",{"history","Keep recent trips"},{"privacy","Omit names from new history"},
        {"privateNames","Hide player names on screen"},{"shareRank","Share title and rating with riders"},
        {"onlyWhenOpened","Only answer lookups with the window open"},{"shareNotes","Share note with riders"}},
    {"Players"},
    {"Crew",{"crewOnly","Require both saved assistants for public offers"}}
}
local section=1
u.options,u.sections={},{}
W.choices={}
local function setValue(k,v)
    W.opt[k]=v
    if k=="rememberSearch" and not v then W.opt.search="" end
    if k=="saveFare" and not v then W.opt.price="1g" end
    if k=="privateNames" then W.S.note="" GameTooltip:Hide() end
    if k=="scale" then f:SetScale(math.min(v/100,(UIParent:GetWidth()-24)/776,(UIParent:GetHeight()-56)/420)) end
    if k=="minimap" or k=="minimapAngle" then W.Minimap() end
    if k=="mapPins" or k=="pinSize" or k=="offerPinsOnly" then W.PaintPins() end
    if k=="tradeCheck" and not v then W.S.tradeLine=nil end
    W.S.selected,W.S.confirming=nil,nil
    W.Draw()
end
for i,group in ipairs(data) do
    local n=i
    u.sections[i]=button(rail,group[1],13,15+(i-1)*36,182,function() section=n W.Draw() end)
    for j=2,#group do
        local def=group[j]
        local k,text,vals=unpack(def)
        local y=12+(j-2)*37
        local row=at(CreateFrame("Frame",nil,controls),controls,14,y,516,30)
        local o={row=row,section=i}
        u.options[k]=o
        if vals then
            W.choices[k]=vals
            label(row,text,6,0,333,27,nil,gold)
            local function cycle(dir)
                local idx=1
                for h,val in ipairs(vals) do if val==W.opt[k] then idx=h end end
                setValue(k,vals[(idx-1+dir)%#vals+1])
            end
            o.prev=arrow(row,359,0,true,function() cycle(-1) end)
            o.value=label(row,"",388,0,89,27,nil,nil,"CENTER")
            o.next=arrow(row,481,0,false,function() cycle(1) end)
        else
            o.toggle=toggle(row,text,0,1,491,function() setValue(k,not W.opt[k]) end)
        end
    end
end
local note=at(CreateFrame("EditBox",nil,controls,"InputBoxTemplate"),controls,26,242,489,22)
note:SetAutoFocus(false)
note:SetMaxLetters(32)
note:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
note:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
note:HookScript("OnTextChanged",function(self,user) if user then W.opt.driverNote=W.Clean(self:GetText(),32) end end)
u.note=note
local noteHelp=label(controls,"Warlock note   /   32 characters",23,268,493,25,"small",dim)
local actions={}
local confirm
for i,v in ipairs({{"favs","Clear favorites"},{"hidden","Unblock all"},{"trips","Clear trip history"},{"prefs","Reset settings"},{"pos","Center window"}}) do
    local k=v[1]
    actions[i]=button(controls,v[2],21,18+(i-1)*42,225,function()
        if confirm~=k then confirm=k W.Draw() return end
        confirm=nil
        if k=="prefs" then
            for key,val in pairs(W.defaults) do W.opt[key]=val end
            if not W.S.live then W.S.price="1g" end
            W.S.filter,W.S.pinned,W.S.offset="",nil,0
            setValue("scale",100) W.Minimap() W.PaintPins()
        elseif k=="pos" then
            f:ClearAllPoints() f:SetPoint("CENTER",UIParent,"CENTER",0,0)
        else W.db[k]={} end
        W.Draw()
    end)
    actions[i].action=k
    actions[i].desc=v[2]
end
local info=label(controls,"",21,235,498,32,nil,dim)
local crewPanel=at(CreateFrame("Frame",nil,controls),controls,14,58,514,243)
local crewMessage=label(crewPanel,"",6,183,498,28,nil,dim)
local crewNames={}
u.saveCrew={}
for i=1,2 do
    local slot=i
    local y=12+(i-1)*49
    crewNames[i]=label(crewPanel,"",6,y,231,27,nil,gold)
    u.saveCrew[i]=button(crewPanel,"Save target",249,y,142,function()
        crewMessage:SetText(W.SaveAssistant(slot))
        W.Draw()
    end)
    button(crewPanel,"Clear",398,y,99,function()
        W.opt["crew"..slot]=""
        crewMessage:SetText("Assistant cleared.")
        W.Draw()
    end)
end
line(crewPanel,6,110,491)
local groupStatus=label(crewPanel,"",6,116,498,28,nil,gold)
label(crewPanel,"Target a party or raid member, then choose Save target.",6,147,498,28,nil,dim)
local function drawSettings()
    crewPanel:SetShown(section==7)
    if section==7 then
        for i,t in ipairs(crewNames) do
            local name=W.opt["crew"..i]
            t:SetText(i..".   "..(name=="" and "No assistant" or W.Display(name)))
        end
        groupStatus:SetText(W.CrewPresent() and "Both assistants are grouped. Check their range." or "Both assistants must be grouped, alive and online.")
    else crewMessage:SetText("") end
    for i,b in ipairs(u.sections) do b:SetEnabled(section~=i) end
    for k,o in pairs(u.options) do
        o.row:SetShown(section==o.section)
        if o.toggle then o.toggle:SetChecked(W.opt[k])
        else o.value:SetText(k=="bookMaxGold" and W.opt[k]==0 and "No limit" or tostring(W.opt[k])) end
    end
    note:SetShown(section==5)
    noteHelp:SetShown(section==5)
    if section==5 and not note:HasFocus() then note:SetText(W.opt.driverNote) end
    if section~=6 then confirm=nil end
    for _,b in ipairs(actions) do
        b:SetShown(section==6)
        b:SetText(confirm==b.action and "Click again to confirm" or b.desc)
    end
    local a,b=0,0
    for _ in pairs(W.db.favs) do a=a+1 end
    for _ in pairs(W.db.hidden) do b=b+1 end
    info:SetShown(section==6)
    info:SetText(a.." favorites     /     "..b.." blocked players")
    return "Settings are saved for this character."
end

local review=layer()
local prompt=panel(review,91,74,594,264)
local question=label(prompt,"",12,28,570,37,"large",gold,"CENTER")
local location=label(prompt,"",12,70,570,26,nil,dim,"CENTER")
label(prompt,"Choose a score only after you arrive.",12,108,570,25,nil,nil,"CENTER")
u.stars={}
for i=1,5 do
    local stars=i
    u.stars[i]=button(prompt,i..(i==1 and " star" or " stars"),39+(i-1)*105,153,96,function() W.Rate(stars) end)
end
u.skip=button(prompt,"Skip",247,205,100,function() W.Rate(nil) end)
local function drawReview()
    local r=W.S.review
    question:SetText("Rate your summon with "..W.Display(r.name))
    location:SetText(r.place)
    return r.error or "Only this Warlock receives your rating."
end
function W.Screens()
    local s=W.S
    local tab=s.tab
    local popup=s.review~=nil
    local extra=popup or (tab~="find" and tab~="serve")
    if u.lastTab~=tab then
        confirm=nil
        offset=0
        for _,key in ipairs(tabs) do
            if key==tab then PanelTemplates_SelectTab(u[key]) else PanelTemplates_DeselectTab(u[key]) end
        end
        u.lastTab=tab
    end
    for _,key in ipairs(tabs) do u[key]:SetShown(not popup) end
    profile:SetShown(not popup and tab=="profile")
    options:SetShown(not popup and tab=="settings")
    listing:SetShown(not popup and (tab=="history" or tab=="medals"))
    review:SetShown(popup)
    c.left:SetShown(not extra)
    c.right:SetShown(not extra)
    if not extra then return false end
    c.locate:Hide() c.banner:Hide() c.network:Hide() u.refresh:Hide()
    local tip
    if popup then tip=drawReview()
    elseif tab=="profile" then tip=drawProfile()
    elseif tab=="settings" then tip=drawSettings()
    else tip=drawList(tab=="medals") end
    c.status:SetText(tip)
    return true
end
