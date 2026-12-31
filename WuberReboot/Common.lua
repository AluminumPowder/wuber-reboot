-- Wuber 4.2.0, Copyright (c) 2026 Anita Lift. GPL-3.0-only.
-- Adapted for Wuber Reboot, 2026-12-31. Source ranges in PROVENANCE.md.
local _, W = ...
local function secret(v)
	-- (memory and speed pass) nil holds nothing: never secret, and it is what most of the questions are about (the
	-- second answer of a call that gave one, a field that is not there), so the client is not asked
	if type(v) == "nil" or not issecretvalue then return false end -- (type() is allowed on a secret; == is not)
	local ok, is = pcall(issecretvalue, v)
	return not ok or is == true
end

function W.Plain(v)
	if secret(v) then return nil end
	return v
end

-- W.Str / W.Num answer the same as "W.Plain first, then the type": a value of the wrong type is nil whether it is secret or
-- not, so it is turned away at once (type() is allowed on a secret); only a string or a number is asked about secrecy,
-- and only a plain one is compared. They are called thousands of times in one redraw, hence no call through W.Plain.
function W.Str(v)
	if type(v) ~= "string" then return nil end
	if secret(v) then return nil end
	if v ~= "" then return v end
	return nil
end

function W.Num(v)
	if type(v) ~= "number" then return nil end
	if secret(v) then return nil end
	if v == v then return v end
	return nil
end
function W.Sep()
	local c = Constants and Constants.CharacterNameSeparatorConsts
	local sep = c and c.CHARACTERNAME_SURNAME_SEPARATOR
	if type(sep) == "string" and sep ~= "" then return sep end
	return " "
end

-- Our own realm, lower case without spaces ("" when unknown).
local function ownRealm()
	local r
	if type(GetNormalizedRealmName) == "function" then r = W.Str(GetNormalizedRealmName()) end
	if not r and type(GetRealmName) == "function" then r = W.Str(GetRealmName()) end
	return r and r:lower():gsub("[%s%-']", "") or ""
end

-- Whether the text after a name's last "-" is a realm: our own
-- realm; or a Forever server node, which always carries digits or starts "CAMWOW", with or
-- without spaces ("CAMWOW EU4 Realm 7", "CAMWOWEU4Realm7PvE"). Name parts never hold digits.
function W.IsRealmTail(tail)
	tail = W.Str(tail)
	if not tail or tail == "" then return false end
	local low = tail:lower()
	local realm = ownRealm()
	if realm ~= "" and low:gsub("[%s%-']", "") == realm then return true end
	return low:find("%d") ~= nil or low:find("^camwow") ~= nil
end

-- A name without its realm and in "First Surname" form, as typed: "Dan-CAMWOWEU4Realm7PvE"
-- -> "Dan"; "Ana-Smith" -> "Ana Smith"; "Jean-Luc Picard" stays; "Jean-Luc-Picard" (the
-- macro spelling) -> "Jean-Luc Picard" (the last "-" of a name without spaces parts it).
function W.SplitName(name)
	name = W.Str(name)
	if not name then return nil end
	-- no "-" in it: none of the three rules below can apply, the name stays as it is
	if not name:find("-", 1, true) then return name end
	local person = name:match("^(%S+ %S+)%-.+$")
	if person then return person end
	local base, tail = name:match("^(.-)%-([^%-]+)$")
	if base and base ~= "" and W.IsRealmTail(tail) then name = base end
	if not name:find(" ", 1, true) then
		local first, last = name:match("^(.+)%-([^%-]+)$")
		if first and first ~= "" then name = first .. " " .. last end
	end
	return name
end

-- One spelling per player, whatever the game hands over: "Ana Smith", "Ana-Smith" and
-- "Ana Smith-OurRealm" are all "ana smith". On WoW Forever the realm is the server node
-- ("CAMWOW EU4 Realm 5"), which differs between characters who can still whisper each other
-- by name, so any realm is dropped. A hyphen inside a name part stays ("jean-luc picard").
-- (A name without a "-" has one key for good: nothing in it depends on the realm, so the answer is kept per spelling. A name
-- with a "-" may end in our own realm, which the game can still be telling us late, so it is worked out every time.)
local keyOf, keyCount = {}, 0
local keyHyphen, keyHyphenCount, keyHyphenRealm = {}, 0, nil
function W.Key(name)
	local plain = W.Str(name)
	if not plain then return nil end
	local cacheable = not plain:find("-", 1, true)
	if cacheable then
		local hit = keyOf[plain]
		if hit ~= nil then return hit or nil end
	else
		local r = type(GetNormalizedRealmName) == "function" and W.Str(GetNormalizedRealmName())
			or (type(GetRealmName) == "function" and W.Str(GetRealmName())) or ""
		if r ~= keyHyphenRealm then keyHyphen, keyHyphenCount, keyHyphenRealm = {}, 0, r end
		local hit = keyHyphen[plain]
		if hit ~= nil then return hit or nil end
	end
	name = W.SplitName(plain)
	if not name then return nil end
	local k = name:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	k = k:gsub("%-+", "-"):gsub(" %-", " "):gsub("%- ", " "):gsub("^%-", ""):gsub("%-$", "")
	if k == "" then k = nil end
	if cacheable then
		if keyCount >= 4000 then keyOf, keyCount = {}, 0 end
		keyOf[plain] = k or false
		keyCount = keyCount + 1
	else
		if keyHyphenCount >= 2000 then keyHyphen, keyHyphenCount = {}, 0 end
		keyHyphen[plain] = k or false
		keyHyphenCount = keyHyphenCount + 1
	end
	return k
end

-- A unit's full name. Forever: the player's own UnitName carries both parts in its first
-- return; every other unit returns first name and surname separately.
function W.UnitName(unit)
	if type(UnitName) ~= "function" or not unit then return nil end
	local ok, first, surname = pcall(UnitName, unit)
	local res
	if ok then
		first, surname = W.Str(first), W.Str(surname)
		if first and first ~= UNKNOWNOBJECT and first ~= UNKNOWN and first ~= "Unknown" then
			res = surname and (first .. W.Sep() .. surname) or first
		end
	end
	return res
end
-- A network number: digits only, at most 9 of them, else nil. (tonumber would also take
-- "inf", "nan", "1e9" and "0x10".)
function W.Int(s)
	if type(s) == "number" then
		if s ~= s or s < 0 or s > 999999999 or s % 1 ~= 0 then return nil end
		return s
	end
	if type(s) ~= "string" or not s:match("^%d+$") or #s > 9 then return nil end
	return tonumber(s)
end

-- "a~b~~c" -> { "a", "b", "", "c" } (empty fields kept, nothing extra at the end).
function W.Split(text)
	local out = {}
	if type(text) ~= "string" then return out end
	for field in (text .. "~"):gmatch("(.-)~") do out[#out + 1] = field end
	return out
end

-- 52500 -> "5g 25s"; 5000 -> "50s"
function W.Money(copper)
	copper = math.floor((tonumber(copper) or 0) + 0.5)
	if copper <= 0 then return "free" end
	local g = math.floor(copper / 10000)
	local s = math.floor(copper % 10000 / 100)
	local c = copper % 100
	local out = {}
	if g > 0 then out[#out + 1] = g .. "g" end
	if s > 0 then out[#out + 1] = s .. "s" end
	if c > 0 then out[#out + 1] = c .. "c" end
	return table.concat(out, " ")
end

-- "5" and "5g" are five gold; "50s", "2g 50s", "2.5g" work too. Copper, or nil.
function W.ParseMoney(text)
	if type(text) ~= "string" then return nil end
	local t = text:lower():gsub("%s+", "")
	if t == "" then return nil end
	if t:match("^%d*%.?%d+$") then
		local bare = tonumber(t)
		if not bare or bare > 99999 then return nil end
		return math.floor(bare * 10000 + 0.5)
	end
	if t:gsub("[%d%.]+[gsc]", "") ~= "" then return nil end
	local total, any = 0, false
	for amount, unit in t:gmatch("([%d%.]+)([gsc])") do
		local n = tonumber(amount)
		if not n then return nil end
		total = total + n * (unit == "g" and 10000 or (unit == "s" and 100 or 1))
		any = true
	end
	if not any or total > 999999999 then return nil end
	return math.floor(total + 0.5)
end

-- Plain text, cut on a UTF-8 boundary.
function W.Clean(text, max)
	text = tostring(text or ""):gsub("|", ""):gsub("[\r\n\t~]+", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	max = max or 60
	if #text > max then
		local cut = max
		while cut > 0 do
			local b = text:byte(cut + 1)
			if not b or b < 128 or b >= 192 then break end
			cut = cut - 1
		end
		text = text:sub(1, cut)
	end
	return text
end

local str, num, plain = W.Str, W.Num, W.Plain
local function call(f, ...) local ok,v=pcall(f,...) if ok then return v end end
-- Our faction as the beacon carries it: "H", "A" or "".
function W.Faction()
	if type(UnitFactionGroup) ~= "function" then return "" end
	local f = str(call(UnitFactionGroup, "player"))
	if f == "Horde" then return "H" end
	if f == "Alliance" then return "A" end
	return ""
end

function W.Online(unit)
	if not unit or type(UnitIsConnected) ~= "function" then return true end
	local ok, v = pcall(UnitIsConnected, unit)
	if not ok then return true end
	return W.Plain(v) ~= false
end

-- A group member the game says is dead or a ghost. The game never shows its summon window to the dead (its
-- CONFIRM_SUMMON dialog has no whileDead), so a summon would be wasted. Unknown: not dead.
function W.Dead(unit)
	local fn = rawget(_G, "UnitIsDeadOrGhost")
	if not unit or type(fn) ~= "function" then return false end
	local ok, v = pcall(fn, unit)
	return ok and W.Plain(v) == true
end

local function knownSpell(name)
	if type(name) ~= "string" or name == "" then return false end
	local info = C_Spell and C_Spell.GetSpellInfo
	if type(info) ~= "function" then return false end
	local ok, found = pcall(info, name)
	if not ok then return false end
	if issecretvalue then
		local okS, is = pcall(issecretvalue, found)
		if not okS or is == true then return false end
	end
	return found ~= nil
end
function W.KnowsRitual()
    local known=(C_SpellBook and C_SpellBook.IsSpellKnown) or IsPlayerSpell or IsSpellKnown
    if type(known)=="function" then
        local ok,v=pcall(known,698)
        if ok and W.Plain(v)~=nil then return W.Plain(v)==true end
    end
    local name=C_Spell and C_Spell.GetSpellName
    return knownSpell("Ritual of Summoning") or (name and knownSpell(W.Str(call(name,698))))
end

function W.Shards()
	local count = (C_Item and C_Item.GetItemCount) or rawget(_G, "GetItemCount")
	if type(count) ~= "function" then return nil end
	local ok, n = pcall(count, 6265)
	return ok and num(n) or nil
end

local NETK = {MAX_BYTES=240}
local KINDS = { L=true,T=true, Q=true, D=true, X=true, R=true, A=true, C=true, F=true, N=true }
W.PROTO=1
local function clamp(n,low,high) return math.max(low,math.min(n,high)) end
local localInt=W.Int

local function field(v, limit)
	v = plain(v)
	if v == nil then return "" end
	if type(v) == "number" then
		local n = localInt(v) or 0
		return string.format("%d", clamp(n, 0, 999999999))
	end
	if type(v) == "boolean" then return v and "1" or "0" end
	return W.Clean(tostring(v), limit)
end

-- One message as text, never more than 255 bytes: numbers are sent as whole numbers
-- (0..999999999), text fields are cleaned (W.Clean: no "~", "|" or line breaks) and
-- shortened if need be.
function W.Encode(kind, ...)
	local n = select("#", ...)
	local args = { ... }
	local limit = 60
	while true do
		local parts = { W.Clean(kind, 4), tostring(W.PROTO) }
		for i = 1, n do parts[#parts + 1] = field(args[i], limit) end
		local text = table.concat(parts, "~")
		if #text <= NETK.MAX_BYTES then return text end
		if limit <= 0 then return text:sub(1, NETK.MAX_BYTES) end
		limit = math.max(0, limit - 8) -- shorten the text fields, keep every field
	end
end

-- A message's kind, protocol version and fields (a list of strings, empty ones kept), or
-- nil for anything that is not a Wuber message this version understands.
function W.Decode(text)
	text = str(text)
	if not text or #text > NETK.MAX_BYTES then return nil end
	local p = W.Split(text)
	local kind, proto = p[1], W.Int(p[2])
	if not (kind and KINDS[kind] and proto) then return nil end
	if proto ~= W.PROTO then return nil end
	local fields = {}
	for i = 3, #p do fields[#fields + 1] = p[i] end
	return kind, proto, fields
end

-- A ride id: six random letters.
function W.NewRideId()
	local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
	local out = {}
	for i = 1, 6 do
		local k = math.random(1, #letters)
		out[i] = letters:sub(k, k)
	end
	return table.concat(out)
end
