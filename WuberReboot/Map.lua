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
    W.S.tab="find"
    W.S.filter=""
    W.S.offset=0
    W.Select(b.place)
    W.Note(b.place.." selected on the World Map.")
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
    if not W.S.listening or not W.opt.mapPins then return hideAfter(0) end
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
        if m and x and y and ((m==id and not W.opt.offerPinsOnly) or wanted[p.name] or W.S.place==p.name) and W.PlaceUsable(p) then
            local a,b=W.BlizzardPos(m,x,y,id)
            if a and b then
                n=n+1
                local pin=pins[n]
                if not pin then pin=make(canvas) pins[n]=pin end
                if pin:GetParent()~=canvas then pin:SetParent(canvas) end
                pin.place=p.name
                local size=(wanted[p.name] and 29 or 19)*W.opt.pinSize/100/math.max(.1,scale)
                pin:SetSize(size,size)
                pin:ClearAllPoints()
                pin:SetPoint("CENTER",canvas,"TOPLEFT",a*width,-b*height)
                pin:SetAlpha(wanted[p.name] and 1 or .72)
                pin:Show()
            end
        end
    end
    hideAfter(n)
end
function W.OpenMap()
    if InCombatLockdown() then return W.Note("Open the map after combat.") end
    local id=coords(W.ByName[W.S.place])
    if C_Map and C_Map.OpenWorldMap then
        if id then pcall(C_Map.OpenWorldMap,id) else pcall(C_Map.OpenWorldMap) end
    end
    if not W.MapShown() then return W.Note("Press M to open your World Map and choose a portal.") end
    W.returnToList=true
    W.window:Hide()
    W.PaintPins()
end
