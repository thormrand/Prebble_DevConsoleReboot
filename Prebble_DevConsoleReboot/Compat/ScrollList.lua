-- Virtualised scroll list — stand-in for Ascension's
-- ProportionalScrollListTemplate / ScrollListItemBaseMixin.
--
-- Public API (matches what the ported addon expects):
--   list:SetTemplate(templateName)
--   list:SetGetNumResultsFunction(fn)
--   list:SetSelectedHighlightTexture([texture])  -- arg ignored, just enables selection visuals
--   list:RefreshScrollFrame()
--   list:GetSelectedIndex()
--   list:SetSelectedIndex(index)
--   list:ScrollToBottom()
--   list:ScrollToIndex(index)
--   item.index       -- row index for the row's data
--   item:Update()    -- consumer-supplied via mixin
--   item:OnSelected()/OnRightClick() -- consumer-supplied
--   item:GetValue()  -- consumer-supplied
--   item:GetScrollList() -- returns the owning list frame

ScrollListItemBaseMixin = {}

function ScrollListItemBaseMixin:Init(args)
end

function ScrollListItemBaseMixin:Update()
end

function ScrollListItemBaseMixin:OnSelected()
end

function ScrollListItemBaseMixin:OnRightClick()
end

function ScrollListItemBaseMixin:GetValue()
    return self.index
end

function ScrollListItemBaseMixin:GetScrollList()
    return self._scrollList
end

function ScrollListItemBaseMixin:OnClick(button)
    local list = self:GetScrollList()
    if button == "RightButton" then
        if self.OnRightClick then self:OnRightClick() end
    else
        if list and list._selectionEnabled then
            list:SetSelectedIndex(self.index)
        end
        if self.OnSelected then self:OnSelected() end
    end
end

-- Default mixin extension that provides a single Text fontstring (used by
-- ScrollListItemTextTemplate consumers, e.g. EventTraceItemTemplate).
ScrollListItemTextMixin = CreateFromMixins(ScrollListItemBaseMixin)

function ScrollListItemTextMixin:SetText(text)
    if self.Text then self.Text:SetText(text or "") end
end

-- ---------------------------------------------------------------------------
-- The list frame mixin.
-- ---------------------------------------------------------------------------

ScrollListMixin = {}

function ScrollListMixin:OnLoad()
    self._template = nil
    self._numResultsFn = function() return 0 end
    self._buttons = {}
    self._selectedIndex = nil
    self._selectionEnabled = false
    self._buttonHeight = 20

    -- A clip frame that contains the visible row buttons.
    if not self.Container then
        local container = CreateFrame("Frame", nil, self)
        container:SetPoint("TOPLEFT", 4, -4)
        container:SetPoint("BOTTOMRIGHT", -22, 4)
        if container.SetClipsChildren then container:SetClipsChildren(true) end
        self.Container = container
    end

    -- Vertical scrollbar.
    if not self.ScrollBar then
        local sb = CreateFrame("Slider", nil, self, "UIPanelScrollBarTemplate")
        sb:SetPoint("TOPRIGHT", -2, -20)
        sb:SetPoint("BOTTOMRIGHT", -2, 20)
        sb:SetMinMaxValues(0, 0)
        sb:SetValueStep(1)
        if sb.SetStepsPerPage then sb:SetStepsPerPage(1) end
        sb:SetWidth(16)
        -- Install our handler BEFORE SetValue. UIPanelScrollBarTemplate's
        -- inline OnValueChanged in 3.3.5 calls parent:SetVerticalScroll(),
        -- which assumes a ScrollFrame parent we don't have.
        sb:SetScript("OnValueChanged", function(slider, value)
            self._scrollOffset = math.floor(value + 0.5)
            self:LayoutButtons()
        end)
        sb:SetValue(0)
        self.ScrollBar = sb
    end

    self._scrollOffset = 0

    self:EnableMouseWheel(true)
    self:SetScript("OnMouseWheel", function(_, delta)
        if not self.ScrollBar:IsShown() then return end
        local cur = self.ScrollBar:GetValue()
        local lo, hi = self.ScrollBar:GetMinMaxValues()
        local step = 3
        local nv = math.max(lo, math.min(hi, cur - delta * step))
        self.ScrollBar:SetValue(nv)
    end)

    self:SetScript("OnSizeChanged", function() self:LayoutButtons() end)
end

function ScrollListMixin:SetTemplate(templateName)
    self._template = templateName
    -- Wipe existing buttons (their template might differ).
    for _, btn in ipairs(self._buttons) do
        btn:Hide()
        btn:SetParent(nil)
    end
    self._buttons = {}
    self:LayoutButtons()
end

function ScrollListMixin:SetGetNumResultsFunction(fn)
    self._numResultsFn = fn or function() return 0 end
end

function ScrollListMixin:SetSelectedHighlightTexture(_)
    self._selectionEnabled = true
end

function ScrollListMixin:GetSelectedIndex()
    return self._selectedIndex
end

function ScrollListMixin:SetSelectedIndex(index)
    self._selectedIndex = index
    self:LayoutButtons()
end

function ScrollListMixin:GetButtonHeight()
    if self._buttonHeight and self._buttonHeight > 0 then
        return self._buttonHeight
    end
    return 20
end

function ScrollListMixin:NewButton()
    if not self._template then return nil end
    local btn = CreateFrame("Button", nil, self.Container, self._template)
    btn._scrollList = self
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:SetScript("OnClick", function(b, button)
        if b.OnClick then b:OnClick(button) end
    end)
    if not btn.SelectedHighlight then
        local tex = btn:CreateTexture(nil, "BACKGROUND")
        tex:SetAllPoints()
        tex:SetTexture(0.4, 0.6, 1, 0.25)
        tex:Hide()
        btn.SelectedHighlight = tex
    end
    -- Prefer the height baked into the template; otherwise use 20.
    local h = btn:GetHeight()
    if h and h > 0 then self._buttonHeight = h end
    return btn
end

function ScrollListMixin:LayoutButtons()
    if not self._template then return end

    local total = self._numResultsFn() or 0
    local height = self.Container:GetHeight()
    if not height or height <= 0 then return end

    local buttonHeight = self:GetButtonHeight()
    local visible = math.max(1, math.ceil(height / buttonHeight) + 1)

    -- Update scrollbar range.
    local maxOffset = math.max(0, total - math.floor(height / buttonHeight))
    self.ScrollBar:SetMinMaxValues(0, maxOffset)
    if maxOffset == 0 then
        self.ScrollBar:Hide()
    else
        self.ScrollBar:Show()
    end

    local offset = math.min(self._scrollOffset or 0, maxOffset)
    self._scrollOffset = offset

    -- Ensure we have enough buttons.
    for i = #self._buttons + 1, visible do
        local btn = self:NewButton()
        if not btn then break end
        local prev = self._buttons[i - 1]
        if prev then
            btn:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, 0)
            btn:SetPoint("TOPRIGHT", prev, "BOTTOMRIGHT", 0, 0)
        else
            btn:SetPoint("TOPLEFT", self.Container, "TOPLEFT", 0, 0)
            btn:SetPoint("TOPRIGHT", self.Container, "TOPRIGHT", 0, 0)
        end
        btn:SetHeight(buttonHeight)
        self._buttons[i] = btn
    end

    -- Bind/refresh visible buttons.
    for i, btn in ipairs(self._buttons) do
        local index = offset + i
        if index <= total then
            btn.index = index
            btn:Show()
            if btn.SelectedHighlight then
                btn.SelectedHighlight:SetShown(self._selectionEnabled and self._selectedIndex == index)
            end
            if btn.Update then
                local ok, err = pcall(btn.Update, btn)
                if not ok then geterrorhandler()(err) end
            end
        else
            btn:Hide()
        end
    end
end

function ScrollListMixin:RefreshScrollFrame()
    self:LayoutButtons()
end

function ScrollListMixin:ScrollToIndex(index)
    if not self.ScrollBar then return end
    local lo, hi = self.ScrollBar:GetMinMaxValues()
    local target = math.max(lo, math.min(hi, (index or 1) - 1))
    self.ScrollBar:SetValue(target)
end

function ScrollListMixin:ScrollToBottom()
    if not self.ScrollBar then return end
    local _, hi = self.ScrollBar:GetMinMaxValues()
    self.ScrollBar:SetValue(hi)
end

ScrollListMixin.ScrollToEnd = ScrollListMixin.ScrollToBottom

function ScrollListMixin:IsAtEnd()
    if not self.ScrollBar then return true end
    local _, hi = self.ScrollBar:GetMinMaxValues()
    return self.ScrollBar:GetValue() >= hi - 0.0001
end

function ScrollListMixin:GetSelectedHighlight()
    if not self._selectedHighlightTex then
        local tex = self:CreateTexture(nil, "BACKGROUND")
        tex:SetTexture(0.05, 0.05, 0.05, 1)
        tex:Hide()
        self._selectedHighlightTex = tex
    end
    return self._selectedHighlightTex
end

-- Expand/collapse helpers used by ScrollListItemBaseMixin consumers.

function ScrollListItemBaseMixin:IsExpanded()
    return self._expanded == true
end

function ScrollListItemBaseMixin:ToggleExpanded(expandedHeight)
    if self._expanded then
        self._expanded = false
        self:SetHeight(self._origHeight or 20)
    else
        self._expanded = true
        self._origHeight = self:GetHeight()
        self:SetHeight(expandedHeight or 20)
    end
    if self.Update then
        local ok, err = pcall(self.Update, self)
        if not ok then geterrorhandler()(err) end
    end
    local list = self:GetScrollList()
    if list then list:LayoutButtons() end
end
