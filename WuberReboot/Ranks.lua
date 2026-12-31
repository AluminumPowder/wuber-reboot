-- Adapted from Wuber Core/Stats.lua, copyright (c) 2026 Anita Lift. GPL-3.0-only.
-- Wuber Reboot, 2026-12-31. Use local statistics and English display names.
local _,W=...
W.TIERS = { { name = "Bronze", at = 3 }, { name = "Silver", at = 10 }, { name = "Gold", at = 25 } }

-- The rider's level 0..3 (0: none yet), from `rides` or the lifetime total.
function W.Tier(rides)
	rides = tonumber(rides) or W.db.rides
	local tier = 0
	for i, t in ipairs(W.TIERS) do
		if rides >= t.at then tier = i end
	end
	return tier
end

-- "Bronze", "Silver", "Gold"; "New rider" for 0.
function W.TierName(t)
	t = tonumber(t) or 0
	local e = W.TIERS[t]
	return e and e.name or "New rider"
end

W.TOP_RANK_RUNG = 9
W.RANKS = {
	{ at = 0, title = "Learner" },
	{ at = 10, title = "Cabbie" },
	{ at = 50, title = "Black Cab" },
	{ at = 250, title = "Chauffeur" },
	{ at = 1000, title = "Has The Knowledge" },
	{ at = 2000, title = "Been Busy, Mate?" },
	{ at = 3000, title = "2 Mins Away" },
	{ at = 4000, title = "Free Mints" },
	{ at = 5000, title = "Knows a Shortcut" },
	{ at = 10000, title = "Card Machine's Broken" },
	{ at = 20000, title = "High Mileage" },
	{ at = 30000, title = "Epic Wuber Driver" },
	{ at = 40000, title = "The Dispatcher" },
	{ at = 50000, title = "Lord of the Rift" },
	{ at = 75000, title = "Cosmic Cabbie" },
	{ at = 99999, title = "Literally Uber" },
}

function W.RankOf(count)
	if type(count) ~= "number" or count ~= count or count < 0 then return nil end
	local rung = 1
	for i = 2, #W.RANKS do
		if count >= W.RANKS[i].at then rung = i end
	end
	local nxt = W.RANKS[rung + 1]
	return rung, W.RANKS[rung].title, nxt and nxt.at or nil
end
