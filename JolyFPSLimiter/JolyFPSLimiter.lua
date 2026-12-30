-- Joly FPS Limiter: one draggable button that switches the FPS cap between limited (your maxFPS) and unlimited.
-- Settings change only on a click. /jolyfps or /jolyfps config: open the settings. /jolyfps reset: put the button back in its default spot.
local FALLBACK = 60
local db, button, PanelRefresh, PanelRegister

local function Print(msg)
  if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff5ed1deJoly FPS Limiter|r: " .. msg) end
end

local function Get(name)
  local f = (C_CVar and C_CVar.GetCVar) or GetCVar
  if not f then return nil end
  local ok, v = pcall(f, name)
  if not ok or v == nil then return nil end
  if issecretvalue and issecretvalue(v) then return nil end
  return tostring(v)
end

local function Set(name, value)
  if name ~= "useMaxFPS" and name ~= "maxFPS" then return false end
  local f = (C_CVar and C_CVar.SetCVar) or SetCVar
  if not f then return false end
  local ok, r = pcall(f, name, value)
  return ok and r ~= false
end

local function Positive(v)
  local n = tonumber(v)
  if n and n == n and n > 0 and n < math.huge then return math.floor(n) end
  return nil
end

local function ValidPos(p)
  return type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number"
end

local function Init()
  if db then return end
  if type(JolyFPSLimiterDB) ~= "table" then
    db = { shown = true }
    JolyFPSLimiterDB = db
    -- first start: copy the old button's saved data from JolyMod, if it is there (read only)
    local old = type(JolyModDB) == "table" and JolyModDB.opts
    if type(old) == "table" then
      if ValidPos(old.fpsPos) then db.pos = { old.fpsPos[1], old.fpsPos[2] } end
      db.last = Positive(old.fpsLast)
      local fallback = Positive(old.fpsDefault)
      if fallback and fallback > 0 then db.fallback = fallback end
    end
  else
    db = JolyFPSLimiterDB
    if db.shown == nil then db.shown = true end
  end
end

local function Limited()
  local use = Get("useMaxFPS")
  return use == "1" or use == "1.0", tonumber(Get("maxFPS"))
end

local function Refresh()
  if not db then return end
  local limited, cap = Limited()
  local remembered = Positive(cap)
  if remembered and remembered > 0 then db.last = remembered end
  if not button then return end
  if not limited then
    button.text:SetText("Unlimited")
    button.text:SetTextColor(0.35, 0.9, 0.5)
  else
    button.text:SetText(cap and cap > 0 and ("FPS cap " .. tostring(math.floor(cap))) or "FPS cap on")
    button.text:SetTextColor(1, 0.82, 0.25)
  end
  button:SetShown(db.shown ~= false)
  if PanelRefresh then PanelRefresh() end
end

local function Place()
  button:ClearAllPoints()
  if ValidPos(db.pos) then
    button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", db.pos[1], db.pos[2])
  else
    button:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
  end
end

local function Toggle()
  if not db then return end
  if Get("useMaxFPS") == nil then
    Print("this game client has no useMaxFPS setting.")
    return
  end
  local limited, cap = Limited()
  if limited then
    local remembered = Positive(cap)
    if remembered and remembered > 0 then db.last = remembered end
    Set("useMaxFPS", "0")
  else
    if not cap or cap <= 0 then
      local want = Positive(db.last)
      if not want or want <= 0 then want = Positive(db.fallback) end
      if not want or want <= 0 then want = FALLBACK end
      Set("maxFPS", tostring(want))
    end
    Set("useMaxFPS", "1")
  end
  Refresh()
  local now, c = Limited()
  if now then
    Print("FPS cap: on" .. (c and c > 0 and (" (" .. math.floor(c) .. " FPS)") or "") .. ".")
  else
    Print("FPS cap: off (unlimited).")
  end
end

local function Texture(parent, layer, c)
  local t = parent:CreateTexture(nil, layer)
  t:SetColorTexture(c[1], c[2], c[3], c[4])
  return t
end

local function Build()
  if button then return end
  button = CreateFrame("Button", "JolyFPSLimiterButton", UIParent)
  button:SetSize(92, 26)
  button:SetFrameStrata("MEDIUM")
  button:SetClampedToScreen(true)
  button:SetMovable(true)
  button:RegisterForClicks("LeftButtonUp")
  button:RegisterForDrag("LeftButton")

  Texture(button, "BACKGROUND", { 0.077, 0.092, 0.112, 1 }):SetAllPoints()
  local line = { 0.198, 0.216, 0.239, 1 }
  local top, bot = Texture(button, "BORDER", line), Texture(button, "BORDER", line)
  top:SetPoint("TOPLEFT") top:SetPoint("TOPRIGHT") top:SetHeight(1)
  bot:SetPoint("BOTTOMLEFT") bot:SetPoint("BOTTOMRIGHT") bot:SetHeight(1)
  local left, right = Texture(button, "BORDER", line), Texture(button, "BORDER", line)
  left:SetPoint("TOPLEFT") left:SetPoint("BOTTOMLEFT") left:SetWidth(1)
  right:SetPoint("TOPRIGHT") right:SetPoint("BOTTOMRIGHT") right:SetWidth(1)
  Texture(button, "HIGHLIGHT", { 1, 1, 1, 0.15 }):SetAllPoints()

  local text = button:CreateFontString(nil, "OVERLAY")
  text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "")
  text:SetShadowColor(0, 0, 0, 0.6)
  text:SetShadowOffset(1, -1)
  text:SetJustifyH("CENTER")
  text:SetPoint("CENTER")
  button.text = text

  button:SetScript("OnMouseDown", function(self) self.moved = nil end)
  button:SetScript("OnDragStart", function(self) self:StartMoving() self.moved = true end)
  button:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    if x then db.pos = { math.floor(x + 0.5), math.floor(y + 0.5) } end
    Place()
    if PanelRefresh then PanelRefresh() end
  end)
  button:SetScript("OnClick", function(self)
    if self.moved then self.moved = nil return end
    Toggle()
  end)
  button:SetScript("OnEnter", function(self)
    local tip = GameTooltip
    if not tip then return end
    tip:SetOwner(self, "ANCHOR_TOP")
    tip:AddLine("FPS cap", 1, 1, 1)
    local limited, cap = Limited()
    tip:AddLine(limited and ("Now: limited" .. (cap and cap > 0 and (" to " .. math.floor(cap) .. " FPS") or ""))
      or "Now: unlimited", 0.8, 0.8, 0.8)
    tip:AddLine("Click: switch between limited and unlimited  -  Drag: move", 0.53, 0.60, 0.63, true)
    tip:Show()
  end)
  button:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  Place()
  Refresh()
end

local function ResetPosition()
  db.pos = nil
  if button then Place() end
end

local function SavedCap(fallbackOnly)
  local n
  if not fallbackOnly then n = Positive(db.last) end
  if n and n > 0 then return n end
  n = Positive(db.fallback)
  if n and n > 0 then return n end
  return FALLBACK
end

local function CurrentCap()
  local n = Positive(Get("maxFPS"))
  if n and n > 0 then return n end
  return SavedCap(false)
end

local panel, OpenPanel
do
  local category, mode, syncing = nil, nil, false
  local MIN_FPS, MAX_FPS = 1, 300
  local WHITE, MUTED, GOLD = { 1, 1, 1 }, { 0.65, 0.70, 0.73 }, { 1, 0.82, 0.25 }

  local function Text(parent, size, color, x, y, width)
    local t = parent:CreateFontString(nil, "OVERLAY")
    t:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "")
    t:SetShadowColor(0, 0, 0, 0.6)
    t:SetShadowOffset(1, -1)
    t:SetJustifyH("LEFT")
    t:SetTextColor(color[1], color[2], color[3])
    t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    if width then t:SetWidth(width) end
    return t
  end

  local function Inset(parent, layer, color, inset)
    local t = Texture(parent, layer, color)
    t:SetPoint("TOPLEFT", parent, "TOPLEFT", inset, -inset)
    t:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -inset, inset)
    return t
  end

  local function SyncPanel()
    if not panel or not db or syncing then return end
    syncing = true
    local limited = Limited()
    local available = Get("useMaxFPS") ~= nil
    panel.limitedMark:SetShown(limited)
    panel.shownMark:SetShown(db.shown ~= false)
    if available then
      panel.status:SetText(limited and ("Now: limited to " .. CurrentCap() .. " FPS.") or "Now: unlimited.")
    else
      panel.status:SetText("This game client has no useMaxFPS setting.")
    end
    local cap, fallback = CurrentCap(), SavedCap(true)
    for _, s in ipairs({ panel.cap, panel.fallback }) do
      local value = s == panel.cap and cap or fallback
      local top = math.max(MAX_FPS, value)
      if s.top ~= top then
        s:SetMinMaxValues(MIN_FPS, top)
        s.top = top
      end
      if s.shownValue ~= value then
        s:SetValue(value)
        s.shownValue = value
      end
      s.title:SetText(s.caption .. ": " .. value .. " FPS")
      if not s.entry:HasFocus() then s.entry:SetText(tostring(value)) end
    end
    if ValidPos(db.pos) then
      panel.position:SetText("Button position: " .. db.pos[1] .. ", " .. db.pos[2])
    else
      panel.position:SetText("Button position: default")
    end
    syncing = false
  end

  local function SetCap(n)
    if Get("useMaxFPS") == nil then
      Print("this game client has no useMaxFPS setting.")
      return
    end
    local current = Positive(Get("maxFPS"))
    if current and current == n then return end
    if Set("maxFPS", tostring(n)) then
      db.last = n
    else
      Print("the game did not accept that FPS cap.")
    end
    Refresh()
  end

  local function SetFallback(n)
    db.fallback = n
    Refresh()
  end

  local function Action(width, label, x, y, fn)
    local a = CreateFrame("Button", nil, panel)
    a:SetSize(width, 26)
    a:SetPoint("TOPLEFT", panel, "TOPLEFT", x, y)
    a:RegisterForClicks("LeftButtonUp")
    Texture(a, "BACKGROUND", { 0.198, 0.216, 0.239, 1 }):SetAllPoints()
    Texture(a, "HIGHLIGHT", { 1, 1, 1, 0.15 }):SetAllPoints()
    local t = a:CreateFontString(nil, "OVERLAY")
    t:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "")
    t:SetPoint("CENTER")
    t:SetTextColor(1, 1, 1)
    t:SetText(label)
    a:SetScript("OnClick", function() if db then fn() end end)
    return a
  end

  local function Check(label, y, fn)
    local c = CreateFrame("Button", nil, panel)
    c:SetSize(420, 24)
    c:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y)
    c:RegisterForClicks("LeftButtonUp")
    local box = CreateFrame("Frame", nil, c)
    box:SetSize(20, 20)
    box:SetPoint("LEFT", c, "LEFT", 0, 0)
    Texture(box, "BACKGROUND", { 0.45, 0.48, 0.52, 1 }):SetAllPoints()
    Inset(box, "BORDER", { 0.077, 0.092, 0.112, 1 }, 1)
    local mark = Inset(box, "ARTWORK", { 0.35, 0.9, 0.5, 1 }, 5)
    local t = c:CreateFontString(nil, "OVERLAY")
    t:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 13, "")
    t:SetPoint("LEFT", box, "RIGHT", 8, 0)
    t:SetTextColor(1, 1, 1)
    t:SetText(label)
    c:SetScript("OnClick", function()
      if not db or syncing then return end
      fn()
      Refresh()
    end)
    return c, mark
  end

  local function Slider(caption, y, note, read, write)
    local title = Text(panel, 13, GOLD, 16, y, 440)
    local s = CreateFrame("Slider", nil, panel)
    s:SetSize(300, 20)
    s:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, y - 24)
    s:SetOrientation("HORIZONTAL")
    s.title, s.caption = title, caption
    local track = Texture(s, "BACKGROUND", { 0.30, 0.32, 0.35, 1 })
    track:SetPoint("LEFT", s, "LEFT", 0, 0)
    track:SetPoint("RIGHT", s, "RIGHT", 0, 0)
    track:SetHeight(6)
    s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    local thumb = s:GetThumbTexture()
    if thumb then thumb:SetSize(24, 24) end

    local function Apply(v)
      if not db or syncing then return end
      local n
      if not (issecretvalue and issecretvalue(v)) then n = tonumber(v) end
      if not n or n ~= n or n < MIN_FPS or n == math.huge then
        Print("enter a whole number of FPS, 1 or more.")
        s.shownValue = nil
        s.entry:ClearFocus()
        SyncPanel()
        return
      end
      n = math.floor(n + 0.5)
      if n ~= read() or s.forceWrite and s.forceWrite() then
        write(n)
      end
      s.shownValue = nil
      SyncPanel()
    end

    s:SetMinMaxValues(MIN_FPS, MAX_FPS)
    s.top = MAX_FPS
    s:SetValueStep(1)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    s:SetValue(read())
    s.shownValue = read()
    s:SetScript("OnMouseDown", function(self, mouse)
      if mouse == "LeftButton" then self.dragging = true end
    end)
    s:SetScript("OnMouseUp", function(self) self.dragging = nil end)
    s:SetScript("OnValueChanged", function(self, value, userInput)
      if not db or syncing then return end
      if issecretvalue and issecretvalue(value) then return end
      if userInput == false or (userInput == nil and not self.dragging) then return end
      Apply(value)
    end)

    s.minus = Action(28, "-", 326, y - 21, function()
      local n = read()
      if n > MIN_FPS then Apply(n - 1) end
    end)
    s.plus = Action(28, "+", 358, y - 21, function() Apply(read() + 1) end)

    local entry = CreateFrame("EditBox", nil, panel)
    entry:SetSize(58, 26)
    entry:SetPoint("TOPLEFT", panel, "TOPLEFT", 392, y - 21)
    entry:SetAutoFocus(false)
    entry:SetNumeric(true)
    entry:SetMaxLetters(4)
    entry:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "")
    entry:SetTextInsets(5, 5, 0, 0)
    entry:SetTextColor(1, 1, 1)
    Texture(entry, "BACKGROUND", { 0.198, 0.216, 0.239, 1 }):SetAllPoints()
    s.entry = entry
    entry:SetScript("OnEnterPressed", function(self)
      local v = self:GetText()
      self:ClearFocus()
      Apply(v)
    end)
    entry:SetScript("OnEscapePressed", function(self)
      self:ClearFocus()
      SyncPanel()
    end)
    entry:SetScript("OnEditFocusLost", function() SyncPanel() end)
    Text(panel, 11, MUTED, 16, y - 52, 520):SetText(note)
    return s
  end

  local function RegisterPanel()
    if panel or not db then return end
    local modern = type(Settings) == "table" and Settings.RegisterCanvasLayoutCategory
      and Settings.RegisterAddOnCategory and Settings.OpenToCategory
    if not modern and not InterfaceOptions_AddCategory then return end
    panel = CreateFrame("Frame", "JolyFPSLimiterSettings", UIParent)
    panel:Hide()
    panel.name = "Joly FPS Limiter"
    local title = Text(panel, 18, { 0.37, 0.82, 0.87 }, 16, -16, 520)
    title:SetText("Joly FPS Limiter")
    panel.status = Text(panel, 12, MUTED, 16, -44, 520)

    panel.limited, panel.limitedMark = Check("Limit frame rate (unchecked: unlimited)", -70, function()
      Toggle()
    end)
    panel.cap = Slider("FPS cap", -106,
      "Type a number and press Enter for an exact cap. Changing this does not turn the cap on or off.",
      CurrentCap, SetCap)
    -- if the game's cap is 0, entering the displayed remembered value still restores it
    panel.cap.forceWrite = function()
      local n = Positive(Get("maxFPS"))
      return not n or n <= 0
    end
    panel.fallback = Slider("Fallback FPS cap", -188,
      "Used only when you turn the cap on while the game's FPS cap is 0 and no earlier cap is remembered.",
      function() return SavedCap(true) end, SetFallback)

    panel.visible, panel.shownMark = Check("Show the on-screen FPS button", -272, function()
      db.shown = db.shown == false
    end)
    Text(panel, 11, MUTED, 16, -300, 520):SetText("If you hide the button, type /jolyfps to open these settings again.")
    panel.position = Text(panel, 13, WHITE, 16, -330, 520)
    panel.reset = Action(180, "Reset button position", 16, -354, function()
      ResetPosition()
      Refresh()
    end)
    Text(panel, 11, MUTED, 16, -392, 520):SetText("Changes take effect right away. /jolyfps reset also puts the button back.")

    panel.refresh = SyncPanel
    panel:SetScript("OnShow", function()
      if db then Refresh() end
    end)
    panel:SetScript("OnHide", function()
      panel.cap.dragging = nil
      panel.fallback.dragging = nil
    end)

    if modern then
      local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, panel, panel.name)
      if ok and cat then
        local added = pcall(Settings.RegisterAddOnCategory, cat)
        if added then category, mode = cat, "settings" end
      end
    end
    if not mode and InterfaceOptions_AddCategory then
      local ok = pcall(InterfaceOptions_AddCategory, panel)
      if ok then mode = "legacy" end
    end
    SyncPanel()
  end

  function OpenPanel()
    RegisterPanel()
    if InCombatLockdown and InCombatLockdown() then
      Print("open the settings after combat.")
      return
    end
    Refresh()
    local ok = false
    if mode == "settings" and Settings and Settings.OpenToCategory then
      ok = pcall(function()
        local id
        if category.GetID then id = category:GetID() else id = category.ID end
        Settings.OpenToCategory(id)
      end)
    elseif mode == "legacy" and InterfaceOptionsFrame_OpenToCategory then
      ok = pcall(InterfaceOptionsFrame_OpenToCategory, panel)
    end
    if not ok then
      Print("/jolyfps config: open the settings  -  /jolyfps reset: put the button back in its default spot.")
    end
  end

  PanelRefresh = SyncPanel
  PanelRegister = RegisterPanel
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("CVAR_UPDATE")
events:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" then -- every addon and its saved variables are loaded by now
    Init()
    Build()
    PanelRegister()
    Refresh()
  elseif event == "CVAR_UPDATE" then
    if db then Refresh() end -- read only: follows changes made in the game's options
  end
end)

SLASH_JOLYFPSLIMITER1 = "/jolyfps"
SlashCmdList.JOLYFPSLIMITER = function(msg)
  local arg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if not db then return end
  if arg == "reset" then
    ResetPosition()
    PanelRefresh()
    Print("button back in its default spot.")
  elseif arg == "" or arg == "config" or arg == "settings" then
    OpenPanel()
  else
    Print("/jolyfps config: open the settings  -  /jolyfps reset: put the button back in its default spot.")
  end
end
