-- BotTracker: core data, events and slash commands
-- Target client: WoW 3.3.5a (WotLK)

BotTracker = BotTracker or {}
local BT = BotTracker

BT.VERSION = "1.1.0"

BT.STATUS_INFO = {
    suspicious = { label = "Suspicious",    color = { 1.00, 0.65, 0.10 }, order = 1 },
    confirmed  = { label = "Confirmed Bot", color = { 1.00, 0.25, 0.25 }, order = 2 },
    reported   = { label = "Reported",      color = { 1.00, 0.90, 0.30 }, order = 3 },
}

BT.ACTIVITIES = { "Unknown", "Herbalism", "Mining", "Herb + Mining", "Fishing", "Other" }
BT.ACTIONS    = { "none yet", "banned", "suspended", "no action seen", "unknown" }

-- ------------------------------------------------------------------ helpers

function BT:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99BotTracker:|r " .. tostring(msg))
end

function BT:ShortDate(ts)
    if not ts then return "-" end
    return date("%Y-%m-%d", ts)
end

function BT:ShortDateTime(ts)
    if not ts then return "-" end
    return date("%Y-%m-%d %H:%M", ts)
end

function BT:Ago(ts)
    if not ts then return "-" end
    local d = time() - ts
    if d < 60 then return "just now" end
    if d < 3600 then return math.floor(d / 60) .. "m ago" end
    if d < 86400 then return math.floor(d / 3600) .. "h ago" end
    return math.floor(d / 86400) .. "d ago"
end

function BT:ProperName(name)
    if type(name) ~= "string" then return nil end
    name = name:gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return nil end
    return name:sub(1, 1):upper() .. name:sub(2)
end

function BT:ClassColorName(entry)
    local c = entry.classFile and RAID_CLASS_COLORS[entry.classFile]
    if c then
        return string.format("|cff%02x%02x%02x%s|r", c.r * 255, c.g * 255, c.b * 255, entry.name)
    end
    return entry.name
end

function BT:StatusColorText(status)
    local info = self.STATUS_INFO[status]
    if not info then return tostring(status) end
    return string.format("|cff%02x%02x%02x%s|r",
        info.color[1] * 255, info.color[2] * 255, info.color[3] * 255, info.label)
end

-- Simple timer (3.3.5 has no C_Timer)
local timers = {}
local timerFrame = CreateFrame("Frame")
timerFrame:SetScript("OnUpdate", function()
    local t = GetTime()
    for i = #timers, 1, -1 do
        if t >= timers[i].at then
            local fn = timers[i].fn
            table.remove(timers, i)
            fn()
        end
    end
end)

function BT:After(seconds, fn)
    table.insert(timers, { at = GetTime() + seconds, fn = fn })
end

-- ----------------------------------------------------------------- database

function BT:InitDB()
    if type(BotTrackerDB) ~= "table" then BotTrackerDB = {} end
    BotTrackerDB.entries  = BotTrackerDB.entries or {}
    BotTrackerDB.settings = BotTrackerDB.settings or {}
    local s = BotTrackerDB.settings
    if s.minimapAngle == nil then s.minimapAngle = 210 end
    if s.tooltip      == nil then s.tooltip = true end
    if s.alerts       == nil then s.alerts = true end
    self.db = BotTrackerDB
end

function BT:GetEntry(name)
    return self.db and self.db.entries[name]
end

function BT:GetCounts()
    local c = { suspicious = 0, confirmed = 0, reported = 0, total = 0 }
    if self.db then
        for _, e in pairs(self.db.entries) do
            c.total = c.total + 1
            c[e.status] = (c[e.status] or 0) + 1
        end
    end
    return c
end

-- ----------------------------------------------------------------- location

function BT:GetPlayerLocation()
    local zone = GetRealZoneText()
    if not zone or zone == "" then zone = GetZoneText() or "?" end
    local sub = GetSubZoneText()
    if sub and sub ~= "" and sub ~= zone then zone = zone .. " (" .. sub .. ")" end
    local x, y
    if not WorldMapFrame:IsShown() then
        SetMapToCurrentZone()
        local px, py = GetPlayerMapPosition("player")
        if px and px > 0 then
            x = math.floor(px * 1000) / 10
            y = math.floor(py * 1000) / 10
        end
    end
    return zone, x, y
end

-- ------------------------------------------------------------------ entries

function BT:CreateEntry(name)
    local entry = {
        name = name,
        status = "suspicious",
        firstSeen = time(),
        lastSeen = time(),
        sightings = 1,
        activity = "Unknown",
        action = "none yet",
        notes = "",
        evidence = {},
    }
    self.db.entries[name] = entry
    return entry
end

-- Snapshot what we can read off the unit + where WE are standing
-- (the bot is next to you when you target it, so your coords are close enough).
function BT:CaptureUnit(entry, unit)
    local level = UnitLevel(unit)
    if level and level > 0 then entry.level = level end
    local class, classFile = UnitClass(unit)
    entry.class = class
    entry.classFile = classFile
    entry.race = UnitRace(unit)
    entry.guild = GetGuildInfo(unit)
    local zone, x, y = self:GetPlayerLocation()
    entry.zone, entry.x, entry.y = zone, x, y
end

function BT:AddUnit(unit, status)
    if not UnitExists(unit) then
        self:Print("No target. Target a player first (or use 'Add by Name').")
        return
    end
    if not UnitIsPlayer(unit) then
        self:Print(tostring(UnitName(unit)) .. " is not a player.")
        return
    end
    if UnitIsUnit(unit, "player") then
        self:Print("That would be you.")
        return
    end
    local name = UnitName(unit)
    local entry = self:GetEntry(name)
    if entry then
        self:CaptureUnit(entry, unit)
        entry.lastSeen = time()
        entry.sightings = (entry.sightings or 0) + 1
        if status and status ~= entry.status then
            self:SetStatus(name, status)
        else
            self:Print(self:ClassColorName(entry) .. " is already tracked (" ..
                self:StatusColorText(entry.status) .. ") - sighting updated.")
        end
    else
        entry = self:CreateEntry(name)
        self:CaptureUnit(entry, unit)
        if status then entry.status = status end
        if entry.status == "reported" and not entry.reportedDate then entry.reportedDate = time() end
        self:Print("Added " .. self:ClassColorName(entry) .. " as " ..
            self:StatusColorText(entry.status) .. ".")
    end
    self:RefreshUI(name)
    return entry
end

function BT:AddByName(name, status)
    name = self:ProperName(name)
    if not name then return end
    local entry = self:GetEntry(name)
    if entry then
        if status and status ~= entry.status then
            self:SetStatus(name, status)
        else
            self:Print(name .. " is already tracked (" .. self:StatusColorText(entry.status) .. ").")
        end
    else
        entry = self:CreateEntry(name)
        entry.zone = nil -- manual add: we don't know where they are
        if status then entry.status = status end
        if entry.status == "reported" and not entry.reportedDate then entry.reportedDate = time() end
        self:Print("Added " .. name .. " as " .. self:StatusColorText(entry.status) .. ".")
    end
    self:RefreshUI(name)
    return entry
end

function BT:SetStatus(name, status)
    local entry = self:GetEntry(name)
    if not entry or not self.STATUS_INFO[status] then return end
    entry.status = status
    local extra = ""
    if status == "reported" and not entry.reportedDate then
        entry.reportedDate = time()
        extra = " (report date set to today - use 'Report Date' to change)"
    end
    self:Print(self:ClassColorName(entry) .. " is now " .. self:StatusColorText(status) .. extra .. ".")
    self:RefreshUI(name)
end

function BT:DeleteEntry(name)
    if self.db.entries[name] then
        self.db.entries[name] = nil
        self:Print("Removed " .. name .. " from the list.")
        if self.UI and self.UI.selected == name then self.UI.selected = nil end
        self:RefreshUI()
    end
end

-- --------------------------------------------------------------- sightings

local sightThrottle = {}

function BT:RecordSighting(entry, unit)
    local t = GetTime()
    if sightThrottle[entry.name] and (t - sightThrottle[entry.name]) < 60 then return end
    sightThrottle[entry.name] = t
    entry.lastSeen = time()
    entry.sightings = (entry.sightings or 0) + 1
    if unit then self:CaptureUnit(entry, unit) end
    if self.db.settings.alerts then
        local loc = entry.zone or "?"
        if entry.x then loc = loc .. string.format(" %.1f, %.1f", entry.x, entry.y) end
        self:Print("Sighted " .. self:ClassColorName(entry) .. " [" ..
            self:StatusColorText(entry.status) .. "] in " .. loc ..
            " - sighting #" .. entry.sightings .. ".")
        if entry.status == "confirmed" then
            pcall(PlaySound, "RaidWarning")
        end
    end
    self:RefreshUI()
end

-- ------------------------------------------------------------- online check

function BT:CheckOnline(name)
    name = self:ProperName(name)
    if not name then return end
    if self.whoPending then
        self:Print("Still waiting on the previous /who check.")
        return
    end
    if self.lastWho and (time() - self.lastWho) < 5 then
        self:Print("Wait a few seconds between checks (server /who cooldown).")
        return
    end
    self.whoPending = name
    self.lastWho = time()
    SetWhoToUI(1)
    SendWho('n-"' .. name .. '"')
    self:After(8, function()
        if BT.whoPending == name then
            BT.whoPending = nil
            SetWhoToUI(0)
            BT:Print("No /who reply for " .. name .. " (server may be throttling). Try again shortly.")
        end
    end)
end

function BT:HandleWhoResults()
    if not self.whoPending then return end
    local target = self.whoPending
    self.whoPending = nil
    SetWhoToUI(0)
    local online = false
    for i = 1, GetNumWhoResults() do
        local n = GetWhoInfo(i)
        if n and n:lower() == target:lower() then
            online = true
            break
        end
    end
    local entry = self:GetEntry(target)
    if entry then
        entry.lastOnlineCheck = time()
        entry.lastOnlineResult = online
    end
    if online then
        self:Print(target .. " is |cff33ff33ONLINE|r right now.")
    else
        self:Print(target .. " appears |cffff5555offline|r (or hidden from /who).")
    end
    self:RefreshUI(target)
end

-- ------------------------------------------------------------------ reports

function BT:BuildReport(entry)
    local lines = {}
    local function add(fmt, ...) table.insert(lines, string.format(fmt, ...)) end
    add("=== BotTracker report: %s ===", entry.name)
    add("Status: %s", (self.STATUS_INFO[entry.status] and self.STATUS_INFO[entry.status].label) or tostring(entry.status))
    local who = {}
    if entry.level then table.insert(who, "Level " .. entry.level) end
    if entry.race then table.insert(who, entry.race) end
    if entry.class then table.insert(who, entry.class) end
    if #who > 0 then add("Character: %s", table.concat(who, " ")) end
    if entry.guild then add("Guild: <%s>", entry.guild) end
    add("Suspected activity: %s", entry.activity or "Unknown")
    local loc = entry.zone or "unknown zone"
    if entry.x then loc = loc .. string.format(" at %.1f, %.1f", entry.x, entry.y) end
    add("Last seen: %s (%s)", self:ShortDateTime(entry.lastSeen), loc)
    add("First seen: %s", self:ShortDateTime(entry.firstSeen))
    add("Times sighted: %d", entry.sightings or 0)
    if entry.reportedDate then
        add("Reported on: %s (action so far: %s)", self:ShortDate(entry.reportedDate), entry.action or "none yet")
    end
    if entry.lastOnlineCheck then
        add("Last online check: %s (%s)", self:ShortDateTime(entry.lastOnlineCheck),
            entry.lastOnlineResult and "online" or "offline")
    end
    if entry.notes and entry.notes ~= "" then
        add("Notes: %s", entry.notes)
    end
    if entry.evidence and #entry.evidence > 0 then
        add("Evidence:")
        for _, url in ipairs(entry.evidence) do
            add("  - %s", url)
        end
    end
    return table.concat(lines, "\n")
end

function BT:BuildFullExport()
    local list = {}
    for _, e in pairs(self.db.entries) do list[#list + 1] = e end
    table.sort(list, function(a, b)
        local oa = (BT.STATUS_INFO[a.status] and BT.STATUS_INFO[a.status].order) or 9
        local ob = (BT.STATUS_INFO[b.status] and BT.STATUS_INFO[b.status].order) or 9
        if oa ~= ob then return oa < ob end
        return a.name < b.name
    end)
    local out = { "BotTracker export - " .. date("%Y-%m-%d %H:%M"), "" }
    for _, e in ipairs(list) do
        table.insert(out, self:BuildReport(e))
        table.insert(out, "")
    end
    return table.concat(out, "\n")
end

function BT:RefreshUI(selectName)
    if self.UI and self.UI.Refresh then
        self.UI:Refresh(selectName)
    end
end

-- ------------------------------------------------------------------- events

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
eventFrame:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
eventFrame:RegisterEvent("WHO_LIST_UPDATE")

eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == "BotTracker" then
        BT:InitDB()
    elseif event == "PLAYER_LOGIN" then
        if not BT.db then BT:InitDB() end
        local c = BT:GetCounts()
        BT:Print("v" .. BT.VERSION .. " loaded. Tracking " .. c.total .. " players (" ..
            c.suspicious .. " suspicious, " .. c.confirmed .. " confirmed, " ..
            c.reported .. " reported). Type /bt to open.")
        if BT.OnLogin then BT:OnLogin() end
    elseif event == "PLAYER_TARGET_CHANGED" then
        if UnitExists("target") and UnitIsPlayer("target") and not UnitIsUnit("target", "player") then
            local entry = BT:GetEntry(UnitName("target"))
            if entry then BT:RecordSighting(entry, "target") end
        end
        if BT.UpdateTargetButton then BT:UpdateTargetButton() end
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        if UnitExists("mouseover") and UnitIsPlayer("mouseover") and not UnitIsUnit("mouseover", "player") then
            local entry = BT:GetEntry(UnitName("mouseover"))
            if entry then BT:RecordSighting(entry, "mouseover") end
        end
    elseif event == "WHO_LIST_UPDATE" then
        BT:HandleWhoResults()
    end
end)

-- -------------------------------------------------------------------- slash

SLASH_BOTTRACKER1 = "/bt"
SLASH_BOTTRACKER2 = "/bottracker"
SlashCmdList["BOTTRACKER"] = function(msg)
    msg = msg or ""
    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = cmd:lower()
    if cmd == "" or cmd == "show" then
        BT:ToggleUI()
    elseif cmd == "add" or cmd == "sus" then
        if rest ~= "" then BT:AddByName(rest, "suspicious") else BT:AddUnit("target", "suspicious") end
    elseif cmd == "bot" or cmd == "confirm" then
        if rest ~= "" then BT:AddByName(rest, "confirmed") else BT:AddUnit("target", "confirmed") end
    elseif cmd == "check" then
        if rest ~= "" then
            BT:CheckOnline(rest)
        elseif UnitExists("target") and UnitIsPlayer("target") then
            BT:CheckOnline(UnitName("target"))
        else
            BT:Print("Usage: /bt check <name> (or target a player first).")
        end
    elseif cmd == "bar" then
        BT:ToggleBar()
    elseif cmd == "alerts" then
        BT.db.settings.alerts = not BT.db.settings.alerts
        BT:Print("Sighting alerts " .. (BT.db.settings.alerts and "|cff33ff33on|r" or "|cffff5555off|r") .. ".")
    elseif cmd == "tooltip" then
        BT.db.settings.tooltip = not BT.db.settings.tooltip
        BT:Print("Tooltip flags " .. (BT.db.settings.tooltip and "|cff33ff33on|r" or "|cffff5555off|r") .. ".")
    else
        BT:Print("Commands:")
        BT:Print("  /bt - open/close the tracker window")
        BT:Print("  /bt sus [name] - add target (or name) as suspicious")
        BT:Print("  /bt bot [name] - add target (or name) as confirmed bot")
        BT:Print("  /bt check [name] - /who check if they are online")
        BT:Print("  /bt bar - show/hide the quick bar")
        BT:Print("  /bt alerts - toggle sighting alerts in chat")
        BT:Print("  /bt tooltip - toggle the tooltip flag on tracked players")
    end
end
