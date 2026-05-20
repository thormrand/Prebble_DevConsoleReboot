local function ToggleFStack(msg)
    if InGlue() then
        if FStackTooltip:IsShown() then
            FStackTooltip:Hide()
        elseif GlueParent and FStackTooltip.SetFrameStack then
            FStackTooltip:SetOwner(GlueParent)
            FStackTooltip:SetFrameStack(toboolean(msg))
        end
    else
        if UIParentLoadAddOn then
            UIParentLoadAddOn("Blizzard_DebugTools")
        end
        if FrameStackTooltip_Toggle then
            FrameStackTooltip_Toggle(toboolean(msg))
        else
            DevConsole:PrintError("FrameStackTooltip is not available on this client.")
        end
    end
end

DevConsole:RegisterCommand("fstack", "Shows the frame stack", ToggleFStack)
