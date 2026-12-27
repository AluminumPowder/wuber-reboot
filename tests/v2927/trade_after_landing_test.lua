local T = ...
local test, eq, ok = T.test, T.eq, T.ok

-- The trade for a rider who has landed opens one second after the landing. When no trade window comes (the rider's screen is
-- still loading) it is asked for again after two seconds, three times at most; a trade that did open keeps the old pace.
local function ride(open)
	local w = T.newWorld()
	local a = T.driver(w, T.ANITA, { spot = "Ratchet", shards = 9 })
	local r = T.rider(w, nil, { spot = "Orgrimmar" })
	T.settle(w)
	T.goOnline(a)
	w:advance(3)
	ok(T.requestVia(r, "anita lift"), "the rider books")
	w:advance(8)
	local DR = a.W.Drive
	local c = DR.customers[r.W.myKey]
	ok(c and c.state == "joined", "in the group")
	local at, real = {}, a.env.InitiateTrade
	a.env.InitiateTrade = function(unit)
		at[#at + 1] = a.W.Now() - c.arrivedAt
		if open(#at) then real(unit) end
	end
	c.tries, c.caster = 1, a.W.myKey
	DR.SetState(c, "summoning")
	w:move(r.player.name, "Ratchet")
	for _ = 1, 100 do
		w:advance(0.1)
		if c.state == "arrived" then break end
	end
	eq(c.state, "arrived", "landed")
	return w, a, r, c, at
end

test("landed: the trade opens about a second later, once", function()
	local w, a, _, _, at = ride(function() return true end)
	w:advance(0.8)
	eq(#at, 0, "not before the second is over")
	w:advance(0.5)
	eq(#at, 1, "then at once")
	ok(at[1] >= 1 and at[1] <= 1.3, "a second after landing: " .. tostring(at[1]))
	ok(a.W.Drive.trade and a.W.Drive.trade.ours, "it is known as the trade Wuber asked for")
	w:advance(15)
	eq(#at, 1, "an open trade is not asked for again")
	T.clean(w)
end)

test("landed: no trade window came, so it is asked for again two seconds later", function()
	local w, a, _, c, at = ride(function(n) return n >= 2 end)
	w:advance(5)
	eq(#at, 2, "a second time")
	ok(at[2] - at[1] >= 2 and at[2] - at[1] <= 3.1, "soon: " .. tostring(at[2] - at[1]))
	ok(a.W.Drive.trade, "the trade is open")
	eq(c.tradeTries, 1, "the one that missed is not held against the rider")
	T.clean(w)
end)

test("landed: a rider who cannot trade is not asked without end", function()
	local w, _, _, _, at = ride(function() return false end)
	w:advance(15)
	eq(#at, 4, "the first and three more")
	w:advance(60)
	eq(#at, 5, "and the second try of before, twenty seconds later; then no more")
	T.clean(w)
end)

test("landed: a trade the rider closed is opened again after twenty seconds, not after two", function()
	local w, a, r, _, at = ride(function() return true end)
	w:advance(3)
	eq(#at, 1, "opened")
	r.env.CancelTrade()
	w:advance(12)
	ok(not a.W.Drive.trade, "closed")
	eq(#at, 1, "left alone")
	w:advance(12)
	eq(#at, 2, "once more")
	T.clean(w)
end)

test("landed: switched off, or given as a gift in that second, no trade opens", function()
	local w, a, _, _, at = ride(function() return true end)
	a.W.db.drive.opts.autoTrade = false
	w:advance(10)
	eq(#at, 0, "switched off")
	local w2, _, _, c2, at2 = ride(function() return true end)
	c2.gifted = true
	w2:advance(10)
	eq(#at2, 0, "a gift")
end)
