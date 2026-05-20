local function DumpCommand(input)
    if string.isNilOrEmpty(input) then
        DevConsole:Print("Usage: dump <|cff00DDFFexpression|r>")
        return
    end

    if UIParentLoadAddOn then
        UIParentLoadAddOn("Blizzard_DebugTools")
    end

    if DevTools_DumpConsoleCommand then
        return DevTools_DumpConsoleCommand(input)
    end

    if DevTools_DumpCommand then
        return DevTools_DumpCommand(input)
    end

    -- Fallback: eval and print result via TableUtil.PrettyPrint.
    local chunk, err = loadstring("return " .. input)
    if not chunk then
        DevConsole:PrintError("dump:", err or "syntax error")
        return
    end
    local ok, result = pcall(chunk)
    if not ok then
        DevConsole:PrintError("dump:", result)
        return
    end
    DevConsole:Print(TableUtil.PrettyPrint(result))
end

DevConsole:RegisterCommand("dump", "Dumps the value following the command", DumpCommand)
