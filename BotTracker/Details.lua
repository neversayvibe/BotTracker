-- BotTracker: details panel (right side of the main window)

local BT = BotTracker
local UI = BT.UI

local D = {}
UI.D = D

local EV_ROWS = 4
local PANEL_W = 270

local function cycleValue(list, current)
    for i, v in ipairs(list) do
        if v == current then return list[(i % #list) + 1] end
    end
    return list[1]
end

local function parseDate(text)
    local y, m, d = tostring(text):match("^%s*(%d%d%d%d)%-(%d%d?)%-(%d%d?)%s*$")
    if not y then return nil end
    y, m, d = tonumber(y), tonumber(m), tonumber(d)
    if m < 1 or m > 12 or d < 1 or d > 31 then return nil end
    return time({ year = y, month = m, day = d, hour = 12 })
end

StaticPopupDialogs["BOTTRACKER_DELETE"] = {
    text = "Remove %s from BotTracker?",
    button1 = YES,
    button2 = NO,
    OnAccept = function()
        if BT.pendingDelete then BT:DeleteEntry(BT.pendingDelete) end
        BT.pendingDelete = nil
    end,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
}

function D:Entry()
    return UI.selected and BT:GetEntry(UI.selected)
end

-- ---------------------------------------------------------------- creation

function UI:CreateDetails()
    local f = self.frame

    local panel = CreateFrame("Frame", nil, f)
    panel:SetWidth(PANEL_W)
    panel:SetPoint("TOPRIGHT", f, "TOPRIGHT", -18, -40)
    panel:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 16)
    D.panel = panel

    D.placeholder = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    D.placeholder:SetPoint("CENTER", 0, 40)
    D.placeholder:SetWidth(230)
    D.placeholder:SetText("Select a player from the list,\nor target one in the world and\nclick '+ Target: Suspicious'.\n\n|cff888888Tip: a 'Bot+' button also appears\non your target frame when you\ntarget another player.|r")

    local c = CreateFrame("Frame", nil, panel)
    c:SetAllPoints()
    c:Hide()
    D.content = c

    D.name = c:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    D.name:SetPoint("TOPLEFT", 0, 0)
    D.name:SetWidth(PANEL_W - 6)
    D.name:SetJustifyH("LEFT")

    D.status = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    D.status:SetPoint("TOPLEFT", 0, -22)
    D.status:SetWidth(PANEL_W - 6)
    D.status:SetJustifyH("LEFT")

    D.info = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    D.info:SetPoint("TOPLEFT", 0, -38)
    D.info:SetWidth(PANEL_W - 6)
    D.info:SetHeight(116)
    D.info:SetJustifyH("LEFT")
    D.info:SetJustifyV("TOP")

    local function makeButton(w, x, y, text, onClick)
        local b = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
        b:SetWidth(w)
        b:SetHeight(20)
        b:SetPoint("TOPLEFT", x, y)
        b:SetText(text)
        b:SetScript("OnClick", onClick)
        return b
    end

    local function makeLabel(x, y, text)
        local l = c:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        l:SetPoint("TOPLEFT", x, y)
        l:SetText(text)
        return l
    end

    -- status row
    D.btnSus = makeButton(84, 0, -158, "Suspicious", function()
        if UI.selected then BT:SetStatus(UI.selected, "suspicious") end
    end)
    D.btnBot = makeButton(84, 88, -158, "Confirmed", function()
        if UI.selected then BT:SetStatus(UI.selected, "confirmed") end
    end)
    D.btnRep = makeButton(84, 176, -158, "Reported", function()
        if UI.selected then BT:SetStatus(UI.selected, "reported") end
    end)

    -- report date + online check
    D.btnDate = makeButton(128, 0, -182, "Report Date...", function()
        local e = D:Entry()
        if not e then return end
        local def = e.reportedDate and BT:ShortDate(e.reportedDate) or date("%Y-%m-%d")
        BT:ShowInputDialog("Report date for " .. e.name .. " (YYYY-MM-DD):", def, function(text)
            local ts = parseDate(text)
            if not ts then
                BT:Print("Invalid date. Use YYYY-MM-DD, e.g. " .. date("%Y-%m-%d") .. ".")
                return
            end
            e.reportedDate = ts
            if e.status ~= "reported" then e.status = "reported" end
            BT:Print(e.name .. " marked reported on " .. BT:ShortDate(ts) .. ".")
            BT:RefreshUI(e.name)
        end)
    end)
    D.btnWho = makeButton(128, 136, -182, "Check Online", function()
        if UI.selected then BT:CheckOnline(UI.selected) end
    end)

    -- activity / action: label sits OUTSIDE the button so long values fit
    makeLabel(0, -212, "Activity:")
    D.btnActivity = makeButton(150, 66, -208, "Unknown", function()
        local e = D:Entry()
        if not e then return end
        e.activity = cycleValue(BT.ACTIVITIES, e.activity)
        UI:UpdateDetails()
    end)
    D.btnActivity:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        GameTooltip:SetText("What the bot is gathering. Click to cycle.")
        GameTooltip:Show()
    end)
    D.btnActivity:SetScript("OnLeave", function() GameTooltip:Hide() end)

    makeLabel(0, -236, "Action:")
    D.btnAction = makeButton(150, 66, -232, "none yet", function()
        local e = D:Entry()
        if not e then return end
        e.action = cycleValue(BT.ACTIONS, e.action)
        UI:UpdateDetails()
    end)
    D.btnAction:SetScript("OnEnter", function(b)
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        GameTooltip:SetText("What happened after your report. Click to cycle.")
        GameTooltip:Show()
    end)
    D.btnAction:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- notes
    makeLabel(0, -258, "Notes")

    local notesBG = c:CreateTexture(nil, "BACKGROUND")
    notesBG:SetTexture(0, 0, 0)
    notesBG:SetAlpha(0.35)
    notesBG:SetPoint("TOPLEFT", 0, -270)
    notesBG:SetPoint("TOPRIGHT", 0, -270)
    notesBG:SetHeight(60)

    D.notesScroll = CreateFrame("ScrollFrame", "BotTrackerNotesScroll", c, "UIPanelScrollFrameTemplate")
    D.notesScroll:SetPoint("TOPLEFT", 4, -272)
    D.notesScroll:SetWidth(PANEL_W - 34)
    D.notesScroll:SetHeight(56)

    D.notes = CreateFrame("EditBox", "BotTrackerNotesBox", D.notesScroll)
    D.notes:SetMultiLine(true)
    D.notes:SetWidth(PANEL_W - 34)
    D.notes:SetFontObject(GameFontHighlightSmall)
    D.notes:SetAutoFocus(false)
    D.notes:SetTextInsets(2, 2, 2, 2)
    D.notes:SetScript("OnEscapePressed", function(box) box:ClearFocus() end)
    D.notes:SetScript("OnTextChanged", function(box)
        if D.loading then return end
        local e = D:Entry()
        if e then e.notes = box:GetText() end
    end)
    D.notesScroll:SetScrollChild(D.notes)

    -- evidence
    makeLabel(0, -336, "Evidence links |cff888888(Imgur / YouTube / etc.)|r")

    D.evInput = CreateFrame("EditBox", "BotTrackerEvidenceInput", c, "InputBoxTemplate")
    D.evInput:SetWidth(190)
    D.evInput:SetHeight(20)
    D.evInput:SetPoint("TOPLEFT", 6, -350)
    D.evInput:SetAutoFocus(false)
    D.evInput:SetScript("OnEscapePressed", function(box) box:ClearFocus() end)

    local function addEvidence()
        local e = D:Entry()
        if not e then return end
        local url = D.evInput:GetText():gsub("^%s+", ""):gsub("%s+$", "")
        if url == "" then return end
        e.evidence = e.evidence or {}
        table.insert(e.evidence, url)
        D.evInput:SetText("")
        D.evInput:ClearFocus()
        BT:Print("Evidence link added for " .. e.name .. ".")
        UI:UpdateDetails()
    end
    D.evInput:SetScript("OnEnterPressed", addEvidence)

    D.evAdd = makeButton(56, 208, -350, "Add", addEvidence)

    D.evRows = {}
    for i = 1, EV_ROWS do
        local row = CreateFrame("Button", nil, c)
        row:SetWidth(PANEL_W - 6)
        row:SetHeight(14)
        row:SetPoint("TOPLEFT", 0, -376 - (i - 1) * 15)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")

        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.text:SetPoint("LEFT", 2, 0)
        row.text:SetWidth(PANEL_W - 10)
        row.text:SetHeight(14)
        row.text:SetJustifyH("LEFT")

        row:SetScript("OnClick", function(r, button)
            local e = D:Entry()
            if not (e and r.evIndex and e.evidence and e.evidence[r.evIndex]) then return end
            if button == "RightButton" then
                local removed = table.remove(e.evidence, r.evIndex)
                BT:Print("Removed evidence link: " .. removed)
                UI:UpdateDetails()
            else
                BT:ShowCopyDialog("Evidence for " .. e.name, e.evidence[r.evIndex])
            end
        end)
        row:SetScript("OnEnter", function(r)
            local e = D:Entry()
            if e and r.evIndex and e.evidence and e.evidence[r.evIndex] then
                GameTooltip:SetOwner(r, "ANCHOR_LEFT")
                GameTooltip:AddLine(e.evidence[r.evIndex], 1, 1, 1, 1)
                GameTooltip:AddLine("Left-click: view/copy   Right-click: remove", 0.7, 0.7, 0.7)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        D.evRows[i] = row
    end

    D.evMore = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    D.evMore:SetPoint("TOPLEFT", 2, -376 - EV_ROWS * 15)
    D.evMore:SetWidth(PANEL_W - 10)
    D.evMore:SetJustifyH("LEFT")

    -- bottom: export / delete (anchored to the panel bottom so resizing works)
    D.btnExport = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
    D.btnExport:SetWidth(130)
    D.btnExport:SetHeight(20)
    D.btnExport:SetPoint("BOTTOMLEFT", 0, 2)
    D.btnExport:SetText("Export Report")
    D.btnExport:SetScript("OnClick", function()
        local e = D:Entry()
        if e then
            BT:ShowCopyDialog("GM report for " .. e.name, BT:BuildReport(e))
        end
    end)

    D.btnDelete = CreateFrame("Button", nil, c, "UIPanelButtonTemplate")
    D.btnDelete:SetWidth(130)
    D.btnDelete:SetHeight(20)
    D.btnDelete:SetPoint("BOTTOMRIGHT", 0, 2)
    D.btnDelete:SetText("Delete")
    D.btnDelete:SetScript("OnClick", function()
        local e = D:Entry()
        if e then
            BT.pendingDelete = e.name
            StaticPopup_Show("BOTTRACKER_DELETE", e.name)
        end
    end)
end

-- ------------------------------------------------------------------ update

function UI:UpdateDetails()
    if not D.panel then return end
    local e = D:Entry()
    if not e then
        D.content:Hide()
        D.placeholder:Show()
        return
    end
    D.placeholder:Hide()
    D.content:Show()
    D.loading = true

    D.name:SetText(BT:ClassColorName(e))
    local statusLine = BT:StatusColorText(e.status)
    if e.reportedDate then
        statusLine = statusLine .. "  |cffaaaaaa(reported " .. BT:ShortDate(e.reportedDate) .. ")|r"
    end
    D.status:SetText(statusLine)

    local L = {}
    local who = {}
    if e.level then table.insert(who, "Level " .. e.level) end
    if e.race then table.insert(who, e.race) end
    if e.class then table.insert(who, e.class) end
    table.insert(L, (#who > 0) and table.concat(who, " ") or "|cff888888No character info captured yet|r")
    if e.guild then table.insert(L, "Guild: <" .. e.guild .. ">") end
    local loc = e.zone or "|cff888888unknown (added by name)|r"
    if e.x then loc = loc .. string.format("  |cffffff78%.1f, %.1f|r", e.x, e.y) end
    table.insert(L, "Location: " .. loc)
    table.insert(L, "First seen: " .. BT:ShortDateTime(e.firstSeen))
    table.insert(L, "Last seen: " .. BT:ShortDateTime(e.lastSeen) .. " |cff888888(" .. BT:Ago(e.lastSeen) .. ")|r")
    table.insert(L, "Sightings: " .. (e.sightings or 0))
    if e.reportedDate then
        local days = math.floor((time() - e.reportedDate) / 86400)
        table.insert(L, "Reported: " .. BT:ShortDate(e.reportedDate) .. " |cff888888(" .. days .. " day(s) ago)|r")
    end
    if e.lastOnlineCheck then
        table.insert(L, "Online check: " .. (e.lastOnlineResult and "|cff33ff33online|r" or "|cffff5555offline|r") ..
            " |cff888888at " .. BT:ShortDateTime(e.lastOnlineCheck) .. "|r")
    else
        table.insert(L, "Online check: |cff888888never - click Check Online|r")
    end
    D.info:SetText(table.concat(L, "\n"))

    D.btnActivity:SetText(e.activity or "Unknown")
    BT:FitButton(D.btnActivity, 100, 200)
    D.btnAction:SetText(e.action or "none yet")
    BT:FitButton(D.btnAction, 100, 200)
    D.notes:SetText(e.notes or "")

    local ev = e.evidence or {}
    for i = 1, EV_ROWS do
        local row = D.evRows[i]
        if ev[i] then
            row.evIndex = i
            row.text:SetText("|cff88bbff" .. i .. ".|r " .. ev[i])
            row:Show()
        else
            row.evIndex = nil
            row:Hide()
        end
    end
    if #ev > EV_ROWS then
        D.evMore:SetText("|cff888888+" .. (#ev - EV_ROWS) .. " more - use Export Report to see all.|r")
    elseif #ev == 0 then
        D.evMore:SetText("|cff888888No evidence yet. Paste a link above and press Add.|r")
    else
        D.evMore:SetText("")
    end

    D.loading = false
end
