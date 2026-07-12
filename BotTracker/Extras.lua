-- BotTracker: quick bar, minimap button, target-frame button, tooltip flag

local BT = BotTracker

-- ------------------------------------------------------------ tooltip flag

GameTooltip:HookScript("OnTooltipSetUnit", function(tt)
    if not (BT.db and BT.db.settings.tooltip) then return end
    local _, unit = tt:GetUnit()
    if not unit or not UnitIsPlayer(unit) then return end
    local entry = BT:GetEntry(UnitName(unit))
    if not entry then return end
    local info = BT.STATUS_INFO[entry.status]
    if not info then return end
    tt:AddLine("BotTracker: " .. info.label .. " (" .. (entry.sightings or 0) .. " sightings)",
        info.color[1], info.color[2], info.color[3])
    if entry.reportedDate then
        tt:AddLine("Reported " .. BT:ShortDate(entry.reportedDate) .. " - " .. (entry.action or "none yet"),
            0.7, 0.7, 0.7)
    end
    tt:Show()
end)

-- ------------------------------------------------- quick bar (minimized UI)

local bar = CreateFrame("Frame", "BotTrackerBar", UIParent)
BT.bar = bar
bar:SetHeight(30)
bar:SetFrameStrata("MEDIUM")
bar:SetBackdrop({
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
bar:SetBackdropColor(0, 0, 0, 0.75)
bar:EnableMouse(true)
bar:SetMovable(true)
bar:SetClampedToScreen(true)
bar:RegisterForDrag("LeftButton")
bar:Hide()

local function PlaceBar()
    local s = BT.db and BT.db.settings
    bar:ClearAllPoints()
    if s and s.barDX then
        bar:SetPoint("CENTER", UIParent, "CENTER", s.barDX, s.barDY)
    else
        bar:SetPoint("TOP", UIParent, "TOP", 0, -4)
    end
end

bar:SetScript("OnDragStart", bar.StartMoving)
bar:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local s = BT.db and BT.db.settings
    if s then
        local x, y = self:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if x and ux then
            s.barDX, s.barDY = x - ux, y - uy
        end
    end
end)

local barIcon = bar:CreateTexture(nil, "ARTWORK")
barIcon:SetWidth(16)
barIcon:SetHeight(16)
barIcon:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_02")
barIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
barIcon:SetPoint("LEFT", 7, 0)

local barLabel = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
barLabel:SetPoint("LEFT", barIcon, "RIGHT", 5, 0)
barLabel:SetText("BotTracker")

local barSus = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
barSus:SetHeight(19)
barSus:SetPoint("LEFT", barLabel, "RIGHT", 8, 0)
barSus:SetText("+ Suspicious")
barSus:SetScript("OnClick", function() BT:AddUnit("target", "suspicious") end)

local barBot = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
barBot:SetHeight(19)
barBot:SetPoint("LEFT", barSus, "RIGHT", 4, 0)
barBot:SetText("+ Confirmed")
barBot:SetScript("OnClick", function() BT:AddUnit("target", "confirmed") end)

local barOpen = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
barOpen:SetHeight(19)
barOpen:SetPoint("LEFT", barBot, "RIGHT", 8, 0)
barOpen:SetText("Open")
barOpen:SetScript("OnClick", function() BT:ShowUI() end)

local barClose = CreateFrame("Button", nil, bar, "UIPanelCloseButton")
barClose:SetWidth(24)
barClose:SetHeight(24)
barClose:SetPoint("LEFT", barOpen, "RIGHT", 0, 0)
barClose:SetScript("OnClick", function() BT:HideBar(true) end)
barClose:SetScript("OnEnter", function(b)
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    GameTooltip:SetText("Hide the quick bar (reopen with /bt bar)")
    GameTooltip:Show()
end)
barClose:SetScript("OnLeave", function() GameTooltip:Hide() end)

for _, b in ipairs({ barSus, barBot }) do
    b:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Adds your current target. Drag the bar to move it.")
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

function BT:ShowBar()
    if self.FitButton then
        self:FitButton(barSus, 60)
        self:FitButton(barBot, 60)
        self:FitButton(barOpen, 40)
    end
    -- total: icon + label + buttons + close, with padding
    local w = 7 + 16 + 5 + (barLabel:GetStringWidth() or 60) + 8 +
        barSus:GetWidth() + 4 + barBot:GetWidth() + 8 + barOpen:GetWidth() + 24 + 6
    bar:SetWidth(math.floor(w))
    PlaceBar()
    bar:Show()
    if self.db then self.db.settings.minimized = true end
end

function BT:HideBar(clearFlag)
    bar:Hide()
    if clearFlag and self.db then self.db.settings.minimized = false end
end

function BT:ToggleBar()
    if bar:IsShown() then
        self:HideBar(true)
    else
        if self.UI and self.UI.frame and self.UI.frame:IsShown() then
            self.UI.frame:Hide()
        end
        self:ShowBar()
    end
end

-- ---------------------------------------------------------- minimap button

local mm = CreateFrame("Button", "BotTrackerMinimapButton", Minimap)
mm:SetWidth(32)
mm:SetHeight(32)
mm:SetFrameStrata("MEDIUM")
mm:SetFrameLevel(8)
mm:RegisterForClicks("LeftButtonUp", "RightButtonUp")
mm:RegisterForDrag("LeftButton")

local mmOverlay = mm:CreateTexture(nil, "OVERLAY")
mmOverlay:SetWidth(53)
mmOverlay:SetHeight(53)
mmOverlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
mmOverlay:SetPoint("TOPLEFT")

local mmIcon = mm:CreateTexture(nil, "BACKGROUND")
mmIcon:SetWidth(20)
mmIcon:SetHeight(20)
mmIcon:SetTexture("Interface\\Icons\\INV_Misc_Spyglass_02")
mmIcon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
mmIcon:SetPoint("TOPLEFT", 7, -5)

local function UpdateMinimapPosition()
    local angle = math.rad((BT.db and BT.db.settings.minimapAngle) or 210)
    mm:ClearAllPoints()
    mm:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * 80, math.sin(angle) * 80)
end
UpdateMinimapPosition()

mm:SetScript("OnDragStart", function(self)
    self.dragging = true
    self:SetScript("OnUpdate", function()
        local px, py = Minimap:GetCenter()
        local cx, cy = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        cx, cy = cx / scale, cy / scale
        if BT.db then
            BT.db.settings.minimapAngle = math.deg(math.atan2(cy - py, cx - px))
        end
        UpdateMinimapPosition()
    end)
end)
mm:SetScript("OnDragStop", function(self)
    self.dragging = nil
    self:SetScript("OnUpdate", nil)
end)
mm:SetScript("OnClick", function(self, button)
    if self.dragging then return end
    if button == "RightButton" then
        BT:AddUnit("target", "suspicious")
    else
        BT:ToggleUI()
    end
end)
mm:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("BotTracker")
    GameTooltip:AddLine("Left-click: open/close the tracker", 1, 1, 1)
    GameTooltip:AddLine("Right-click: add current target as suspicious", 1, 1, 1)
    GameTooltip:AddLine("Drag: move this button", 0.7, 0.7, 0.7)
    GameTooltip:Show()
end)
mm:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- ----------------------------------------------------- target frame button

local tb = CreateFrame("Button", "BotTrackerTargetButton", TargetFrame, "UIPanelButtonTemplate")
tb:SetWidth(56)
tb:SetHeight(18)
tb:SetPoint("BOTTOM", TargetFrame, "TOP", -20, -14)
tb:RegisterForClicks("LeftButtonUp", "RightButtonUp")
tb:Hide()

function BT:UpdateTargetButton()
    if UnitExists("target") and UnitIsPlayer("target") and not UnitIsUnit("target", "player") then
        local entry = self:GetEntry(UnitName("target"))
        if entry then
            tb:SetText("|cffff5555Tracked|r")
        else
            tb:SetText("Bot+")
        end
        tb:Show()
    else
        tb:Hide()
    end
end

tb:SetScript("OnClick", function(self, button)
    if not (UnitExists("target") and UnitIsPlayer("target")) then return end
    local name = UnitName("target")
    local entry = BT:GetEntry(name)
    if button == "RightButton" then
        if entry then
            BT:SetStatus(name, "confirmed")
        else
            BT:AddUnit("target", "confirmed")
        end
    else
        if entry then
            BT:ShowUI(name)
        else
            BT:AddUnit("target", "suspicious")
        end
    end
    BT:UpdateTargetButton()
end)
tb:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("BotTracker")
    local name = UnitName("target")
    if name and BT:GetEntry(name) then
        GameTooltip:AddLine("Left-click: open " .. name .. "'s entry", 1, 1, 1)
        GameTooltip:AddLine("Right-click: mark as confirmed bot", 1, 1, 1)
    else
        GameTooltip:AddLine("Left-click: add as suspicious", 1, 1, 1)
        GameTooltip:AddLine("Right-click: add as confirmed bot", 1, 1, 1)
    end
    GameTooltip:Show()
end)
tb:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- -------------------------------------------------------------- login hook

function BT:OnLogin()
    UpdateMinimapPosition()
    self:UpdateTargetButton()
    if self.db and self.db.settings.minimized then
        self:ShowBar()
    end
end
