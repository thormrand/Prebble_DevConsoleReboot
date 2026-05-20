-- Mixin primitives — pure-Lua reimplementation of the Blizzard 9.x API for 3.3.5a.

function Mixin(object, ...)
    for i = 1, select("#", ...) do
        local mixin = select(i, ...)
        if type(mixin) == "string" then mixin = _G[mixin] end
        if type(mixin) == "table" then
            for k, v in pairs(mixin) do
                object[k] = v
            end
        end
    end
    return object
end

function CreateFromMixins(...)
    return Mixin({}, ...)
end

function CreateAndInitFromMixin(mixinType, ...)
    local object = CreateFromMixins(mixinType)
    object:Init(...)
    return object
end

function MixinAndLoad(object, ...)
    Mixin(object, ...)
    if type(object.OnLoad) == "function" then
        object:OnLoad()
    end
    return object
end

-- The Ascension version wires Blizzard script handlers (OnLoad/OnShow/OnHide/OnEvent/OnUpdate/...)
-- onto a frame from a mixin table. We replicate that here by sweeping the standard handler list.
local SCRIPT_HANDLERS = {
    "OnLoad", "OnShow", "OnHide", "OnEvent", "OnUpdate",
    "OnEnter", "OnLeave",
    "OnMouseDown", "OnMouseUp", "OnClick", "OnDoubleClick",
    "OnMouseWheel",
    "OnDragStart", "OnDragStop", "OnReceiveDrag",
    "OnKeyDown", "OnKeyUp",
    "OnChar", "OnSizeChanged", "OnAttributeChanged",
    "OnEditFocusGained", "OnEditFocusLost", "OnEnterPressed", "OnEscapePressed",
    "OnSpacePressed", "OnTabPressed", "OnTextChanged", "OnTextSet", "OnInputLanguageChanged",
    "OnHyperlinkClick", "OnHyperlinkEnter", "OnHyperlinkLeave",
    "OnHorizontalScroll", "OnVerticalScroll", "OnScrollRangeChanged",
    "OnValueChanged", "OnMinMaxChanged",
    "OnUpdateModel", "OnAnimFinished", "OnFinished",
    "OnShow", "OnHide", "OnDisable", "OnEnable",
    "OnColorSelect",
}

function MixinAndLoadScripts(object, ...)
    local n = select("#", ...)
    for i = 1, n do
        local mixin = select(i, ...)
        if type(mixin) == "string" then mixin = _G[mixin] end
        if type(mixin) == "table" then
            for k, v in pairs(mixin) do
                object[k] = v
            end
        end
    end

    if object.SetScript then
        for _, handler in ipairs(SCRIPT_HANDLERS) do
            local fn = object[handler]
            if type(fn) == "function" then
                if handler == "OnLoad" then
                    -- OnLoad is a one-shot, fired here.
                else
                    object:SetScript(handler, fn)
                end
            end
        end
    end

    if type(object.OnLoad) == "function" then
        object:OnLoad()
    end
    return object
end

function GenerateClosure(fn, ...)
    if select("#", ...) == 0 then
        return fn
    end
    local args = { ... }
    local n = select("#", ...)
    return function(...)
        local extra = { ... }
        local m = select("#", ...)
        local merged = {}
        for i = 1, n do merged[i] = args[i] end
        for i = 1, m do merged[n + i] = extra[i] end
        return fn(unpack(merged, 1, n + m))
    end
end
