-- tests/perf/long_history_test.lua: a driver with thousands of rides in the log pays nothing for them at every payment, buyer's ask and
-- minute's tick (3.0.2): the log's readers keep what they read and look at the new lines only.
--   1. the garbage of one payment, and of one ask heard in chat, with 9,000 rides in the log (before: 7 MB and more each);
--   2. what the log's readers say after hundreds of random changes is what they say when they read all of it anew.
local T = ...
local H, test, eq, ok = T.H, T.test, T.eq, T.ok
local allocKB = dofile(T.dir .. "/lib/alloc.lua")(H)

local SYL = { "ka", "ro", "min", "tha", "lor", "ven", "dra", "su", "bel", "gar", "nym", "ost", "qui", "fen", "wyr", "zul" }
local function nameOf(i)
	local x, a = i + 40000, ""
	for _ = 1, 4 do a, x = a .. SYL[x % 16 + 1], math.floor(x / 16) end
	return a:sub(1, 1):upper() .. a:sub(2) .. " Rid" .. SYL[i % 16 + 1]
end

-- a driver's window with n rides in the saved log, over 60 days, by n * 0.45 riders; every tenth line is a tip in a second trade
local function driver(n)
	local rides, asks = {}, {}
	for i = 1, n do
		local at = H.EPOCH - math.floor((n - i + 1) * 60 * 86400 / n)
		if i % 10 == 0 then rides[i] = rides[i - 1]:gsub("^%d+,%d+,", at .. ",5000,"):gsub(",1$", ",0")
		else rides[i] = ("%d,20000,%s,Undercity,t,20000,1"):format(at, nameOf(i * 7 % math.floor(n * 0.45))) end
	end
	for i = 1, math.min(2500, n) do asks[i] = ("%d,match,%s,m,Undercity,LF summon"):format(H.EPOCH - (2501 - i) * 700, nameOf(i)) end
	local w = T.newWorld({ frameStep = 1 })
	local c = w:addClient("Ana Smith", { spot = "Undercity", class = "WARLOCK",
		saved = { Wuber = { drive = { v = 1, log = { v = 1, rides = rides, asks = asks }, stats = { rides = n, copper = n * 20000, tips = 0 } } } } })
	w:advance(5)
	return w, c, c.W.Drive
end

-- what the console, its rows and the medals ask of the log
local function askAll(DR, name)
	DR.CustomerFacts(name) DR.RecentRides(name) DR.Streak() DR.TonightRides() DR.RidersHelped() DR.MedalStats() DR.MoreGold()
	DR.LogTotals(DR.LogSince("today"))
end

test("long history: a payment and an ask heard cost no more with 9,000 rides in the log than their own line", function()
	local w, _, DR = driver(9000)
	eq(#DR.Log().rides, 9000, "setup: the log is read")
	askAll(DR, nameOf(7))
	local i = 0
	local function mean(fn) return allocKB(function() for _ = 1, 5 do i = i + 1 fn(i) askAll(DR, nameOf(7)) end end) / 5 end
	local paid = mean(function(k) DR.LogRide(20000 + k, nameOf(5000 + k), "t", 20000, "1") end)
	ok(paid < 250, ("one payment, and everything that is read after it: %.0f KB of garbage"):format(paid))
	local tip = mean(function(k) DR.LogRide(5000 + k, nameOf(5000 + k - 1), "t", 20000, "0") end)
	ok(tip < 250, ("one tip in a second trade: %.0f KB of garbage"):format(tip))
	local ask = mean(function(k) DR.LogAsk("match", nameOf(6000 + k), "lf summon", true) end)
	ok(ask < 250, ("one ask heard in public chat: %.0f KB of garbage"):format(ask))
	T.clean(w)
end)

local function text(v)
	if type(v) ~= "table" then return tostring(v) end
	local keys, out = {}, {}
	for k in pairs(v) do keys[#keys + 1] = k end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	for i, k in ipairs(keys) do out[i] = tostring(k) .. "=" .. text(v[k]) end
	return "{" .. table.concat(out, ",") .. "}"
end

for seed = 1, 6 do
	test("long history: the kept answers are those of a log read anew, random changes " .. seed, function()
		local s = seed * 7919 + 1
		local function r(a, b) s = (s * 16807) % 2147483647 return a + s % (b - a + 1) end
		local w, c, DR = driver(0)
		local names = { "Bo Ash", "Cy Bee", "Di Coe", "Ed Doe", "Fi Eve", "Gus Fox", "Hal Gil", "Ida Hu" }
		local clock = H.EPOCH + 1000
		c.env.time = function(t) if t then return os.time(t) end return clock end
		c.env.GetServerTime = function() return clock end
		c.env.date = function(f, t) return os.date(f, t or clock) end
		DR.LOG_MAX_LINES.rides, DR.LOG_MAX_LINES.team, DR.LOG_MAX_LINES.asks = r(20, 60), r(8, 30), r(10, 40) -- (full early: lines go off the front)
		local MARK = { "1", "0", "h", "0" } -- (and none)
		local changes = {
			function() DR.LogRide(r(0, 5) * 10000, names[r(1, #names)], r(1, 4) == 1 and "m" or "t", r(0, 3) * 10000, MARK[r(1, 5)]) end,
			function() DR.LogRide(r(1, 5) * 5000, names[r(1, 3)], "t", 10000, "0") end,
			function() DR.LogTeamRide(r(0, 5) * 10000, names[r(1, #names)], "bea jones", "bea jones", MARK[r(1, 5)]) end,
			function() DR.LogAsk("match", names[r(1, #names)], "lf summon", true) end,
		}
		local rare = {
			function() c.W.Fire("DRIVE_BACK", names[r(1, #names)]:lower(), r(1, 3) * 5000) end, -- gold goes back: a line changes or goes
			function() DR.Log().shift = { start = clock - r(0, 5000), stop = r(1, 2) == 1 and clock or nil } end,
			function() DR.ResetEarnings() end,
			function() local g = { name = names[r(1, #names)], guildHouse = true } DR.LogGuildRide(g, 0) DR.LogGuildRide(g, 5000) end,
			function() DR.Log().open[os.date("%Y%m%d%H", clock - r(0, 40) * 3600)] = 30 end,
			function() clock = clock + 86400 * r(1, 2) end,
		}
		local function answers()
			local l, out = DR.Log(), {}
			out[1], out[2] = DR.Streak()
			out[3], out[4], out[5] = DR.RidersHelped(), DR.TonightRides(), DR.MedalStats()
			local more = DR.MoreGold()
			out[6], out[7] = more[l.rides], more[l.team]
			out[8], out[9] = DR.LogTotals(DR.LogSince("today")), DR.LogTotals(DR.LogSince(3), "crew")
			for i, n in ipairs(names) do out[10 + i] = { DR.CustomerFacts(n), DR.RecentRides(n), DR.RideCount(n) } end
			out[30] = DR.Customers()
			return text(out)
		end
		for step = 1, 150 do
			if r(1, 3) > 1 then clock = clock + r(1, 1500) end
			if r(1, 12) == 1 then rare[r(1, #rare)]() else changes[r(1, #changes)]() end
			if r(1, 3) == 1 then
				local kept = answers()
				-- the same lines in new lists: every reader starts at the first line again
				local l = DR.Log()
				for _, k in ipairs({ "rides", "team", "asks" }) do
					local copy = {}
					for i, line in ipairs(l[k]) do copy[i] = line end
					l[k] = copy
				end
				if step % 2 == 0 then eq(kept, answers(), "step " .. step) end
			end
		end
		T.clean(w)
	end)
end
