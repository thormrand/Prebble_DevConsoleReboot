local patterns = {}
local patternOwner = {}

local function onPatternEvent(_, event, ...)
    local lower = event:lower()
    for _, pat in ipairs(patterns) do
        if lower:find(pat, 1, true) then
            DevConsole:OnEvent(event, ...)
            return
        end
    end
end

local function addPattern(pat)
    pat = pat:lower()
    for _, existing in ipairs(patterns) do
        if existing == pat then return end
    end
    table.insert(patterns, pat)
    if #patterns == 1 then
        C_Hook:RegisterAllEvents(patternOwner, onPatternEvent)
    end
end

local function removePattern(pat)
    pat = pat:lower()
    for i, existing in ipairs(patterns) do
        if existing == pat then
            table.remove(patterns, i)
            break
        end
    end
    if #patterns == 0 then
        C_Hook:UnregisterAllEvents(patternOwner)
    end
end

local function ShowEvents()
    for event in pairs(C_Hook.events) do
        DevConsole:Print("|cff00DDFF" .. event .. "|r")
    end
end

local function StopListeningEvent(event)
    if not event or event == "" then
        DevConsole:PrintError("Usage: stopevent <|cff00DDFFevent|r> or `all`")
        return
    end
    if event:lower() == "all" then
        C_Hook:UnregisterAllEvents(DevConsole)
        C_Hook:Unregister(DevConsole)
        wipe(patterns)
        C_Hook:UnregisterAllEvents(patternOwner)
    elseif C_Hook.allListener[DevConsole] then
        DevConsole:PrintError("Cannot unregister from " .. event .. " when listening to all events. Try `stopevent all` first")
    else
        removePattern(event)
    end
end

local function ListenForEvent(event)
    if not event or event == "" then
        DevConsole:Print("Currently Listening to Events:")
        if C_Hook.allListener[DevConsole] then
            return DevConsole:Print("|cff00DDFFALL|r")
        end
        local hasAny = false
        if #patterns > 0 then
            hasAny = true
            for _, pat in ipairs(patterns) do
                DevConsole:Print("|cff00DDFF*" .. pat .. "*|r")
            end
        end
        if C_Hook.refs[DevConsole] then
            hasAny = true
            for ev in pairs(C_Hook.refs[DevConsole]) do
                DevConsole:Print("|cff00DDFF" .. ev .. "|r")
            end
        end
        if not hasAny then
            DevConsole:Print("|cff00DDFFNone|r")
        end
        return
    end

    local base = event:match("^(.-)%s+stop$")
    if base == "" then
        DevConsole:PrintError("Usage: event <|cff00DDFFevent|r> stop or `event all stop`")
        return
    end
    if base then
        StopListeningEvent(base)
        return
    end

    if event:lower() == "all" then
        C_Hook:RegisterAllEvents(DevConsole, "OnEvent")
    else
        addPattern(event)
    end
end

local function ToggleETrace(msg)
    local frame = AscensionEventTrace or DevConsoleEventTrace
    if not frame then
        DevConsole:PrintError("Event trace window is not loaded")
        return
    end
    frame:SetShown(not frame:IsShown())
end

DevConsole:RegisterCommand("etrace", "show event trace window", ToggleETrace)
DevConsole:RegisterCommand("event", "Listens for the event specified. `all` will listen for all events. Append ` stop` to stop: `event all stop`", ListenForEvent)
DevConsole:RegisterCommand("listevent", "Lists all Custom C_Hook UI events *that are registered*", ShowEvents)
DevConsole:RegisterCommand("stopevent", "Stop listening for the event specified. `all` will stop all events", StopListeningEvent)
