EventTraceFilterItemMixin = CreateFromMixins(ScrollListItemBaseMixin)

function EventTraceFilterItemMixin:Update()
    if self.Alternate then self.Alternate:SetShown(self.index % 2 == 0) end
    local filter = EventTrace.GetFilterAtIndex(self.index)
    self.LeftLabel:SetText(filter or "")
end

function EventTraceFilterItemMixin:RemoveFilter()
    EventTrace.RemoveFilterAtIndex(self.index)
end
