-- PriceHead: what the log says of one lot beside `ap` and the mails, so that it can be counted how many of the pieces put up
-- were sold and in what time (owner, 31 Dec 2026). Four kinds of line, the only writer of them:
--   lp  a piece posted (not goods sold by quantity: they have no bid and no version), right after its `ap`
--   ls  sold,  lc  cancelled,  lx  ran out
-- Each is a kind of its own and never a longer old line: the app skips a kind it does not know, but it drops an `ap` or `as` with
-- a field too many whole, so a player whose addon is newer than the server would lose the sale. The fields: docs/FORMAT.md.
--
-- When a lot was sold only the game itself says, in the moment (its message) or while its gold is on the way (the list of the
-- player's own auctions, read when something else asked for it). The sale's mail does not: its 30 days begin when the
-- player looks at it, so all the sales of a night seem to be sent in the minute they are read (checked on 937 mails, 31 Dec).
local _, ns = ...
local DB
ns.bindDB(function(d) DB = d end)
local MESSAGE, LIST, MAIL = 1, 2, 3                -- how it is known
local LIST_EVERY = 2                              -- seconds between two reads of the list
local SAME = 600                                  -- the moment the gold comes, told again in another look, moves by less
local SOLD_KEPT = 2 * 86400

-- The version of a piece as its link has it: item level, suffix (of the old kind) and "b<bonus ids>:m<modifiers>", in the order of
-- the app's own keys; a caged pet "p<species>-<level>-<quality>". Empty: the game did not say. Nothing else of the link is
-- written: further on it names the player who made the piece.
local function version(link)
  if type(link) ~= "string" then return "", "", "" end
  local species, level, quality = link:match("battlepet:(%d+):(%d+):(%d+)")
  if species then return "", 0, "p" .. species .. "-" .. level .. "-" .. quality end
  local body = link:match("item:([^|]*)")
  if not body then return "", "", "" end
  local f = {}
  for part in (body .. ":"):gmatch("([^:]*):") do f[#f + 1] = tonumber(part) or 0 end
  local at, bonus, mods, out = 13, {}, {}, {}
  for i = 1, f[at] or 0 do bonus[i] = f[at + i] end
  at = at + #bonus + 1
  for i = 1, f[at] or 0 do
    local kind, value = f[at + 2 * i - 1], f[at + 2 * i]
    if kind and value then mods[#mods + 1] = { kind, value } end
  end
  table.sort(bonus)
  table.sort(mods, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
  for i, m in ipairs(mods) do mods[i] = m[1] .. "-" .. m[2] end
  if #bonus > 0 then out[1] = "b" .. table.concat(bonus, ".") end
  if #mods > 0 then out[#out + 1] = "m" .. table.concat(mods, ".") end
  local get = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo
  local ok, ilvl = pcall(get or tostring, link)
  return ok and type(ilvl) == "number" and ilvl > 0 and ilvl or "", f[7] or 0, table.concat(out, ":")
end

local function nameIn(link)                       -- without the mark of a reagent's quality (Retail)
  local name = type(link) == "string" and link:match("%[(.-)%]")
  return name and name:gsub("%s*|A.-|a", "") or nil
end

-- The two callers ask whether it is there: an addon updated while the game runs has this file only after a restart, not a /reload.
local Lots = {}
ns.Lots = Lots

-- p: what Post.lua keeps of a post; bid and buyout are for one piece, 0: none
function Lots.posted(p, qty, auction)
  ns.LogQuiet("lp", p.id, p.name, qty, p.bid, p.price, p.hours, p.house, auction or "", version(p.link))
end

-- a piece back in the mail; plain goods are told by their `ae` / `ac` line alone
function Lots.back(expired, id, name, qty, sent, link)
  local level, suffix, rest = version(link)
  if rest == "" and (suffix == "" or suffix == 0) then return end
  ns.LogQuiet(expired and "lx" or "lc", id, name, qty, MAIL, 0, sent, "", level, suffix, rest)
end

-- ---------------------------------------------------------------- the game's message
local function between(text, fmt)                 -- the item's name in "A buyer has been found for your auction of %s."
  local before, after = (type(fmt) == "string" and fmt or ""):match("^(.-)%%s(.*)$")
  if not before or #text <= #before + #after or text:sub(1, #before) ~= before then return nil end
  if text:sub(#text - #after + 1) ~= after then return nil end
  return text:sub(#before + 1, #text - #after)
end

ns.On("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", function(what, text, auction)
  local E = Enum and Enum.AuctionHouseNotification or {}
  local sold, out = what == (E.AuctionSold or 4), what == (E.AuctionExpired or 5)
  if not (sold or out) then return end
  text = type(text) == "string" and text or ""
  local name = nameIn(text) or between(text, sold and ERR_AUCTION_SOLD_S or ERR_AUCTION_EXPIRED_S) or ""
  ns.LogQuiet(sold and "ls" or "lx", 0, name, 0, MESSAGE, 0, 0, auction or "")
end)

ns.On("AUCTION_CANCELED", function(auction)
  if type(auction) == "number" and auction > 0 then ns.LogQuiet("lc", 0, "", 0, MESSAGE, 0, 0, auction) end
end)

-- ---------------------------------------------------------------- the list of the player's own auctions
-- A sold lot stays in it until its gold comes, so each look shows it again: DB.sold = { {id, units, when the gold comes, seen}, ... }
-- is what is logged. Goods are sold in parts, several lines of one id, so each logged one answers for one line of a look.
local function known(used, id, qty, comes)
  local hit, off
  for i, s in ipairs(DB.sold) do
    local d = math.abs(s[3] - comes)
    if not used[s] and s[1] == id and s[2] == qty and d <= SAME and (not off or d < off) then hit, off = i, d end
  end
  return hit and DB.sold[hit]
end

local function readList()
  local t, used, keep = ns.now(), {}, {}
  for _, s in ipairs(DB.sold or {}) do if t - s[4] < SOLD_KEPT then keep[#keep + 1] = s end end
  DB.sold = keep
  local sold = Enum and Enum.AuctionStatus and Enum.AuctionStatus.Sold or 1
  for i = 1, C_AuctionHouse.GetNumOwnedAuctions() or 0 do
    local a = C_AuctionHouse.GetOwnedAuctionInfo(i)
    if a and a.status == sold and a.auctionID then
      local left = type(a.timeLeftSeconds) == "number" and a.timeLeftSeconds or nil
      local comes, qty, key = left and math.floor(t + left) or 0, a.quantity or 0, a.itemKey or {}
      local s = known(used, a.auctionID, qty, comes)
      if not s then
        s = { a.auctionID, qty, comes, t }
        DB.sold[#DB.sold + 1] = s
        local id, level, suffix, rest = key.itemID or 0, version(a.itemLink)
        if level == "" and (key.itemLevel or 0) > 0 then level = key.itemLevel end
        ns.LogQuiet("ls", id, nameIn(a.itemLink) or ns.itemName(id), qty, LIST, a.buyoutAmount or a.bidAmount or 0, comes,
                    a.auctionID, level, suffix, rest)
      end
      used[s] = true
    end
  end
  if #DB.sold == 0 then DB.sold = nil end
end

local last, waits = 0, false
ns.On("OWNED_AUCTIONS_UPDATED", function()
  if not (C_AuctionHouse and C_AuctionHouse.GetOwnedAuctionInfo) or waits then return end
  if ns.now() - last >= LIST_EVERY then
    last = ns.now()
    return ns.safe(readList)
  end
  waits = true                                    -- a burst: once more after it
  C_Timer.After(LIST_EVERY, function()
    waits, last = false, ns.now()
    ns.safe(readList)
  end)
end)
