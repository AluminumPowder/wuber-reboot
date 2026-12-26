-- 2.9.25: three things a driver's own set-up got wrong.
--  1. A place name of the driver's own with the real place under "Also called": every ride booked through Wuber was refused.
--  2. A crew Warlock who learned to summon after joining never came onto the list of who summons.
--  3. The EU's RP and RP-PvP servers were not built in.
-- Loaded by tests/run.lua with its helper table T.
local T = ...
local test, eq, ok, H = T.test, T.eq, T.ok, T.H
local function key(n) return (n:lower():gsub("[%s%-]+", " ")) end
local BEA, MIA, PIA, DAN = "Bea Jones", "Mia Stone", "Pia Rose", "Dan Miller"

-- Bea drives in Orgrimmar with two clickers; dest, words: her place name and its "Also called" words
local function drive(dest, words)
	local w = T.newWorld()
	local function crew(me)
		local out = {}
		for _, n in ipairs({ BEA, MIA, PIA }) do
			if n ~= me then out[#out + 1] = { name = n, role = n == BEA and "lock" or "helper", app = true } end
		end
		return { Wuber = { chars = { [key(me)] = { crew = out, captain = me == BEA and "" or BEA, wizard = true,
			dest = me == BEA and dest or nil, destWords = me == BEA and words or nil } } } }
	end
	local bea = w:addClient(BEA, { spot = "Orgrimmar", class = "WARLOCK", saved = crew(BEA) })
	for _, n in ipairs({ MIA, PIA }) do w:addClient(n, { spot = "Orgrimmar", class = "PRIEST", saved = crew(n) }) end
	w:group({ BEA, MIA, PIA })
	T.settle(w)
	ok(bea.W.Drive.SetOpen(true), "setup: open")
	w:advance(3)
	return w, bea
end
local function rowState(bea)
	local c = bea.W.Drive.customers[key(DAN)]
	return c and c.state
end

for _, case in ipairs({
	{ "OG FP, Orgrimmar", "Orgrimmar, OG" },
	{ "OG FP", "Orgrimmar, OG" },
	{ "OG FP", "OG, Orgrimmar" },
	{ "OG FP, Orgrimmar" },
	{ "OG FP" },
	{ "Orgrimmar" },
	{},
}) do
	local name = tostring(case[1]) .. " / " .. tostring(case[2])
	test("own names 2925: a ride booked through Wuber is taken: " .. name, function()
		local w, bea = drive(case[1], case[2])
		local dan = T.rider(w, DAN, { spot = "Undercity" })
		T.settle(w)
		dan.W.RequestRide(key(BEA))
		w:advance(5)
		eq(rowState(bea), "joined", "in the group")
		ok(dan.W.ride and dan.W.ride.state ~= "declined", "not refused")
		T.clean(w)
	end)
end

for _, say in ipairs({ "summ to orgrimmar pls", "summ to og pls", "summ to og fp pls", "summ to org pls" }) do
	test("own names 2925: a whisper with any of the names is taken: " .. say, function()
		local w, bea = drive("OG FP", "Orgrimmar, OG")
		w:addBot(DAN, { spot = "Undercity", class = "ROGUE" })
		w:botWhisper(DAN, bea, say)
		w:advance(5)
		eq(rowState(bea), "joined", "invited, and in the group")
		T.clean(w)
	end)
end

test("own names 2925: another place is still another place", function()
	local w, bea = drive("OG FP", "Orgrimmar, OG")
	w:addBot(DAN, { spot = "Orgrimmar", class = "ROGUE" })
	w:botWhisper(DAN, bea, "summ to undercity pls")
	w:advance(5)
	ok(rowState(bea) ~= "invited" and rowState(bea) ~= "joined", "not invited")
	local asked = bea.W.Drive.AskedPlaces("summon to undercity")
	eq(asked[1].name, "Undercity")
	T.clean(w)
end)

test("own names 2925: away from the place in 'Also called', a request for it is not taken for where the driver stands now", function()
	local w, bea = drive("My spot", "Undercity")
	eq(bea.W.Drive.AskedPlaces("summon to undercity")[1].name, "Undercity", "the real place, not the typed name")
	eq(bea.W.Drive.AskedPlaces("summon to my spot")[1].name, "Undercity")
	eq(bea.W.Drive.AskedFor("summon to undercity"), "elsewhere", "she stands in Orgrimmar")
	T.clean(w)
end)

-- Ana (captain) and Bea, a crew Warlock; Bea starts as opts.bea says
local ANA = "Ana Smith"
local function pair(opts)
	local w = H.NewWorld({})
	w.helperEvents = false
	local function saved(me, other)
		return { Wuber = { chars = { [key(me)] = { crew = { { name = other, role = "lock", app = true } }, captain = me == ANA and "" or ANA,
			wizard = true, summoners = me == ANA and opts.chosen or nil } }, drive = me == ANA and opts.saved and { opts = { takeTurns = true } } or nil } }
	end
	local ana = w:addClient(ANA, { spot = "Undercity", class = "WARLOCK", shards = 5, saved = saved(ANA, BEA) })
	local bea = w:addClient(BEA, { spot = "Undercity", class = "WARLOCK", shards = 12, level = opts.level, knowsRitual = opts.knows, saved = saved(BEA, ANA) })
	w:group({ ANA, BEA })
	w:advance(3)
	ana.W.Drive.SetOpen(true)
	if opts.turns ~= false then ana.W.Drive.SetOpt("takeTurns", true) end
	w:advance(3)
	return w, ana, bea
end
local function learns(w, bea)
	w:player(BEA).level, w:player(BEA).knowsRitual = 20, true
	bea:fire("SPELLS_CHANGED")
	w:advance(6)
	bea.W.Drive.Hello()
	w:advance(3)
end
local function order(c) return table.concat(c.W.Drive.CastOrder(), ",") end

test("own names 2925: a crew Warlock who learns to summon joins the list in use, and Take turns reaches them", function()
	local w, ana, bea = pair({ chosen = { ANA }, level = 19, knows = false })
	eq(order(ana), key(ANA), "too low: a clicker")
	learns(w, bea)
	eq(#ana.W.Char().summoners, 2)
	eq(order(ana), key(BEA) .. "," .. key(ANA), "most Soul Shards first")
	eq(order(bea), order(ana), "the same on both windows")
	ana.W.Drive.RemoveSummoner(BEA)
	learns(w, bea)
	eq(#ana.W.Char().summoners, 1, "taken off by hand: stays off")
	T.clean(w)
end)

test("own names 2925: with no list in use none is made, and a Warlock left unticked stays off it", function()
	local w, ana, bea = pair({ level = 19, knows = false })
	learns(w, bea)
	eq(#ana.W.Char().summoners, 0, "no list")
	eq(order(ana), key(BEA) .. "," .. key(ANA))
	T.clean(w)
	w, ana, bea = pair({ chosen = { ANA }, level = 60, knows = true, turns = false })
	learns(w, bea)
	eq(#ana.W.Char().summoners, 1, "the driver's choice")
	T.clean(w)
end)

test("own names 2925: Take turns with only the captain on the list brings in the crew's other Warlock, at the click and after a login", function()
	local w, ana, bea = pair({ chosen = { ANA }, level = 60, knows = true })
	eq(order(ana), key(BEA) .. "," .. key(ANA), "at the click")
	eq(order(bea), order(ana), "the same on both windows")
	ana.W.Drive.RemoveSummoner(BEA)
	bea.W.Drive.Hello()
	w:advance(3)
	eq(order(ana), key(ANA), "taken off by hand: stays off")
	T.clean(w)
	w, ana, bea = pair({ chosen = { ANA }, level = 60, knows = true, saved = true, turns = false })
	eq(order(ana), key(BEA) .. "," .. key(ANA), "switched on before this login")
	eq(order(bea), order(ana))
	T.clean(w)
end)

test("own names 2925: the EU's RP and RP-PvP servers are built in; one whose players do not agree is not", function()
	local w = T.newWorld()
	local c = T.rider(w, T.TESTCHAR)
	local S = c.W.SERVER_TYPES
	eq(S[6943], "EU-RPPvP") eq(S[6951], "EU-RPPvP") eq(S[6944], "EU-RP") eq(S[6952], "EU-RP")
	eq(S[6936], nil)
	T.clean(w)
end)
