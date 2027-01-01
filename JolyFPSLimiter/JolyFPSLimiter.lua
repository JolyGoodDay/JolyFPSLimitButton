-- Joly FPS Limiter: one draggable button that switches the FPS cap between limited (your maxFPS) and unlimited.
-- Settings change only on a click. /jolyfps or /jolyfps config: open the settings. /jolyfps reset: put the button back in its default spot.
local FALLBACK = 60
local db, button, PanelRefresh, PanelRegister, HotkeyActive
local ActionBar = {}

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

local ICON_LIMITED = { name = "INV_Misc_PocketWatch_01", id = 134376 }
local ICON_UNLIMITED = { name = "Ability_Rogue_Sprint", id = 132307 }

local function StateIcon(limited)
  if limited then return ICON_LIMITED end
  return ICON_UNLIMITED
end

local function Refresh()
  if not db then return end
  local limited, cap = Limited()
  local remembered = Positive(cap)
  if remembered and remembered > 0 then db.last = remembered end
  if ActionBar.sync then ActionBar.sync(false) end
  if not button then return end
  local icon = StateIcon(limited)
  if button.icon and button.iconName ~= icon.name then
    button.icon:SetTexture("Interface\\Icons\\" .. icon.name)
    button.iconName = icon.name
  end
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
  button:SetSize(116, 26)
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
  text:SetPoint("CENTER", button, "CENTER", 11, 0)
  button.text = text

  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetSize(20, 20)
  icon:SetPoint("LEFT", button, "LEFT", 3, 0)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  button.icon = icon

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

BINDING_HEADER_JOLYFPSLIMITER = "Joly FPS Limiter"
BINDING_NAME_JOLYFPSLIMITER_TOGGLE = "Toggle FPS cap"
function JolyFPSLimiter_Toggle(keystate)
  if keystate == "up" then return end
  if HotkeyActive and HotkeyActive() then return end
  Toggle()
end

-- Action bar: a character macro on the cursor. Its name shows the live FPS, so find it by its body.
do
  local DEFAULT = "FPS Limit"
  local TOGGLE = "JolyFPSLimiterToggleButton"
  local BODY = "#showtooltip\n/click " .. TOGGLE
  local trigger, ticker
  local elapsed, syncing, known, pendingName = 0, false, false, false
  local lastIcon = nil

  local function Clean(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
  end

  local function Busy()
    return InCombatLockdown and InCombatLockdown() and true or false
  end

  local function Available()
    return GetNumMacros and GetMacroInfo and CreateMacro and EditMacro and PickupMacro
  end

  local function Base()
    local c = type(Constants) == "table" and Constants.MacroConsts or nil
    local n = type(c) == "table" and Clean(c.MAX_ACCOUNT_MACROS) or Clean(MAX_ACCOUNT_MACROS)
    if type(n) == "number" and n > 0 then return n end
    return 120
  end

  local function Info(i)
    local name, icon, body = GetMacroInfo(i)
    return Clean(name), Clean(icon), Clean(body)
  end

  -- Names reorder the macro list, so always look up the character macro again.
  local function Find()
    if not (GetNumMacros and GetMacroInfo) then return nil end
    local _, count = GetNumMacros()
    count = Clean(count)
    if type(count) ~= "number" then return nil end
    local base = Base()
    for i = base + 1, base + count do
      local name, icon, body = Info(i)
      if body == BODY then return i, name, icon end
    end
    return nil
  end

  local function Taken(want, own)
    local global, count = GetNumMacros()
    global, count = Clean(global), Clean(count)
    local target = want:lower()
    local function scan(first, n)
      if type(n) ~= "number" then return false end
      for i = first, first + n - 1 do
        local name = Info(i)
        if i ~= own and type(name) == "string" and name:lower() == target then return true end
      end
      return false
    end
    return scan(1, global) or scan(Base() + 1, count)
  end

  local function FPS()
    if not GetFramerate then return nil end
    local ok, v = pcall(GetFramerate)
    if not ok then return nil end
    v = Clean(v)
    if type(v) ~= "number" or v ~= v or v < 0 or v == math.huge then return nil end
    return tostring(math.floor(v + 0.5))
  end

  -- Keep other macros untouched, and avoid giving two macros the same name.
  local function Unique(want, own)
    if not Taken(want, own) then return want end
    for n = 2, 99 do
      local candidate = want .. " (" .. n .. ")"
      if not Taken(candidate, own) then return candidate end
    end
    return want
  end

  local function DesiredName(own, current, sample)
    if db.showFPS == false then
      if current == DEFAULT then return DEFAULT end
      return Unique(DEFAULT, own)
    end
    if not sample and not pendingName and type(current) == "string" then return current end
    local fps = FPS()
    if not fps then
      return type(current) == "string" and current or Unique(DEFAULT, own)
    end
    -- keep an existing collision suffix while the same FPS is shown
    if type(current) == "string" and (current == fps or current:match("^(%d+) %(%d+%)$") == fps) then
      return current
    end
    return Unique(fps, own)
  end

  local function SameIcon(actual, want)
    if actual == want.id then return true end
    if type(actual) == "string" then
      local a = actual:lower()
      local n = want.name:lower()
      return a == n or a == "interface\\icons\\" .. n or a == "interface/icons/" .. n
    end
    return false
  end

  local function Timer(on)
    if not ticker then
      if not on then return end
      ticker = CreateFrame("Frame")
      ticker:SetScript("OnUpdate", function(_, dt)
        if issecretvalue and issecretvalue(dt) then return end
        if type(dt) ~= "number" then return end
        elapsed = elapsed + dt
        if elapsed < 2 then return end
        elapsed = 0
        if not Busy() then ActionBar.sync(true) end
      end)
    end
    ActionBar.tickerEnabled = on
    ticker:SetShown(on)
  end

  local function SetTimer(exists)
    local on = exists and (db.showFPS ~= false) or false
    if (ActionBar.tickerEnabled or false) ~= on then
      elapsed = 0
      Timer(on)
    end
  end

  function ActionBar.sync(sample)
    if not db or syncing or not Available() or not trigger then return end
    if Busy() then
      if sample then pendingName = true end
      return
    end
    syncing = true
    local ok, err = pcall(function()
      local i, name, icon = Find()
      known = i ~= nil
      SetTimer(known)
      if not i then lastIcon = nil return end
      local want = StateIcon(Limited())
      local newName = DesiredName(i, name, sample)
      pendingName = false
      local changeIcon
      if lastIcon == nil then
        changeIcon = not SameIcon(icon, want)
      else
        changeIcon = lastIcon ~= want.name
      end
      local changeName = newName ~= name
      if changeIcon or changeName then
        EditMacro(i, changeName and newName or nil, changeIcon and want.name or nil, BODY)
      end
      lastIcon = want.name
    end)
    syncing = false
    if not ok then ActionBar.error = err end
    return ok
  end

  function ActionBar.optionChanged()
    pendingName = true
    ActionBar.sync(true)
  end

  function ActionBar.build()
    if trigger then return end
    -- invisible and not taking mouse input; works even when the on-screen button is hidden
    trigger = CreateFrame("Button", TOGGLE, UIParent)
    trigger:SetSize(1, 1)
    trigger:SetPoint("CENTER", UIParent, "CENTER")
    trigger:EnableMouse(false)
    trigger:SetAlpha(0)
    trigger:RegisterForClicks("LeftButtonUp")
    trigger:SetScript("OnClick", function() Toggle() end)
    ActionBar.sync(true)
  end

  function ActionBar.macrosChanged()
    if not db or syncing or not trigger or Busy() or not Available() then return end
    local i = Find()
    if i and not known then
      lastIcon = nil
      ActionBar.sync(true)
    elseif not i and known then
      known = false
      lastIcon = nil
      SetTimer(false)
    end
  end

  function ActionBar.combatEnded()
    ActionBar.sync(true)
  end

  function ActionBar.pickup()
    if not db then return end
    if Busy() then
      Print("put the FPS toggle on your action bar after combat.")
      return
    end
    ActionBar.build()
    if not Available() then
      Print("this game client can't create macros here.")
      return
    end
    if GetCursorInfo and Clean(GetCursorInfo()) ~= nil then
      Print("clear your cursor first, then try again.")
      return
    end
    local i = Find()
    if i then
      lastIcon = nil -- restore the current icon if it was changed by hand
      ActionBar.sync(false)
    else
      local global, count = GetNumMacros()
      count = Clean(count)
      local c = type(Constants) == "table" and Constants.MacroConsts or nil
      local max = type(c) == "table" and Clean(c.MAX_CHARACTER_MACROS) or Clean(MAX_CHARACTER_MACROS)
      if type(max) ~= "number" then max = 18 end
      if type(count) == "number" and count >= max then
        Print("all character macro slots are full. Delete one you don't need and try again.")
        return
      end
      pendingName = true
      local name = DesiredName(nil, nil, true)
      local want = StateIcon(Limited())
      syncing = true
      local ok = pcall(CreateMacro, name, want.name, BODY, true)
      syncing = false
      if not ok or not Find() then
        Print("couldn't create the FPS macro. Check that a character macro slot is free.")
        return
      end
      pendingName = false
      lastIcon = want.name
      ActionBar.sync(false)
    end
    i = Find()
    if not i then
      Print("couldn't find the FPS macro.")
      return
    end
    local ok = pcall(PickupMacro, i)
    if not ok then
      Print("couldn't put the FPS macro on your cursor.")
      return
    end
    Print("FPS toggle is on your cursor. Click an action bar slot to place it there.")
  end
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
    if panel.fpsTextMark then panel.fpsTextMark:SetShown(db.showFPS ~= false) end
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
    if panel.hotkeySync then panel.hotkeySync() end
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

  -- Hotkey: the game stores the key binding; nothing is assigned on login.
  local HOTKEY = "JOLYFPSLIMITER_TOGGLE"
  local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
    LALT = true, RALT = true, LMETA = true, RMETA = true }
  local capturing, waitingRelease, pending = false, nil, nil

  local function Secret(v)
    return issecretvalue and issecretvalue(v) or false
  end

  local function Combat()
    return InCombatLockdown and InCombatLockdown() and true or false
  end

  local function HotkeyAPI()
    return GetBindingKey and GetBindingAction and SetBinding and SaveBindings and GetCurrentBindingSet
  end

  local function Hotkeys()
    local keys = {}
    if GetBindingKey then
      local ok, list = pcall(function() return { GetBindingKey(HOTKEY) } end)
      if not ok then return keys, false end
      for i = 1, table.maxn(list) do
        local k = list[i]
        if Secret(k) then return {}, false end
        if type(k) == "string" and k ~= "" then keys[#keys + 1] = k end
      end
    end
    return keys, true
  end

  local function ActionFor(key)
    local ok, action = pcall(GetBindingAction, key)
    if not ok or Secret(action) then return nil, false end
    if action == nil or action == "" then return "", true end
    if type(action) ~= "string" then return nil, false end
    return action, true
  end

  local function ActionName(action)
    local name = _G["BINDING_NAME_" .. action]
    if action == HOTKEY then name = "Toggle FPS cap" end
    if not Secret(name) and type(name) == "string" and name ~= "" then
      return name .. " (" .. action .. ")"
    end
    return action
  end

  local function UpdateHotkey()
    if not panel or not panel.hotkey then return end
    if not GetBindingKey then
      panel.hotkey:SetText("Hotkey: not available on this game client")
    else
      local keys = Hotkeys()
      panel.hotkey:SetText("Hotkey: " .. (#keys > 0 and table.concat(keys, ", ") or "not set"))
    end
    panel.hotkeyReplace:SetShown(pending ~= nil)
    panel.hotkeyCancel:SetShown(pending ~= nil)
  end

  local function Message(msg)
    if panel and panel.hotkeyMessage then panel.hotkeyMessage:SetText(msg or "") end
  end

  local function ReleaseKeyboard()
    capturing = false
    waitingRelease = nil
    local c = panel and panel.hotkeyCapture
    if c then
      if not Combat() and c.EnableKeyboard then c:EnableKeyboard(false) end
      c:Hide()
    end
  end

  local function StopHotkey()
    pending = nil
    local c = panel and panel.hotkeyCapture
    if capturing or waitingRelease or (c and c.listening) then ReleaseKeyboard() end
    if c then c.listening = nil end
    capturing = false
    waitingRelease = nil
    UpdateHotkey()
  end

  local function Ready()
    if not HotkeyAPI() then
      Message("This game client can't change key bindings here.")
      return false
    end
    if Combat() then
      Message("Change the hotkey after combat. Nothing was changed.")
      return false
    end
    return true
  end

  local function Save()
    local ok = pcall(SaveBindings, GetCurrentBindingSet())
    UpdateHotkey()
    return ok
  end

  local function ApplyHotkey(key)
    if not Ready() then pending = nil UpdateHotkey() return end
    local previous, readable = Hotkeys()
    local action, known = ActionFor(key)
    if not readable or not known then
      pending = nil
      Message("The game couldn't read the current key bindings. Nothing was changed.")
      UpdateHotkey()
      return
    end
    if #previous == 1 and previous[1] == key and action == HOTKEY then
      pending = nil
      Message("Hotkey is already " .. key .. ".")
      UpdateHotkey()
      return
    end

    local ok, bound = pcall(SetBinding, key, HOTKEY)
    local failed = not ok or not bound
    local removed = {}
    if not failed then
      for _, k in ipairs(previous) do
        if k ~= key then
          local cleared, result = pcall(SetBinding, k, nil)
          if cleared and result then
            removed[#removed + 1] = k
          else
            failed = true
            break
          end
        end
      end
    end
    pending = nil
    if failed then
      if ok and bound then
        if action ~= "" then pcall(SetBinding, key, action) else pcall(SetBinding, key, nil) end
      end
      for _, k in ipairs(removed) do pcall(SetBinding, k, HOTKEY) end
      Message("The game did not accept that hotkey.")
      UpdateHotkey()
      return
    end
    if Save() then
      Message("Hotkey saved: " .. key .. ".")
    else
      Message("The game did not save the hotkey. Try again.")
    end
  end

  local function Captured(key)
    if not Ready() then UpdateHotkey() return end
    local action, known = ActionFor(key)
    if not known then
      Message("The game couldn't read the current key bindings. Nothing was changed.")
      UpdateHotkey()
      return
    end
    if action ~= "" and action ~= HOTKEY then
      pending = { key = key, action = action }
      Message(key .. " is already bound to " .. ActionName(action) .. ". Replace that binding?")
      UpdateHotkey()
      return
    end
    ApplyHotkey(key)
  end

  local function Chord(key)
    local parts = {}
    if IsAltKeyDown and IsAltKeyDown() then parts[#parts + 1] = "ALT" end
    if IsControlKeyDown and IsControlKeyDown() then parts[#parts + 1] = "CTRL" end
    if IsShiftKeyDown and IsShiftKeyDown() then parts[#parts + 1] = "SHIFT" end
    if IsMetaKeyDown and IsMetaKeyDown() then parts[#parts + 1] = "META" end
    parts[#parts + 1] = key
    return table.concat(parts, "-")
  end

  local function FinishCapture(c, raw)
    capturing = false
    -- keep the same key press from reaching the game until it is released
    waitingRelease = raw
    c.elapsed = 0
  end

  local function EndRelease(c)
    ReleaseKeyboard()
    c.listening = nil
  end

  local function BuildHotkey()
    panel.hotkey = Text(panel, 13, WHITE, 16, -394, 520)
    panel.hotkeyMessage = Text(panel, 12, GOLD, 16, -450, 520)

    local c = CreateFrame("Frame", nil, panel)
    panel.hotkeyCapture = c
    c:Hide()
    c:SetSize(1, 1)
    c:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
    c:SetFrameStrata("FULLSCREEN_DIALOG")
    c.elapsed = 0

    panel.hotkeySet = Action(110, "Set hotkey", 16, -416, function()
      if capturing then
        StopHotkey()
        Message("Cancelled. The hotkey was not changed.")
        return
      end
      StopHotkey()
      if not Ready() then return end
      if not (c.EnableKeyboard and c.SetPropagateKeyboardInput) then
        Message("This game client can't capture a hotkey here. Use the game's Key Bindings menu.")
        return
      end
      panel.cap.entry:ClearFocus()
      panel.fallback.entry:ClearFocus()
      c:Show()
      c.listening = true
      c:SetPropagateKeyboardInput(false)
      c:EnableKeyboard(true)
      capturing = true
      Message("Press a key now, with Alt, Ctrl or Shift if you want. Escape cancels.")
    end)

    panel.hotkeyClear = Action(80, "Clear", 134, -416, function()
      StopHotkey()
      if not Ready() then return end
      local keys, readable = Hotkeys()
      if not readable then
        Message("The game couldn't read the current key bindings. Nothing was changed.")
        return
      end
      local failed = false
      for _, k in ipairs(keys) do
        local ok, result = pcall(SetBinding, k, nil)
        if not ok or not result then failed = true end
      end
      if #keys > 0 and not Save() then failed = true end
      UpdateHotkey()
      Message(failed and "The game did not clear or save the hotkey." or "Hotkey cleared.")
    end)

    panel.hotkeyReplace = Action(100, "Replace", 234, -416, function()
      local p = pending
      if not p then return end
      if Combat() then
        StopHotkey()
        Message("Change the hotkey after combat. Nothing was changed.")
        return
      end
      if not Ready() then StopHotkey() return end
      local action, known = ActionFor(p.key)
      if not known then
        StopHotkey()
        Message("The game couldn't read the current key bindings. Nothing was changed.")
        return
      end
      if action ~= p.action and action ~= "" and action ~= HOTKEY then
        pending = { key = p.key, action = action }
        Message(p.key .. " is already bound to " .. ActionName(action) .. ". Replace that binding?")
        UpdateHotkey()
        return
      end
      ApplyHotkey(p.key)
    end)

    panel.hotkeyCancel = Action(90, "Cancel", 342, -416, function()
      StopHotkey()
      Message("Cancelled. The hotkey was not changed.")
    end)

    c:SetScript("OnKeyDown", function(self, key)
      if Secret(key) or type(key) ~= "string" then return end
      if not capturing then
        if waitingRelease and key ~= waitingRelease and not MODIFIERS[key] then EndRelease(self) end
        return
      end
      if Combat() then
        StopHotkey()
        Message("Change the hotkey after combat. Nothing was changed.")
        return
      end
      if MODIFIERS[key] or key == "" or key == "UNKNOWN" then return end
      FinishCapture(self, key)
      if key == "ESCAPE" then
        pending = nil
        Message("Cancelled. The hotkey was not changed.")
        UpdateHotkey()
        return
      end
      Captured(Chord(key))
    end)
    c:SetScript("OnKeyUp", function(self, key)
      if Secret(key) or type(key) ~= "string" then return end
      if not capturing and waitingRelease and key == waitingRelease then EndRelease(self) end
    end)
    c:SetScript("OnUpdate", function(self, elapsed)
      if capturing or not waitingRelease then return end
      if Secret(elapsed) or type(elapsed) ~= "number" then return end
      self.elapsed = self.elapsed + elapsed
      if self.elapsed >= 2 then EndRelease(self) end
    end)

    panel.hotkeySync = UpdateHotkey
    panel.hotkeyStop = function(message)
      local active = capturing or pending ~= nil
      StopHotkey()
      if message then
        if active then Message(message) end
      else
        Message("")
      end
    end
    UpdateHotkey()
  end

  HotkeyActive = function() return capturing or waitingRelease ~= nil end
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
    BuildHotkey()
    panel.actionBar = Action(180, "Put on action bar", 204, -354, function()
      ActionBar.pickup()
    end)
    panel.fpsText, panel.fpsTextMark = Check("Show live FPS on the action bar button", -484, function()
      db.showFPS = db.showFPS == false
      ActionBar.optionChanged()
    end)
    Text(panel, 11, MUTED, 16, -516, 520):SetText("Put on action bar, or /jolyfps actionbar, picks up the toggle. Drop it on any action bar slot.")
    Text(panel, 11, MUTED, 16, -540, 520):SetText("Changes take effect right away. /jolyfps reset also puts the button back.")

    panel.refresh = SyncPanel
    panel:SetScript("OnShow", function()
      if db then Refresh() end
    end)
    panel:SetScript("OnHide", function()
      if panel.hotkeyStop then panel.hotkeyStop() end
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
      Print("/jolyfps config: open the settings  -  /jolyfps actionbar: pick up the action bar button  -  /jolyfps reset: put the button back in its default spot.")
    end
  end

  PanelRefresh = SyncPanel
  PanelRegister = RegisterPanel
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("CVAR_UPDATE")
events:RegisterEvent("UPDATE_BINDINGS")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("UPDATE_MACROS")
events:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" then -- every addon and its saved variables are loaded by now
    Init()
    Build()
    ActionBar.build()
    PanelRegister()
    Refresh()
  elseif event == "CVAR_UPDATE" then
    if db then Refresh() end -- read only: follows changes made in the game's options
  elseif event == "PLAYER_REGEN_ENABLED" then
    if db then Refresh() ActionBar.combatEnded() end
  elseif event == "UPDATE_MACROS" then
    ActionBar.macrosChanged()
  elseif event == "UPDATE_BINDINGS" then
    if panel and panel.hotkeySync then panel.hotkeySync() end -- read only: follows the game's Key Bindings menu
  elseif event == "PLAYER_REGEN_DISABLED" then
    if panel and panel.hotkeyStop and (panel.hotkeyCapture.listening or panel.hotkeyReplace.shown) then
      panel.hotkeyStop("Change the hotkey after combat. Nothing more was changed.")
    end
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
  elseif arg == "actionbar" then
    ActionBar.pickup()
  elseif arg == "" or arg == "config" or arg == "settings" then
    OpenPanel()
  else
    Print("/jolyfps config: open the settings  -  /jolyfps actionbar: pick up the action bar button  -  /jolyfps reset: put the button back in its default spot.")
  end
end
