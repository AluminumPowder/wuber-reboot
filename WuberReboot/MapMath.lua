-- Wuber 4.2.0, Copyright (c) 2026 Anita Lift. GPL-3.0-only.
-- Adapted for Wuber Reboot, 2026-12-31. Source ranges in PROVENANCE.md.
local _, W = ...
local function call(obj, method, ...)
	if obj == nil then return false end
	local f = obj[method]
	if type(f) ~= "function" then return false end
	return pcall(f, obj, ...)
end

-- the x, y of a vector the game handed over (nil if secret or not a vector)
local function XY(vec)
	vec = W.Plain(vec)
	if type(vec) ~= "table" then return nil end
	local f = vec.GetXY
	if type(f) ~= "function" then return nil end
	local ok, x, y = pcall(f, vec)
	if not ok then return nil end
	x, y = W.Num(x), W.Num(y)
	if x and y then return x, y end
	return nil
end

local function Canvas()
	local map = WorldMapFrame
	local sc = map and map.ScrollContainer
	local child = sc and sc.Child
	if type(child) == "table" and type(child.GetWidth) == "function" then return child end
	return nil
end

local function MapShown()
	local ok, shown = call(WorldMapFrame, "IsShown")
	return ok and W.Plain(shown) and true or false
end
local function ShownMapID()
	local ok, id = call(WorldMapFrame, "GetMapID")
	return ok and W.Num(id) or nil
end
local contCache = {}
local function World(mapID, x, y)
	if type(W.WorldPos) == "function" then
		local ok, cont, wx, wy = pcall(W.WorldPos, mapID, x, y)
		if ok then
			cont = W.Num(cont)
			if type(W.Plain(wx)) == "table" then wx, wy = XY(wx) else wx, wy = W.Num(wx), W.Num(wy) end
			if cont and wx and wy then return cont, wx, wy end
		end
	end
	if not (C_Map and type(C_Map.GetWorldPosFromMapPos) == "function" and type(CreateVector2D) == "function") then
		return nil
	end
	local ok, vec = pcall(CreateVector2D, x, y)
	if not ok or vec == nil then return nil end
	local ok2, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, mapID, vec)
	if not ok2 then return nil end
	cont = W.Num(cont)
	if not cont then return nil end
	local wx, wy = XY(pos)
	if not wx then return nil end
	return cont, wx, wy
end

local function ContinentOf(mapID)
	local c = contCache[mapID]
	if c == nil then
		c = World(mapID, 0.5, 0.5) or false
		contCache[mapID] = c
	end
	return c or nil
end

-- where a map position falls on the shown map (may lie outside 0..1); nil across continents
local function MapXY(mapID, x, y, shown)
	if mapID == shown then return x, y end
	if not (C_Map and type(C_Map.GetMapPosFromWorldPos) == "function" and type(CreateVector2D) == "function") then
		return nil
	end
	local cont, wx, wy = World(mapID, x, y)
	if not cont then return nil end
	local shownCont = ContinentOf(shown)
	if shownCont and shownCont ~= cont then return nil end -- another continent
	local okv, vec = pcall(CreateVector2D, wx, wy)
	if not okv or vec == nil then return nil end
	local ok, a, b = pcall(C_Map.GetMapPosFromWorldPos, cont, vec, shown)
	if not ok then return nil end
	-- the game returns uiMapID, position; take the vector wherever it is
	local px, py = XY(b)
	if not px then px, py = XY(a) end
	return px, py
end

local function BlizzardPos(mapID, x, y, shown)
	local px, py = MapXY(mapID, x, y, shown)
	if not px or px < 0 or px > 1 or py < 0 or py > 1 then return nil end
	return px, py
end
W.Canvas, W.MapShown, W.ShownMapID, W.BlizzardPos = Canvas, MapShown, ShownMapID, BlizzardPos
