-- Wuber Reboot, 2026-12-31. GPL-3.0-only.
-- This client never joins a channel. Every send originates in a player action.
local _, W = ...
W.PREFIX = "WRB_TEST1"
W.MIN_PRICE = 10000
local TTL, WAIT, MAX = 180, 180, 10
local byName = {}
for _, p in ipairs(W.PLACES) do byName[p.name] = p end
W.ByName = byName
function W.ValidPrice(n)
    return W.Int(n) ~= nil and type(n) == "number" and n >= W.MIN_PRICE and n <= 99999999
end
-- Public pricing is exercised in the offline demo. The live protocol is strictly free.
local function eligible(n)
    if W.S.demo then return W.ValidPrice(n) end
    return n==0
end
local function fresh(demo)
    return {demo=demo, offers={}, queue={}, scope="PARTY", filter="", tab="find",
        note="", price="1g", seen={}, offset=0, first=0, tokens=5, last=GetTime()}
end
W.S = fresh(false)
function W.Note(text)
    W.S.note=text or ""
    if W.Draw then W.Draw() end
end
local function fail(s) W.Note(s) return false end
local function group()
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
end
function W.Scope()
    if W.S.scope=="GUILD" then return "GUILD" end
    return W.S.demo and "PARTY" or group()
end
local function peer(name,scope)
    local k=W.Key(name)
    if not k then return false end
    if scope=="GUILD" then
        if not IsInGuild() or not GetNumGuildMembers or not GetGuildRosterInfo then return false end
        for i=1,(W.Num(GetNumGuildMembers()) or 0) do
            if W.Key(GetGuildRosterInfo(i))==k then return true end
        end
    elseif scope==group() then
        local token=scope=="RAID" and "raid" or "party"
        for i=1,GetNumGroupMembers() do
            if W.Key(W.UnitName(token..i))==k then return true end
        end
    end
    return false
end
function W.Here()
    if W.S.demo then return byName["Blackrock Mountain"] end
    local name,p=W.DestHere()
    return p or byName[name]
end
function W.Ready()
    if W.S.demo then return 18,2,true end
    local _,class=UnitClass("player")
    return W.Shards(), math.max(0,GetNumGroupMembers()-1), W.Str(class)=="WARLOCK"
end
local function send(route,target,kind,...)
    local s=W.S
    if s.demo then return true end
    if not W.registered or not route or InCombatLockdown() then
        return fail("Cannot send now. Check your group and leave combat.")
    end
    local t=GetTime()
    s.tokens=math.min(5,s.tokens+math.max(0,t-s.last))
    s.last=t
    if s.tokens<1 then return fail("Please wait a moment, then try again.") end
    s.tokens=s.tokens-1
    local text=W.Encode(kind,...)
    local ok,result,detail=pcall(C_ChatInfo.SendAddonMessage,W.PREFIX,text,route,target)
    if detail~=nil then result=detail end
    if not ok or result==false or (type(result)=="number" and result~=0) then
        return fail("Message not sent. Check your group and try again.")
    end
    return true
end

-- Keep the price stamp the player actually saw. A new quote requires a new selection.
function W.List(place)
    local list={}
    for _,d in pairs(W.S.offers) do
        if (not place or place==d.place) and d.expires>GetTime() and eligible(d.price) then
            list[#list+1]=d
        end
    end
    table.sort(list,function(a,b)
        if a.price~=b.price then return a.price<b.price end
        if a.wait~=b.wait then return a.wait<b.wait end
        return a.key<b.key
    end)
    return list
end
function W.Destinations()
    local s=W.S
    local counts={}
    for _,d in ipairs(W.List()) do counts[d.place]=(counts[d.place] or 0)+1 end
    local list={}
    if s.filter:match("%S") then
        list=W.SearchPlaces(s.filter,200)
    else
        for _,p in ipairs(W.PLACES) do
            if W.PlaceUsable(p) then list[#list+1]=p end
        end
        table.sort(list,function(a,b)
            local x,y=counts[a.name] or 0,counts[b.name] or 0
            if x~=y then return x>y end
            return a.name<b.name
        end)
    end
    return list,counts
end
function W.Select(name)
    local s=W.S
    s.place,s.selected,s.first,s.note=name,nil,0,""
    if W.Draw then W.Draw() end
end
function W.Search(text)
    local s=W.S
    s.filter,s.offset=text,0
    local places=W.Destinations()
    W.Select(places[1] and places[1].name)
end
function W.Share(text)
    local s=W.S
    local price=0
    if s.demo then
        price=W.ParseMoney(text)
        if not W.ValidPrice(price) then return fail("Minimum 1g. Enter a price such as 1g 25s.") end
    end
    local p=W.Here()
    if not p or not byName[p.name] or not W.PlaceUsable(p) then return fail("Move to a known summon location.") end
    local shards,n,warlock=W.Ready()
    if not warlock then return fail("Only Warlocks can offer a summon.") end
    if n<2 then return fail("Group with two assistants first.") end
    if not shards or shards<1 then return fail("You need a Soul Shard.") end
    if not s.demo and IsPlayerSpell and not W.Plain(IsPlayerSpell(698)) then return fail("Learn Ritual of Summoning first.") end
    local scope=W.Scope()
    if scope=="GUILD" and not s.demo and not IsInGuild() then return fail("Join a guild or switch to Group.") end
    if s.live and (scope~=s.live.scope or p.name~=s.live.place) then return fail("Stop the old listing before changing location.") end
    if s.sent and GetTime()-s.sent<5 then return fail("Wait five seconds before sharing again.") end
    local id=W.NewRideId()
    if not send(scope,nil,"D",id,p.name,price,#s.queue) then return false end
    s.sent=GetTime()
    s.live={id=id,place=p.name,price=price,scope=scope,expires=s.sent+TTL}
    W.Note("Shared for 3 minutes. Refresh to update your queue.")
    return true
end
function W.Stop()
    local s=W.S
    if not s.live then return false end
    local d=s.live
    s.live=nil
    if d.scope==W.Scope() and send(d.scope,nil,"X",d.id) then
        W.Note("Listing closed. Existing requests stay in your queue.")
    else W.Note("Stopped locally. Other clients will expire the listing.") end
    return true
end
function W.Request()
    local s=W.S
    if s.ride then return fail("Finish or cancel your current request first.") end
    local d=s.selected
    if not d or s.offers[d.key]~=d or d.place~=s.place or d.expires<=GetTime()
        or d.price~=s.quote or not eligible(d.price) then return fail("Choose a current listing first.") end
    if not s.demo and (d.scope~=W.Scope() or not peer(d.name,d.scope)) then
        return fail("That Warlock is no longer in your group or guild.")
    end
    local id=W.NewRideId()
    if not send("WHISPER",d.name,"R",d.id,id,d.price,d.place) then return false end
    s.ride={id=id,key=d.key,name=d.name,price=d.price,place=d.place,
        expires=GetTime()+WAIT,accepted=s.demo}
    W.Note(s.demo and "Demo request accepted. No messages sent." or "Request sent. Waiting for the Warlock.")
    return true
end
function W.Cancel()
    local s=W.S
    local r=s.ride
    if not r then return end
    if not send("WHISPER",r.name,"C",r.id) then return end
    s.ride=nil
    W.Note("Request cancelled.")
end
function W.Resolve(row,kind)
    local s=W.S
    if not row then return end
    for i,v in ipairs(s.queue) do
        if v==row then
            if not send("WHISPER",v.name,kind,v.id) then return end
            if kind=="A" then
                v.accepted=true
                v.expires=GetTime()+600
                W.Note("Accepted. Group up and cast Ritual of Summoning by hand.")
            else
                table.remove(s.queue,i)
                s.chosen=nil
                if kind=="F" then s.completed=(s.completed or 0)+1 end
                W.Note(kind=="F" and "Marked complete." or "Request declined.")
            end
            return true
        end
    end
end
local function validID(id) return id and #id==6 and id:match("^%a+$") end
local function forget(k)
    local s=W.S
    s.offers[k]=nil
    if s.selected and s.selected.key==k then
        s.selected=nil
        s.note="Listing changed. Review the new offer."
    end
end
function W.Receive(prefix,text,route,from)
    local s=W.S
    if s.demo or not s.listening or W.Str(prefix)~=W.PREFIX then return end
    from=W.Str(from)
    route=W.Str(route)
    if not from or #from>120 or from:find("[|~%c]") or not route then return end
    local key=W.Key(from)
    if not key or key==W.Key(W.UnitName("player")) then return end
    local kind,_,f=W.Decode(text)
    if not kind or not validID(f[1]) then return end
    local now=GetTime()
    if kind=="D" or kind=="X" then
        if route~=W.Scope() or not peer(from,route) then return end
        local prev=s.offers[key]
        if kind=="X" then
            if not prev or prev.id~=f[1] then return end
            forget(key)
        else
            local place=byName[f[2]]
            local price,wait=W.Int(f[3]),W.Int(f[4])
            if #f~=4 or not place or not W.PlaceUsable(place) or not eligible(price) or not wait or wait>MAX then return end
            if prev and prev.id==f[1] then return end
            if not prev and #W.List()>=100 then return end
            forget(key)
            s.offers[key]={key=key,name=from,place=place.name,id=f[1],price=price,wait=wait,scope=route,expires=now+TTL}
            if not s.place and s.filter=="" then s.place=place.name end
        end
    elseif route~="WHISPER" then return
    elseif kind=="R" then
        local d=s.live
        if not d or #f~=4 or d.id~=f[1] or not validID(f[2]) or d.expires<=now or not eligible(d.price)
            or W.Int(f[3])~=d.price or f[4]~=d.place or #s.queue>=MAX or d.scope~=W.Scope()
            or not peer(from,d.scope) or s.seen[key..":"..f[2]] then return end
        local here=W.Here()
        if not here or here.name~=d.place then return end
        for _,v in ipairs(s.queue) do if v.key==key then return end end
        s.seen[key..":"..f[2]]=now+WAIT
        s.queue[#s.queue+1]={name=from,key=key,id=f[2],price=d.price,place=d.place,expires=now+WAIT}
        s.note="New request from "..W.SplitName(from).."."
    elseif kind=="C" and #f==1 then
        for i,v in ipairs(s.queue) do
            if v.key==key and v.id==f[1] then
                table.remove(s.queue,i)
                if s.chosen==v then s.chosen=nil end
                s.note="A rider cancelled."
                break
            end
        end
    else
        local r=s.ride
        if not r or r.key~=key or #f~=1 or r.id~=f[1] or r.expires<=now then return end
        if kind=="A" and not r.accepted then
            r.accepted,r.expires=true,now+600
            s.note=s.scope=="GUILD" and "Accepted. Group up with the Warlock and wait for the ritual."
                or "Accepted. Wait for the Warlock to summon you."
        elseif kind=="N" or kind=="F" then
            s.ride=nil
            s.note=kind=="N" and "Request declined." or "Marked complete."
        else return end
    end
    W.Draw()
end
function W.Tick()
    local s,t=W.S,GetTime()
    if s.demo then
        if s.live then
            if s.live.expires<=t then s.live=nil s.note="Demo listing expired." end
            if s.tab=="serve" then W.Draw() end
        end
        return
    end
    local changed=false
    for k,d in pairs(s.offers) do
        if d.expires<=t or d.scope~=W.Scope() then forget(k) changed=true end
    end
    if s.live and (s.live.expires<=t or s.live.scope~=W.Scope()) then
        s.live=nil
        s.note="Listing expired. Share again when ready."
        changed=true
    end
    for k,untilTime in pairs(s.seen) do if untilTime<=t then s.seen[k]=nil end end
    for i=#s.queue,1,-1 do
        if s.queue[i].expires<=t then
            if s.chosen==s.queue[i] then s.chosen=nil end
            table.remove(s.queue,i)
            changed=true
        end
    end
    if s.ride and s.ride.expires<=t then s.ride=nil s.note="Request expired." changed=true end
    if changed or (s.live and s.tab=="serve") then W.Draw() end
end
function W.ChangeScope()
    local s=W.S
    if s.live or s.ride or #s.queue>0 then return fail("Close your listing and finish requests before switching.") end
    s.scope=s.scope=="GUILD" and "PARTY" or "GUILD"
    s.offers,s.selected,s.place,s.note={},nil,nil,""
    if s.filter~="" then W.Search(s.filter) else W.Draw() end
end

-- Explicit, isolated preview. No real session state or contacts are mixed into it.
function W.Mode(demo)
    local old=W.S
    if old.demo==demo then return true end
    if not old.demo and (old.live or old.ride or #old.queue>0) then
        return fail("Finish your active listings and requests first.")
    end
    W.S=fresh(demo)
    local s=W.S
    if demo then
        local function add(name,price,wait,place)
            local k=W.Key(name)
            s.offers[k]={name=name,key=k,price=price,wait=wait,place=place,id="DemoID",expires=math.huge}
        end
        add("Ashveil",10000,0,"Blackrock Mountain")
        add("Nyxen",15000,2,"Blackrock Mountain")
        add("Voidroot",12500,1,"Blackrock Mountain")
        add("Emberfell",20000,0,"Blackrock Mountain")
        add("Fenwick",10000,0,"Booty Bay")
        add("Morrow",12500,1,"Dire Maul")
        add("Rosemere",10000,0,"Gadgetzan")
        add("Vale",11000,0,"Ratchet")
        s.place="Blackrock Mountain"
        s.selected=s.offers.ashveil
        s.quote=s.selected.price
        for i,name in ipairs({"Thornwick","Mistleaf","Brunna"}) do
            s.queue[i]={name=name,price=10000,place=s.place,id="DemoID",accepted=i==1,expires=math.huge}
        end
        s.chosen=s.queue[1]
    end
    return true
end
