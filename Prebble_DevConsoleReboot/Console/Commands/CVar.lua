local function PrintHelp()
    DevConsole:Print("Usage: cvar <|cff00DDFFcvar|r> <|cff00DDFFvalue|r>")
    DevConsole:Print("Example: cvar entityShadows 1")
    DevConsole:Print("Example: cvar entityShadows")
    DevConsole:Print("-- This will print |cff00DDFFentityShadows = 1|r")
end

local function ConsoleCVar(text)
    if not text or text == "" then return PrintHelp() end
    local cvar, value = text:match("([^%s]+)%s*(.*)")
    if not cvar then return end
    if not C_CVar.Exists(cvar) then
        if cvar == "help" then
            PrintHelp()
            return
        end
        DevConsole:PrintError("CVar:", cvar, "does not exist!")
        return
    end

    if value and value ~= "" then
        local coerced = toboolean(value)
        if value:lower() ~= "true" and value:lower() ~= "false"
           and value ~= "1" and value ~= "0"
           and value:lower() ~= "yes" and value:lower() ~= "no"
           and value:lower() ~= "on"  and value:lower() ~= "off" then
            coerced = tonumber(value) or value
        end
        C_CVar.Set(cvar, coerced)
        DevConsole:Print("Set:", cvar, "->", tostring(coerced))
    else
        DevConsole:Print(cvar, "=", tostring(C_CVar.Get(cvar)))
    end
end

DevConsole:RegisterCommand({ "cvar" }, "Get or set the value of the given cvar. Use |cff00DDFFcvar help|r for how to use", ConsoleCVar)
