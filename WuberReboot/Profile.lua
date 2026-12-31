-- Wuber Reboot, 2026-12-31, GPL-3.0-only.
-- Adapted rating, history and daily rank credit from Wuber by Anita Lift.
local _,W=...
local defaults={
    ratings=true,shareRank=true,history=true,showRank=true,showNotes=true,privateNames=false,
    favoritesOnly=false,rememberSearch=false,sortWait=false,bookMaxGold=0,confirm=false,
    mapPins=true,offerPinsOnly=false,pinSize=100,minimap=true,minimapAngle=215,scale=100,locked=false,
    sound=true,clickSound=true,leadSound=true,soundMaster=false,driverSounds="All",notify=true,
    minShards=1,autoPause=true,awayGuard=true,lowShards=3,shift=15,cap=10,saveFare=true,alertWindow=false,
    tipsOn=true,onlyWhenOpened=false,tradeCheck=true,shareNotes=false,
    driverNote="",price="1g",search="",privacy=false,crew1="",crew2="",crewOnly=false,
}
W.defaults=defaults
local function newOptions()
    local t={}
    for k,v in pairs(defaults) do t[k]=v end
    return t
end
W.opt=newOptions()
local function now() return GetServerTime and GetServerTime() or time() end
local function day() return math.floor(now()/86400) end
function W.Init()
    if W.db then return end
    local db=type(WuberRebootDB)=="table" and WuberRebootDB or {}
    WuberRebootDB,W.db=db,db
    for _,k in ipairs({"prefs","places","rated","seen","trips","favs","hidden","medals","visited","drivers"}) do
        if type(db[k])~="table" then db[k]={} end
    end
    for _,k in ipairs({"rides","driven","rank","fares","spent","streak","best","different","unique","distinct"}) do
        local n=W.Num(db[k])
        if not n or n<0 or n>1e13 or n%1~=0 then db[k]=0 end
    end
    for k,v in pairs(defaults) do
        if type(db.prefs[k])~=type(v) then db.prefs[k]=v end
    end
    -- Discard invalid choices left by a damaged or older saved file.
    for k,choices in pairs(W.choices or {}) do
        local valid=false
        for _,choice in ipairs(choices) do if db.prefs[k]==choice then valid=true break end end
        if not valid then db.prefs[k]=defaults[k] end
    end
    W.opt=db.prefs
    if W.opt.saveFare and W.ValidPrice(W.ParseMoney(W.opt.price)) then W.S.price=W.opt.price end
    if W.opt.rememberSearch and W.opt.search~="" then W.Search(W.Clean(W.opt.search,48)) end
    if db.day~=day() then db.day,db.seen=day(),{} end
    if W.Minimap then W.Minimap() end
end
function W.Sound(id,driver)
    local o=W.opt
    if not (o.sound and SOUNDKIT and SOUNDKIT[id] and PlaySound) then return end
    if driver and (not o.leadSound or o.driverSounds=="None" or (o.driverSounds=="Hidden" and W.window:IsShown())) then return end
    PlaySound(SOUNDKIT[id],o.soundMaster and "Master" or "SFX")
end
function W.Alert(msg)
    W.Sound("READY_CHECK",true)
    if W.opt.notify and UIErrorsFrame and not W.window:IsShown() then
        UIErrorsFrame:AddMessage("Wuber Reboot   "..msg,1,.84,.32)
    end
    if W.opt.alertWindow and FlashClientIcon then pcall(FlashClientIcon) end
end
function W.Display(name)
    if W.opt.privateNames then return "Hidden" end
    return W.SplitName(name) or ""
end
function W.Average()
    local sum,n=0,0
    for _,v in ipairs(W.db.rated) do
        local s=W.Int(v)
        if s and s>=1 and s<=5 then sum,n=sum+s,n+1 end
    end
    return n>0 and math.floor(sum*10/n+.5) or 0,n
end
function W.Score(avg,n)
    return n>0 and string.format("%.1f / 5  (%d)",avg/10,n) or "Unrated"
end
function W.Card()
    local o=W.opt
    local avg,n=W.Average()
    local note=o.shareNotes and W.Clean(o.driverNote,32) or ""
    return o.shareRank and W.db.rank or 0,o.shareRank and avg or 0,o.shareRank and n or 0,note,
        o.shareRank and 1 or 0
end
function W.Matches(row)
    local here=W.Here()
    return here and here.name==row.place
end
-- Bind the success to the original ritual target even if the Warlock retargets.
function W.CastSent(unit,target,guid,spell)
    if W.Str(unit)~="player" or W.Num(spell)~=698 then return end
    W.S.cast={key=W.Key(W.Str(target) or W.UnitName("target")),guid=W.Str(guid),at=GetTime()}
end
function W.Cast(unit,guid,spell)
    if W.Str(unit)~="player" or W.Num(spell)~=698 then return end
    local pending=W.S.cast
    W.S.cast=nil
    local key=W.Key(W.UnitName("target"))
    if pending and GetTime()-pending.at<=60 then
        if pending.guid and pending.guid~=W.Str(guid) then return end
        key=pending.key
    end
    for _,v in ipairs(W.S.queue) do
        if v.accepted and v.key==key and W.Matches(v) then v.cast=true return end
    end
end
function W.Arrival()
    local r=W.S.ride
    if not r or r.expires<=GetTime() or not r.accepted or r.reported or not r.away or InCombatLockdown() then return end
    if r.retry and r.retry>GetTime() then return end
    if not W.Matches(r) then return end
    r.retry=GetTime()+5
    if W.Send("WHISPER",r.name,"L",r.id) then r.reported=true end
end
local function append(list,v,limit)
    table.insert(list,1,v)
    while #list>limit do table.remove(list) end
end
local function badge(key) W.db.medals[key]=true end
W.medals={"First Ride","5 Rides","10 Rides","25 Rides","50 Rides","100 Rides","Explorer","Globetrotter",
    "World Walker","First City","First Town","First Dungeon","Three in a Row","Week Streak","First Fare",
    "Five in a Shift","First Five Stars","Pathfinder","Ten Riders","Loyal","Rush Hour","Night Owl","Weekend Warrior"}
local function streak(db)
    local d=day()
    if db.lastDay~=d then
        db.streak=db.lastDay==d-1 and db.streak+1 or 1
        db.lastDay=d
        db.best=math.max(db.best,db.streak)
    end
    if db.best>=3 then badge("Three in a Row") end
    if db.best>=7 then badge("Week Streak") end
    if (d+4)%7==0 and db.streak>=2 then badge("Weekend Warrior") end
    if now()%86400<18000 then badge("Night Owl") end
end
local function history(row,role)
    if not W.opt.history then return end
    local entry={at=now(),role=role,place=row.place,price=row.price,name=W.opt.privacy and "" or row.name}
    append(W.db.trips,entry,100)
    return entry
end
function W.Finished(row,driver)
    local db,s=W.db,W.S
    if driver then
        history(row,"Summoned")
        db.driven=db.driven+1
        db.fares=db.fares+row.price
        if row.price>0 then
            badge("First Fare")
            s.shiftCount=(s.shiftCount or 0)+1
            if s.shiftCount>=5 then badge("Five in a Shift") end
            s.rush=s.rush or {}
            append(s.rush,GetTime(),3)
            if #s.rush==3 and GetTime()-s.rush[3]<=1200 then badge("Rush Hour") end
            if not db.visited[row.place] then db.visited[row.place]=true db.distinct=db.distinct+1 end
            if db.distinct>=5 then badge("Pathfinder") end
        end
        if db.day~=day() then db.day,db.seen=day(),{} end
        if row.cast and row.arrived and not db.seen[row.key] then
            db.seen[row.key]=true
            db.rank=db.rank+1
            local count=0
            for _ in pairs(db.seen) do count=count+1 end
            if count>=10 then badge("Ten Riders") end
        end
        s.completedRides=s.completedRides or {}
        s.completedRides[row.key..":"..row.id]={name=row.name,expires=GetTime()+180}
    else
        db.rides=db.rides+1
        db.spent=db.spent+row.price
        streak(db)
        if not db.places[row.place] then db.places[row.place]=true db.different=db.different+1 end
        badge("First Ride")
        for _,n in ipairs({5,10,25,50,100}) do if db.rides>=n then badge(n.." Rides") end end
        for i,n in ipairs({5,10,20}) do if db.different>=n then badge(W.medals[6+i]) end end
        local kind=W.ByName[row.place].kind
        if kind=="city" then badge("First City") elseif kind=="town" then badge("First Town")
        elseif kind=="dungeon" then badge("First Dungeon") end
        local trip=history(row,"Rode")
        local loyal=0
        for _,v in ipairs(db.trips) do if v.role=="Rode" and v.name==row.name then loyal=loyal+1 end end
        if loyal>=5 then badge("Loyal") end
        if W.opt.ratings then
            s.review={name=row.name,id=row.id,place=row.place,trip=trip,expires=GetTime()+180}
            if not InCombatLockdown() then W.window:Show() end
        end
    end
end
function W.Rate(stars)
    local r=W.S.review
    if not r then return end
    if stars then
        if r.expires<=GetTime() or not W.Int(stars) or stars<1 or stars>5 then return end
        if not W.Send("WHISPER",r.name,"T",r.id,stars) then r.error=W.S.note W.Draw() return end
        if r.trip then r.trip.stars=stars end
    end
    W.S.review=nil
    W.Note(stars and "Rating sent. Thank you!" or "Rating skipped.")
end
function W.Feedback(kind,f,key,from)
    local s=W.S
    if kind=="L" and #f==1 then
        for _,v in ipairs(s.queue) do
            if v.accepted and v.id==f[1] and v.name==from and v.expires>GetTime() then
                v.arrived=true
                W.Note("Rider reported arrival. Check the trade before marking complete.")
                return
            end
        end
    elseif kind=="T" and #f==2 then
        local id=key..":"..f[1]
        local row=s.completedRides and s.completedRides[id]
        local stars=W.Int(f[2])
        if not row or row.name~=from or row.expires<=GetTime() or not stars or stars<1 or stars>5 then return end
        s.completedRides[id]=nil
        append(W.db.rated,stars,500)
        if stars==5 then badge("First Five Stars") end
        W.Draw()
    end
end
function W.ProfileTick(t)
    local s=W.S
    W.Arrival()
    if s.review and s.review.expires<=t then s.review=nil W.Draw() end
    for k,v in pairs(s.completedRides or {}) do if v.expires<=t then s.completedRides[k]=nil end end
end
