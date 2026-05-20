-- 3.3.5a does not provide Ascension's `dfunc` / `tfunc` builtins, so we
-- implement equivalents here by wrapping the target function with a logging
-- shim that prints args (dfunc) or args + callstack (tfunc).

local hooked = {}

local function ResolveTarget(path)
    local parent = _G
    local key = path
    if path:find("%.") then
        local lastDot = 0
        for i = 1, #path do
            if path:sub(i, i) == "." then lastDot = i end
        end
        local parentPath = path:sub(1, lastDot - 1)
        key = path:sub(lastDot + 1)
        parent = StringToGlobalTableEntry(parentPath)
    end
    if type(parent) ~= "table" then return nil, nil, "parent table not found for "..path end
    if type(parent[key]) ~= "function" then return nil, nil, path.." is not a function" end
    return parent, key
end

local function InstallHook(path, withTrace)
    if hooked[path] then
        DevConsole:Print("Already hooked:", path, "- use `dfunc " .. path .. " off` to remove (not yet supported)")
        return
    end

    local parent, key, err = ResolveTarget(path)
    if not parent then
        DevConsole:PrintError(err or "could not resolve "..path)
        return
    end

    local original = parent[key]
    parent[key] = function(...)
        DevConsole:Print("|cffFFD100" .. path .. "|r(" .. TableUtil.Prettify(...) .. ")")
        if withTrace then
            DevConsole:Print(debugstack(2, 6, 2))
        end
        return original(...)
    end
    hooked[path] = original
    DevConsole:Print("|cff22FF22Hooked:|r", path)
end

function dfunc(path)
    if string.isNilOrEmpty(path) then return end
    InstallHook(path, false)
end

function tfunc(path)
    if string.isNilOrEmpty(path) then return end
    InstallHook(path, true)
end

local function PrintDFuncHelp()
    DevConsole:Print("Usage: dfunc <|cff00DDFFfunction|r>")
    DevConsole:Print("Example: dfunc GetItemInfo")
    DevConsole:Print("-- This will print every call of GetItemInfo with the args passed.")
    DevConsole:Print("Example: dfunc C_CharacterAdvancement.LearnID")
    DevConsole:Print("-- This will print every call of C_CharacterAdvancement.LearnID with the args passed.")
end

local function ConsoleDFunc(text)
    local func = text and text:match("([^%s]+)")
    if string.isNilOrEmpty(func) or func == "help" then
        PrintDFuncHelp()
        return
    end

    dfunc(func)
end

local function PrintTFuncHelp()
    DevConsole:Print("Usage: tfunc <|cff00DDFFfunction|r>")
    DevConsole:Print("|cff00DDFFExample:|r tfunc GetItemInfo")
    DevConsole:Print("-- This will print the callstack and locals of every GetItemInfo call, with the args passed.")
    DevConsole:Print("|cff00DDFFExample:|r tfunc C_CharacterAdvancement.LearnID")
    DevConsole:Print("-- This will print the callstack and locals of every C_CharacterAdvancement.LearnID call, with the args passed.")
end

local function ConsoleTFunc(text)
    local func = text and text:match("([^%s]+)")
    if string.isNilOrEmpty(func) or func == "help" then
        PrintTFuncHelp()
        return
    end

    tfunc(func)
end

DevConsole:RegisterCommand({ "dfunc" }, "Hooks a function to print the args used when the function is called.", ConsoleDFunc)
DevConsole:RegisterCommand({ "tfunc" }, "Hooks a function to print the callstack and locals, as well as the args used when the function is called.", ConsoleTFunc)
