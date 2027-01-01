-- Plain Lua 5.1 test for the standalone Joly FPS Limiter. Prints "ok".
-- arg[1]: the standalone addon folder; arg[2]: the JolyMod folder (for the /joly fps stub)
local fails = {}
local function check(cond, what) if not cond then fails[#fails + 1] = what end end
local dir = arg and arg[1] or "JolyFPSLimiter"

local function Load(saved, old, legacy, cvars, api, withBindings, setup)
  -- api is optional: the older tests run on a client with no settings API
  local w = { cvars = cvars or { useMaxFPS = "1", maxFPS = "14" }, writes = {}, printed = {}, frames = {} }
  local function Frame()
    local f = { scripts = {}, events = {}, shown = true }
    local m = {}
    for _, k in ipairs({ "ClearAllPoints", "SetSize", "SetFrameStrata", "SetClampedToScreen", "SetMovable",
      "RegisterForClicks", "RegisterForDrag", "SetAllPoints", "SetColorTexture", "SetTextColor", "StartMoving",
      "StopMovingOrSizing", "SetOwner", "AddLine", "SetWidth", "SetHeight", "SetJustifyH", "SetFont",
      "SetShadowColor", "SetShadowOffset", "SetOrientation", "SetValueStep", "SetObeyStepOnDrag",
      "SetThumbTexture", "SetTexCoord", "SetAlpha", "EnableMouse", "SetAutoFocus", "SetNumeric", "SetMaxLetters", "SetTextInsets" }) do m[k] = function() end end
    m.SetScript = function(self, n, fn) self.scripts[n] = fn end
    m.SetShown = function(self, v) self.shown = v and true or false end
    m.Show = function(self) self.shown = true end
    m.Hide = function(self) self.shown = false end
    m.GetCenter = function() return 500, 300 end
    m.SetPoint = function(self, ...) self.point = { ... } end
    m.GetText = function(self) return self.text_ end
    m.SetText = function(self, v) self.text_ = v end
    m.SetTexture = function(self, v) self.texture = v end
    m.CreateTexture = function() return Frame() end
    m.CreateFontString = function() return Frame() end
    m.SetMinMaxValues = function(self, low, high) self.low, self.high = low, high end
    m.SetValue = function(self, v)
      if self.low and v < self.low then v = self.low end
      if self.high and v > self.high then v = self.high end
      self.value = v
      if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, v, false) end
    end
    m.GetThumbTexture = function() return Frame() end
    m.HasFocus = function() return false end
    m.ClearFocus = function(self)
      if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
    end
    m.Show = function(self)
      local was = self.shown
      self.shown = true
      if not was and self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    m.RegisterEvent = function(self, e) self.events[e] = true end
    m.EnableKeyboard = function(self, v)
      assert(not w.combat, "EnableKeyboard in combat")
      self.keyboard = v
    end
    m.SetPropagateKeyboardInput = function(self, v)
      assert(not w.combat, "SetPropagateKeyboardInput in combat")
      self.propagate = v
    end
    m.AddMessage = function(_, msg) w.printed[#w.printed + 1] = msg end
    return setmetatable(f, { __index = m })
  end
  local env = setmetatable({}, { __index = _G })
  env.CreateFrame = function(kind, name)
    local f = Frame()
    w.frames[#w.frames + 1] = f
    if name then w[name] = f end
    if kind == "Button" and name == "JolyFPSLimiterButton" then w.button = f end
    if name == "JolyFPSLimiterSettings" then w.panel = f end
    return f
  end
  env.UIParent, env.GameTooltip, env.DEFAULT_CHAT_FRAME = Frame(), Frame(), Frame()
  env.SlashCmdList = {}
  env.JolyFPSLimiterDB = saved
  env.JolyModDB = old and { opts = old } or nil
  local function get(n) return w.cvars[n] end
  local function set(n, v) w.writes[#w.writes + 1] = n .. "=" .. v w.cvars[n] = v end
  if legacy then env.GetCVar, env.SetCVar = get, set else env.C_CVar = { GetCVar = get, SetCVar = set } end
  if legacy then env.C_CVar = false end
  w.env = env
  if withBindings then
    w.bindings, w.bindWrites, w.savedBindings, w.mods, w.bindingSet = {}, {}, {}, {}, 2
    env.GetBindingKey = function(action)
      local keys = {}
      for k, a in pairs(w.bindings) do if a == action then keys[#keys + 1] = k end end
      table.sort(keys)
      return unpack(keys)
    end
    env.GetBindingAction = function(k) return w.bindings[k] or "" end
    env.SetBinding = function(k, action)
      assert(not w.combat, "SetBinding in combat")
      w.bindWrites[#w.bindWrites + 1] = { k, action }
      if k == w.failKey then return nil end
      w.bindings[k] = action
      w.fire("UPDATE_BINDINGS")
      return 1
    end
    env.GetCurrentBindingSet = function() return w.bindingSet end
    env.SaveBindings = function(which) w.savedBindings[#w.savedBindings + 1] = which end
    env.InCombatLockdown = function() return w.combat or false end
    env.IsAltKeyDown = function() return w.mods.alt end
    env.IsControlKeyDown = function() return w.mods.ctrl end
    env.IsShiftKeyDown = function() return w.mods.shift end
    env.IsMetaKeyDown = function() return w.mods.meta end
  end
  w.registered, w.opened = 0, 0
  local function legacyAdd(p)
    assert(w.panel == p)
    w.registered = w.registered + 1
  end
  local function legacyOpen(p)
    assert(w.panel == p)
    w.opened = w.opened + 1
    p:Show()
  end
  if api == "modern" or api == "modern-fails" then
    env.Settings = {
      RegisterCanvasLayoutCategory = function(p, name)
        if api == "modern-fails" then error("unavailable") end
        assert(p == w.panel and name == "Joly FPS Limiter")
        return { GetID = function() return 77 end }
      end,
      RegisterAddOnCategory = function(cat) w.registered = w.registered + 1 end,
      OpenToCategory = function(id)
        assert(id == 77)
        w.opened = w.opened + 1
        w.panel:Show()
      end,
    }
    -- with the modern API present and working, the legacy API must not also register it
    if api == "modern" then
      env.InterfaceOptions_AddCategory = function() error("legacy registration while modern API works") end
    else
      env.InterfaceOptions_AddCategory = legacyAdd
      env.InterfaceOptionsFrame_OpenToCategory = legacyOpen
    end
  elseif api == "legacy" then
    env.Settings = false
    env.InterfaceOptions_AddCategory = legacyAdd
    env.InterfaceOptionsFrame_OpenToCategory = legacyOpen
  end
  function w.fire(event)
    for _, f in ipairs(w.frames) do
      if f.events[event] then f.scripts.OnEvent(f, event) end
    end
  end
  function w.click()
    local b = w.button
    b.scripts.OnMouseDown(b)
    b.scripts.OnClick(b)
  end
  function w.slash(msg) env.SlashCmdList.JOLYFPSLIMITER(msg) end
  if setup then setup(w, env) end
  local chunk = assert(loadfile(dir .. "/JolyFPSLimiter.lua"))
  setfenv(chunk, env)
  chunk("JolyFPSLimiter", {})
  w.fire("PLAYER_LOGIN")
  return w
end

-- works without JolyMod; shown by default; loading writes no game setting
local w = Load()
local e, b = w.env, w.button
check(b ~= nil and b.shown, "button built and shown by default")
check(#w.writes == 0, "login writes no setting")
check(e.JolyFPSLimiterDB and e.JolyFPSLimiterDB.shown == true, "own saved variables")
check(b.text:GetText() == "FPS cap 14", "label shows the cap: " .. tostring(b.text:GetText()))
check(e.SLASH_JOLYFPSLIMITER1 == "/jolyfps", "own slash command")

w.click()
check(w.cvars.useMaxFPS == "0" and w.cvars.maxFPS == "14", "click: unlimited, maxFPS kept 14")
check(#w.writes == 1 and w.writes[1] == "useMaxFPS=0", "click writes only useMaxFPS=0")
check(b.text:GetText() == "Unlimited", "button text Unlimited")

w.click()
check(w.cvars.useMaxFPS == "1" and w.cvars.maxFPS == "14", "click: limited again at 14")
check(#w.writes == 2 and w.writes[2] == "useMaxFPS=1", "second click writes only useMaxFPS=1")
check(b.text:GetText() == "FPS cap 14", "button text FPS cap 14")

-- a drag moves and saves, it doesn't toggle
b.scripts.OnMouseDown(b)
b.scripts.OnDragStart(b)
b.scripts.OnDragStop(b)
b.scripts.OnClick(b)
check(#w.writes == 2, "drag doesn't switch the cap")
local pos = e.JolyFPSLimiterDB.pos
check(pos and pos[1] == 500 and pos[2] == 300, "drag saves the position")

local again = Load(e.JolyFPSLimiterDB, { fpsPos = { 10, 20 } }, false, w.cvars)
check(#again.writes == 0, "reload writes no setting")
check(again.button.point[4] == 500 and again.button.point[5] == 300, "reload restores the saved position")

-- changes made elsewhere only update the label
w.cvars.maxFPS = "30"
w.fire("CVAR_UPDATE")
check(#w.writes == 2 and b.text:GetText() == "FPS cap 30", "CVAR_UPDATE only refreshes the label")

w.click()
w.cvars.maxFPS = "0"
w.fire("CVAR_UPDATE")
w.click()
check(w.cvars.useMaxFPS == "1" and w.cvars.maxFPS == "30", "maxFPS 0 -> last cap 30: " .. tostring(w.cvars.maxFPS))

local before = #w.writes
w.slash("reset")
check(e.JolyFPSLimiterDB.pos == nil and b.point[3] == "CENTER" and b.point[5] == -180, "reset puts it back")
w.slash("")
w.slash("something")
check(#w.writes == before, "slash commands write no game setting")

-- first start copies JolyMod's old position and fallbacks; a hidden old button still shows now
local old = { fpsPos = { 111, 222 }, fpsbtn = false, fpsDefault = 45 }
local m = Load(nil, old, true, { useMaxFPS = "0", maxFPS = "0" })
check(#m.writes == 0, "migration writes no game setting")
check(m.button.shown, "migrated button is shown")
check(m.button.point[4] == 111 and m.button.point[5] == 222, "old position copied")
check(old.fpsPos[1] == 111 and old.fpsbtn == false, "JolyMod's data left alone")
m.click()
check(m.cvars.maxFPS == "45" and m.cvars.useMaxFPS == "1", "legacy API and old fallback")
m.slash("reset")
local m2 = Load(m.env.JolyFPSLimiterDB, old)
check(m2.env.JolyFPSLimiterDB.pos == nil, "reset position isn't copied again")

local f = Load(nil, nil, false, { useMaxFPS = "0", maxFPS = "0" })
f.click()
check(f.cvars.maxFPS == "60" and f.cvars.useMaxFPS == "1", "fallback 60")

local none = Load(nil, nil, false, {})
none.click()
check(#none.writes == 0, "no useMaxFPS: nothing written")

-- settings panel: modern Settings API and the older Interface Options API
do
  local function Open(api, saved, legacy, cvars)
    return Load(saved, nil, legacy, cvars, api)
  end

  for _, api in ipairs({ "modern", "legacy", "modern-fails" }) do
    local saved = { shown = false, pos = { 300, 400 }, last = 21, fallback = 45, other = "keep" }
    local t = Open(api, saved, api == "legacy", { useMaxFPS = "1", maxFPS = "21" })
    local p = t.panel
    check(p ~= nil, api .. ": panel exists")
    if p then
      check(p.name == "Joly FPS Limiter" and t.registered == 1, api .. ": registered once under its name")
      check(#t.writes == 0, api .. ": loading writes nothing")
      check(t.env.JolyFPSLimiterDB == saved and saved.other == "keep" and saved.shown == false, api .. ": saved data kept")
      check(p.limitedMark.shown and not p.shownMark.shown, api .. ": checks show current state")
      check(p.cap.value == 21 and p.fallback.value == 45, api .. ": sliders show current values")
      check(p.position:GetText() == "Button position: 300, 400", api .. ": position shown")

      t.slash("")
      check(t.opened == 1 and p.shown, api .. ": bare command opens the panel")
      t.slash("  CONFIG ")
      check(t.opened == 2, api .. ": config opens the panel")
      t.slash("something")
      check(t.opened == 2, api .. ": unknown command doesn't open the panel")
      check(#t.writes == 0, api .. ": opening writes nothing")

      p.cap:SetValue(33) -- a program change is not a user change
      check(#t.writes == 0, api .. ": programmatic slider change writes nothing")
      p.cap.scripts.OnValueChanged(p.cap, 90.2, true)
      check(t.cvars.maxFPS == "90" and t.cvars.useMaxFPS == "1" and saved.last == 90, api .. ": slider sets the cap")
      check(t.button.text:GetText() == "FPS cap 90", api .. ": button follows the slider")
      p.cap.minus.scripts.OnClick(p.cap.minus)
      check(t.cvars.maxFPS == "89", api .. ": minus lowers the cap by one")
      p.cap.plus.scripts.OnClick(p.cap.plus)
      check(t.cvars.maxFPS == "90", api .. ": plus raises the cap by one")

      p.limited.scripts.OnClick(p.limited)
      check(t.cvars.useMaxFPS == "0" and not p.limitedMark.shown, api .. ": checkbox turns the cap off")
      local count = #t.writes
      p.cap.entry:SetText("14")
      p.cap.entry.scripts.OnEnterPressed(p.cap.entry)
      check(t.cvars.maxFPS == "14" and t.cvars.useMaxFPS == "0" and #t.writes == count + 1,
        api .. ": typed cap keeps unlimited state")

      count = #t.writes
      p.cap.entry:SetText("0")
      p.cap.entry.scripts.OnEnterPressed(p.cap.entry)
      p.cap.entry:SetText("")
      p.cap.entry.scripts.OnEnterPressed(p.cap.entry)
      check(#t.writes == count and t.cvars.maxFPS == "14", api .. ": invalid typed caps are ignored")

      p.fallback.scripts.OnValueChanged(p.fallback, 50, true)
      check(saved.fallback == 50 and #t.writes == count, api .. ": fallback changes only saved data")
      t.cvars.maxFPS = "0"
      saved.last = nil
      p.limited.scripts.OnClick(p.limited)
      check(t.cvars.useMaxFPS == "1" and t.cvars.maxFPS == "50", api .. ": fallback is used when no cap is known")

      p.visible.scripts.OnClick(p.visible)
      check(saved.shown == true and t.button.shown and p.shownMark.shown, api .. ": checkbox shows the button")
      p.visible.scripts.OnClick(p.visible)
      check(saved.shown == false and not t.button.shown and not p.shownMark.shown, api .. ": checkbox hides the button")

      count = #t.writes
      p.reset.scripts.OnClick(p.reset)
      check(saved.pos == nil and t.button.point[3] == "CENTER" and t.button.point[5] == -180, api .. ": reset button")
      check(p.position:GetText() == "Button position: default", api .. ": reset updates the panel")
      t.button.scripts.OnDragStop(t.button)
      check(p.position:GetText() == "Button position: 500, 300", api .. ": dragging updates the panel")
      t.slash("reset")
      check(saved.pos == nil and p.position:GetText() == "Button position: default", api .. ": reset command updates the panel")

      t.click()
      check(not p.limitedMark.shown, api .. ": main button updates the panel")
      count = #t.writes
      t.cvars.useMaxFPS = "1"
      t.cvars.maxFPS = "400"
      t.fire("CVAR_UPDATE")
      check(p.limitedMark.shown and p.cap.value == 400 and p.cap.top == 400, api .. ": game changes update the panel")
      check(#t.writes == count, api .. ": refreshing the panel writes nothing")

      t.env.InCombatLockdown = function() return true end
      t.slash("")
      check(t.opened == 2, api .. ": no attempt to open in combat")
      t.env.InCombatLockdown = nil

      local reloaded = Open(api, saved, api == "legacy", { useMaxFPS = t.cvars.useMaxFPS, maxFPS = t.cvars.maxFPS })
      check(#reloaded.writes == 0, api .. ": reloading writes nothing")
      check(not reloaded.button.shown and reloaded.panel.fallback.value == 50, api .. ": panel settings survive reload")
      t.fire("PLAYER_LOGIN")
      check(t.registered == 1, api .. ": repeated login doesn't register twice")
    end
  end

  local missing = Open("modern", nil, false, {})
  local mp = missing.panel
  mp.limited.scripts.OnClick(mp.limited)
  mp.cap.scripts.OnValueChanged(mp.cap, 80, true)
  check(#missing.writes == 0, "panel writes nothing when the game has no FPS setting")

  local zero = Open("modern", { shown = true, last = 30 }, false, { useMaxFPS = "0", maxFPS = "0" })
  zero.slash("")
  check(#zero.writes == 0 and zero.panel.cap.value == 30, "zero cap shows the remembered cap without writing")
  zero.panel.cap.entry:SetText("30")
  zero.panel.cap.entry.scripts.OnEnterPressed(zero.panel.cap.entry)
  check(zero.cvars.maxFPS == "30" and zero.cvars.useMaxFPS == "0", "typing the remembered cap restores it only")
end

-- hotkeys: the game's key bindings, modern and legacy settings panels
do
  for _, api in ipairs({ "modern", "legacy" }) do
    local saved = { shown = false, pos = { 10, 20 }, last = 14, fallback = 45, other = "keep" }
    local t = Load(saved, nil, api == "legacy", nil, api, true)
    local p, env = t.panel, t.env
    local function ck(cond, what) check(cond, api .. " hotkey: " .. what) end
    local function click(b) b.scripts.OnClick(b) end
    local c = p.hotkeyCapture
    local function down(k) c.scripts.OnKeyDown(c, k) end
    local function up(k) c.scripts.OnKeyUp(c, k) end
    local function press(k) down(k) up(k) end
    local function cleared() t.mods = {} end

    ck(env.BINDING_HEADER_JOLYFPSLIMITER == "Joly FPS Limiter", "header name")
    ck(env.BINDING_NAME_JOLYFPSLIMITER_TOGGLE == "Toggle FPS cap", "binding name")
    local fh = assert(io.open(dir .. "/Bindings.xml", "r"))
    local xml = fh:read("*a")
    fh:close()
    ck(xml:find('<Binding name="JOLYFPSLIMITER_TOGGLE" header="JOLYFPSLIMITER"', 1, true) ~= nil, "Bindings.xml entry")
    ck(not xml:find("default=", 1, true), "no default key")
    local run = assert(loadstring(assert(xml:match("<!%[CDATA%[(.-)%]%]>"))))
    local runEnv = setmetatable({}, { __index = env })
    setfenv(run, runEnv)

    t.slash("config")
    ck(p.hotkey:GetText() == "Hotkey: not set", "initially not set")
    ck(#t.bindWrites == 0 and #t.savedBindings == 0, "loading and opening change no bindings")
    ck(not c.shown and not p.hotkeyReplace.shown, "not capturing or asking at first")

    click(p.hotkeySet)
    ck(c.shown and c.keyboard and c.propagate == false, "Set hotkey starts capturing")
    t.mods.ctrl = true; down("LCTRL")
    t.mods.shift = true; down("RSHIFT")
    ck(#t.bindWrites == 0 and c.shown, "waits past modifier keys")
    down("F8")
    ck(t.bindings["CTRL-SHIFT-F8"] == "JOLYFPSLIMITER_TOGGLE", "captures modifiers with the key")
    ck(p.hotkey:GetText() == "Hotkey: CTRL-SHIFT-F8", "shows the new key")
    ck(#t.savedBindings == 1 and t.savedBindings[1] == 2, "saves to the current binding set")
    down("F8")
    ck(#t.bindWrites == 1 and c.shown, "a repeated key press is not captured again")
    runEnv.keystate = "down"; run()
    ck(#t.writes == 0, "the captured key doesn't also toggle")
    up("F8")
    cleared()
    ck(not c.shown and not c.keyboard, "stops capturing after release")

    runEnv.keystate = "down"; run()
    ck(t.cvars.useMaxFPS == "0" and not p.limitedMark.shown and not t.button.shown, "hotkey toggles off with the button hidden")
    runEnv.keystate = "up"; run()
    ck(t.cvars.useMaxFPS == "0", "key release doesn't toggle")
    runEnv.keystate = "down"; run()
    ck(t.cvars.useMaxFPS == "1" and t.cvars.maxFPS == "14", "hotkey toggles on at the same cap")

    local writes = #t.bindWrites
    click(p.hotkeySet); press("ESCAPE")
    ck(#t.bindWrites == writes and #t.savedBindings == 1 and not c.shown, "Escape cancels")
    t.bindings = { ["CTRL-SHIFT-F8"] = "JOLYFPSLIMITER_TOGGLE", W = "MOVEFORWARD" }
    t.fire("UPDATE_BINDINGS")
    ck(p.hotkey:GetText() == "Hotkey: CTRL-SHIFT-F8", "follows changes in the game's Key Bindings menu")

    local saves
    writes = #t.bindWrites
    saves = #t.savedBindings
    click(p.hotkeySet); press("W")
    ck(#t.bindWrites == writes and #t.savedBindings == saves, "conflict changes nothing before confirmation")
    ck(t.bindings.W == "MOVEFORWARD" and p.hotkeyReplace.shown and p.hotkeyCancel.shown, "conflict asks for confirmation")
    local msg = p.hotkeyMessage:GetText() or ""
    ck(msg:find("W", 1, true) and msg:find("MOVEFORWARD", 1, true), "conflict names the existing action: " .. msg)
    click(p.hotkeyCancel)
    ck(t.bindings.W == "MOVEFORWARD" and #t.bindWrites == writes and not p.hotkeyReplace.shown, "cancel keeps the existing binding")

    click(p.hotkeySet); press("W")
    t.bindingSet = 1
    click(p.hotkeyReplace)
    ck(t.bindings.W == "JOLYFPSLIMITER_TOGGLE" and t.bindings["CTRL-SHIFT-F8"] == nil, "Replace moves the hotkey")
    ck(t.savedBindings[#t.savedBindings] == 1, "saves account bindings when those are current")

    click(p.hotkeySet)
    t.mods = { alt = true, meta = true }
    press("-")
    cleared()
    ck(t.bindings["ALT-META--"] == "JOLYFPSLIMITER_TOGGLE" and t.bindings.W == nil, "Alt and Meta and the minus key")

    writes = #t.bindWrites
    click(p.hotkeySet)
    t.failKey = "F9"
    press("F9")
    t.failKey = nil
    ck(t.bindings["ALT-META--"] == "JOLYFPSLIMITER_TOGGLE" and t.bindings.F9 == nil, "a refused key keeps the old hotkey")

    writes = #t.bindWrites
    click(p.hotkeySet)
    p:Hide()
    if p.scripts.OnHide then p.scripts.OnHide(p) end
    ck(not c.shown and not c.keyboard and #t.bindWrites == writes, "closing the panel cancels")
    t.slash("config")

    click(p.hotkeySet)
    t.combat = true
    t.fire("PLAYER_REGEN_DISABLED")
    ck(not c.shown, "starting combat cancels capture")
    press("F10")
    click(p.hotkeySet)
    click(p.hotkeyClear)
    ck(#t.bindWrites == writes and not c.shown, "no binding changes in combat")
    t.combat = false
    t.fire("PLAYER_REGEN_ENABLED")
    ck(#t.bindWrites == writes, "leaving combat applies nothing automatically")

    t.bindings.F7 = "JOLYFPSLIMITER_TOGGLE"
    t.fire("UPDATE_BINDINGS")
    saves = #t.savedBindings
    click(p.hotkeyClear)
    local left = 0
    for _, action in pairs(t.bindings) do if action == "JOLYFPSLIMITER_TOGGLE" then left = left + 1 end end
    ck(left == 0 and p.hotkey:GetText() == "Hotkey: not set", "Clear removes every key for this action")
    ck(#t.savedBindings == saves + 1, "Clear saves")
    ck(env.JolyFPSLimiterDB == saved and saved.other == "keep" and saved.fallback == 45
      and saved.pos[1] == 10 and saved.shown == false, "existing saved settings stay")
  end
end

-- action bar macro: character-specific, state icons, throttled live FPS
do
  local BODY = "#showtooltip\n/click JolyFPSLimiterToggleButton"
  local LIMITED, UNLIMITED = "INV_Misc_PocketWatch_01", "Ability_Rogue_Sprint"
  local ids = { [LIMITED] = 134376, [UNLIMITED] = 132307 }
  local world

  local function Start(saved, previous, api)
    world = previous or { account = {}, char = {}, fps = 59.8, edits = 0, creates = 0, picks = {}, reads = 0 }
    local m = world
    local t = Load(saved, nil, false, nil, api or "modern", true, function(w, env)
      local base = m.legacy and 36 or 120
      if m.legacy then
        env.MAX_ACCOUNT_MACROS = 36
      else
        env.Constants = { MacroConsts = { MAX_ACCOUNT_MACROS = 120, MAX_CHARACTER_MACROS = 18 } }
      end
      env.issecretvalue = function(v) return v ~= nil and v == m.secret end
      env.GetFramerate = function() m.reads = m.reads + 1 return m.fps end
      env.GetCursorInfo = function()
        if m.cursor then return "macro", m.cursor end
      end
      env.GetNumMacros = function() return #m.account, #m.char end
      local function at(i)
        assert(type(i) == "number", "macros must be addressed by index")
        if i >= 1 and i <= #m.account then return m.account[i] end
        return m.char[i - base]
      end
      local function index(x)
        for i, v in ipairs(m.char) do if v == x then return base + i end end
      end
      local function sort()
        table.sort(m.char, function(a, b) return a.name < b.name end)
      end
      env.GetMacroInfo = function(i)
        local x = at(i)
        if x then return x.name, ids[x.icon] or x.icon, x.body end
      end
      env.CreateMacro = function(name, icon, body, perCharacter)
        assert(not w.combat, "CreateMacro in combat")
        assert(perCharacter == true, "must create a character macro")
        assert(#name <= 16, "macro name too long")
        local x = { name = name, icon = icon, body = body }
        m.creates = m.creates + 1
        m.char[#m.char + 1] = x
        sort()
        w.fire("UPDATE_MACROS")
        return index(x)
      end
      env.EditMacro = function(i, name, icon, body)
        assert(not w.combat, "EditMacro in combat")
        assert(type(i) == "number" and i > base, "must edit a character macro")
        local x = assert(at(i))
        m.edits = m.edits + 1
        if name then x.name = name end
        if icon then x.icon = icon end
        if body then x.body = body end
        sort()
        w.fire("UPDATE_MACROS")
        return index(x)
      end
      env.PickupMacro = function(i)
        assert(not w.combat, "PickupMacro in combat")
        m.cursor = at(i)
        m.picks[#m.picks + 1] = m.cursor
      end
    end)
    return t
  end
  local function tick(t, dt)
    for _, f in ipairs(t.frames) do
      if f ~= t.panel.hotkeyCapture and f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, dt) end
    end
  end
  local function find(m)
    for _, x in ipairs(m.char) do if x.body == BODY then return x end end
  end

  local other = { name = "AAA", icon = "INV_Misc_QuestionMark", body = "/say hello" }
  local saved = { shown = false, other = "keep" }
  local t = Start(saved, { account = {}, char = { other }, fps = 59.8, edits = 0, creates = 0, picks = {}, reads = 0 })
  local m = world
  local function ck(c, what) check(c, "action bar: " .. what) end
  ck(m.creates == 0 and m.reads == 0, "login creates no macro and starts no FPS polling")
  ck(t.panel.fpsTextMark.shown, "live FPS is on by default")
  ck(t.button.icon.texture == "Interface\\Icons\\" .. LIMITED, "on-screen limited icon")

  t.panel.actionBar.scripts.OnClick(t.panel.actionBar)
  local x = find(m)
  ck(x ~= nil and m.creates == 1 and #m.account == 0, "settings button creates a character macro")
  ck(x.name == "60" and x.icon == LIMITED, "macro starts with rounded FPS and limited icon")
  ck(m.cursor == x, "macro is on the cursor")
  ck(not x.body:find("/run", 1, true) and not x.body:find("/script", 1, true), "no script commands")
  ck(saved.showFPS == nil and #t.writes == 0 and #t.bindWrites == 0, "creating changes no game setting or binding")

  local picks = #m.picks
  t.slash("actionbar")
  ck(#m.picks == picks and m.cursor == x, "busy cursor is left alone")
  m.cursor = nil

  local trigger = t.JolyFPSLimiterToggleButton
  local target = x.body:match("/click ([%w_]+)")
  ck(target == "JolyFPSLimiterToggleButton" and trigger ~= nil, "macro clicks the named toggle")
  trigger.scripts.OnClick(trigger, "LeftButton", false)
  ck(t.cvars.useMaxFPS == "0" and not t.button.shown, "macro toggles while on-screen button is hidden")
  ck(x.icon == UNLIMITED and t.button.icon.texture == "Interface\\Icons\\" .. UNLIMITED, "both icons show unlimited")
  t.env.JolyFPSLimiter_Toggle("down")
  ck(t.cvars.useMaxFPS == "1" and x.icon == LIMITED, "existing hotkey updates the icon too")

  local edits, reads = m.edits, m.reads
  m.fps = 29.6
  tick(t, 0.5); tick(t, 1)
  ck(m.edits == edits and m.reads == reads and x.name == "60", "no FPS update before two seconds")
  t.fire("CVAR_UPDATE")
  ck(x.name == "60", "other refreshes don't bypass the FPS throttle")
  tick(t, 0.5)
  ck(m.edits == edits + 1 and x.name == "30", "FPS updates after two seconds")

  edits = m.edits
  m.fps = 30.2
  tick(t, 2)
  ck(m.edits == edits, "unchanged rounded FPS writes nothing")

  m.fps = 120
  tick(t, 2)
  ck(x.name == "120" and find(m) == x, "finds the macro after renaming reorders it")
  t.slash("  ACTIONBAR ")
  ck(m.creates == 1 and #m.char == 2 and m.cursor == x, "slash command reuses and picks up the same macro")
  m.cursor = nil

  t.combat = true
  t.fire("PLAYER_REGEN_DISABLED")
  edits = m.edits
  m.fps = 20
  trigger.scripts.OnClick(trigger, "LeftButton", false)
  tick(t, 2)
  picks = #m.picks
  t.slash("actionbar")
  ck(m.edits == edits and #m.picks == picks, "combat defers macro changes")
  ck(t.button.icon.texture == "Interface\\Icons\\" .. UNLIMITED, "on-screen icon still changes in combat")
  t.combat = false
  t.fire("PLAYER_REGEN_ENABLED")
  ck(x.icon == UNLIMITED and x.name == "20", "leaving combat catches up")
  ck(#m.picks == picks, "leaving combat doesn't pick up a macro by itself")

  local secret = {}
  m.secret, m.fps = secret, secret
  edits = m.edits
  tick(t, 2)
  ck(m.edits == edits and x.name == "20", "secret FPS is ignored")
  m.fps = 75

  t.panel.fpsText.scripts.OnClick(t.panel.fpsText)
  ck(saved.showFPS == false and not t.panel.fpsTextMark.shown and x.name == "FPS Limit", "option turns FPS text off")
  edits, reads = m.edits, m.reads
  tick(t, 4)
  ck(m.edits == edits and m.reads == reads, "disabled FPS text doesn't poll")
  t.click()
  ck(x.icon == LIMITED and x.name == "FPS Limit", "icons still change with FPS text off")

  local again = Start(saved, m, "legacy")
  ck(again.env.JolyFPSLimiterDB == saved and saved.other == "keep" and not again.panel.fpsTextMark.shown,
    "reload keeps the disabled option")
  ck(x.name == "FPS Limit" and m.creates == 1, "reload reuses the macro")
  again.panel.fpsText.scripts.OnClick(again.panel.fpsText)
  ck(saved.showFPS == true and x.name == "75", "turning FPS text back on shows current FPS")

  -- deleting the macro stops updates and doesn't recreate it automatically
  for i, v in ipairs(m.char) do if v == x then table.remove(m.char, i) break end end
  again.fire("UPDATE_MACROS")
  reads = m.reads
  tick(again, 4)
  ck(m.reads == reads and m.creates == 1 and not find(m), "deleted macro stays deleted")
  ck(m.char[1] == other and other.name == "AAA" and other.body == "/say hello", "other macros untouched")
  ck(#t.bindWrites == 0 and #again.bindWrites == 0, "action bar never sets bindings")

  for _, c in ipairs(t.writes) do
    ck(c:match("^useMaxFPS=") or c:match("^maxFPS="), "only FPS settings change")
  end

  -- unrelated macros with the same names are preserved; older index constants work
  local unrelated = { name = "FPS Limit", icon = "INV_Misc_QuestionMark", body = "/say mine" }
  local account = { name = "50", icon = "INV_Misc_QuestionMark", body = "/say account" }
  local c = Start({ shown = true }, { legacy = true, account = { account }, char = { unrelated },
    fps = 50, edits = 0, creates = 0, picks = {}, reads = 0 })
  ck(world.char[1] == unrelated and c.panel.actionBar ~= nil, "collision setup")
  c.slash("actionbar")
  local own = find(world)
  ck(own and own.name == "50 (2)" and world.cursor == own, "name collision creates a separate character macro")
  c.env.JolyFPSLimiterDB.showFPS = false
  c.panel.fpsText.scripts.OnClick(c.panel.fpsText)
  c.panel.fpsText.scripts.OnClick(c.panel.fpsText)
  ck(unrelated.body == "/say mine" and unrelated.name == "FPS Limit" and account.body == "/say account",
    "colliding macros are not overwritten")

  local full = {}
  for i = 1, 18 do full[i] = { name = "Other " .. i, icon = LIMITED, body = "/say " .. i } end
  local f = Start(nil, { account = {}, char = full, fps = 60, edits = 0, creates = 0, picks = {}, reads = 0 })
  f.slash("actionbar")
  ck(world.creates == 0 and #world.picks == 0 and #full == 18, "full character slots leave macros alone")
  f.combat = true
  f.slash("actionbar")
  ck(world.creates == 0, "no macro created in combat")

  -- a saved macro can arrive after login
  local late = { account = {}, char = {}, fps = 44, edits = 0, creates = 0, picks = {}, reads = 0 }
  local l = Start(nil, late)
  local existing = { name = "10", icon = UNLIMITED, body = BODY }
  late.char[1] = existing
  l.fire("UPDATE_MACROS")
  ck(existing.name == "44" and existing.icon == LIMITED, "macro loaded after login is updated")

  local plain = Load(nil, nil, false, nil, "modern")
  plain.slash("actionbar")
  check(plain.printed[#plain.printed]:find("can't create macros", 1, true) ~= nil,
    "action bar: missing macro API is reported")
end

-- JolyMod's old command only points to the new addon
local jm = arg and arg[2]
if jm then
  local commands, printed = {}, {}
  -- read the command registration from Commands.lua without building JolyMod's UI
  local fh = assert(io.open(jm .. "/Commands.lua", "r"))
  local src = fh:read("*a")
  fh:close()
  local line = src:match('(J:Command%("fps".-end%))[^\n]*')
  check(line ~= nil, "JolyMod has a /joly fps stub")
  if line then
    local J = { Print = function(msg) printed[#printed + 1] = msg end }
    function J:Command(name, _, _, fn) self.commands[name] = fn end
    J.commands = commands
    local chunk = assert(loadstring(line))
    setfenv(chunk, setmetatable({ J = J }, { __index = _G }))
    chunk()
    commands.fps("button")
    check(#printed == 1 and printed[1]:find("/jolyfps", 1, true) ~= nil, "stub prints one line naming /jolyfps")
  end
  check(not src:find("CM.Set", 1, true), "JolyMod no longer exports the FPS CVar setter")
end

if #fails > 0 then print(table.concat(fails, "\n")) os.exit(1) end
print("ok")
