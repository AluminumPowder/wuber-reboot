-- Wuber Reboot, 2026-12-31. GPL-3.0-only.
-- Own only the pin frames. Leave Blizzard's map, mouse scripts and navigation alone.
local _, W = ...
local pins={}
W.pins=pins
local function coords(p)
    if not p then return end
    if p.at then return unpack(p.at) end
    return p.mapID,p.x,p.y
end
local function choose(b)
    if InCombatLockdown() then return end
    if not W.S.listening or not W.opt.mapPins or W.ShownMapID()~=b.map then return end
    if b:GetParent()~=W.Canvas() then return end
    W.S.tab="find"
    W.S.filter=""
    W.S.offset=0
    W.Select(b.place)
    if W.opt.rememberSearch then W.opt.search="" end
    local places=W.Destinations()
    for i,p in ipairs(places) do if p.name==b.place then W.S.offset=math.max(0,i-4) break end end
    W.Note(b.place.." selected. Choose a Warlock.")
    W.returnToList=true
end
local function make(parent)
    local b=CreateFrame("Button",nil,parent)
    b:SetSize(27,27)
    b:SetFrameLevel(parent:GetFrameLevel()+8)
    local icon=b:CreateTexture(nil,"ARTWORK")
    icon:SetAllPoints(b)
    icon:SetTexture("Interface\\AddOns\\WuberReboot\\Art\\Gate")
    b:SetScript("OnClick",choose)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:AddLine(self.place,1,.82,.28)
        GameTooltip:AddLine(#W.List(self.place).." offers   -   Click to select",1,1,1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end
-- Keep adjacent portals separately clickable at the current zoom.
local function position(n,x,y,size,width,height)
    local function free(a,b)
        for i=1,n-1 do
            local p=pins[i]
            local gap=(size+p.span)*.5
            if math.abs(a-p.cx)<gap and math.abs(b-p.cy)<gap then return false end
        end
        return true
    end
    if free(x,y) then return x,y end
    for ring=1,8 do
        for i=0,7 do
            local a=x+math.cos(i*math.pi/4)*ring*size
            local b=y+math.sin(i*math.pi/4)*ring*size
            local r=size/2
            if a>=r and b>=r and a<=width-r and b<=height-r and free(a,b) then return a,b end
        end
    end
    return x,y
end
function W.PaintPins()
    if InCombatLockdown() then return end
    local function hideAfter(n)
        for i=n+1,#pins do pins[i]:Hide() end
    end
    if not W.MapShown() then
        hideAfter(0)
        if W.returnToList then
            W.returnToList=nil
            W.window:Show()
            W.Draw()
        end
        return
    end
    if not W.S.listening or not W.opt.mapPins or W.GamepadUI() then return hideAfter(0) end
    local canvas,id=W.Canvas(),W.ShownMapID()
    if not canvas or not id then return hideAfter(0) end
    local width,height=W.Num(canvas:GetWidth()),W.Num(canvas:GetHeight())
    if not width or not height or width<=0 or height<=0 then return hideAfter(0) end
    local scale=(W.Num(canvas:GetEffectiveScale()) or 1)/(UIParent:GetEffectiveScale() or 1)
    local wanted={}
    for _,d in ipairs(W.List()) do wanted[d.place]=true end
    local n=0
    for _,p in ipairs(W.PLACES) do
        local m,x,y=coords(p)
        if (((m==id or not m) and not W.opt.offerPinsOnly) or wanted[p.name] or W.S.place==p.name) and W.PlaceUsable(p) then
            local a,b
            if m and x and y then a,b=W.BlizzardPos(m,x,y,id)
            elseif p.taxi then a,b=W.FlightPos(p,id) end
            if a and b then
                n=n+1
                local pin=pins[n]
                if not pin then pin=make(canvas) pins[n]=pin end
                if pin:GetParent()~=canvas then pin:SetParent(canvas) end
                pin.place,pin.map=p.name,id
                local size=(wanted[p.name] and 29 or 19)*W.opt.pinSize/100/math.max(.1,scale)
                pin:SetSize(size,size)
                pin:ClearAllPoints()
                pin.cx,pin.cy=position(n,a*width,b*height,size,width,height)
                pin.span=size
                pin:SetPoint("CENTER",canvas,"TOPLEFT",pin.cx,-pin.cy)
                pin:SetAlpha(wanted[p.name] and 1 or .72)
                pin:Show()
            end
        end
    end
    hideAfter(n)
end
function W.OpenMap()
    if InCombatLockdown() then return W.Note("Open the map after combat.") end
    if W.GamepadUI() then return W.Note("Use the destination list with the gamepad interface.") end
    if not W.opt.mapPins then return W.Note("Enable World Map pins in Settings > Map & layout.") end
    local place=W.ByName[W.S.place]
    local id=coords(place)
    if place and not id and place.taxi then
        local c=W.PlaceWorld(place)
        if c==0 then id=1415 elseif c==1 then id=1414 end
    end
    if C_Map and C_Map.OpenWorldMap then
        if id then pcall(C_Map.OpenWorldMap,id) else pcall(C_Map.OpenWorldMap) end
    end
    if not W.MapShown() then return W.Note("Open the World Map with M or choose a destination here.") end
    W.returnToList=true
    W.window:Hide()
    W.PaintPins()
end
