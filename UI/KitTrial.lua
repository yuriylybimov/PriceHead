-- PriceHead: the trial of the new window, /phkit. Its look is the new one, its items and sums are made up. It answers what only
-- the game can: does the corner stretch a long list smoothly, how does a see-through window look, do the light, the bronze
-- fades, two-line names and one-pixel lines come out. Never shipped (.pkgmeta) and not in the .toc of the repository; what
-- proves itself here moves into UI/Kit.lua, and this file goes.
local ADDON, ns = ...
local K = ns.Kit

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local SIDE, HEAD, FOOT, TABS, ROW = 216, 72, 52, 48, 40
local WIDTH, HEIGHT, LEAST_W, LEAST_H = 1300, 752, 1080, 560
local BRONZE, EVERY = "cd7f32", 0.05                     -- EVERY: seconds between two layouts while the corner is pulled

-- ---------------------------------------------------------------- drawing
local function rgb(hex) return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 end
local function tint(t, hex, alpha)
  local r, g, b = rgb(hex)
  t:SetVertexColor(r, g, b, alpha or 1)
  return t
end
-- a white picture of Media/, coloured; corner: it is stretched between its corners
local function pic(parent, layer, level, file, corner, hex, alpha)
  local t = parent:CreateTexture(nil, layer, nil, level)
  t:SetTexture(MEDIA .. file .. ".tga")
  if corner then t:SetTextureSliceMargins(corner, corner, corner, corner) end
  return tint(t, hex, alpha)
end
local function flat(parent, layer, level, hex, alpha) return pic(parent, layer, level, "Block", nil, hex, alpha) end
-- way "HORIZONTAL": from the left to the right; "VERTICAL": from the top to the bottom
local function fade(t, way, hex1, alpha1, hex2, alpha2)
  if not (t.SetGradient and CreateColor) then return tint(t, hex1, alpha1) end
  local r1, g1, b1 = rgb(hex1)
  local r2, g2, b2 = rgb(hex2)
  local one, two = CreateColor(r1, g1, b1, alpha1), CreateColor(r2, g2, b2, alpha2)
  if way == "VERTICAL" then one, two = two, one end        -- the game counts from the bottom
  t:SetGradient(way, one, two)
  return t
end

local lines = {}
local function thin(t, side)
  lines[t] = side
  local set = PixelUtil and PixelUtil["Set" .. side]
  if set then set(t, 1, 1) else t["Set" .. side](t, 1) end
  return t
end
local function under(parent, hex, alpha, inset)            -- a line along the bottom
  local t = flat(parent, "BORDER", 0, hex, alpha)
  t:SetPoint("BOTTOMLEFT", inset or 0, 0)
  t:SetPoint("BOTTOMRIGHT", -(inset or 0), 0)
  return thin(t, "Height")
end

local faces = {}
local function face(size, file)
  local key = file .. size
  if not faces[key] then
    faces[key] = CreateFont("PriceHeadTrial" .. key:gsub("%.", "_"))
    faces[key]:SetFont(MEDIA .. "Onest-" .. file .. ".ttf", size, "")
  end
  return faces[key]
end
local function label(parent, size, hex, text, weight)       -- weight: of K.font, or "Semi" | "Caps"
  local fs = parent:CreateFontString(nil, "OVERLAY")
  fs:SetFontObject((weight == "Semi" or weight == "Caps") and face(size, weight) or K.font(size, weight))
  fs:SetTextColor(rgb(hex))
  fs:SetJustifyH("LEFT")
  fs:SetWordWrap(false)
  fs:SetText(text or "")
  return fs
end

local COIN = "|TInterface\\MoneyFrame\\UI-%sIcon:12:12:2:0|t"
local function coins(copper)
  copper = math.floor(copper + 0.5)
  local out = {}
  for _, unit in ipairs({ { 10000, "Gold" }, { 100, "Silver" }, K.COPPER and { 1, "Copper" } or nil }) do
    local n = math.floor(copper / unit[1])
    copper = copper % unit[1]
    if n > 0 then out[#out + 1] = (#out > 0 and ("%02d"):format(n) or K.count(n)) .. COIN:format(unit[2]) end
  end
  return #out > 0 and table.concat(out, " ") or "0"
end

-- ---------------------------------------------------------------- controls
local function button(parent, text, icon, wide)
  local b = CreateFrame("Button", nil, parent)
  b.open, b.icon = false, false
  b.fill = pic(b, "BACKGROUND", 0, "Fill8", 8, "ffffff")
  b.fill:SetAllPoints()
  b.edge = pic(b, "BORDER", 0, "Line8", 8, "383430")
  b.edge:SetAllPoints()
  b.label = label(b, 13, "e5e5e5", text, "medium")
  local w = math.ceil(b.label:GetStringWidth())
  if icon then
    b.icon = pic(b, "ARTWORK", 0, icon, nil, "e5e5e5")
    b.icon:SetSize(16, 16)
    b.icon:SetPoint("LEFT", 14, 0)
    b.label:SetPoint("LEFT", b.icon, "RIGHT", 8, 0)
    w = w + 24
  else b.label:SetPoint("CENTER") end
  b:SetSize(wide or w + 28, 32)
  function b:Paint(over)
    if self.open then
      fade(self.fill, "VERTICAL", BRONZE, 0.15, BRONZE, 0.15)
      tint(self.edge, BRONZE, 0.4)
    else
      fade(self.fill, "VERTICAL", over and "2e2b28" or "262422", 1, over and "232120" or "1c1b1a", 1)
      tint(self.edge, over and "4a443d" or "383430")
    end
    self.label:SetTextColor(rgb(self.open and "e8be8f" or "e5e5e5"))
    if self.icon then tint(self.icon, self.open and "e8be8f" or "e5e5e5") end
  end
  b:SetScript("OnEnter", function(self) self:Paint(true) end)
  b:SetScript("OnLeave", function(self) self:Paint() end)
  b:SetScript("OnClick", function(self) if self.onClick then ns.safe(self.onClick) end end)
  b:Paint()
  return b
end

-- one of several, in one dark field
local function choice(parent, items, wide)
  local f = CreateFrame("Frame", nil, parent)
  local back, edge = pic(f, "BACKGROUND", 0, "Fill8", 8, "000000", 0.42), pic(f, "BORDER", 0, "Line8", 8, "33302c")
  back:SetAllPoints()
  edge:SetAllPoints()
  f.buttons = {}
  local x = 3
  for i, text in ipairs(items) do
    local b = CreateFrame("Button", nil, f)
    b.fill = pic(b, "ARTWORK", 0, "Fill4", 4, "ffffff")
    b.fill:SetAllPoints()
    fade(b.fill, "VERTICAL", BRONZE, 0.3, BRONZE, 0.17)
    b.label = label(b, 13, "a3a3a3", text)
    b.label:SetPoint("CENTER")
    b:SetSize(wide or math.ceil(b.label:GetStringWidth()) + 24, 26)
    b:SetPoint("LEFT", x, 0)
    x = x + b:GetWidth() + 2
    b:SetScript("OnEnter", function(self) if f.at ~= i then self.label:SetTextColor(rgb("e5e5e5")) end end)
    b:SetScript("OnLeave", function() f:Select(f.at) end)
    b:SetScript("OnClick", function()
      f:Select(i)
      if f.onSelect then ns.safe(f.onSelect, i) end
    end)
    f.buttons[i] = b
  end
  f:SetSize(x + 1, 32)
  function f:Select(at)
    self.at = at
    for i, b in ipairs(self.buttons) do
      b.fill:SetShown(i == at)
      b.label:SetTextColor(rgb(i == at and "f2d9bd" or "a3a3a3"))
    end
  end
  f:Select(1)
  return f
end

local function slider(parent, least, most, step)
  local s = CreateFrame("Slider", nil, parent)
  s:SetSize(130, 20)
  s:SetOrientation("HORIZONTAL")
  s:SetMinMaxValues(least, most)
  s:SetValueStep(step)
  s:SetObeyStepOnDrag(true)
  local track = flat(s, "BACKGROUND", 0, "4a4a4a")
  track:SetPoint("LEFT")
  track:SetPoint("RIGHT")
  track:SetHeight(3)
  s:SetThumbTexture(MEDIA .. "Knob.tga")
  local knob = s:GetThumbTexture()
  if knob then
    knob:SetSize(16, 16)
    local full = flat(s, "BORDER", 0, "dc9d5d")
    full:SetPoint("LEFT")
    full:SetPoint("RIGHT", knob, "CENTER")
    full:SetHeight(3)
  end
  s.text = label(s, 13, "e5e5e5")
  s.text:SetPoint("RIGHT", 54, 0)
  s:SetScript("OnValueChanged", function(self, v)
    self.text:SetText(math.floor(v + 0.5) .. "%")
    if self.onChange then ns.safe(self.onChange, v) end
  end)
  s:SetScript("OnMouseUp", function(self) if self.onDone then ns.safe(self.onDone, self:GetValue()) end end)
  return s
end

-- a small panel over the window
local function drop(parent, w, h)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(w, h)
  f:SetFrameLevel(parent:GetFrameLevel() + 60)
  f:EnableMouse(true)
  pic(f, "BACKGROUND", 0, "Fill8", 8, "181614"):SetAllPoints()
  pic(f, "BORDER", 0, "Line8", 8, "3d3831"):SetAllPoints()
  f:Hide()
  return f
end

-- an item's icon: its corners cut, a thin rim in the colour of its quality
local function itemIcon(parent, size)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(size, size)
  f.art = f:CreateTexture(nil, "ARTWORK")
  f.art:SetAllPoints()
  f.art:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  if f.CreateMaskTexture then
    local cut = f:CreateMaskTexture()
    cut:SetTexture(MEDIA .. "Icon.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    cut:SetAllPoints()
    f.art:AddMaskTexture(cut)
  end
  f.rim = pic(f, "OVERLAY", 0, "Line4", 4, "8a8a8a")
  f.rim:SetAllPoints()
  function f:Set(id)
    local icon, quality = ns.Window.itemLook(id)
    local r, g, b = K.color("quality", quality)
    self.art:SetTexture(icon)
    self.rim:SetVertexColor(r * 0.42 + 0.045, g * 0.42 + 0.045, b * 0.42 + 0.045, 1)
    return r, g, b
  end
  return f
end

-- The bronze of a chosen row, made in one of three ways: which the game draws without seams is a question of the trial
local WAYS = { "one picture", "cut by a mask", "square corners" }
local function chosen(parent, way, alpha1, alpha2)
  local t
  if way == 1 then t = pic(parent, "BACKGROUND", 1, "Fill6", 6, "ffffff")
  else
    t = flat(parent, "BACKGROUND", 1, "ffffff")
    if way == 2 and parent.CreateMaskTexture then
      local cut = parent:CreateMaskTexture()
      cut:SetTexture(MEDIA .. "Fill6.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
      if cut.SetTextureSliceMargins then cut:SetTextureSliceMargins(6, 6, 6, 6) end
      cut:SetAllPoints(t)
      t:AddMaskTexture(cut)
    end
  end
  return fade(t, "HORIZONTAL", BRONZE, alpha1, BRONZE, alpha2)
end

-- ---------------------------------------------------------------- what it shows
local L_NAME = { "Crusader's Gauntlets of the Hierophant", "Flask of Natural Aggression", "Flask of Natural Precision",
                 "\208\160\208\181\209\134\208\181\208\191\209\130: \208\189\208\176\209\129\209\130\208\190\208\185 \208\191\209\128\208\184\209\128\208\190\208\180\208\189\208\190\208\185 \208\176\208\179\209\128\208\181\209\129\209\129\208\184\208\184 \208\184 \209\135\208\184\209\129\209\130\208\190\208\185 \209\129\208\184\208\187\209\139",
                 "\236\160\156\236\161\176\235\178\149: \236\158\144\236\151\176\236\157\152 \234\179\181\234\178\169\236\132\177 \236\152\129\236\149\189\234\179\188 \234\176\149\235\160\165\237\149\156 \235\167\136\235\130\152 \235\172\188\236\149\189\236\157\152 \235\185\132\235\176\128" }
-- id, its name, units, listed, sold a day, the price of one, 24 h, sold, back, vendor
local ITEMS = {
  { 13468, "Black Lotus", 2, 148, 31, 1284366, 4, 1 }, { 12001, "Onyx Ring of the Beast", 1, 3, nil, 109000, nil, 0, 2 },
  { 14047, "Runecloth", 200, 18420, 2400, 805, -3, 400 }, { 10196, L_NAME[1], 1, 2, nil, 120980, nil, 2, 6 },
  { 13510, L_NAME[2], 4, 27, 12, 870160, 6, 3, 1 }, { 13512, L_NAME[3], 3, 31, 9, 911540, -2 }, { 12811, "Righteous Orb", 6, 64, 18, 330000, 1, 22, 1 },
  { 12363, "Arcane Crystal", 9, 210, 55, 214450, 3, 9 }, { 14344, "Large Brilliant Shard", 14, 530, 160, 52400, -5, 14 },
  { 13463, "Dreamfoil", 36, 1210, 380, 9650, 2, 60, 12 }, { 12359, "Thorium Bar", 40, 3104, 900, 1425, 0, 120 },
  { 15417, "Devilsaur Leather", 5, 42, 11, 98005, 8 }, { 12365, "Dense Stone", 60, 2200, 410, 784, -1, 0, 4 },
  { 13447, L_NAME[4], 1, 6, nil, 455000, nil }, { 13444, L_NAME[5], 12, 340, 90, 23407, 2 }, { 8170, "Rugged Leather", 90, 2480, 500, 1098, 1 },
  { 6889, "Small Egg", 7, 90, 25, 7, 0, 0, 1, true }, { 3770, "Mutton Chop", 20, 4, nil, 40, nil, nil, nil, true },
}
local COUNT = 200                                        -- rows of the trial's list: the items above, over and over

-- id, its words, its share of the width, the least width, only in a wide window
local COLUMNS = { { "Item", 2.4 }, { "Listed", 1, 0, true }, { "Sells a day", 1 }, { "Each", 1, 116 }, { "24 h", 1, 0, true },
                  { "Your auctions", 1.35 }, { "Pays most", 1 }, { "You get", 1.2, 116 } }

local function cells(it)
  local _, _, units, listed, sells, each, day, sold, back, vendor = unpack(it, 1, 10)
  local lots = (sold or 0) > 0 and sold .. " sold" .. ((back or 0) > 0 and ", " .. back .. " back" or "") or (back or 0) > 0 and back .. " back"
  local dash = "\226\128\148"
  return { false, { K.count(listed) }, { sells and K.count(sells) .. "+" or dash }, { coins(each), "e5e5e5" },
           { day and (day > 0 and "+" or day < 0 and "\226\136\146" or "") .. math.abs(day) .. "%" or dash },
           { lots or dash, (back or 0) > (sold or 0) and "e0a03c" or nil }, { vendor and "Vendor" or "Auction", vendor and "e8be8f" or nil },
           { coins(each * units * (vendor and 1 or 0.95)), "ffffff" } }
end

-- ---------------------------------------------------------------- the list
local function list(parent)
  local f = CreateFrame("Frame", nil, parent)
  f.rows, f.at, f.chosen, f.made = {}, 0, 0, 0
  local head = CreateFrame("Frame", nil, f)
  head:SetPoint("TOPLEFT")
  head:SetPoint("TOPRIGHT")
  head:SetHeight(32)
  under(head, "2f2b27")
  head.cells = {}
  for i, c in ipairs(COLUMNS) do
    local last = i == #COLUMNS
    head.cells[i] = label(head, 12, last and "ffffff" or "a3a3a3", c[1])
    head.cells[i]:SetJustifyH(i == 1 and "LEFT" or "RIGHT")
  end
  local arrow = pic(head, "ARTWORK", 0, "Arrow", nil, "dc9d5d")
  arrow:SetSize(12, 12)
  arrow:SetTexCoord(0, 1, 1, 0)

  local body = CreateFrame("Frame", nil, f)
  body:SetPoint("TOPLEFT", 0, -32)
  body:SetPoint("BOTTOMRIGHT")
  body:SetClipsChildren(true)
  body:EnableMouseWheel(true)
  local bar = flat(body, "ARTWORK", 0, "ffffff", 0.05)
  bar:SetPoint("TOPRIGHT")
  bar:SetPoint("BOTTOMRIGHT")
  bar:SetWidth(6)
  local thumb = pic(body, "ARTWORK", 1, "Fill3", 3, "7a5c3c")
  thumb:SetWidth(6)

  local spans = {}                                       -- of each column: its left and right edge; false: it is not there
  local function measure(w)
    local wide = f.wide
    local room, shares, held, more = w - 12 - 24 + 10, 0, {}, true
    for _, c in ipairs(COLUMNS) do if wide or not c[4] then room, shares = room - 10, shares + c[2] end end
    while more do                                         -- one that needs more than its share takes it from the rest
      more = false
      for _, c in ipairs(COLUMNS) do
        if not held[c] and (c[3] or 0) > room / shares * c[2] then
          held[c], more, room, shares = true, true, room - c[3], shares - c[2]
        end
      end
    end
    local unit = room / shares
    local x = 12
    for i, c in ipairs(COLUMNS) do
      if wide or not c[4] then
        local size = math.max(c[3] or 0, unit * c[2])
        spans[i] = { x, x + size }
        x = x + size + 10
      else spans[i] = false end
    end
  end
  local function put(region, host, i, more)
    region:SetShown(spans[i] and true or false)
    if not spans[i] then return end
    region:ClearAllPoints()
    if i == 1 then region:SetPoint("LEFT", host, "LEFT", spans[i][1], 0)
    else region:SetPoint("RIGHT", host, "LEFT", spans[i][2] - (more or 0), 0) end
  end

  local function make()
    f.made = f.made + 1
    local row = CreateFrame("Button", nil, body)
    row:SetHeight(ROW)
    row.over = flat(row, "BACKGROUND", 0, "ffffff", 0.04)
    row.over:SetAllPoints()
    row.over:Hide()
    row.back = chosen(row, 3, 0.3, 0.08)
    row.back:SetAllPoints()
    row.mark = flat(row, "BORDER", 1, "dc9d5d")
    row.mark:SetPoint("TOPLEFT")
    row.mark:SetPoint("BOTTOMLEFT")
    row.mark:SetWidth(3)
    under(row, "ffffff", 0.055)
    row.icon = itemIcon(row, 28)
    row.icon:SetPoint("LEFT", 12, 0)
    row.name = label(row, 13, "ffffff", "", "medium")
    row.name:SetPoint("LEFT", 50, 0)
    row.name:SetWordWrap(true)
    if row.name.SetMaxLines then row.name:SetMaxLines(2) end
    row.units = label(row, 13, "a3a3a3")
    row.units:SetPoint("LEFT", row.name, "RIGHT", 8, 0)
    row.cells = {}
    for i = 2, #COLUMNS do
      row.cells[i] = label(row, 13, "b5b5b5")
      row.cells[i]:SetJustifyH("RIGHT")
    end
    row:SetScript("OnEnter", function(self) self.over:Show() end)
    row:SetScript("OnLeave", function(self) self.over:Hide() end)
    row:SetScript("OnClick", function(self)
      f.chosen = f.chosen ~= self.at and self.at or 0
      ns.safe(f.Draw, f)
    end)
    return row
  end
  local function fill(row, i)
    local it = ITEMS[(i - 1) % #ITEMS + 1]
    if row.at ~= i then
      row.at = i
      row.name:SetTextColor(row.icon:Set(it[1]))
      row.units:SetText("\195\151" .. K.count(it[3]))
      for k, c in ipairs(cells(it)) do
        if c then
          row.cells[k]:SetText(c[1])
          row.cells[k]:SetTextColor(rgb(c[2] or "b5b5b5"))
        end
      end
    end
    row.name:SetWidth(0)
    row.name:SetText(it[2])
    local room = spans[1][2] - 50 - 8 - math.ceil(row.units:GetStringWidth())
    local full = math.ceil(row.name:GetStringWidth()) + 1
    row.name:SetWidth(math.min(room, full))
    if full > room and row.name.GetWrappedWidth then      -- the count stands by the longer of the two lines
      row.name:SetWidth(math.min(room, math.ceil(row.name:GetWrappedWidth() or room) + 2))
    end
    for k = 2, #COLUMNS do put(row.cells[k], row, k) end
    row.back:SetShown(i == f.chosen)
    row.mark:SetShown(i == f.chosen)
  end

  local function range() return math.max(0, COUNT * ROW - body:GetHeight()) end
  function f:Draw()
    local h = body:GetHeight()
    self.at = math.max(0, math.min(range(), self.at))
    local first, n = math.floor(self.at / ROW), 0
    for i = first + 1, math.min(COUNT, math.ceil((self.at + h) / ROW)) do
      n = n + 1
      local row = self.rows[n] or make()
      self.rows[n] = row
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", 0, self.at - (i - 1) * ROW)
      row:SetPoint("TOPRIGHT", -12, self.at - (i - 1) * ROW)
      row:Show()
      fill(row, i)
    end
    for k = n + 1, #self.rows do self.rows[k]:Hide() end
    local size = math.max(24, h * h / (COUNT * ROW))
    thumb:SetHeight(size)
    thumb:SetPoint("TOPRIGHT", 0, -(h - size) * self.at / math.max(1, range()))
  end
  function f:Layout(w, wide)
    self.wide = wide
    measure(w)
    for i, c in ipairs(head.cells) do put(c, head, i, i == #COLUMNS and 17 or 0) end
    arrow:ClearAllPoints()
    arrow:SetPoint("RIGHT", head, "LEFT", spans[#COLUMNS][2], 0)
    self:Draw()
  end
  function f:Fresh()                                      -- the client has loaded an item: its icon and colour again
    for _, row in ipairs(self.rows) do row.at = nil end
    if self:IsVisible() then self:Draw() end
  end
  body:SetScript("OnMouseWheel", function(_, delta)
    f.at = f.at - delta * 3 * ROW
    ns.safe(f.Draw, f)
  end)
  return f
end

-- ---------------------------------------------------------------- the questions of the trial, side by side
local function samples(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetClipsChildren(true)
  local function title(text, y) label(f, 13, "dc9d5d", text, "medium"):SetPoint("TOPLEFT", 0, y) end
  title("A chosen row, made in three ways. Look for seams at its ends", 0)
  for way, words in ipairs(WAYS) do
    local b = CreateFrame("Frame", nil, f)
    b:SetSize(260, 40)
    b:SetPoint("TOPLEFT", (way - 1) * 276, -26)
    chosen(b, way, 0.26, 0.05):SetAllPoints()
    label(b, 14, "e8be8f", words, "Semi"):SetPoint("LEFT", 16, 0)
  end
  title("A long name in the width of a narrow list: at most two lines, 13 and 12", -88)
  for i, name in ipairs(L_NAME) do
    for k, size in ipairs({ 13, 12 }) do
      local b = CreateFrame("Frame", nil, f)
      b:SetSize(198, 40)
      b:SetPoint("TOPLEFT", (i - 1) * 208, -114 - (k - 1) * 48)
      under(b, "ffffff", 0.2)
      local fs = label(b, size, "1eff00", "", "medium")
      fs:SetWordWrap(true)
      if fs.SetMaxLines then fs:SetMaxLines(2) end
      fs:SetPoint("LEFT")
      fs:SetWidth(196)
      fs:SetText(name)
    end
  end
  title("Ten lines of one pixel: each must be as thick as the others, at every scale", -226)
  for i = 1, 10 do
    local t = flat(f, "ARTWORK", 0, "ffffff", 0.35)
    t:SetPoint("TOPLEFT", 0, -250 - i * 7.3)
    t:SetWidth(520)
    thin(t, "Height")
  end
  title("Coins", -344)
  for i, copper in ipairs({ 7, 805, 10005, 870160, 12843660 }) do
    label(f, 13, "ffffff", coins(copper)):SetPoint("TOPLEFT", (i - 1) * 150, -370)
  end
  return f
end

-- ---------------------------------------------------------------- the window
local MENU = { { "My trading" }, { "Gold ledger", "Gold", "How much gold you have, and where it comes from and goes" },
               { "Inventory", "Bag", "What you have and where it brings the most" },
               { "Trades and expenses", "Book", "Every sale, purchase and payment of this character" },
               { "Addon" }, { "Settings", "Gear", "In this trial: bronze fades, long names, thin lines, coins" }, { "About", "Info", "Who makes PriceHead, and why" } }
local LINKS = { { "Patreon", "Patreon", "https://patreon.com/firaewow", 360 },
                { "Feedback", "Talk", "https://www.curseforge.com/wow/addons/pricehead-auction-house-prices-what-sells-craft/comments", 440 } }

local get = K.BuildOnce(function(track)
  local f = track(CreateFrame("Frame", "PriceHeadTrial", UIParent))
  f:Hide()
  f:SetSize(WIDTH, HEIGHT)
  f:SetPoint("CENTER")
  f:SetFrameStrata("HIGH")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetResizable(true)

  -- the ground, in a frame of its own: it can go see-through alone
  local back = CreateFrame("Frame", nil, f)
  back:SetAllPoints()
  back:SetFrameLevel(f:GetFrameLevel())
  pic(back, "BACKGROUND", -8, "Fill6", 6, "0f0f0f"):SetAllPoints()
  local warm = flat(back, "BACKGROUND", -7, "ffffff")
  warm:SetPoint("TOPLEFT", 1, -1)
  warm:SetPoint("TOPRIGHT", -1, -1)
  warm:SetHeight(220)
  fade(warm, "VERTICAL", "141210", 1, "0f0f0f", 1)
  local light = pic(back, "BACKGROUND", -6, "Glow", nil, BRONZE, 0.2)
  light:SetPoint("TOPLEFT", 1, -1)
  light:SetSize(850, 260)
  local shade = flat(back, "BACKGROUND", -5, "000000", 0.42)
  shade:SetPoint("TOPLEFT", 1, -1)
  shade:SetPoint("BOTTOMLEFT", 1, 1)
  shade:SetWidth(SIDE - 1)
  local beside = flat(back, "BORDER", 0, "24211e")
  beside:SetPoint("TOPLEFT", SIDE - 1, -1)
  beside:SetPoint("BOTTOMLEFT", SIDE - 1, 1)
  thin(beside, "Width")
  pic(back, "BORDER", 2, "Line6", 6, "41352a"):SetAllPoints()
  f.back = back

  -- a part of the window: its name says where it is held
  local function part(left, top, right, bottom)
    local p = CreateFrame("Frame", nil, f)
    p:SetFrameLevel(f:GetFrameLevel() + 3)
    p:SetPoint("TOPLEFT", left, -top)
    p:SetPoint("BOTTOMRIGHT", f, right and "TOPRIGHT" or "BOTTOMRIGHT", -(right or 1), -(bottom or -1))
    return p
  end

  -- the header; it also moves the window
  local head = part(SIDE, 1, 1, HEAD)
  under(head, "24211e")
  head:EnableMouse(true)
  head:RegisterForDrag("LeftButton")
  head:SetScript("OnDragStart", function() f:StartMoving() end)
  head:SetScript("OnDragStop", function() f:StopMovingOrSizing(); f:SetUserPlaced(false) end)
  local name = label(head, 21, "ffffff", "", "Semi")
  name:SetPoint("LEFT", 18, 10)
  local about = label(head, 13, "a8a8a8")
  about:SetPoint("LEFT", 18, -13)
  local close = CreateFrame("Button", nil, head)
  close:SetSize(40, 40)
  close:SetPoint("RIGHT", -12, 0)
  local cross = pic(close, "ARTWORK", 0, "Close", nil, "b5b5b5")
  cross:SetSize(20, 20)
  cross:SetPoint("CENTER")
  close:SetScript("OnEnter", function() tint(cross, "f2d9bd") end)
  close:SetScript("OnLeave", function() tint(cross, "b5b5b5") end)
  close:SetScript("OnClick", function() f:Hide() end)
  local display = button(head, "Display", "Screen")
  display:SetPoint("RIGHT", close, "LEFT", -8, 0)
  local function block(to, gap, text, hex)
    local b = CreateFrame("Frame", nil, head)
    pic(b, "BACKGROUND", 0, "Fill8", 8, "ffffff", 0.045):SetAllPoints()
    b.label = label(b, 13, hex, text)
    b.label:SetPoint("CENTER")
    b:SetSize(math.ceil(b.label:GetStringWidth()) + 26, 32)
    b:SetPoint("RIGHT", to, "LEFT", -gap, 0)
    return b
  end
  local purse = block(display, 16, coins(12843660), "ffffff")
  block(purse, 8, "Borrin \194\183 Horde", "b5b5b5")

  -- the menu
  local side = part(1, 1)
  side:ClearAllPoints()
  side:SetPoint("TOPLEFT", 1, -1)
  side:SetPoint("BOTTOMLEFT", 1, 1)
  side:SetWidth(SIDE - 2)
  local brand = CreateFrame("Frame", nil, side)
  brand:SetPoint("TOPLEFT")
  brand:SetPoint("TOPRIGHT")
  brand:SetHeight(HEAD - 1)
  under(brand, "24211e")
  local sign = brand:CreateTexture(nil, "ARTWORK")
  sign:SetTexture(MEDIA .. "Sign.tga")
  sign:SetSize(40, 40)
  sign:SetPoint("LEFT", 19, 0)
  K.Label(brand, 19, "light", "PriceHead", "mark"):SetPoint("LEFT", 70, 8)
  label(brand, 12, "9a9a9a", ns.VERSION):SetPoint("LEFT", 70, -11)
  local rows, y = {}, HEAD - 1
  for _, m in ipairs(MENU) do
    if not m[2] then
      local group = label(side, 11.5, "a89d90", m[1]:upper(), "Caps")
      group:SetPoint("LEFT", side, "TOPLEFT", 23, -y - 27)
      local line = flat(side, "BORDER", 0, "ffffff")
      line:SetPoint("LEFT", group, "RIGHT", 9, 0)
      line:SetPoint("RIGHT", side, "TOPRIGHT", -20, -y - 27)
      thin(line, "Height")
      fade(line, "HORIZONTAL", "3a332b", 1, "3a332b", 0)
      y = y + 44
    else
      local b = CreateFrame("Button", nil, side)
      b.name, b.about = m[1], m[3]
      b:SetSize(199, 40)
      b:SetPoint("TOPLEFT", 7, -y)
      b.over = pic(b, "BACKGROUND", 0, "Fill6", 6, "ffffff", 0.04)
      b.over:SetAllPoints()
      b.over:Hide()
      b.back = chosen(b, 1, 0.26, 0.05)
      b.back:SetAllPoints()
      b.mark = b:CreateTexture(nil, "BORDER")
      b.mark:SetTexture(MEDIA .. "Edge3.tga")
      b.mark:SetTextureSliceMargins(3, 3, 0, 3)
      tint(b.mark, "dc9d5d")
      b.mark:SetPoint("TOPLEFT")
      b.mark:SetPoint("BOTTOMLEFT")
      b.mark:SetWidth(3)
      b.icon = pic(b, "ARTWORK", 0, m[2], nil, "b0b0b0")
      b.icon:SetSize(20, 20)
      b.icon:SetPoint("LEFT", 16, 0)
      b.label = label(b, 14, "d6d6d6", m[1], "medium")
      b.label:SetPoint("LEFT", 49, 0)
      b:SetScript("OnEnter", function(self) if not self.on then self.over:Show() end end)
      b:SetScript("OnLeave", function(self) self.over:Hide() end)
      b:SetScript("OnClick", function(self) ns.safe(f.Open, f, self.name) end)
      rows[#rows + 1] = b
      y = y + 42
    end
  end
  local fresh = CreateFrame("Frame", nil, side)
  fresh:SetPoint("BOTTOMLEFT")
  fresh:SetPoint("BOTTOMRIGHT")
  fresh:SetHeight(FOOT - 1)
  local over = flat(fresh, "BORDER", 0, "24211e")
  over:SetPoint("TOPLEFT")
  over:SetPoint("TOPRIGHT")
  thin(over, "Height")
  local dot = pic(fresh, "ARTWORK", 0, "Knob", nil, "34d399")
  dot:SetSize(8, 8)
  dot:SetPoint("LEFT", 23, 0)
  label(fresh, 13, "c4c4c4", "Prices: 4 min ago"):SetPoint("LEFT", 41, 0)
  local up = pic(fresh, "ARTWORK", 0, "Arrow", nil, "6e6e6e")
  up:SetSize(16, 16)
  up:SetPoint("RIGHT", -16, 0)

  -- the footer
  local foot = part(SIDE, 1)
  foot:ClearAllPoints()
  foot:SetPoint("BOTTOMLEFT", SIDE, 1)
  foot:SetPoint("BOTTOMRIGHT", -1, 1)
  foot:SetHeight(FOOT - 1)
  local top = flat(foot, "BORDER", 0, "24211e")
  top:SetPoint("TOPLEFT")
  top:SetPoint("TOPRIGHT")
  thin(top, "Height")
  local reload = button(foot, "Reload UI")
  reload:SetPoint("LEFT", 18, 0)
  reload.onClick = ReloadUI
  label(foot, 13, "949494", "Only needed after you update PriceHead"):SetPoint("LEFT", reload, "RIGHT", 14, 0)
  local done = button(foot, "Close", nil, 110)
  done:SetPoint("RIGHT", -26, 0)
  done.onClick = function() f:Hide() end

  -- the address of a link, already marked: the game opens no browser
  local copy = drop(f, 440, 80)
  copy:SetPoint("BOTTOMRIGHT", -26, 58)
  copy.title = label(copy, 13, "ffffff")
  copy.title:SetPoint("TOPLEFT", 14, -12)
  label(copy, 13, "a8a8a8", "Ctrl+C to copy"):SetPoint("TOPRIGHT", -14, -12)
  local field = CreateFrame("EditBox", nil, copy)
  field:SetPoint("BOTTOMLEFT", 14, 12)
  field:SetPoint("BOTTOMRIGHT", -14, 12)
  field:SetHeight(32)
  field:SetAutoFocus(false)
  field:SetFontObject(K.font(13))
  field:SetTextInsets(10, 10, 0, 0)
  pic(field, "BACKGROUND", 0, "Fill8", 8, "0b0b0d"):SetAllPoints()
  pic(field, "BORDER", 0, "Line8", 8, "3a3631"):SetAllPoints()
  field:SetScript("OnEscapePressed", function() copy:Hide() end)
  field:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  field:SetScript("OnTextChanged", function(self, typed)
    if typed then
      self:SetText(copy.url)
      self:HighlightText()
    end
  end)
  local right = done
  for i = #LINKS, 1, -1 do
    local m = LINKS[i]
    local b = CreateFrame("Button", nil, foot)
    b:SetSize(36, 32)
    b:SetPoint("RIGHT", right, "LEFT", right == done and -14 or -6, 0)
    right = b
    b.fill = pic(b, "BACKGROUND", 0, "Fill8", 8, "1f1f1f")
    b.fill:SetAllPoints()
    b.fill:Hide()
    b.icon = pic(b, "ARTWORK", 0, m[2], nil, "5d5d5d")
    b.icon:SetSize(20, 20)
    b.icon:SetPoint("CENTER")
    b:SetScript("OnEnter", function(self) self.fill:Show(); tint(self.icon, "f2d9bd") end)
    b:SetScript("OnLeave", function(self) self.fill:Hide(); tint(self.icon, "5d5d5d") end)
    b:SetScript("OnClick", function()
      if copy:IsShown() and copy.url == m[3] then return copy:Hide() end
      copy.url = m[3]
      copy.title:SetText(m[1])
      copy:SetWidth(m[4])
      copy:Show()
      field:SetText(m[3])
      field:SetCursorPosition(0)
      field:SetFocus()
      field:HighlightText()
    end)
  end

  -- a page: tabs, filters, the list
  local page = part(SIDE, HEAD)
  page:ClearAllPoints()
  page:SetPoint("TOPLEFT", SIDE, -HEAD)
  page:SetPoint("BOTTOMRIGHT", -1, FOOT)
  local bags = CreateFrame("Frame", nil, page)
  bags:SetAllPoints()
  local tabs = CreateFrame("Frame", nil, bags)
  tabs:SetPoint("TOPLEFT", 18, 0)
  tabs:SetPoint("TOPRIGHT", -18, 0)
  tabs:SetHeight(TABS)
  under(tabs, "2a2622")
  local x, tab = 0, {}
  for i, m in ipairs({ { "Bags", 2590000 }, { "Bank", 10410000 } }) do
    local b = CreateFrame("Button", nil, tabs)
    b.label = label(b, 13, "a3a3a3", m[1], "medium")
    b.label:SetPoint("LEFT")
    local sum = label(b, 11.5, "949494", coins(m[2]))
    sum:SetPoint("LEFT", b.label, "RIGHT", 7, 0)
    b:SetSize(math.ceil(b.label:GetStringWidth()) + 7 + math.ceil(sum:GetStringWidth()), TABS)
    b:SetPoint("LEFT", x, 0)
    x = x + b:GetWidth() + 28
    b.mark = flat(b, "ARTWORK", 0, "dc9d5d")
    b.mark:SetPoint("BOTTOMLEFT")
    b.mark:SetPoint("BOTTOMRIGHT")
    b.mark:SetHeight(2)
    b:SetScript("OnClick", function()
      for k, other in ipairs(tab) do
        other.mark:SetShown(k == i)
        other.label:SetTextColor(rgb(k == i and "ffffff" or "a3a3a3"))
      end
    end)
    tab[i] = b
  end
  tab[1]:GetScript("OnClick")()
  choice(bags, { "All", "Sell at auction", "Sell to vendor" }):SetPoint("TOPLEFT", 18, -TABS - 14)
  local find = CreateFrame("Frame", nil, bags)
  find:SetSize(260, 32)
  find:SetPoint("TOPRIGHT", -18, -TABS - 14)
  pic(find, "BACKGROUND", 0, "Fill8", 8, "000000", 0.38):SetAllPoints()
  pic(find, "BORDER", 0, "Line8", 8, "3a3631"):SetAllPoints()
  local glass = pic(find, "ARTWORK", 0, "Find", nil, "a3a3a3")
  glass:SetSize(16, 16)
  glass:SetPoint("LEFT", 10, 0)
  label(find, 13, "9a9a9a", "Find an item"):SetPoint("LEFT", 34, 0)
  local pull = label(bags, 13, "a3a3a3", "200 rows. Pull the corner at the bottom right")
  pull:SetPoint("LEFT", bags, "TOPLEFT", 330, -TABS - 30)
  local items = list(bags)
  items:SetPoint("TOPLEFT", 18, -TABS - 58)
  items:SetPoint("BOTTOMRIGHT", -18, 14)
  f.list = items
  local tests = samples(page)
  tests:SetPoint("TOPLEFT", 18, -18)
  tests:SetPoint("BOTTOMRIGHT", -18, 14)
  local none = label(page, 13, "a8a8a8", "This page is not in the trial.")
  none:SetPoint("TOPLEFT", 18, -18)

  function f:Open(which)
    for _, b in ipairs(rows) do
      b.on = b.name == which
      b.over:Hide()
      b.back:SetShown(b.on)
      b.mark:SetShown(b.on)
      b.label:SetFontObject(b.on and face(14, "Semi") or K.font(14, "medium"))
      b.label:SetTextColor(rgb(b.on and "e8be8f" or "d6d6d6"))
      tint(b.icon, b.on and "e8be8f" or "b0b0b0")
      if b.on then
        name:SetText(b.name)
        about:SetText(b.about)
      end
    end
    bags:SetShown(which == "Inventory")
    tests:SetShown(which == "Settings")
    none:SetShown(which ~= "Inventory" and which ~= "Settings")
  end

  -- Display: scale, how see-through the window is, and of what
  local own = false                                      -- the scale the player chose
  local whole, alpha = true, 1
  local function scale(to)
    f:SetScale(to)
    for t, way in pairs(lines) do thin(t, way) end
  end
  local function opacity()
    f:SetAlpha(whole and alpha or 1)
    back:SetAlpha(whole and 1 or alpha)
  end
  local panel = drop(f, 336, 190)
  panel:SetPoint("TOPRIGHT", -60, -60)
  local function line(text, at) label(panel, 13, "e5e5e5", text):SetPoint("LEFT", panel, "TOPLEFT", 16, at) end
  line("Scale", -30)
  local size = slider(panel, 70, 140, 5)
  size:SetPoint("RIGHT", panel, "TOPRIGHT", -70, -30)
  line("Opacity", -66)
  local see = slider(panel, 40, 100, 5)
  see:SetPoint("RIGHT", panel, "TOPRIGHT", -70, -66)
  line("See through", -106)
  local what = choice(panel, { "Window", "Background" })
  what:SetPoint("RIGHT", panel, "TOPRIGHT", -16, -106)
  local reset = button(panel, "Reset")
  reset:SetPoint("BOTTOMLEFT", 16, 14)
  function size.onDone(v)                                  -- once it is let go: the window would run from under the mouse
    own = v / 100
    local left, above = f:GetLeft(), f:GetTop()
    local was = f:GetScale()
    scale(own)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * was / own, above * was / own)
  end
  function see.onChange(v) alpha = v / 100; opacity() end
  function what.onSelect(i) whole = i == 1; opacity() end
  function display.onClick()
    panel:SetShown(not panel:IsShown())
    display.open = panel:IsShown()
    display:Paint()
    if display.open then
      size:SetValue(f:GetScale() * 100)
      size.text:SetText(math.floor(f:GetScale() * 100 + 0.5) .. "%")       -- the slider goes by fives, the usual scale need not
      see:SetValue(alpha * 100)
    end
  end

  -- The corner: more room, the letters stay. The frame follows the mouse at once, the page is laid out 20 times a second at most
  local wait, drag = 0, nil
  local function layout()
    wait = 0
    local w = f:GetWidth()
    items:Layout(w - SIDE - 1 - 36, w >= 1200)
    pull:SetShown(w >= 1240)
    if drag then drag.layouts = drag.layouts + 1 end
  end
  local dirty = false
  f:SetScript("OnSizeChanged", function() dirty = true end)
  f:SetScript("OnUpdate", function(_, elapsed)
    wait = wait + elapsed
    if drag then
      drag.frames, drag.time, drag.worst = drag.frames + 1, drag.time + elapsed, math.max(drag.worst, elapsed)
    end
    if dirty and wait >= EVERY then
      dirty = false
      ns.safe(layout)
    end
  end)
  local grip = CreateFrame("Button", nil, f)
  grip:SetSize(24, 24)
  grip:SetPoint("BOTTOMRIGHT")
  grip:SetFrameLevel(f:GetFrameLevel() + 40)
  local corner = pic(grip, "ARTWORK", 0, "Grip", nil, "dc9d5d")
  corner:SetSize(12, 12)
  corner:SetPoint("BOTTOMRIGHT", -5, 5)
  grip:SetScript("OnEnter", function() tint(corner, "f6c47c") end)
  grip:SetScript("OnLeave", function() tint(corner, "dc9d5d") end)
  local function drop_()
    if not drag then return end
    local d = drag
    drag = nil
    f:StopMovingOrSizing()
    f:SetUserPlaced(false)
    layout()
    if d.frames > 0 and d.time > 0 then
      pull:SetText(("Last pull: %d frames a second, the slowest %d ms, laid out %d times. Rows made: %d of %d"):format(
        math.floor(d.frames / d.time + 0.5), math.floor(d.worst * 1000 + 0.5), d.layouts, items.made, COUNT))
      print("|cff66ccffPriceHead|r trial: " .. pull:GetText())
    end
  end
  grip:SetScript("OnMouseDown", function()
    drag = { frames = 0, time = 0, worst = 0, layouts = 0 }
    local w, h = UIParent:GetSize()
    local by = f:GetScale()
    if f.SetResizeBounds then f:SetResizeBounds(LEAST_W, LEAST_H, math.max(LEAST_W, w / by), math.max(LEAST_H, h / by)) end
    f:StartSizing("BOTTOMRIGHT")
  end)
  grip:SetScript("OnMouseUp", function() ns.safe(drop_) end)

  local function usual()                                 -- the scale the window of 0.33.0 has on this screen
    local w, h = UIParent:GetSize()
    return math.max(math.min(1, 0.9 * w / WIDTH, 0.9 * h / HEIGHT), math.min(1.35, 0.66 * w / WIDTH, 0.72 * h / HEIGHT))
  end
  function reset.onClick()
    own, alpha, whole = false, 1, true
    what:Select(1)
    opacity()
    f:SetSize(WIDTH, HEIGHT)
    scale(usual())
    f:ClearAllPoints()
    f:SetPoint("CENTER")
    size:SetValue(f:GetScale() * 100)
    see:SetValue(100)
    layout()
  end
  f:SetScript("OnShow", function()
    if not own then scale(usual()) end
    for _, row in ipairs(items.rows) do row.at = nil end
    ns.safe(layout)
  end)
  f:SetScript("OnHide", function()
    ns.safe(drop_)
    copy:Hide()
    panel:Hide()
    display.open = false
    display:Paint()
  end)
  f.copy, f.display, f.grip = copy, display, grip
  table.insert(UISpecialFrames, "PriceHeadTrial")
  local late = false
  ns.On("ITEM_DATA_LOAD_RESULT", function()
    if late or not f:IsShown() then return end
    late = true
    C_Timer.After(0.2, function() late = false; ns.safe(items.Fresh, items) end)
  end)
  f:Open("Inventory")
  return f
end)
ns.KitTrial = get

SLASH_PHKIT1 = "/phkit"
SlashCmdList["PHKIT"] = function()
  local f = get()
  if f then f:SetShown(not f:IsShown()) end
end
