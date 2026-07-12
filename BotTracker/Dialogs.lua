-- BotTracker: reusable input / copy dialogs (custom, StaticPopup-free)

local BT = BotTracker

local BACKDROP = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

-- ------------------------------------------------------- single-line input

local input
local function GetInputDialog()
    if input then return input end
    input = CreateFrame("Frame", "BotTrackerInputDialog", UIParent)
    input:SetWidth(360)
    input:SetHeight(120)
    input:SetPoint("CENTER", 0, 120)
    input:SetFrameStrata("FULLSCREEN_DIALOG")
    input:SetBackdrop(BACKDROP)
    input:EnableMouse(true)
    input:Hide()
    tinsert(UISpecialFrames, "BotTrackerInputDialog")

    input.title = input:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    input.title:SetPoint("TOP", 0, -18)
    input.title:SetWidth(320)

    input.editBox = CreateFrame("EditBox", "BotTrackerInputDialogEditBox", input, "InputBoxTemplate")
    input.editBox:SetWidth(290)
    input.editBox:SetHeight(20)
    input.editBox:SetPoint("TOP", 4, -48)
    input.editBox:SetAutoFocus(false)

    input.ok = CreateFrame("Button", nil, input, "UIPanelButtonTemplate")
    input.ok:SetWidth(100)
    input.ok:SetHeight(21)
    input.ok:SetPoint("BOTTOMRIGHT", input, "BOTTOM", -6, 18)
    input.ok:SetText(OKAY or "Okay")

    input.cancel = CreateFrame("Button", nil, input, "UIPanelButtonTemplate")
    input.cancel:SetWidth(100)
    input.cancel:SetHeight(21)
    input.cancel:SetPoint("BOTTOMLEFT", input, "BOTTOM", 6, 18)
    input.cancel:SetText(CANCEL or "Cancel")

    local function accept()
        local text = input.editBox:GetText()
        local fn = input.onAccept
        input:Hide()
        if fn then fn(text) end
    end
    input.ok:SetScript("OnClick", accept)
    input.cancel:SetScript("OnClick", function() input:Hide() end)
    input.editBox:SetScript("OnEnterPressed", accept)
    input.editBox:SetScript("OnEscapePressed", function() input:Hide() end)
    return input
end

function BT:ShowInputDialog(title, defaultText, onAccept)
    local d = GetInputDialog()
    d.title:SetText(title)
    d.onAccept = onAccept
    d.editBox:SetText(defaultText or "")
    d:Show()
    d.editBox:SetFocus()
    d.editBox:HighlightText()
end

-- ------------------------------------------------- multi-line copy window

local copy
local function GetCopyDialog()
    if copy then return copy end
    copy = CreateFrame("Frame", "BotTrackerCopyDialog", UIParent)
    copy:SetWidth(480)
    copy:SetHeight(340)
    copy:SetPoint("CENTER")
    copy:SetFrameStrata("FULLSCREEN_DIALOG")
    copy:SetBackdrop(BACKDROP)
    copy:EnableMouse(true)
    copy:Hide()
    tinsert(UISpecialFrames, "BotTrackerCopyDialog")

    copy.title = copy:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    copy.title:SetPoint("TOP", 0, -18)
    copy.title:SetWidth(430)

    local closeX = CreateFrame("Button", nil, copy, "UIPanelCloseButton")
    closeX:SetPoint("TOPRIGHT", -8, -8)

    copy.scroll = CreateFrame("ScrollFrame", "BotTrackerCopyDialogScroll", copy, "UIPanelScrollFrameTemplate")
    copy.scroll:SetPoint("TOPLEFT", 22, -42)
    copy.scroll:SetPoint("BOTTOMRIGHT", -44, 52)

    copy.editBox = CreateFrame("EditBox", "BotTrackerCopyDialogEditBox", copy.scroll)
    copy.editBox:SetMultiLine(true)
    copy.editBox:SetWidth(400)
    copy.editBox:SetFontObject(ChatFontNormal)
    copy.editBox:SetAutoFocus(false)
    copy.editBox:SetScript("OnEscapePressed", function() copy:Hide() end)
    copy.scroll:SetScrollChild(copy.editBox)

    copy.hint = copy:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    copy.hint:SetPoint("BOTTOM", 0, 36)
    copy.hint:SetText("Text is selected - press |cffffffffCtrl+C|r to copy it.")

    copy.selectAll = CreateFrame("Button", nil, copy, "UIPanelButtonTemplate")
    copy.selectAll:SetWidth(110)
    copy.selectAll:SetHeight(21)
    copy.selectAll:SetPoint("BOTTOMLEFT", 22, 12)
    copy.selectAll:SetText("Select All")
    copy.selectAll:SetScript("OnClick", function()
        copy.editBox:SetFocus()
        copy.editBox:HighlightText()
    end)

    copy.close = CreateFrame("Button", nil, copy, "UIPanelButtonTemplate")
    copy.close:SetWidth(110)
    copy.close:SetHeight(21)
    copy.close:SetPoint("BOTTOMRIGHT", -22, 12)
    copy.close:SetText(CLOSE or "Close")
    copy.close:SetScript("OnClick", function() copy:Hide() end)
    return copy
end

function BT:ShowCopyDialog(title, text)
    local d = GetCopyDialog()
    d.title:SetText(title)
    d.editBox:SetText(text or "")
    d:Show()
    d.editBox:SetFocus()
    d.editBox:HighlightText()
end
