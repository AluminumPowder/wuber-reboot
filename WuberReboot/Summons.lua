-- Wuber Reboot, 2026-12-31. GPL-3.0-only.
-- Public discovery is opt-in. Group and guild sessions remain free.
local _, W = ...
W.PREFIX = "WRB_SUMMON1"
W.MIN_PRICE = 10000
local TTL, WAIT, MAX = 180, 180, 10
local byName = {}
for _, p in ipairs(W.PLACES) do byName[p.name] = p end
W.ByName = byName
function W.ValidPrice(n)
    return W.Int(n) ~= nil and type(n) == "number" and n >= W.MIN_PRICE and n <= 99999999
end
local function eligible(n)
    if W.S.scope=="PUBLIC" then return W.ValidPrice(n) end
    return n==0
end
local function fresh()
    return {offers={}, queue={}, scope="PARTY", filter="", tab="find",
        note="", price="1g", seen={}, offset=0, first=0, tokens=5, last=GetTime()}
end
W.S = fresh()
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
    if W.S.scope=="PUBLIC" then return "PUBLIC" end
    return group()
end
local function peer(name,scope,assist)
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
            local unit=token..i
            if W.Key(W.UnitName(unit))==k then return not assist or (W.Online(unit) and not W.Dead(unit)) end
        end
    end
    return false
end
function W.Here()
    local name,p=W.DestHere()
    return p or byName[name]
end
function W.CrewPresent()
    local a,b=W.opt.crew1,W.opt.crew2
    local scope=group()
    return scope and a~="" and b~="" and W.Key(a)~=W.Key(b) and peer(a,scope,true) and peer(b,scope,true)
end
function W.SaveAssistant(slot)
    local name=W.UnitName("target")
    local key=W.Key(name)
    local scope=group()
    if not scope or not key or key==W.Key(W.UnitName("player")) or not peer(name,scope) then
        return "Target another player in your party or raid."
    end
    if key==W.Key(W.opt["crew"..(3-slot)]) then return "Choose two different assistants." end
    W.opt["crew"..slot]=name
    return "Assistant saved on this character."
end
function W.OffersFull()
    local count=0
    for _ in pairs(W.S.offers) do
        count=count+1
        if count>=100 then return true end
    end
    return false
end
function W.Ready()
    local _,class=UnitClass("player")
    local n=math.max(0,GetNumGroupMembers()-1)
    if n>0 and (UnitIsConnected or UnitIsDeadOrGhost) then
        local raid=IsInRaid()
        local count=0
        for i=1,n+(raid and 1 or 0) do
            local unit=(raid and "raid" or "party")..i
            if not (raid and W.Key(W.UnitName(unit))==W.Key(W.UnitName("player"))) and W.Online(unit) and not W.Dead(unit) then
                count=count+1
            end
        end
        n=math.min(n,count)
    end
    return W.Shards(),n,W.Str(class)=="WARLOCK"
end
local function send(route,target,kind,...)
    local s=W.S
    if route=="CHANNEL" and (s.scope~="PUBLIC" or (kind~="Q" and kind~="X")
        or not target or target~=W.Public.id()) then return false end
    if not W.registered or not route or InCombatLockdown() then
        return fail("Cannot send now. Check your group and leave combat.")
    end
    local t=GetTime()
    local reply=route=="WHISPER" and kind=="D"
    s.tokens=math.min(5,s.tokens+math.max(0,t-s.last))
    s.last=t
    if not reply and s.tokens<1 then return fail("Please wait a moment, then try again.") end
    if not reply then s.tokens=s.tokens-1 end
    local text=W.Encode(kind,...)
    -- Wuber Net/Transport reads the last result across client versions.
    local ci=C_ChatInfo
    if not ci or not ci.SendAddonMessage then return fail("Addon messaging is unavailable.") end
    local out={pcall(C_ChatInfo.SendAddonMessage,W.PREFIX,text,route,target)}
    local ok,result=out[1],nil
    local last=table.maxn(out)
    if ok and last>1 then result=W.Plain(out[last]) end
    if result==3 or result==8 then return fail("Too many messages. Wait a moment and retry.") end
    if result==11 then return fail("Addon messages are locked. Retry after combat.") end
    if result==12 then return fail("That player is offline.") end
    if result==7 then return fail("Channel unavailable. Reconnect and retry.") end
    if not ok or result==false or (type(result)=="number" and result~=0) then
        return fail("Message not sent. Check your group and try again.")
    end
    return true
end

W.Send=send

-- Keep the price stamp the player actually saw. A new quote requires a new selection.
function W.List(place)
    local list={}
    for _,d in pairs(W.S.offers) do
        if (not place or place==d.place) and d.expires>GetTime() and eligible(d.price)
            and not W.db.hidden[d.key] and (not W.opt.favoritesOnly or W.db.favs[d.key])
            and (W.opt.bookMaxGold==0 or d.price<=W.opt.bookMaxGold*10000) then
            list[#list+1]=d
        end
    end
    table.sort(list,function(a,b)
        if W.opt.sortWait and a.wait~=b.wait then return a.wait<b.wait end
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
    s.place,s.selected,s.first,s.note,s.pinned=name,nil,0,"",name
    if W.Draw then W.Draw() end
end
function W.Search(text)
    local s=W.S
    s.filter,s.offset=text,0
    if W.opt.rememberSearch then W.opt.search=W.Clean(text,48) end
    local places=W.Destinations()
    W.Select(places[1] and places[1].name)
    if text=="" then s.pinned=nil end
end
function W.Share(text)
    local s=W.S
    local price=0
    if s.scope=="PUBLIC" then
        if not W.Public.id() or InCombatLockdown() then return fail("Check the Public channel and leave combat.") end
        price=W.ParseMoney(text)
        if not W.ValidPrice(price) then return fail("Minimum 1g. Enter a price such as 1g 25s.") end
    end
    local p=W.Here()
    if not p or not byName[p.name] or not W.PlaceUsable(p) then return fail("Move to a known summon location.") end
    local shards,n,warlock=W.Ready()
    if not warlock then return fail("Only Warlocks can offer a summon.") end
    if n<2 then return fail("Group with two assistants first.") end
    if s.scope=="PUBLIC" and W.opt.crewOnly and not W.CrewPresent() then
        return fail("Group with both saved assistants or change Settings > Crew.")
    end
    if not shards or shards<1 then return fail("You need a Soul Shard.") end
    if W.Dead("player") then return fail("Resurrect before offering summons.") end
    if not W.KnowsRitual() then return fail("Ritual of Summoning is unavailable. Check your spellbook.") end
    local scope=W.Scope()
    if scope=="GUILD" and not IsInGuild() then return fail("Join a guild or switch to Group.") end
    if s.live and (scope~=s.live.scope or p.name~=s.live.place) then return fail("Stop the old listing before changing location.") end
    if s.sent and GetTime()-s.sent<5 then return fail("Wait five seconds before sharing again.") end
    local id=W.NewRideId()
    if scope=="PUBLIC" then
        if s.live and not send("CHANNEL",W.Public.id(),"X",s.live.id) then return false end
        s.sent=GetTime()
        if not s.live then s.shiftCount=0 end
        if W.opt.saveFare then W.opt.price=W.Money(price) end
        s.live={id=id,place=p.name,price=price,scope=scope,expires=s.sent+W.opt.shift*60,replies={}}
        W.Note("Online for "..W.opt.shift.." minutes. Riders can now find your fare.")
        return true
    end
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
    local withdrawn
    if d.scope=="PUBLIC" then withdrawn=send("CHANNEL",W.Public.id(),"X",d.id)
    elseif d.scope==W.Scope() then withdrawn=send(d.scope,nil,"X",d.id) end
    if withdrawn then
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
    if d.scope=="PUBLIC" then
        if W.Scope()~="PUBLIC" or not W.Public.id() or not d.token then return fail("Refresh public offers first.") end
    elseif d.scope~=W.Scope() or not peer(d.name,d.scope) then
        return fail("That Warlock is no longer in your group or guild.")
    end
    local id=W.NewRideId()
    if d.scope=="PUBLIC" then
        if not send("WHISPER",d.name,"R",d.id,id,d.price,d.place,d.token) then return false end
        s.offers[d.key],s.selected=nil,nil
    elseif not send("WHISPER",d.name,"R",d.id,id,d.price,d.place) then return false end
    local here=W.Here()
    s.ride={away=here and here.name~=d.place,id=id,key=d.key,name=d.name,price=d.price,place=d.place,
        expires=GetTime()+WAIT,accepted=false}
    W.Note("Request sent. Waiting for the Warlock.")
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
    if not row or row.expires<=GetTime() or (kind=="F" and not row.accepted)
        or (kind=="A" and row.accepted) then return end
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
                if kind=="F" then W.Finished(v,true) end
                W.Note(kind=="F" and "Marked complete." or "Request declined.")
            end
            return true
        end
    end
end
local function validID(id) return id and #id==6 and id:match("^%a+$") end
W.ValidID=validID
local function forget(k)
    local s=W.S
    s.offers[k]=nil
    if s.selected and s.selected.key==k then
        s.selected=nil
        s.note="Listing changed. Review the new offer."
    end
end
function W.Receive(prefix,text,route,from,_,_,channelID,channelName)
    local s=W.S
    if not s.listening or W.Str(prefix)~=W.PREFIX then return end
    from=W.Str(from)
    route=W.Str(route)
    if not from or #from>120 or from:find("[|~%c]") or not route then return end
    local key=W.Key(from)
    if not key or key==W.Key(W.UnitName("player")) then return end
    local kind,_,f=W.Decode(text)
    if W.db.hidden[key] and (kind=="D" or kind=="Q" or kind=="R") then return end
    if not kind or not validID(f[1]) then return end
    local now=GetTime()
    if s.scope=="PUBLIC" and route=="CHANNEL" then
        if #f~=1 or not W.Public.matches(channelID,channelName) then return end
        if kind=="Q" then W.Public.reply(key,from,f[1])
        elseif kind=="X" then
            W.Public.withdraw(key,f[1])
            if s.offers[key] and s.offers[key].id==f[1] then forget(key) W.Draw() end
        end
        return
    end
    if kind=="D" and s.scope=="PUBLIC" then
        if route=="WHISPER" then W.Public.offer(key,from,f) end
        return
    end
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
            if not prev and W.OffersFull() then return end
            forget(key)
            s.offers[key]={key=key,name=from,place=place.name,id=f[1],price=price,wait=wait,scope=route,expires=now+TTL}
            if not s.place and s.filter=="" then s.place=place.name end
        end
    elseif route~="WHISPER" then return
    elseif kind=="T" or kind=="L" then return W.Feedback(kind,f,key,from)
    elseif kind=="R" then
        local d=s.live
        if not d or d.id~=f[1] or not validID(f[2]) or d.expires<=now or not eligible(d.price)
            or W.Int(f[3])~=d.price or f[4]~=d.place or #s.queue>=W.opt.cap or d.scope~=W.Scope()
            or s.seen[key..":"..f[2]] then return end
        if d.scope=="PUBLIC" then
            if #f~=5 or not W.Public.confirm(d,key,from,f[5],f[2]) then return end
            d.replies[key]=nil
        elseif #f~=4 or not peer(from,d.scope) then return end
        local here=W.Here()
        if not here or here.name~=d.place then return end
        for _,v in ipairs(s.queue) do if v.key==key then return end end
        s.seen[key..":"..f[2]]=now+WAIT
        s.queue[#s.queue+1]={name=from,key=key,id=f[2],price=d.price,place=d.place,expires=now+WAIT}
        s.note="New request from "..W.Display(from).."."
        W.Alert(s.note)
    elseif kind=="C" and #f==1 then
        -- A cancel can beat the booking whisper. Remember it for this quote.
        local reply=s.live and s.live.replies and s.live.replies[key]
        if reply and from==reply.name then reply.cancelled=f[1] end
        for i,v in ipairs(s.queue) do
            if v.key==key and v.name==from and v.id==f[1] then
                table.remove(s.queue,i)
                if s.chosen==v then s.chosen=nil end
                s.note="A rider cancelled."
                break
            end
        end
    else
        local r=s.ride
        if not r or r.key~=key or r.name~=from or #f~=1 or r.id~=f[1] or r.expires<=now then return end
        if kind=="A" and not r.accepted then
            r.accepted,r.expires=true,now+600
            s.note=s.scope=="PUBLIC" and ("Accepted. Trade "..W.Money(r.price).." with "..W.Display(r.name).." after arrival.")
                or s.scope=="GUILD" and "Accepted. Group up with the Warlock and wait for the ritual."
                or "Accepted. Wait for the Warlock to summon you."
        elseif kind=="N" or (kind=="F" and r.accepted) then
            if kind=="F" then W.Finished(r,false) end
            s.ride=nil
            s.note=kind=="N" and "Request declined." or "Marked complete."
        else return end
    end
    W.Draw()
end
function W.Tick()
    local s,t=W.S,GetTime()
    W.ProfileTick(t)
    local changed=s.scope=="PUBLIC" and W.Public.tick(t)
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
    if s.cooldown and t>=s.cooldown then s.cooldown=nil changed=true end
    if changed or (s.live and s.tab=="serve") or (s.scope=="PUBLIC" and s.tab=="find"
        and (s.selected or s.cooldown)) then W.Draw() end
end
function W.Switch(scope)
    local s=W.S
    if s.scope==scope then
        if scope=="PUBLIC" and not W.Public.id() and not W.Public.joining then W.Public.enter() end
        return true
    end
    if s.live or s.ride or s.review or #s.queue>0 then return fail("Close your listing and finish requests before switching.") end
    if InCombatLockdown() then return fail("Switch after combat.") end
    local joined=scope~="PUBLIC" or W.Public.enter()
    if s.scope=="PUBLIC" then W.Public.leave() end
    s.offers,s.selected,s.lookup,s.asked,s.sent={},nil,nil,nil,nil
    s.scope,s.note,s.first,s.offset,s.onJoin,s.tradeLine=scope,"",0,0,nil,nil
    if not joined then return fail("Could not join. Check channel slots and click Refresh.") end
    if scope=="PUBLIC" then
        if W.Public.id() then W.Public.tick(GetTime()) else s.note="Joining the public summon channel..." end
    end
    W.Draw()
    return true
end
function W.Reset()
    if W.S.live or W.S.ride or #W.S.queue>0 then return fail("Stop listing and finish your requests first.") end
    W.Public.leave()
    W.S=fresh()
    W.S.price=W.opt.saveFare and W.opt.price or "1g"
    if W.opt.rememberSearch and W.opt.search~="" then W.Search(W.opt.search) end
    return true
end
