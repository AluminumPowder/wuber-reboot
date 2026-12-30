-- tests/layout/deal.lua: did the shares of a run that was cut into N processes (tools/layout-check.lua --deal N) do the whole of it? Each
-- share (tests/layout/run.lua, opts.share) says what it was dealt; only what they say together proves that no screen was lost on the way.
--   local J = dofile("tests/layout/deal.lua")(n)     n: the shares each run was cut into
--   J.expect(run)                                    this run was cut
--   J.says(run, share, k, n, all, mine, tour)        one share's own word: share "k/n" as it was started, then what it answered: its number,
--                                                    of how many, how many declared shots there are and are its own, and the tour: "here", "-" (another share has it) or "none" (nobody was asked for it)
--   J.took(run, shot)                                one declared shot it went to
--   J.problems() -> { "<run>: <why>", ... }, runs, shares, shots       no problem: every share answered, the tour ran once, and every
--                                                    declared shot there is was gone to once
return function(n)
	local J, runs, order = {}, {}, {}
	function J.expect(run)
		if not runs[run] then runs[run] = { n = 0, mine = 0, took = 0, tours = 0, none = 0, seen = {}, shots = {} } order[#order + 1] = run end
	end
	function J.says(run, share, k, of, all, mine, tour)
		J.expect(run)
		local d = runs[run]
		if share ~= tostring(k) .. "/" .. tostring(of) or of ~= n then d.bad = d.bad or ("share " .. tostring(share) .. " answered as " .. tostring(k) .. "/" .. tostring(of)) end
		if d.seen[k] then d.bad = d.bad or ("share " .. tostring(share) .. " answered twice") end
		if d.all and d.all ~= all then d.bad = d.bad or ("the shares were dealt different lists (" .. d.all .. " and " .. tostring(all) .. " declared shots)") end
		d.seen[k], d.n, d.all, d.mine = true, d.n + 1, all, d.mine + (mine or 0)
		if tour == "here" then d.tours = d.tours + 1 end
		if tour == "none" then d.none = d.none + 1 end
	end
	function J.took(run, shot)
		J.expect(run)
		local d = runs[run]
		if d.shots[shot] then d.bad = d.bad or (shot .. " was taken by two shares") end
		d.shots[shot], d.took = true, d.took + 1
	end
	function J.problems()
		local out, shares, shots = {}, 0, 0
		for _, run in ipairs(order) do
			local d = runs[run]
			local why = d.bad
				or d.n ~= n and (d.n .. " of its " .. n .. " shares answered")
				or not (d.tours == 1 and d.none == 0 or d.none == n) and ("the tour ran in " .. d.tours .. " shares, not in one")
				or (d.mine ~= d.all or d.took ~= d.all) and ("the shares took " .. d.took .. " of the " .. d.all .. " declared shots")
			if why then out[#out + 1] = run .. ": " .. why end
			shares, shots = shares + d.n, shots + d.took
		end
		return out, #order, shares, shots
	end
	return J
end
