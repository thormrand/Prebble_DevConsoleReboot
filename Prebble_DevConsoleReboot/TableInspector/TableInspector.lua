TableInspector = {}

TableInspector.TypeSort = {
    ["boolean"] = 1,
    ["string"] = 2,
    ["number"] = 3,
    ["table"] = 4,
    ["function"] = 5,
    ["nil"] = 6,
}

TableInspector.SkippedType = {
    ["userdata"] = true,
    ["thread"] = true,
}

function TableInspector.SortInspectedTable(left, right)
    local leftKey, leftValue = unpack(left)
    local rightKey, rightValue = unpack(right)

    if leftKey == "_INSPECTPARENT_" and rightKey ~= "_INSPECTPARENT_" then
        return true
    elseif leftKey ~= "_INSPECTPARENT_" and rightKey == "_INSPECTPARENT_" then
        return false
    end

    local leftKeyType = type(leftKey)
    local rightKeyType = type(rightKey)

    if leftKeyType == "number" and rightKeyType ~= "number" then
        return true
    elseif leftKeyType ~= "number" and rightKeyType == "number" then
        return false
    elseif leftKeyType == "number" and rightKeyType == "number" then
        return leftKey < rightKey
    end

    local leftValueType = type(leftValue)
    local rightValueType = type(rightValue)
    if leftValueType ~= rightValueType then
        return (TableInspector.TypeSort[leftValueType] or 99) < (TableInspector.TypeSort[rightValueType] or 99)
    end

    if leftValueType == "table" and rightValueType == "table" then
        if leftValue.GetObjectType and not rightValue.GetObjectType then
            return false
        elseif not leftValue.GetObjectType and rightValue.GetObjectType then
            return true
        end
    end

    return tostring(leftKey) < tostring(rightKey)
end

TableInspectorMixin = {}
TableInspectorMixin.OnEvent = OnEventToMethod

function TableInspectorMixin:OnLoad()
    if self.Background and self.Background.SetAtlas then
        self.Background:SetAtlas("auctionhouse-background-buy-noncommodities-market", Const.TextureKit.IgnoreAtlasSize)
    end
    self:RegisterForDrag("LeftButton")
    self.inspectDepth = 0
    self.tableDepth = {}
    self.inspectedTable = {}
    self.tableLength = 0

    self.InspectedTableList:SetTemplate("TableInspectorLineTemplate")
    self.InspectedTableList:SetGetNumResultsFunction(function() return self.tableLength end)
    if self.InspectedTableList.SetSelectedHighlightTexture then
        self.InspectedTableList:SetSelectedHighlightTexture()
    end
end

function TableInspectorMixin:OnShow()
    self.GoBackButton:SetEnabled(self:CanGoBack())
    self.InspectedTableList:SetShown(self.targetObject ~= nil)
    self.Instruction:SetShown(self.targetObject == nil)
end

function TableInspectorMixin:SearchObject(objectName)
    self.filterText = nil
    self.FilterSearch:SetText("")
    local object = not string.isNilOrEmpty(objectName) and StringToGlobalTableEntry(objectName)
    if object and type(object) == "table" then
        self:SetObject(object)
        return
    elseif not string.isNilOrEmpty(objectName) then
        local func = loadstring("return " .. objectName)
        if func and type(func) == "function" then
            local result = { pcall(func) }
            local ok = result[1]
            if ok then
                if #result == 2 then
                    if type(result[2]) == "table" then
                        result = result[2]
                    else
                        table.remove(result, 1)
                    end
                end
                self:SetObject(result)
                return
            end
        end
    end

    self:ClearObject()
end

function TableInspectorMixin:FilterObject(text)
    self.filterText = text and text:lower():gsub("^%s+", ""):gsub("%s+$", "") or nil
    if self.filterText == "" then self.filterText = nil end
    self:Refresh()
end

function TableInspectorMixin:SetObject(object)
    wipe(self.tableDepth)
    self.Instruction:Hide()
    self.InspectedTableList:Show()
    self:InspectTable(object)
end

function TableInspectorMixin:ClearObject()
    BasicFrame_SetTitle(self, "Table Inspector")
    self.targetObject = nil
    self.isRegion = nil
    self.filterText = nil
    self.FilterSearch:SetText("")
    self.Search:SetText("")
    self.InspectedTableList:Hide()
    self.Instruction:Show()
end

function TableInspectorMixin:InspectTable(tbl)
    if type(tbl) ~= "table" then
        self:ClearObject()
        return
    end
    self.targetObject = tbl
    self.isRegion = tbl.GetObjectType ~= nil
    BasicFrame_SetTitle(self, "Inspect: " .. (self.isRegion and (tbl:GetDebugName() or tostring(tbl)) or tostring(tbl)))

    self.tableDepth[#self.tableDepth + 1] = tbl
    self:Refresh()
end

function TableInspectorMixin:Refresh()
    local tbl = self.targetObject
    if not tbl then return end
    wipe(self.inspectedTable)
    self.tableLength = 0

    if tbl.GetParent then
        local ok, parent = pcall(tbl.GetParent, tbl)
        if ok and parent then
            tinsert(self.inspectedTable, { "_INSPECTPARENT_", parent })
            self.tableLength = self.tableLength + 1
        end
    end

    for key, value in pairs(tbl) do
        if not TableInspector.SkippedType[type(value)] then
            if type(value) == "table" and value.shitFrameCache then
                value = "UIFrameCache"
            end
            local pass
            if self.filterText then
                pass = false
                if tostring(key):lower():find(self.filterText, 1, true) then
                    pass = true
                elseif tostring(value):lower():find(self.filterText, 1, true) then
                    pass = true
                elseif type(value) == "table" then
                    if value.GetDebugName and tostring(value:GetDebugName()):lower():find(self.filterText, 1, true) then
                        pass = true
                    elseif value.GetObjectType and tostring(value:GetObjectType()):lower():find(self.filterText, 1, true) then
                        pass = true
                    end
                end
            else
                pass = true
            end
            if pass then
                tinsert(self.inspectedTable, { key, value })
                self.tableLength = self.tableLength + 1
            end
        end
    end

    table.sort(self.inspectedTable, TableInspector.SortInspectedTable)

    self.InspectedTableList:RefreshScrollFrame()
    self.GoBackButton:SetEnabled(self:CanGoBack())
end

function TableInspectorMixin:GetTableValueAtIndex(index)
    local entry = self.inspectedTable[index]
    if not entry then return nil, nil end
    return unpack(entry)
end

function TableInspectorMixin:InspectIndex(index)
    local entry = self.inspectedTable[index]
    if not entry then return end
    local key, value = unpack(entry)
    if type(value) == "table" then
        self:InspectTable(value)
    end
end

function TableInspectorMixin:CanGoBack()
    return #self.tableDepth > 1
end

function TableInspectorMixin:GoBack()
    local depth = #self.tableDepth
    local backIndex = depth - 1
    if not self.tableDepth[backIndex] then
        return
    end
    table.remove(self.tableDepth, depth)
    local tbl = self.tableDepth[backIndex]
    table.remove(self.tableDepth, backIndex)
    self:InspectTable(tbl)
end

function TableInspectorMixin:OnDragStart()
    self:StartMoving()
end

function TableInspectorMixin:OnDragStop()
    self:StopMovingOrSizing()
end

-- 3.3.5a has no GLOBAL_MOUSE_UP event. Replace with a fullscreen capture frame
-- that hides itself on click, then resolves the target on the next frame so
-- GetMouseFocus reflects the underlying frame, not the capture overlay.
local CaptureFrame
local function ResolveTarget(owner, button)
    if TableInspectSelectFrame then TableInspectSelectFrame:Hide() end
    local target = (button == "LeftButton") and GetMouseFocus and GetMouseFocus() or nil
    owner:Show()
    if target and target ~= UIParent and target ~= WorldFrame and target ~= CaptureFrame then
        if owner.Search and target.GetDebugName then
            owner.Search:SetText(target:GetDebugName() or tostring(target))
        end
        owner:SetObject(target)
    end
end

local function GetCaptureFrame()
    if CaptureFrame then return CaptureFrame end
    CaptureFrame = CreateFrame("Frame", "TableInspectorMouseCapture", UIParent)
    CaptureFrame:SetAllPoints(UIParent)
    CaptureFrame:SetFrameStrata("FULLSCREEN_DIALOG")
    CaptureFrame:EnableMouse(true)
    CaptureFrame:Hide()
    CaptureFrame.tex = CaptureFrame:CreateTexture(nil, "BACKGROUND")
    CaptureFrame.tex:SetAllPoints()
    CaptureFrame.tex:SetTexture(0, 0, 0, 0.01)
    CaptureFrame:SetScript("OnMouseUp", function(self, button)
        local owner = self.owner
        self.owner = nil
        self:Hide()
        if not owner then return end
        -- Defer one frame so GetMouseFocus updates past the now-hidden capture overlay.
        local timer = CreateFrame("Frame")
        timer.elapsed = 0
        timer:SetScript("OnUpdate", function(t, dt)
            t.elapsed = t.elapsed + dt
            if t.elapsed > 0 then
                t:SetScript("OnUpdate", nil)
                t:Hide()
                ResolveTarget(owner, button)
            end
        end)
    end)
    return CaptureFrame
end

function TableInspectorMixin:TargetFrame()
    self:Hide()
    if TableInspectSelectFrame then TableInspectSelectFrame:Show() end
    local capture = GetCaptureFrame()
    capture.owner = self
    capture:Show()
    if capture.Raise then capture:Raise() end
end

function TableInspectorMixin:CopyEntireTable()
    if not self.targetObject then return end
    local label = (self.targetObject.GetDebugName and self.targetObject:GetDebugName()) or tostring(self.targetObject)
    local str = "Dump: " .. label
    for _, entry in pairs(self.inspectedTable) do
        local key, value = unpack(entry)
        if key == "_INSPECTPARENT_" then
            key = "Parent"
        end

        if type(value) == "table" then
            if value.GetDebugName then
                value = value:GetDebugName()
            end
        end
        local copy = tostring(key) .. ": " .. tostring(value)
        str = str .. "\n" .. copy
    end

    Internal_CopyToClipboard("```\n" .. str .. "\n```")
    if SendSystemMessage then
        SendSystemMessage("Table Copied to Clipboard!")
    end
end
