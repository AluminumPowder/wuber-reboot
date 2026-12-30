-- (3.0.3) The place the rider looks at: one table question in K.POLL s names it, so its drivers are all told at once, also in a crowd
-- where a table holds a part of the drivers (Net.RingTurn placeDue). Loaded by tests/run.lua with its helper table T.
local T = ...
local test, eq, ok = T.test, T.eq, T.ok
local R = dofile(T.dir .. "/lib/rings.lua")(T)
local SPOT, OTHER = "Ratchet", "Orgrimmar"

-- drivers who hear each other, a rider in no channel with them who knows the first two; look.chosen / look.picked: what the screens say
local function scene(seed, n, look, dest)
	local w, ds = T.newWorld({ seed = seed }), {}
	for i = 1, n do
		ds[i] = R.driver(w, ("Dr%s%s Turn"):format(string.char(96 + math.ceil(i / 20)), string.char(96 + (i - 1) % 20 + 1)), { rewrite = R.onLists, spot = SPOT, netOnly = true, packed = true, turn = true })
		ds[i].W.Mod("Net.Rings").K.MIN_VER = ds[i].W.VERSION
	end
	T.settle(w)
	for i = 1, n do T.goOnline(ds[i], { price = 16000 }) end
	w:advance(30)
	local r = R.rider(w, T.TESTCHAR, { rewrite = R.onLists, packed = true, turn = true })
	w:splitChannel(r, "lonely")
	r.W.Mod("Net.Rings").K.MIN_VER = r.W.VERSION
	for i = 1, 2 do
		local name = ds[i].player.name
		r.W.db.seenDrivers[r.W.Key(name)] = { name = name, addr = name, at = r.env.time() - 10 - i, place = SPOT }
	end
	r.W.UI.RiderPlaces = function() return look end
	return w, r, ds
end
-- the places of the rider's table questions so far, in order
local function asked(w)
	local out = {}
	for _, m in ipairs(T.msgs(w, "Q", T.TESTCHAR, "WHISPER")) do
		local _, _, f = w.clients[1].W.Decode(m.text)
		if f and f[5] == "l" then out[#out + 1] = { place = f[4] or "", at = m.at } end
	end
	return out
end
local function named(list, place)
	local n = 0
	for _, q in ipairs(list) do if q.place == place then n = n + 1 end end
	return n
end

test("place question: one table question names the place chosen on \"Where to?\", the others ask for every place", function()
	local w, r = scene(31, 4, { chosen = SPOT })
	r.W.UI.Toggle(true)
	w:advance(12)
	local q = asked(w)
	eq(named(q, SPOT), 1, "one question names the place")
	ok(named(q, "") >= 1, "another asks for every place")
	w:advance(150)
	q = asked(w)
	local last
	for _, e in ipairs(q) do
		if e.place == SPOT then ok(not last or e.at - last >= 40, "never twice in K.POLL s") last = e.at end
	end
	ok(named(q, SPOT) >= 2, "and it is asked again later")
	T.clean(w)
end)

test("place question: the place the list is narrowed to counts before the chosen one; no place, no name", function()
	local w, r = scene(32, 4, { picked = SPOT, chosen = OTHER })
	r.W.UI.Toggle(true)
	w:advance(12)
	eq(named(asked(w), SPOT), 1, "the narrowed list's place")
	eq(named(asked(w), OTHER), 0, "not the tile's")
	T.clean(w)
	local w2, r2 = scene(32, 4, {})
	r2.W.UI.Toggle(true)
	w2:advance(60)
	local q = asked(w2)
	ok(#q >= 2, "questions went")
	eq(named(q, ""), #q, "every one for every place, as before")
	T.clean(w2)
end)

test("place question: a place picked while the window is open is asked within some seconds, and tapping about brings no storm", function()
	local look = {}
	local w, r = scene(33, 4, look)
	r.W.UI.Toggle(true)
	w:advance(20)
	eq(named(asked(w), SPOT), 0, "none picked yet")
	look.chosen = SPOT
	w:advance(6)
	eq(named(asked(w), SPOT), 1, "asked at once")
	local before = #asked(w)
	for i = 1, 20 do look.chosen = i % 2 == 0 and SPOT or OTHER w:advance(1) end
	ok(#asked(w) - before <= 4, "twenty taps: " .. #asked(w) - before .. " questions")
	T.clean(w)
end)

test("place question: sixty passed-on drivers of other places do not keep the looked-at place out", function()
	local look = { chosen = SPOT }
	local w, r = scene(34, 2, look)
	r.W.Mod("Net.Base").NETK.REACH_GATE = false -- (listed on the word alone: this is about the cap)
	r.W.Mod("Net.RingTrust").K.TOLD_PER_SENDER = 60
	r.W.UI.Toggle(true)
	w:advance(12)
	local RR, TT, apply = r.W.Mod("Net.RingRider"), r.W.Mod("Net.RingTurn"), nil
	local K, by = RR.K, r.W.Key("Bot Teller")
	K.TOLD_PER_TELLER = 60
	TT.TT.asked[by] = { at = r.W.Mod("Net.Base").now(), rec = {}, why = "poll" }
	local function rows(from, to, prefix)
		local out = {}
		for i = from, to do
			local name = prefix .. string.char(97 + math.floor(i / 26)) .. string.char(97 + i % 26) .. " Told"
			out[#out + 1] = { name = name, key = r.W.Key(name), state = "o", price = 16000, age = 1, mark = 1 }
		end
		return out
	end
	for i = 0, 3 do TT.heard(by, { what = "f", form = "Z", place = OTHER, rows = rows(i * 12, i * 12 + 11, "Oa") }) end
	local by2 = r.W.Key("Bot Second")
	TT.TT.asked[by2] = { at = r.W.Mod("Net.Base").now(), rec = {}, why = "poll" }
	for i = 4, 6 do TT.heard(by2, { what = "f", form = "Z", place = OTHER, rows = rows(i * 12, i * 12 + 11, "Oa") }) end
	eq(RR.inner.toldCount(), K.TOLD_MAX, "the list of passed-on drivers is full")
	K.TOLD_PER_TELLER = 12
	local by3 = r.W.Key("Bot Third")
	TT.TT.asked[by3] = { at = r.W.Mod("Net.Base").now(), rec = {}, why = "poll" }
	TT.heard(by3, { what = "f", form = "Z", place = SPOT, rows = rows(0, 7, "Pl") })
	eq(RR.inner.toldCount(), K.TOLD_MAX + 8, "all eight of the place are listed all the same")
	TT.heard(by3, { what = "f", form = "Z", place = SPOT, rows = rows(8, 19, "Pl") })
	eq(RR.inner.toldCount(), K.TOLD_MAX + 12, "twelve above the cap at most")
	T.clean(w)
end)
