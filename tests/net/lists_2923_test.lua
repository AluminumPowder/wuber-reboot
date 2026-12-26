-- 2.9.23: riders keep an open driver on the list until that driver says otherwise. A channel names a player without their server, so
-- another server's player of the same name is heard there too; what they say of themselves is not the listed driver's word. A table
-- that calls a driver closed has them asked, and the first question on the channel goes though one driver was heard before it.
-- Loaded by tests/run.lua with its helper table T.
local T = ...
local test, eq, ok = T.test, T.eq, T.ok
local Swarm = dofile(T.dir .. "/lib/swarm.lua")(T.H)
local HERE, THERE, MINE = "Stormrage", "Doomhammer", "A" -- (two realms; the letter of EU-PvE)

local function world(seed)
	local w = T.newWorld({ seed = seed or 1, frameStep = 1 })
	Swarm.fastClock(w)
	w.channelCycle, w.channelSlots, w.channelLimit, w.numberEarly = true, true, 20, true
	return w
end
local function key(c) return c.W.Key(c.player.name) end
local function chan(c) return c.W.Mod("Net.Channels") end
local function settle(c)
	c.env.GetRealmName = function() return HERE end
	c.W.SetRuleset("EU-PvE")
	return c
end
local function addDriver(w, name, price)
	local c = Swarm.addClient(w, name, { light = true, driver = true })
	c.W.SetLocalDriver(function()
		if c.W.Char().drive ~= true then return nil end
		return { dest = "Orgrimmar", mapID = c.env.C_Map.GetBestMapForUnit("player"), x = 0.5, y = 0.5, price = price,
			service = c.W.Me(), state = "open", team = 3, seats = 4 }
	end)
	return settle(c)
end
local function open(w, ds) for _, d in ipairs(ds) do d.W.SetDriving(true) w:advance(3) end w:advance(30) end
local function addRider(w, name, o)
	o = o or {} o.light = true
	return settle(Swarm.addClient(w, name, o))
end
local function clockOf(c) return c.env.GetServerTime() - c.W.Mod("Net.Transport").ORDER.DAY0 end
-- A D of a player of this name on another server: fields by number, n its order number.
local function beacon(n, o)
	local f = { "Orgrimmar", "1413", "500", "500", "9000", "", "open", "3", "4", "H", "2.9.20", "", "0", "1", THERE, "1" }
	for i = 17, 29 do f[i] = "" end
	f[26], f[29] = tostring(n), MINE
	for i, v in pairs(o or {}) do f[i] = v end
	return "D~1~" .. table.concat(f, "~")
end
local function fromMe(w, name, from, kind)
	local n = 0
	for _, e in ipairs(w.addonLog) do
		if e.from == name and e.chatType == "CHANNEL" and e.at >= from and tostring(e.text):match("^" .. kind .. "~") then n = n + 1 end
	end
	return n
end

-- One driver and two riders who list them; say(text): the player of the same name on another server, on the channel.
local function scene(seed)
	local w = world(seed)
	local d = addDriver(w, "Anor Hill", 9600)
	w:advance(20)
	open(w, { d })
	local rs = { addRider(w, "Rida Way"), addRider(w, "Ridb Way") }
	w:advance(15)
	for _, r in ipairs(rs) do Swarm.setWindow(r, true) end
	w:advance(330)
	local v = { w = w, d = d, rs = rs }
	function v.say(text) w:inject("Anor Hill-" .. THERE, text, "CHANNEL", nil, nil, chan(d).Name(1)) end
	function v.listed()
		local n = 0
		for _, r in ipairs(rs) do local e = r.W.drivers[key(d)] if e and e.state == "open" and not e.told and e.price == 9600 then n = n + 1 end end
		return n
	end
	eq(v.listed(), 2, "setup: both riders list the driver")
	eq(rs[1].W.drivers[key(d)].realm, HERE, "setup: the row names the driver's realm")
	return v
end
local OTHER = { faction = { [10] = "A" }, ["realm type"] = { [29] = "B" }, ["fare too low"] = { [5] = "1" } }

test("lists 2923: one driver heard just before the first question: the rider asks all the same, and lists the others within 15 s", function()
	for _, one in ipairs({ true, false }) do for seed = 1, 2 do
		local w = world(seed)
		local ds = {}
		for i, name in ipairs({ "Anor Hill", "Belka Hill", "Corvi Hill", "Dunmo Hill" }) do ds[i] = addDriver(w, name, 9000 + 300 * i) end
		w:advance(20)
		open(w, ds)
		w:advance(600)
		w:addBot("Early Hill", { spot = "Orgrimmar" })
		local r = addRider(w, "Rida Way")
		w:advance(12)
		if one then
			for i = 1, 25 do if r.W.Mod("Net.ChannelSlots").riderFree() <= 1 then break end w:gameChannelArrives(r, "Other" .. i) end
		end
		local join, name = w.joinChannel, chan(r).Name(1)
		function w.joinChannel(self, c, n)
			local a, b = join(self, c, n)
			if c == r and n:lower() == name:lower() then
				self:after(self.joinDelay + 0.3, function() w:inject("Early Hill", beacon(clockOf(r), { [15] = HERE }), "CHANNEL", nil, nil, name) end)
			end
			return a, b
		end
		Swarm.setWindow(r, true)
		w:advance(15)
		local n = 0
		for _, d in ipairs(ds) do if r.W.drivers[key(d)] then n = n + 1 end end
		eq(n, 4, "seed " .. seed .. (one and ", room for one name" or ", room for two") .. ": the four others listed")
		local from = 0
		for _, e in ipairs(w.addonLog) do if e.from == "Rida Way" and e.chatType == "CHANNEL" and tostring(e.text):match("^Q~") then from = from + 1 end end
		eq(from, 1, "with one question on the channel")
		T.clean(w)
	end end
end)

