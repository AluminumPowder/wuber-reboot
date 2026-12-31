-- Wuber Reboot, GPL-3.0-only. See PROVENANCE.md for Wuber channel sources.
-- Only a rider's lookup and a listing withdrawal use the shared channel.
-- A live Warlock answers the requesting player directly with a time-limited fare.
local _,W=...
local P={channel="WuberReboot"}
W.Public=P
function P.id()
    if not GetChannelName then return end
    local ok,id,name=pcall(GetChannelName,P.channel)
    id=W.Num(id)
    name=W.Str(name)
    if ok and id and id>0 and (not name or name:lower()==P.channel:lower()) then return id end
end
function P.matches(id,name)
    local mine=P.id()
    id,name=W.Num(id),W.Str(name)
    if not mine or (id and id>0 and id~=mine) then return false end
    if name then return name:lower()==P.channel:lower() end
    return id==mine
end
function P.enter()
    if InCombatLockdown() or not W.registered then return false end
    if P.id() or P.joining then return true end
    if not JoinTemporaryChannel then return false end
    local ok,res=pcall(JoinTemporaryChannel,P.channel)
    if not ok or res==false then return false end
    P.owned=true
    P.joining=GetTime()+8
    return true
end
function P.leave()
    if P.owned and LeaveChannelByName then pcall(LeaveChannelByName,P.channel) end
    P.owned,P.joining,P.connected=nil,nil,nil
end
function P.refresh()
    local s,now=W.S,GetTime()
    if s.scope~="PUBLIC" or s.ride then return end
    local id=P.id()
    if not id then
        if P.enter() then
            s.onJoin=true
            W.Note("Joining the summon channel...")
        else W.Note("Free a chat channel slot, then click Refresh.") end
        return
    end
    if s.asked and now-s.asked<12 then return W.Note("Refresh is available every 12 seconds.") end
    local nonce=W.NewRideId()
    if not W.Send("CHANNEL",id,"Q",nonce) then return end
    s.asked,s.lookup,s.withdrawn,s.withdrawCount,s.cooldown=now,nonce,{},0,now+12
    s.offers,s.selected,s.first={},nil,0
    if s.filter=="" and not s.pinned then s.place,s.offset=nil,0 end
    W.Note("Looking for available Warlocks...")
end
local function ready(d)
    local p=W.Here()
    local shards,count,warlock=W.Ready()
    if W.opt.awayGuard and UnitIsAFK and W.Plain(UnitIsAFK("player")) then return false end
    if W.opt.autoPause and shards and shards<W.opt.minShards then return false end
    if W.opt.crewOnly and not W.CrewPresent() then return false end
    return p and p.name==d.place and warlock and count>=2 and shards and shards>0
        and not W.Dead("player") and W.KnowsRitual()
end
P.ready=ready
local function respond(key,from,nonce,asked)
    local s,now=W.S,GetTime()
    local d=s.live
    if not d or d.scope~="PUBLIC" or d.expires-now<2 or #s.queue>=W.opt.cap
        or not W.ValidPrice(d.price) or InCombatLockdown() then return end
    if W.db.hidden[key] or (W.opt.onlyWhenOpened and not W.window:IsShown()) then return end
    if not P.id() or (d.replies[key] and asked-d.replies[key].at<10) then return end
    for _,row in ipairs(s.queue) do if row.key==key then return end end
    if not ready(d) then return end
    -- Bound solicited replies separately so a busy channel cannot consume booking capacity.
    d.nextReply=now+.4
    local quote=W.NewRideId()
    local seconds=math.min(90,math.floor(d.expires-now))
    if W.Send("WHISPER",from,"D",d.id,d.place,d.price,#s.queue,nonce,quote,seconds,W.Card()) then
        d.replies[key]={at=asked,id=quote,expires=now+seconds,name=from}
    end
end
-- Keep one short-lived lookup per sender. The queue belongs to this listing only.
function P.reply(key,from,nonce)
    local d,t=W.S.live,GetTime()
    if not d or d.scope~="PUBLIC" or InCombatLockdown() or d.expires<=t then return end
    if d.replies[key] and t-d.replies[key].at<10 then return end
    d.pending=d.pending or {}
    if #d.pending==0 and (not d.nextReply or t>=d.nextReply) then return respond(key,from,nonce,t) end
    if #d.pending>=16 then return end
    for _,q in ipairs(d.pending) do if q.key==key then return end end
    table.insert(d.pending,{key=key,from=from,nonce=nonce,at=t})
end
function P.flush(d)
    local t=GetTime()
    if d.nextReply and t<d.nextReply then return end
    local q=table.remove(d.pending,1)
    if t-q.at<=8 then respond(q.key,q.from,q.nonce,q.at) end
end
-- The shared withdrawal may arrive before its whispered quote (Net/Inbox).
-- Only the current lookup can receive offers, so drop these IDs on timeout.
function P.withdraw(key,id)
    local s=W.S
    if s.lookup and s.withdrawn and s.withdrawCount<200 then
        local k=key..":"..id
        if not s.withdrawn[k] then s.withdrawCount=s.withdrawCount+1 s.withdrawn[k]=true end
    end
end
function P.offer(key,from,f)
    local s,now=W.S,GetTime()
    if (#f~=12 and #f~=7) or not s.lookup or f[5]~=s.lookup or now-s.asked>10 or s.ride then return end
    if s.withdrawn and s.withdrawn[key..":"..f[1]] then return end
    local place,price,waiting,sec=W.ByName[f[2]],W.Int(f[3]),W.Int(f[4]),W.Int(f[7])
    if not place or not W.PlaceUsable(place) or not W.ValidPrice(price) or not waiting or waiting>=10
        or not W.ValidID(f[6]) or not sec or sec<1 or sec>90 or s.offers[key] or W.OffersFull() then return end
    local n,avg,votes=W.Int(f[8]),W.Int(f[9]),W.Int(f[10])
    if #f==12 and (not n or not avg or avg>50 or not votes or votes>500 or #f[11]>32) then return end
    local share=f[12]=="1"
    s.offers[key]={rank=share and n or nil,avg=share and avg or 0,votes=share and votes or 0,
        note=W.Clean(f[11],32),key=key,name=from,place=place.name,id=f[1],price=price,wait=waiting,scope="PUBLIC",
        token=f[6],expires=now+sec}
    if not s.place and s.filter=="" then s.place=place.name end
    s.note=""
    W.Draw()
end
function P.confirm(d,key,from,token,request)
    local reply=d.replies[key]
    return reply and reply.cancelled~=request and reply.id==token and reply.expires>GetTime() and from==reply.name and ready(d)
end
function P.tick(now)
    local s=W.S
    local id=P.id()
    local changed=false
    if id and not P.connected then
        P.connected,P.joining=true,nil
        s.note=s.tab=="find" and "Click Refresh to find Warlocks." or "Choose a fare and click Go online."
        if s.onJoin and s.tab=="find" and W.window:IsShown() then P.refresh() end
        s.onJoin=nil
        changed=true
    elseif not id and (P.connected or (P.joining and now>=P.joining)) then
        P.connected,P.joining,s.onJoin=nil,nil,nil
        s.live,s.offers,s.selected,s.lookup,s.asked=nil,{},nil,nil,nil
        s.note="Channel unavailable. Free a chat slot and reconnect."
        changed=true
    end
    if s.lookup and now-s.asked>10 then
        s.lookup,s.withdrawn=nil,nil
        if not s.ride and not next(s.offers) then s.note="No Warlocks answered. Try Refresh again later."
        elseif not s.ride and #W.List()==0 then s.note="No offers match your filters." end
        changed=true
    end
    if s.live then
        for key,r in pairs(s.live.replies) do if r.expires<=now then s.live.replies[key]=nil end end
    end
    return changed
end
