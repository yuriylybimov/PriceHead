-- PriceHead: what `ap` and the mails do not say of a lot, so that it can be counted how many of the pieces put up were sold and
-- in what time (owner, 31 Dec 2026). PriceHeadDB.lots, one string per entry, the only writer of them:
--   lp  a piece posted (not goods sold by quantity: they have no bid and no version), with its `ap`
--   ls  sold,  lc  cancelled,  lx  ran out
-- The fields: docs/FORMAT.md. A list of its own: the app drops an `ap` or `as` with a field too many whole, and in the log
-- these lines would push the player's old trades out of its 20,000.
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
local MAX_LOTS = 20000

-- "ts|kind|item|name|units|a|b|c|character|...": numbers as they are, "" what is not known
local function write(kind, id, name, qty, a, b, c, ...)
  local f = { ns.now(), kind, id or 0, name or "", qty or 0, a, b, c, "", ... }
  for i, v in ipairs(f) do f[i] = type(v) == "number" and math.floor(v) or ns.clean(v) end
  ns.Named(function()
    f[9] = ns.char()
    DB.lots = DB.lots or {}
    DB.lots[#DB.lots + 1] = table.concat(f, "|")
    if #DB.lots > MAX_LOTS + 1000 then
      local keep = {}
      for i = #DB.lots - MAX_LOTS + 1, #DB.lots do keep[#keep + 1] = DB.lots[i] end
      DB.lots = keep
    end
  end)
end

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

-- The callers ask whether it is there: an addon updated while the game runs has this file only after a restart, not a /reload.
local Lots = {}
ns.Lots = Lots

-- p: what Post.lua keeps of a post; bid and buyout are for one piece, 0: none
function Lots.posted(p, qty, auction)
  write("lp", p.id, p.name, qty, p.bid, p.price, p.hours, p.house, auction or "", version(p.link))
end

-- a piece back in the mail; plain goods are told by their `ae` / `ac` line alone
function Lots.back(expired, id, name, qty, sent, link)
  local level, suffix, rest = version(link)
  if rest == "" and (suffix == "" or suffix == 0) then return end
  write(expired and "lx" or "lc", id, name, qty, MAIL, 0, sent, "", level, suffix, rest)
end

-- ---------------------------------------------------------------- whose lot it is
-- Two of the game's events give only an id. AUCTION_CANCELED also comes for a lot the player buys (1 Jan 2027: two purchases, two
-- cancels written), so a cancel counts only after the player's own. Whether the other comes for others' lots is not known: it
-- counts for the lots of an `ap` only.
local CANCELLING = 60                             -- seconds a cancel waits for its event; the game may have refused it
local cancelled = {}                              -- auction id -> when the player cancelled it
if C_AuctionHouse and C_AuctionHouse.CancelAuction and hooksecurefunc then
  hooksecurefunc(C_AuctionHouse, "CancelAuction", function(auction)
    ns.safe(function() if type(auction) == "number" then cancelled[auction] = ns.now() end end)
  end)
end

local mine                                        -- the ids of every `ap`, read from the log at the first question
function Lots.own(auction) if mine then mine[auction] = true end end
local function isMine(auction)
  if not mine then
    mine = {}
    for _, line in ipairs(DB.log or {}) do
      local id = line:match("^%d+|ap|.*|(%d+)$")
      if id then mine[tonumber(id)] = true end
    end
  end
  return mine[auction]
end

-- ---------------------------------------------------------------- the game's message
local function between(text, fmt)                 -- the item's name in "A buyer has been found for your auction of %s."
  local before, after = (type(fmt) == "string" and fmt or ""):match("^(.-)%%s(.*)$")
  if not before or #text <= #before + #after or text:sub(1, #before) ~= before then return nil end
  if text:sub(#text - #after + 1) ~= after then return nil end
  return text:sub(#before + 1, #text - #after)
end

local function given(auction) return type(auction) == "number" and auction > 0 and auction or nil end
local ranOut = {}                                 -- told by two events
local function out(auction, name)
  if auction and ranOut[auction] then return end
  if auction then ranOut[auction] = true end
  write("lx", 0, name, 0, MESSAGE, 0, 0, auction or "")
end

ns.On("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION", function(what, text, auction)
  local E = Enum and Enum.AuctionHouseNotification or {}
  local sold, expired = what == (E.AuctionSold or 4), what == (E.AuctionExpired or 5)
  if not (sold or expired) then return end
  text, auction = type(text) == "string" and text or "", given(auction)
  local name = nameIn(text) or between(text, sold and ERR_AUCTION_SOLD_S or ERR_AUCTION_EXPIRED_S) or text
  if sold then write("ls", 0, name, 0, MESSAGE, 0, 0, auction or "") else out(auction, name) end
end)
ns.On("AUCTION_HOUSE_AUCTIONS_EXPIRED", function(auction)
  if given(auction) and isMine(auction) then out(auction, "") end
end)
ns.On("AUCTION_CANCELED", function(auction)
  local at = given(auction) and cancelled[auction]
  if not at then return end
  cancelled[auction] = nil
  if ns.now() - at <= CANCELLING then write("lc", 0, "", 0, MESSAGE, 0, 0, auction) end
end)

-- ---------------------------------------------------------------- the list of the player's own auctions
-- A sold lot stays in it until its gold comes, so each look shows it again: DB.sold = { {id, units, when the gold comes, seen,
-- seconds left as first told}, ... } is what is logged. A piece is sold once: its id decides. Goods are sold in parts,
-- several lines of one id, so each logged part answers for one line of a look, the nearest in time first.
local function apart(row, s, t)
  if s[1] ~= row.id then return nil end
  if not row.goods then return 0 end
  if s[2] ~= row.qty then return nil end
  if row.left and row.left == s[5] then return 0 end            -- an old answer of the server shown again
  if not row.left or s[3] == 0 then return SAME end
  if s[3] < t - 60 and row.left > 60 then return nil end        -- that part is paid and gone from the list
  local d = math.abs(s[3] - row.comes)
  return d <= SAME and d or nil
end

local asked = {}                                  -- pieces whose link the game had not loaded: looks put off, by id
local function readList(last)
  local t, keep, rows, pairsOf, again = ns.now(), {}, {}, {}, false
  for _, s in ipairs(DB.sold or {}) do if t - s[4] < SOLD_KEPT then keep[#keep + 1] = s end end
  DB.sold = keep
  local sold = Enum and Enum.AuctionStatus and Enum.AuctionStatus.Sold or 1
  local goods = Enum and Enum.ItemCommodityStatus and Enum.ItemCommodityStatus.Commodity or 2
  local status = C_AuctionHouse.GetItemCommodityStatus
  for i = 1, C_AuctionHouse.GetNumOwnedAuctions() or 0 do
    local a = C_AuctionHouse.GetOwnedAuctionInfo(i)
    if a and a.status == sold and given(a.auctionID) then
      local key, left = a.itemKey or {}, type(a.timeLeftSeconds) == "number" and a.timeLeftSeconds or nil
      local ok, is = pcall(status or tostring, key.itemID)
      rows[#rows + 1] = { id = a.auctionID, a = a, key = key, qty = a.quantity or 0, left = left, comes = left and math.floor(t + left) or 0,
                          goods = (a.quantity or 0) > 1 or ok and is == goods }
    end
  end
  for _, row in ipairs(rows) do
    for _, s in ipairs(DB.sold) do
      local d = apart(row, s, t)
      if d then pairsOf[#pairsOf + 1] = { d, row, s } end
    end
  end
  table.sort(pairsOf, function(x, y) return x[1] < y[1] end)
  local used = {}
  for _, p in ipairs(pairsOf) do
    if not p[2].known and not used[p[3]] then p[2].known, used[p[3]] = true, true end
  end
  for _, row in ipairs(rows) do
    local a, key = row.a, row.key
    if not row.known and not row.goods and not a.itemLink and not last and (asked[row.id] or 0) < 2 then
      asked[row.id], again = (asked[row.id] or 0) + 1, true
    elseif not row.known then
      DB.sold[#DB.sold + 1] = { row.id, row.qty, row.comes, t, row.left }
      local level, suffix, rest = version(a.itemLink)
      if level == "" and (key.itemLevel or 0) > 0 then level = key.itemLevel end
      if suffix == "" and (key.itemSuffix or 0) > 0 then suffix = key.itemSuffix end
      write("ls", key.itemID, nameIn(a.itemLink) or ns.itemName(key.itemID or 0), row.qty, LIST, a.buyoutAmount or 0, row.comes,
            row.id, level, suffix, rest, a.bidAmount or 0)
    end
  end
  if #DB.sold == 0 then DB.sold = nil end
  return again
end

local readAt, waits = 0, false
local look
local function later()
  if waits then return end
  waits = true
  C_Timer.After(LIST_EVERY, function() if waits then waits = false; look() end end)
end
function look(last)
  readAt = ns.now()
  ns.safe(function() if readList(last) then later() end end)
end
ns.On("OWNED_AUCTIONS_UPDATED", function()
  if not (C_AuctionHouse and C_AuctionHouse.GetOwnedAuctionInfo) or waits then return end
  if ns.now() - readAt >= LIST_EVERY then look() else later() end      -- a burst: once more after it
end)
ns.On("AUCTION_HOUSE_CLOSED", function() if waits then waits = false; look(true) end end)
