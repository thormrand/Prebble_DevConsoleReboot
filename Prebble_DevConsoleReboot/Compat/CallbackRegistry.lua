-- CallbackRegistryMixin + global EventRegistry
-- Pure-Lua reimplementation of the Blizzard 9.x callback bus.

CallbackRegistryMixin = {}

function CallbackRegistryMixin:OnLoad()
    self.callbackRegistry = {}
    self.callbackEvents   = self.callbackEvents or {}
end

function CallbackRegistryMixin:GenerateCallbackEvents(events)
    if not self.callbackEvents then self.callbackEvents = {} end
    for _, name in ipairs(events) do
        self.callbackEvents[name] = true
    end
end

local function ensureRegistry(self)
    if not self.callbackRegistry then
        self.callbackRegistry = {}
    end
    return self.callbackRegistry
end

function CallbackRegistryMixin:RegisterCallback(event, callback, owner)
    owner = owner or self
    local reg = ensureRegistry(self)
    if not reg[event] then reg[event] = {} end
    table.insert(reg[event], { callback = callback, owner = owner })
end

function CallbackRegistryMixin:UnregisterCallback(event, owner)
    local reg = self.callbackRegistry
    if not reg or not reg[event] then return end
    for i = #reg[event], 1, -1 do
        if reg[event][i].owner == owner then
            table.remove(reg[event], i)
        end
    end
end

function CallbackRegistryMixin:UnregisterEvents(owner)
    local reg = self.callbackRegistry
    if not reg then return end
    for event in pairs(reg) do
        self:UnregisterCallback(event, owner)
    end
end

function CallbackRegistryMixin:TriggerEvent(event, ...)
    local reg = self.callbackRegistry
    if not reg or not reg[event] then return end
    -- snapshot to avoid mutation during dispatch
    local snapshot = {}
    for i, entry in ipairs(reg[event]) do snapshot[i] = entry end
    for _, entry in ipairs(snapshot) do
        local ok, err = pcall(entry.callback, entry.owner, ...)
        if not ok then
            geterrorhandler()(err)
        end
    end
end

-- Global event bus ---------------------------------------------------------

EventRegistry = CreateFromMixins(CallbackRegistryMixin)
CallbackRegistryMixin.OnLoad(EventRegistry)
