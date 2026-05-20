-- C_Hook — Ascension's lightweight event listener bus.
-- API used by the addon (signature inferred from source usage):
--   C_Hook:Register(owner, event, methodNameOrFunction)
--   C_Hook:Unregister(owner [, event])
--   C_Hook:RegisterAllEvents(owner, methodNameOrFunction)
--   C_Hook:UnregisterAllEvents(owner)
--   C_Hook.events       -- map of registered event -> true
--   C_Hook.refs         -- map of owner -> { event -> true }
--   C_Hook.allListener  -- map of owner -> callback for all-event listeners
--   C_Hook.listeners    -- map of event -> { owner -> callback }

C_Hook = {
    events       = {},
    refs         = {},
    allListener  = {},
    listeners    = {},
}

local dispatcher = CreateFrame("Frame", "DevConsoleHookDispatcher")

local function dispatch(callback, owner, event, ...)
    if type(callback) == "function" then
        local ok, err = pcall(callback, owner, event, ...)
        if not ok then geterrorhandler()(err) end
    end
end

dispatcher:SetScript("OnEvent", function(self, event, ...)
    local list = C_Hook.listeners[event]
    if list then
        for owner, cb in pairs(list) do
            dispatch(cb, owner, event, ...)
        end
    end
    for owner, cb in pairs(C_Hook.allListener) do
        dispatch(cb, owner, event, ...)
    end
end)

local refCount = {}

local function registerOnDispatcher(event)
    refCount[event] = (refCount[event] or 0) + 1
    if not C_Hook.events[event] then
        C_Hook.events[event] = true
        local ok = pcall(function() dispatcher:RegisterEvent(event) end)
        if not ok then C_Hook.events[event] = nil end
    end
end

local function unregisterOnDispatcher(event)
    local count = (refCount[event] or 0) - 1
    if count <= 0 then
        refCount[event] = nil
        C_Hook.events[event] = nil
        pcall(function() dispatcher:UnregisterEvent(event) end)
    else
        refCount[event] = count
    end
end

local function resolveCallback(owner, methodOrFunc)
    if type(methodOrFunc) == "function" then
        return methodOrFunc
    end
    if type(methodOrFunc) == "string" and type(owner) == "table" and type(owner[methodOrFunc]) == "function" then
        local methodName = methodOrFunc
        return function(o, ...) return owner[methodName](owner, ...) end
    end
    return function() end
end

function C_Hook:Register(owner, event, methodOrFunc)
    if type(event) ~= "string" or owner == nil then return end
    local cb = resolveCallback(owner, methodOrFunc)

    self.listeners[event] = self.listeners[event] or {}
    if not self.listeners[event][owner] then
        registerOnDispatcher(event)
    end
    self.listeners[event][owner] = cb

    self.refs[owner] = self.refs[owner] or {}
    self.refs[owner][event] = true
end

function C_Hook:Unregister(owner, event)
    if owner == nil then return end

    if event == nil then
        -- Unregister owner from every event it had subscribed to.
        local ownerEvents = self.refs[owner]
        if ownerEvents then
            for ev in pairs(ownerEvents) do
                local list = self.listeners[ev]
                if list and list[owner] then
                    list[owner] = nil
                    unregisterOnDispatcher(ev)
                    if not next(list) then self.listeners[ev] = nil end
                end
            end
        end
        self.refs[owner] = nil
        if self.allListener[owner] then
            self:UnregisterAllEvents(owner)
        end
        return
    end

    local list = self.listeners[event]
    if not list or not list[owner] then return end
    list[owner] = nil
    unregisterOnDispatcher(event)
    if not next(list) then self.listeners[event] = nil end

    if self.refs[owner] then
        self.refs[owner][event] = nil
        if not next(self.refs[owner]) then self.refs[owner] = nil end
    end
end

function C_Hook:RegisterAllEvents(owner, methodOrFunc)
    if owner == nil then return end
    self.allListener[owner] = resolveCallback(owner, methodOrFunc)
    pcall(function() dispatcher:RegisterAllEvents() end)
end

function C_Hook:UnregisterAllEvents(owner)
    if owner == nil then return end
    self.allListener[owner] = nil
    if not next(self.allListener) then
        pcall(function() dispatcher:UnregisterAllEvents() end)
        for event in pairs(self.events) do
            pcall(function() dispatcher:RegisterEvent(event) end)
        end
    end
end
