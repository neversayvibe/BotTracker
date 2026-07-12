-- BotTracker: main window (tabs, search, list, resizing)

local BT = BotTracker
BT.UI = BT.UI or {}
local UI = BT.UI

local ROW_H = 21
local LIST_X, LIST_Y = 18, -110
local DETAILS_BLOCK = 300 -- details panel (270) + gaps, measured from the right edge
local DEFAULT_W, DEFAULT_H = 800, 560

local TABS = {
    { key = "all",        label = "All" },
    { key = "suspicious", label = "Suspicious" },
    { key = "confirmed",  label = "Confirmed" },
    { key = "reported",   label = "Reported" },
}

local function trunc(s, n)
    if s and n and s:len() > n then return s:sub(1, math.max(1, n - 2)) .. ".." end
    return s
end

-- Size a button to its label so text never overflows.
function BT:FitButton(b, minW, maxW)
    local w = (b:GetTextWidth() or 0) + 26
    if minW and w < minW then w = minW end
    if maxW and w > maxW then w = maxW end
    b:SetWidth(math.floor(w))
end

-- --------------------------------------------------------------- filtering

function UI:GetFiltered()
    local list = {}
    local tab = self.currentTab or "all"
    local q = (self.searchText or ""):lower()
    for name, e in pairs(BT.db.entries) do
        if tab == "all" or e.status == tab then
            if q == "" or name:lower():find(q, 1, true) or (e.zone or ""):lower():find(q, 1, true) then
                list[#list + 1] = e
            end
        end
    end
    table.sort(list, function(a, b)
        if (a.lastSeen or 0) ~= (b.lastSeen or 0) then return (a.lastSeen or 0) > (b.lastSeen or 0) end
        return a.name < b.name
    end)
    return list
end

-- -------------------------------------------------------------------- rows

local COL_KEYS = { "name", "lvl", "zone", "seen", "count", "online" }

function UI:CreateRow(i)
    local row = CreateFrame("Button", nil, self.frame)
    row:SetHeight(ROW_H)
    row:SetPoint("TOPLEFT", LIST_X + 2, LIST_Y - (i - 1) * ROW_H)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")

    row.sel = row:CreateTexture(nil, "BACKGROUND")
    row.sel:SetAllPoints()
    row.sel:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row.sel:SetVertexColor(0.4, 0.6, 1.0, 0.5)
    row.sel:Hide()

    row.dotTex = row:CreateTexture(nil, "OVERLAY")
    row.dotTex:SetWidth(8)
    row.dotTex:SetHeight(8)
    row.dotTex:SetPoint("LEFT", 4, 0)

    for _, key in ipairs(COL_KEYS) do
        local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetHeight(ROW_H)
        row[key] = fs
    end

    row:SetScript("OnClick", function(r)
        if r.entryName then
            UI.selected = r.entryName
            UI:UpdateList()
            UI:UpdateDetails()
        end
    end)
    return row
end

function UI:EnsureRows(n)
    for i = #self.rows + 1, n do
        self.rows[i] = self:CreateRow(i)
    end
end

-- ------------------------------------------------------------------ layout

function UI:Layout()
    local f = self.frame
    if not (f and self.scroll and self.headers) then return end
    local W = math.floor(f:GetWidth() or 0)
    local H = math.floor(f:GetHeight() or 0)
    if W < 200 or H < 200 then return end

    local scrollW = W - DETAILS_BLOCK - LIST_X - 22 -- 22 = scrollbar room
    local listH = H + LIST_Y - 40                   -- bottom bar band
    local visible = math.max(4, math.floor(listH / ROW_H))
    self.visibleRows = visible
    self:EnsureRows(visible)

    self.scroll:SetWidth(scrollW)
    self.scroll:SetHeight(visible * ROW_H)

    local onlineW, countW, seenW = 36, 28, 72
    local onlineX = scrollW - onlineW
    local countX = onlineX - countW - 4
    local seenX = countX - seenW - 6
    local zoneX = 162
    local zoneW = math.max(60, seenX - zoneX - 8)
    self.zoneChars = math.floor(zoneW / 6)

    local cols = {
        name   = { 16, 116 },
        lvl    = { 134, 26, "CENTER" },
        zone   = { zoneX, zoneW },
        seen   = { seenX, seenW },
        count  = { countX, countW, "CENTER" },
        online = { onlineX, onlineW, "CENTER" },
    }

    for key, c in pairs(cols) do
        local h = self.headers[key]
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", LIST_X + c[1], -96)
        h:SetWidth(c[2])
        h:SetJustifyH(c[3] or "LEFT")
    end
    for i, row in ipairs(self.rows) do
        row:SetWidth(scrollW)
        for key, c in pairs(cols) do
            local fs = row[key]
            fs:ClearAllPoints()
            fs:SetPoint("LEFT", c[1], 0)
            fs:SetWidth(c[2])
            fs:SetJustifyH(c[3] or "LEFT")
        end
        if i > visible then row:Hide() end
    end
    self:UpdateList()
end

local function SaveFrameGeometry(f)
    local s = BT.db and BT.db.settings
    if not s then return end
    s.width, s.height = f:GetWidth(), f:GetHeight()
    local x, y = f:GetCenter()
    local ux, uy = UIParent:GetCenter()
    if x and ux then
        s.winDX, s.winDY = x - ux, y - uy
    end
end

-- ---------------------------------------------------------------- creation

function UI:Create()
    if self.frame then return end
    self.currentTab = self.currentTab or "all"
    self.rows = {}
    self.headers = {}
    local s = BT.db and BT.db.settings or {}

    local f = CreateFrame("Frame", "BotTrackerFrame", UIParent)
    f:SetWidth(s.width or DEFAULT_W)
    f:SetHeight(s.height or DEFAULT_H)
    if s.winDX then
        f:SetPoint("CENTER", s.winDX, s.winDY)
    else
        f:SetPoint("CENTER")
    end
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    f:SetMovable(true)
    f:SetResizable(true)
    f:SetMinResize(700, 530)
    f:SetMaxResize(1400, 1000)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(frame)
        frame:StopMovingOrSizing()
        SaveFrameGeometry(frame)
    end)
    f:SetToplevel(true)
    f:Hide()
    tinsert(UISpecialFrames, "BotTrackerFrame")
    self.frame = f

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, -18)
    title:SetText("BotTracker |cff888888- gathering bot log (Warmane Icecrown)|r")

    local closeX = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    closeX:SetPoint("TOPRIGHT", -8, -8)

    local minBtn = CreateFrame("Button", nil, f)
    minBtn:SetWidth(16)
    minBtn:SetHeight(16)
    minBtn:SetPoint("TOPRIGHT", -36, -16)
    minBtn:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-Up")
    minBtn:SetPushedTexture("Interface\\Buttons\\UI-MinusButton-Down")
    minBtn:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
    minBtn:SetScript("OnClick", function() BT:Minimize() end)
    minBtn:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        GameTooltip:SetText("Minimize to the quick bar")
        GameTooltip:Show()
    end)
    minBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- resize grip
    local grip = CreateFrame("Button", nil, f)
    grip:SetWidth(16)
    grip:SetHeight(16)
    grip:SetPoint("BOTTOMRIGHT", -8, 8)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function()
        f:StopMovingOrSizing()
        SaveFrameGeometry(f)
        UI:Layout()
    end)

    -- tabs (row 1)
    self.tabs = {}
    local prev
    for i, tab in ipairs(TABS) do
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetHeight(22)
        b:SetWidth(tab.key == "all" and 70 or 118)
        if prev then
            b:SetPoint("LEFT", prev, "RIGHT", 4, 0)
        else
            b:SetPoint("TOPLEFT", LIST_X, -40)
        end
        b.key = tab.key
        b.baseLabel = tab.label
        b:SetScript("OnClick", function()
            UI.currentTab = b.key
            UI:Refresh()
        end)
        self.tabs[i] = b
        prev = b
    end

    -- search + list tools (row 2)
    local searchLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    searchLabel:SetPoint("TOPLEFT", LIST_X, -73)
    searchLabel:SetText("Search:")

    local search = CreateFrame("EditBox", "BotTrackerSearchBox", f, "InputBoxTemplate")
    search:SetWidth(130)
    search:SetHeight(20)
    search:SetPoint("LEFT", searchLabel, "RIGHT", 12, 0)
    search:SetAutoFocus(false)
    search:SetScript("OnTextChanged", function(box)
        UI.searchText = box:GetText()
        UI:UpdateList()
    end)
    search:SetScript("OnEscapePressed", function(box)
        box:SetText("")
        box:ClearFocus()
    end)
    search:SetScript("OnEnterPressed", function(box) box:ClearFocus() end)

    local exportAll = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    exportAll:SetHeight(20)
    exportAll:SetPoint("TOPRIGHT", f, "TOPRIGHT", -DETAILS_BLOCK, -69)
    exportAll:SetText("Export All")
    BT:FitButton(exportAll, 60)
    exportAll:SetScript("OnClick", function()
        BT:ShowCopyDialog("BotTracker - full export", BT:BuildFullExport())
    end)

    local addName = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    addName:SetHeight(20)
    addName:SetPoint("RIGHT", exportAll, "LEFT", -4, 0)
    addName:SetText("Add by Name...")
    BT:FitButton(addName, 60)
    addName:SetScript("OnClick", function()
        BT:ShowInputDialog("Add player by name (as Suspicious):", "", function(text)
            BT:AddByName(text, "suspicious")
        end)
    end)

    -- column headers (row 3, positioned in Layout)
    local HEADERS = { name = "Name", lvl = "Lvl", zone = "Zone", seen = "Last seen", count = "#", online = "On?" }
    for key, label in pairs(HEADERS) do
        local h = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        h:SetText(label)
        self.headers[key] = h
    end

    -- scroll
    self.scroll = CreateFrame("ScrollFrame", "BotTrackerListScrollFrame", f, "FauxScrollFrameTemplate")
    self.scroll:SetPoint("TOPLEFT", LIST_X, LIST_Y)
    self.scroll:SetScript("OnVerticalScroll", function(sf, offset)
        FauxScrollFrame_OnVerticalScroll(sf, offset, ROW_H, function() UI:UpdateList() end)
    end)

    -- separator between list and details
    local sep = f:CreateTexture(nil, "ARTWORK")
    sep:SetTexture(0.6, 0.6, 0.6)
    sep:SetAlpha(0.3)
    sep:SetWidth(1)
    sep:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(DETAILS_BLOCK - 4), -40)
    sep:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -(DETAILS_BLOCK - 4), 16)

    -- bottom bar
    local addSus = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    addSus:SetHeight(22)
    addSus:SetPoint("BOTTOMLEFT", LIST_X, 14)
    addSus:SetText("+ Target: Suspicious")
    BT:FitButton(addSus, 120)
    addSus:SetScript("OnClick", function() BT:AddUnit("target", "suspicious") end)

    local addBot = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    addBot:SetHeight(22)
    addBot:SetPoint("LEFT", addSus, "RIGHT", 4, 0)
    addBot:SetText("+ Target: Confirmed")
    BT:FitButton(addBot, 120)
    addBot:SetScript("OnClick", function() BT:AddUnit("target", "confirmed") end)

    self:CreateDetails()
    self:Layout()
    f:SetScript("OnSizeChanged", function() UI:Layout() end)
end

-- ----------------------------------------------------------------- updates

function UI:UpdateTabs()
    local counts = BT:GetCounts()
    for _, b in ipairs(self.tabs) do
        local n = (b.key == "all") and counts.total or (counts[b.key] or 0)
        b:SetText(b.baseLabel .. " (" .. n .. ")")
        if (self.currentTab or "all") == b.key then
            b:LockHighlight()
        else
            b:UnlockHighlight()
        end
    end
end

function UI:UpdateList()
    if not self.frame or not self.frame:IsShown() then return end
    local visible = self.visibleRows or 4
    local list = self:GetFiltered()
    FauxScrollFrame_Update(self.scroll, #list, visible, ROW_H)
    local offset = FauxScrollFrame_GetOffset(self.scroll)
    for i = 1, #self.rows do
        local row = self.rows[i]
        local e = (i <= visible) and list[offset + i] or nil
        if e then
            row.entryName = e.name
            local info = BT.STATUS_INFO[e.status] or BT.STATUS_INFO.suspicious
            row.dotTex:SetTexture(info.color[1], info.color[2], info.color[3])
            row.name:SetText(BT:ClassColorName(e))
            row.lvl:SetText((e.level and e.level > 0) and e.level or "?")
            row.zone:SetText(trunc(e.zone or "-", self.zoneChars or 24))
            row.seen:SetText(BT:Ago(e.lastSeen))
            row.count:SetText(e.sightings or 0)
            if e.lastOnlineCheck then
                row.online:SetText(e.lastOnlineResult and "|cff33ff33on|r" or "|cffff5555off|r")
            else
                row.online:SetText("|cff888888?|r")
            end
            if self.selected == e.name then row.sel:Show() else row.sel:Hide() end
            row:Show()
        else
            row.entryName = nil
            row:Hide()
        end
    end
end

function UI:Refresh(selectName)
    if not self.frame then return end
    if selectName then self.selected = selectName end
    if not self.frame:IsShown() then return end
    self:UpdateTabs()
    self:UpdateList()
    self:UpdateDetails()
end

-- ------------------------------------------------------------------ toggle

function BT:ToggleUI()
    UI:Create()
    if UI.frame:IsShown() then
        UI.frame:Hide()
    else
        if BT.HideBar then BT:HideBar(true) end
        UI.frame:Show()
        UI:Refresh()
    end
end

function BT:ShowUI(selectName)
    UI:Create()
    if BT.HideBar then BT:HideBar(true) end
    UI.frame:Show()
    UI:Refresh(selectName)
end

function BT:Minimize()
    if UI.frame then UI.frame:Hide() end
    if BT.ShowBar then BT:ShowBar() end
end
