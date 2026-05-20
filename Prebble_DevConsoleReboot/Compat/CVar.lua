-- C_CVar — wraps the legacy GetCVar/SetCVar API plus a small fallback store
-- for cvars the client doesn't recognise (3.3.5a errors when SetCVar is
-- called with an unknown name).

C_CVar = {}

local fallbackStore = {}
DevConsoleVirtualCVars = DevConsoleVirtualCVars or {}

function C_CVar.Exists(name)
    if type(name) ~= "string" then return false end
    if DevConsoleVirtualCVars[name] ~= nil then return true end
    if fallbackStore[name] ~= nil then return true end
    local ok, value = pcall(GetCVar, name)
    return ok and value ~= nil
end

function C_CVar.Get(name)
    if DevConsoleVirtualCVars[name] ~= nil then
        return DevConsoleVirtualCVars[name]
    end
    if fallbackStore[name] ~= nil then
        return fallbackStore[name]
    end
    local ok, value = pcall(GetCVar, name)
    if ok then return value end
    return nil
end

function C_CVar.GetBool(name)
    local v = C_CVar.Get(name)
    if v == nil then return false end
    if type(v) == "boolean" then return v end
    if type(v) == "number" then return v ~= 0 end
    return v == "1" or v == "true"
end

function C_CVar.Set(name, value)
    -- Try the real client first; if it errors, store in our fallback.
    local strValue
    if type(value) == "boolean" then
        strValue = value and "1" or "0"
    else
        strValue = tostring(value)
    end
    local ok = pcall(SetCVar, name, strValue)
    if ok then
        local check = pcall(GetCVar, name)
        if check then return true end
    end
    fallbackStore[name] = strValue
    return true
end
