-- Template helpers — registered in OnLoad scripts of templated frames.

function DevConsoleBasicFrame_OnLoad(self)
    if self.RegisterForDrag then
        self:RegisterForDrag("LeftButton")
        self:SetScript("OnDragStart", function(s) if s.IsMovable and s:IsMovable() then s:StartMoving() end end)
        self:SetScript("OnDragStop", function(s) s:StopMovingOrSizing() end)
    end
end

-- Used by InsetFrame look-alike to set a slightly inset background.
function DevConsoleInsetFrame_OnLoad(self)
    -- nothing to do; the XML provides a backdrop already.
end
