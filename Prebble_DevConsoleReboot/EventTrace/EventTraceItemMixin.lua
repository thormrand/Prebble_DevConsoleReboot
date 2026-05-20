EventTraceItemMixin = CreateFromMixins(ScrollListItemBaseMixin)

local function GetTooltip()
    return GameTooltip
end

local function CreateClock(timestamp)
    local units = ConvertSecondsToUnits(timestamp)
    local seconds = units.seconds + units.milliseconds
    if units.hours > 0 then
        return string.format("%.2d:%.2d:%06.3fs", units.hours, units.minutes, seconds)
    elseif units.minutes > 0 then
        return string.format("%.2d:%06.3fs", units.minutes, seconds)
    else
        return string.format("%06.3fs", seconds)
    end
end

local function GetArgName(event, args, index)
    if (event == "COMBAT_LOG_EVENT_UNFILTERED" or event == "COMBAT_LOG_EVENT") and index > 8 then
        return EventTrace.GetCombatLogSubEventArgName(args[2], index)
    else
        return EventTrace.GetArgName(event, index)
    end
end

local ArgPool = CreateFramePool("Frame", nil, "EventTraceArgTemplate")

function EventTraceItemMixin:OnLoad()
    self:RegisterForClicks("LeftButtonUp", "RightButtonUp")
end

function EventTraceItemMixin:Update()
    if self.Alternate then self.Alternate:SetShown(self.index % 2 == 0) end
    local event, args, timestamp = EventTrace.GetEventAtIndex(self.index)
    if not event then return end

    local lastTimestamp
    if self.index > 1 then
        lastTimestamp = select(3, EventTrace.GetEventAtIndex(self.index - 1))
    else
        lastTimestamp = timestamp
    end

    if event:startswith("---") then
        self.LeftLabel:SetFormattedText("|cff994400%s|r", event)
        self.FilterButton:Hide()
    else
        local text = event
        if C_CVar.GetBool("eventTraceCount") then
            text = "|cff888888(" .. self.index .. ")|r " .. text
        end
        if C_CVar.GetBool("eventTraceArgs") then
            text = text .. " " .. TableUtil.PrettyPrint(args)
        end
        self.LeftLabel:SetText(text)
        self.FilterButton:Show()
    end

    self.RightLabel:SetText("+" .. CreateClock(timestamp - lastTimestamp))

    if self:IsMouseOver() and self:IsVisible() then
        self:OnEnter()
    end

    ArgPool:ReleaseAllWithParent(self)

    if self:IsExpanded() then
        local argFrame = ArgPool:Acquire()
        argFrame:SetParent(self)
        argFrame:SetWidth(self:GetWidth())
        argFrame:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -20)
        argFrame:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -20)
        argFrame.text = tostring(event)
        argFrame.Label:SetText("Event:")
        argFrame.Arg:SetText(event)
        if argFrame.Alternate then argFrame.Alternate:Hide() end
        argFrame:Show()

        argFrame = ArgPool:Acquire()
        argFrame:SetParent(self)
        argFrame:SetWidth(self:GetWidth())
        argFrame:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -40)
        argFrame:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -40)
        argFrame.text = tostring(timestamp)
        argFrame.Label:SetText("timestamp:")
        argFrame.Arg:SetText(tostring(timestamp))
        if argFrame.Alternate then argFrame.Alternate:Show() end
        argFrame:Show()

        local arg, indexOffset
        for i = 1, #args do
            arg = args[i]
            indexOffset = i + 2
            argFrame = ArgPool:Acquire()
            argFrame:SetParent(self)
            argFrame:SetWidth(self:GetWidth())
            argFrame:SetPoint("TOPLEFT", self, "TOPLEFT", 0, (-20 * indexOffset))
            argFrame:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, (-20 * indexOffset))
            argFrame.text = tostring(arg)
            argFrame.Label:SetText(GetArgName(event, args, i))
            argFrame.Arg:SetText(TableUtil.PrettyPrint(arg))
            if argFrame.Alternate then argFrame.Alternate:SetShown(indexOffset % 2 == 0) end
            argFrame:Show()
        end
    end
end

function EventTraceItemMixin:OnEnter()
    local tooltip = GetTooltip()
    if not tooltip then return end
    local event, args, timestamp = EventTrace.GetEventAtIndex(self.index)
    if not event then return end
    tooltip:SetOwner(self, "ANCHOR_RIGHT")
    tooltip:SetText(event, 1, 0.82, 0)
    local prettyArgs = TableUtil.Prettify(args)
    tooltip:AddDoubleLine("timestamp:", tostring(timestamp), 1, 1, 1, 1, 1, 1)
    if type(prettyArgs) == "table" then
        for i = 1, #prettyArgs do
            tooltip:AddDoubleLine(GetArgName(event, args, i), tostring(prettyArgs[i]), 1, 1, 1, 1, 1, 1)
        end
    end
    tooltip:Show()
end

function EventTraceItemMixin:OnLeave()
    local tooltip = GetTooltip()
    if tooltip then tooltip:Hide() end
end

function EventTraceItemMixin:OnSelected()
    local _, args = EventTrace.GetEventAtIndex(self.index)
    if not args then return end
    self:ToggleExpanded(((#args + 2) * 20) + 20)
end

function EventTraceItemMixin:OnRightClick()
    if IsControlKeyDown() then
        EventTrace.RemoveEventAtIndex(self.index)
    end
end

function EventTraceItemMixin:FilterEvent()
    local event = EventTrace.GetEventAtIndex(self.index)
    if event then EventTrace.AddFilter(event) end
end
