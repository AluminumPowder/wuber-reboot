-- 3.0.3: a driver's "closed" on the channel (X) goes out ahead of everything that waits in the line. Ten riders who waited are refused by
-- whisper, a second each, and behind them the X came seven seconds late: until then all others saw an open driver and went on asking.
-- What is waiting to say "open" when the driver closes, or "closed" when they open again, says the new thing instead: the last word
-- anybody hears is the true one. Every refusal still goes, and nothing else changes places.
-- Loaded by tests/run.lua with its helper table T.
local T = ...
local test, eq, ok = T.test, T.eq, T.ok
local Swarm = dofile(T.dir .. "/lib/swarm.lua")(T.H)
local release = dofile(T.dir .. "/lib/release_dir.lua")(T)

-- A driver who invites by hand, with their window; riders with theirs open, the first `waiting` of them in the queue (gap s apart)
local function scene(o)
	local s = { w = T.newWorld({ seed = o.seed or 3 }), rs = {}, n = o.riders or 14 }
	local w = s.w
	w.channelCycle, w.channelSlots, w.channelLimit = true, true, 20
	s.d = T.driver(w, T.ANITA, { spot = "Orgrimmar", shards = 5 })
	for i = 1, s.n do
		s.rs[i] = Swarm.addClient(w, "Ri" .. string.char(97 + i) .. " Er", { light = true, spot = "Ratchet", addonDirs = o.dir and { Wuber = o.dir } or nil })
	end
	w:advance(30)
	T.goOnline(s.d, { price = 16000 })
	w:advance(90)
	for _, r in ipairs(s.rs) do Swarm.setWindow(r, true) end
	w:advance(60)
	s.key = s.d.W.Key(T.ANITA)
	for i, r in ipairs(s.rs) do ok(r.W.drivers[s.key], "control: rider " .. i .. " lists the driver") end
	s.d.W.Drive.opts().autoInvite = false
	for i = 1, o.waiting or 0 do ok(s.rs[i].W.RequestRide(s.key), "control: asked") w:advance(o.gap or 1.5) end
	w:advance(o.rest or 5)
	s.t, s.since = w.time, #w.addonLog
	return s
end
-- What the driver sent since: { at, kind, chan, who, text }
local function sent(s)
	local out = {}
	for i = s.since + 1, #s.w.addonLog do
		local e = s.w.addonLog[i]
		if e.from == T.ANITA then
			out[#out + 1] = { at = e.at - s.t, kind = e.text:match("^%w+"), chan = e.chatType, who = e.chatType == "CHANNEL" and e.channel or e.target, text = e.text, res = e.result }
		end
	end
	return out
end
local function of(list, kind, chan)
	local out = {}
	for _, m in ipairs(list) do if m.kind == kind and m.chan == chan then out[#out + 1] = m end end
	return out
end
local function lists(s, r) return r.W.drivers[s.key] ~= nil end
-- Lets secs go by; which riders came to list the driver (again), and when the last one dropped them
local function watch(s, secs)
	local was, back, last = {}, 0, nil
	for i, r in ipairs(s.rs) do was[i] = lists(s, r) end
	for _ = 1, secs * 10 do
		s.w:advance(0.1)
		for i, r in ipairs(s.rs) do
			local on = lists(s, r)
			if on and not was[i] then back = back + 1 elseif was[i] and not on then last = s.w.time - s.t end
			was[i] = on
		end
	end
	return back, last
end
local function stop(s) ok(s.d.W.Driver.SetOnline(false) ~= false, "Stop") end
local function open(s) ok(s.d.W.Driver.SetOnline(true) ~= false, "open") end
local function refused(s, n)
	local got, seen = of(sent(s), "N", "WHISPER"), {}
	for _, m in ipairs(got) do ok(m.text:find("~closed", 1, true), m.text) ok(not seen[m.who], "one refusal each") seen[m.who] = true end
	eq(#got, n, "every refusal went out")
	for i = 1, n do eq(s.rs[i].W.ride.state, "declined", "rider " .. i .. " knows") eq(s.rs[i].W.ride.reason, "closed", "and why") end
end
-- nothing the driver said to anybody (on a channel, or by whisper) ends with the wrong word
local function lastWord(s, kind)
	local last = {}
	for _, m in ipairs(sent(s)) do if m.kind == "D" or m.kind == "X" then last[m.chan .. " " .. tostring(m.who):lower()] = m end end
	ok(next(last), "control: something was said")
	for who, m in pairs(last) do eq(m.kind, kind, "the last word to " .. who .. " at " .. m.at) end
end

---------------------------------------------------------------------------
-- How soon
---------------------------------------------------------------------------

for _, x in ipairs({ { "nobody waits", 0 }, { "three riders wait", 3 }, { "ten riders wait", 10 }, { "ten riders wait who have just asked, their answers still in the line", 10, 0.3, 2 } }) do
	test("closed first 303: everybody hears it within a second: " .. x[1], function()
		local s = scene({ waiting = x[2], gap = x[3], rest = x[4] })
		stop(s)
		local back, last = watch(s, 40)
		local X = of(sent(s), "X", "CHANNEL")
		eq(#X, 1, "one X on the channel")
		ok(X[1].at < 0.9, "at once: " .. X[1].at)
		ok(X[1].text:match("^X~1~*%d+$"), "in the words of before: " .. X[1].text)
		ok(last and last < 1.1, "the last rider drops the driver after " .. tostring(last))
		eq(back, 0, "and nobody lists them again")
		refused(s, x[2])
		lastWord(s, "X")
		T.clean(s.w)
	end)
end

test("closed first 303: older versions hear it the same way", function()
	for _, v in ipairs({ "2.9.31", "3.0.0" }) do
		local dir = release("v" .. v)
		ok(dir, "control: " .. v .. " is there")
		local s = scene({ waiting = 8, riders = 10, dir = dir })
		stop(s)
		local back, last = watch(s, 30)
		ok(last and last < 1.1, v .. ": within a second: " .. tostring(last))
		eq(back, 0, v .. ": and nobody lists them again")
		refused(s, 8)
		T.clean(s.w)
	end
end)

test("closed first 303: a /reload two seconds after the Stop, with ten refusals waiting, loses no X", function()
	local s = scene({ waiting = 10 })
	stop(s)
	s.w:advance(2)
	s.d = s.w:reload(s.d)
	s.w:advance(1)
	for i, r in ipairs(s.rs) do eq(lists(s, r), false, "rider " .. i .. " knows") end
	s.w:advance(30)
	eq(s.d.W.Drive.IsOpen(), false, "still closed")
	for i, r in ipairs(s.rs) do eq(lists(s, r), false, "rider " .. i .. " still does") end
	T.clean(s.w)
end)

---------------------------------------------------------------------------
-- The last word is the true one
---------------------------------------------------------------------------

for _, after in ipairs({ 0, 0.5, 1.5, 9 }) do
	test("closed first 303: open again " .. after .. " s after the Stop: the last word is open, for everybody", function()
		local s = scene({ waiting = 10 })
		stop(s)
		if after > 0 then s.w:advance(after) end
		open(s)
		watch(s, 60)
		lastWord(s, "D")
		for i, r in ipairs(s.rs) do ok(lists(s, r), "rider " .. i .. " lists them") eq(r.W.drivers[s.key].state, "open", "as open") end
		refused(s, 10)
		T.clean(s.w)
	end)
end

test("closed first 303: riders who hear no channel: the last word by whisper is true too, after a Stop and after a second of closed", function()
	for _, x in ipairs({ { false }, { true, 0 }, { true, 0.4 }, { true, 3 } }) do
		local s = scene({ waiting = 6, riders = 10 })
		for _, r in ipairs(s.rs) do s.w:splitChannel(r, "lonely") end
		stop(s)
		if x[1] then if x[2] > 0 then s.w:advance(x[2]) end open(s) end
		local back = watch(s, 60)
		if not x[1] then eq(back, 0, "nobody lists them again") end
		for i, r in ipairs(s.rs) do eq(lists(s, r), x[1], "rider " .. i .. (x[1] and " lists them" or " knows") .. " (open again after " .. tostring(x[2]) .. ")") end
		lastWord(s, x[1] and "D" or "X")
		T.clean(s.w)
	end
end)

test("closed first 303: Stop and Open pressed again and again: no flood, every refusal goes, and the end is true", function()
	for _, closed in ipairs({ true, false }) do
		local s = scene({ waiting = 8 })
		for i = 1, closed and 11 or 10 do
			if i % 2 == 1 then stop(s) else open(s) end
			if i == 1 then s.d.W.Driver.SetOnline(false) end -- (pressed twice)
			s.w:advance(0.3)
		end
		watch(s, 60)
		local n = #of(sent(s), "X", "CHANNEL")
		ok(n >= 1 and n <= 4, "X on the channel, for six Stops in three seconds: " .. n)
		lastWord(s, closed and "X" or "D")
		for i, r in ipairs(s.rs) do eq(lists(s, r), not closed, "rider " .. i) end
		refused(s, 8)
		T.clean(s.w)
	end
end)

test("closed first 303: Stop right after a Pause, and closing by itself, are the same", function()
	for _, how in ipairs({ "paused", "itself" }) do
		local s = scene({ waiting = 10 })
		if how == "paused" then
			s.d.W.Drive.SetPaused(true)
			s.w:advance(0.1)
			eq(#of(sent(s), "X", "CHANNEL"), 0, "a pause is no X")
			stop(s)
		else s.d.W.Drive.SetOpen(false, nil, true) end
		local back, last = watch(s, 40)
		local X = of(sent(s), "X", "CHANNEL")
		eq(#X, 1, how .. ": one X") ok(X[1].at < 1.2, how .. ": at " .. X[1].at)
		ok(last < 1.4 and back == 0, how .. ": gone for all after " .. last)
		refused(s, 10)
		lastWord(s, "X")
		T.clean(s.w)
	end
end)

---------------------------------------------------------------------------
-- A channel that does not work just then
---------------------------------------------------------------------------

test("closed first 303: the game throttles the channel: the refusals go on, the X goes once more, and nothing piles up", function()
	local s = scene({ waiting = 10 })
	local send, stopped = s.w.sendAddon, 0
	function s.w.sendAddon(self, client, prefix, text, chan, target)
		if client == s.d and chan == "CHANNEL" and self.time - s.t < 5 then stopped = stopped + 1 return 3 end
		return send(self, client, prefix, text, chan, target)
	end
	stop(s)
	watch(s, 60)
	eq(stopped, 1, "tried once")
	local X = of(sent(s), "X", "CHANNEL")
	eq(#X, 1, "and once more") ok(X[1].at > 15 and X[1].at < 25, "when its echo did not come: " .. X[1].at)
	for i, r in ipairs(s.rs) do eq(lists(s, r), false, "rider " .. i .. " knows") end
	refused(s, 10)
	T.clean(s.w)
end)

test("closed first 303: not in the channel when Stop is pressed: the refusals and the whispers go, and none says open", function()
	local s = scene({ waiting = 10 })
	local W = s.d.W
	W.OnNetwork = function() return false end
	stop(s)
	watch(s, 60)
	eq(#of(sent(s), "X", "CHANNEL"), 0, "nothing on a channel")
	eq(#of(sent(s), "D", "WHISPER"), 0, "no whisper that says open")
	for i, r in ipairs(s.rs) do eq(lists(s, r), false, "rider " .. i .. " knows") end
	refused(s, 10)
	T.clean(s.w)
end)

---------------------------------------------------------------------------
-- The line itself
---------------------------------------------------------------------------

local function botName(i) return "Bot" .. string.char(96 + (i - 1) % 26 + 1) .. (i > 26 and "x" or "") .. " Er" end
-- A driver whose line is full of other things; what leaves, in order, as "kind who"
local function line(o)
	local w = T.newWorld({ seed = 2 })
	w.channelCycle, w.channelSlots, w.channelLimit = true, true, 20
	local d = Swarm.addClient(w, "Lock Test", { light = true, driver = true })
	d.price, d.st = 16000, "open"
	d.W.SetLocalDriver(function()
		if d.W.Char().drive ~= true then return nil end
		return { dest = "Orgrimmar", mapID = 1454, x = 0.5, y = 0.5, price = d.price, service = d.W.Me(), state = d.st, team = 3, seats = 4 }
	end)
	for i = 1, 30 do w:addBot(botName(i), {}) end
	w:advance(20)
	d.W.SetDriving(true)
	w:advance(60)
	local second
	if o.two then -- (somebody was heard on the other name: my sign went there too)
		second = d.W.Mod("Net.Channels").Name(2)
		d.env.JoinTemporaryChannel(second)
		w:advance(3)
	end
	return w, d, second
end
local function fill(d, n)
	local kinds = { { "N", "id", "closed" }, { "A", "id", 16000, 60 }, { "P", "id", 3, 60 }, { "S", "id", "summoning" }, { "Q" }, { "N", "id", "busy" } }
	for i = 1, n do
		local k = kinds[(i - 1) % #kinds + 1]
		d.W.SendTo(botName(i), k[1], k[2] and k[2] .. i, k[3], k[4])
	end
end
local function left(w, name, since)
	local out = {}
	for i = since + 1, #w.addonLog do
		local e = w.addonLog[i]
		if e.from == name then out[#out + 1] = { e.text:match("^%w+") .. " " .. (e.chatType == "CHANNEL" and "#" .. e.channel or e.target), e.at } end
	end
	return out
end

test("closed first 303: everything else in the line keeps its order", function()
	local seen = {}
	for _, close in ipairs({ false, true }) do
		local w, d = line({})
		local since = #w.addonLog
		fill(d, 24)
		if close then d.W.SetDriving(false) end
		w:advance(60)
		local list = {}
		for _, m in ipairs(left(w, "Lock Test", since)) do if m[1]:match("^[NAPS] ") then list[#list + 1] = m[1] end end
		seen[close] = table.concat(list, ", ")
		eq(#list, 20, "all of them went")
		T.clean(w)
	end
	eq(seen[true], seen[false], "the same order with a Stop in between")
end)

test("closed first 303: a line full to the brim loses no refusal for the X", function()
	local w, d = line({})
	local NETK = d.W.Mod("Net.Base").NETK
	local since = #w.addonLog
	local n = 0
	while d.W.QueueLength() < NETK.MAX_QUEUE + 20 and n < 100 do -- (one more ride message would push the last one out)
		n = n + 1
		d.W.SendTo(botName((n - 1) % 30 + 1), "N", "id" .. n, "closed")
	end
	eq(d.W.QueueLength(), NETK.MAX_QUEUE + 20, "control: full")
	d.W.SetDriving(false)
	w:advance(n * 1.5 + 20)
	local N, X = 0, 0
	for _, m in ipairs(left(w, "Lock Test", since)) do if m[1]:match("^N ") then N = N + 1 elseif m[1]:match("^X #") then X = X + 1 end end
	eq(N, n, "every refusal") eq(X, 1, "and the X")
	T.clean(w)
end)

test("closed first 303: a driver who speaks on two names closes on both ahead of the line", function()
	local w, d, second = line({ two = true })
	local since, t = #w.addonLog, w.time
	fill(d, 18)
	ok(d.W.SendChannelOn(second, "D", "Orgrimmar", 1454, 500, 500, 16000, "Lock Test", "open"), "control: a sign waits for the second name")
	d.W.Mod("Net.Beacons").scaleClosed = function() d.W.SendChannelOn(second, "X") end
	d.W.SetDriving(false)
	w:advance(40)
	local X, D = {}, 0
	for _, m in ipairs(left(w, "Lock Test", since)) do
		if m[1]:match("^X #") then X[#X + 1] = m elseif m[1]:match("^D #") then D = D + 1 end
	end
	eq(#X, 2, "an X on each") ok(X[1][1] ~= X[2][1], "of the two") ok(X[2][2] - t < 2.5, "the second after " .. X[2][2] - t)
	eq(D, 0, "and no sign after them")
	T.clean(w)
end)
