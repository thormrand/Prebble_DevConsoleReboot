-- Utility shims — string helpers, TableUtil/LinkUtil/TimeSince, clipboard fallback, etc.

-- string utilities ----------------------------------------------------------

function string.isNilOrEmpty(s)
    return s == nil or s == ""
end

if not string.startswith then
    function string.startswith(s, prefix)
        return type(s) == "string" and s:sub(1, #prefix) == prefix
    end
end

if not string.endswith then
    function string.endswith(s, suffix)
        return type(s) == "string" and (suffix == "" or s:sub(-#suffix) == suffix)
    end
end

if not string.trim then
    function string.trim(s)
        return (s:gsub("^%s+", ""):gsub("%s+$", ""))
    end
end

function toboolean(v)
    if type(v) == "boolean" then return v end
    if v == nil then return false end
    if type(v) == "number" then return v ~= 0 end
    if type(v) == "string" then
        local lower = v:lower()
        if lower == "true" or lower == "1" or lower == "yes" or lower == "on" then return true end
        if lower == "false" or lower == "0" or lower == "no" or lower == "off" then return false end
    end
    return v and true or false
end

function StringToGlobalTableEntry(path)
    if type(path) ~= "string" or path == "" then return nil end
    local node = _G
    for segment in path:gmatch("[^%.]+") do
        if type(node) ~= "table" then return nil end
        node = rawget(node, segment) or node[segment]
    end
    return node
end

-- color constants -----------------------------------------------------------

local function ensureColorMethods(color)
    if type(color) ~= "table" then return color end
    local r, g, b = color.r or 1, color.g or 1, color.b or 1
    color.r, color.g, color.b = r, g, b
    color.hex = color.hex or string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255)
    if not color.WrapText then
        function color:WrapText(text)
            return self.hex .. tostring(text) .. "|r"
        end
    end
    if not color.GenerateHexColor then
        function color:GenerateHexColor()
            return string.format("ff%02x%02x%02x", self.r * 255, self.g * 255, self.b * 255)
        end
    end
    return color
end

local function makeColor(r, g, b)
    return ensureColorMethods({ r = r, g = g, b = b })
end

WHITE_FONT_COLOR        = ensureColorMethods(WHITE_FONT_COLOR        or makeColor(1, 1, 1))
GRAY_FONT_COLOR         = ensureColorMethods(GRAY_FONT_COLOR         or makeColor(0.5, 0.5, 0.5))
DISABLED_FONT_COLOR     = ensureColorMethods(DISABLED_FONT_COLOR     or makeColor(0.5, 0.5, 0.5))
RED_FONT_COLOR          = ensureColorMethods(RED_FONT_COLOR          or makeColor(1, 0.1, 0.1))
GREEN_FONT_COLOR        = ensureColorMethods(GREEN_FONT_COLOR        or makeColor(0.1, 1, 0.1))
YELLOW_FONT_COLOR       = ensureColorMethods(YELLOW_FONT_COLOR       or makeColor(1, 0.82, 0))
ORANGE_FONT_COLOR       = ensureColorMethods(ORANGE_FONT_COLOR       or makeColor(1, 0.5, 0.25))
BLUE_FONT_COLOR         = ensureColorMethods(BLUE_FONT_COLOR         or makeColor(0.4, 0.6, 1))
BRIGHTBLUE_FONT_COLOR   = ensureColorMethods(BRIGHTBLUE_FONT_COLOR   or makeColor(0, 0.86, 1))
PURPLE_FONT_COLOR       = ensureColorMethods(PURPLE_FONT_COLOR       or makeColor(0.78, 0.27, 1))
CYAN_FONT_COLOR         = ensureColorMethods(CYAN_FONT_COLOR         or makeColor(0, 0.86, 1))
LIGHTYELLOW_FONT_COLOR  = ensureColorMethods(LIGHTYELLOW_FONT_COLOR  or makeColor(1, 1, 0.6))

-- TimeSince -----------------------------------------------------------------

TimeSince = {}
function TimeSince:Now()
    local instance = setmetatable({ start = GetTime() }, { __index = TimeSince })
    return instance
end
function TimeSince:elapsed()
    return GetTime() - self.start
end

-- TableUtil -----------------------------------------------------------------

TableUtil = TableUtil or {}

local TYPE_COLORS = {
    ["string"]   = "|cffff7777",
    ["number"]   = "|cffaa77ff",
    ["boolean"]  = "|cffffcc66",
    ["function"] = "|cff66ccff",
    ["table"]    = "|cff66ff66",
    ["nil"]      = "|cff888888",
    ["userdata"] = "|cffaaaaaa",
    ["thread"]   = "|cffaaaaaa",
}

function TableUtil.GetArgColor(arg)
    local t = type(arg)
    local hex = TYPE_COLORS[t] or "|cffffffff"
    return {
        WrapText = function(self, text)
            return hex .. tostring(text) .. "|r"
        end,
    }
end

function TableUtil.PrettifyArg(arg)
    local t = type(arg)
    if t == "string" then
        return TYPE_COLORS.string .. '"' .. arg .. '"|r'
    elseif t == "table" then
        if arg.GetObjectType then
            local ok, name = pcall(function() return arg:GetDebugName() end)
            return TYPE_COLORS.table .. (ok and name or tostring(arg)) .. "|r"
        end
        return TYPE_COLORS.table .. tostring(arg) .. "|r"
    elseif t == "function" then
        return TYPE_COLORS["function"] .. tostring(arg) .. "|r"
    elseif t == "boolean" then
        return TYPE_COLORS.boolean .. tostring(arg) .. "|r"
    elseif t == "number" then
        return TYPE_COLORS.number .. tostring(arg) .. "|r"
    elseif t == "nil" then
        return TYPE_COLORS["nil"] .. "nil|r"
    end
    return tostring(arg)
end

function TableUtil.Prettify(...)
    local n = select("#", ...)
    if n == 0 then return "" end
    local parts = {}
    for i = 1, n do
        parts[i] = TableUtil.PrettifyArg((select(i, ...)))
    end
    return table.concat(parts, ", ")
end

local function prettyPrintInner(t, indent, seen)
    if type(t) ~= "table" then return TableUtil.PrettifyArg(t) end
    if seen[t] then return "<cycle " .. tostring(t) .. ">" end
    seen[t] = true

    local pad = string.rep("  ", indent)
    local inner = string.rep("  ", indent + 1)
    local lines = { "{" }
    for k, v in pairs(t) do
        local key
        if type(k) == "string" then
            key = k
        else
            key = "[" .. tostring(k) .. "]"
        end
        if type(v) == "table" and not (v.GetObjectType) then
            lines[#lines + 1] = inner .. key .. " = " .. prettyPrintInner(v, indent + 1, seen) .. ","
        else
            lines[#lines + 1] = inner .. key .. " = " .. TableUtil.PrettifyArg(v) .. ","
        end
    end
    lines[#lines + 1] = pad .. "}"
    return table.concat(lines, "\n")
end

function TableUtil.PrettyPrint(t)
    return prettyPrintInner(t, 0, {})
end

-- LinkUtil ------------------------------------------------------------------

LinkUtil = LinkUtil or {}

local HyperlinkProto = {}
HyperlinkProto.__index = HyperlinkProto
function HyperlinkProto:GetType() return self._type end
function HyperlinkProto:GetArg(n) return self._args[n] end
function HyperlinkProto:GetArgs() return unpack(self._args) end
function HyperlinkProto:__tostring()
    return string.format("|H%s|h%s|h", self._raw, self._text or "")
end

local function parseHyperlink(linkText)
    local segments = { strsplit(":", linkText) }
    local linkType = table.remove(segments, 1)
    return setmetatable({
        _type = linkType,
        _args = segments,
        _raw  = linkText,
    }, HyperlinkProto)
end

function LinkUtil:CreateHyperlink(...)
    local n = select("#", ...)
    if n == 1 then
        return parseHyperlink((select(1, ...)))
    end
    local linkType, payload, text = ...
    return string.format("|H%s:%s|h%s|h", tostring(linkType), tostring(payload), tostring(text or ""))
end

-- makeprintable: turn any arg list into a single printable string ----------

function makeprintable(...)
    local n = select("#", ...)
    if n == 0 then return "" end
    local parts = {}
    for i = 1, n do
        local v = select(i, ...)
        local t = type(v)
        if t == "table" then
            if v.GetObjectType then
                local ok, name = pcall(function() return v:GetDebugName() end)
                parts[i] = ok and name or tostring(v)
            else
                parts[i] = TableUtil.PrettyPrint(v)
            end
        elseif t == "nil" then
            parts[i] = "nil"
        else
            parts[i] = tostring(v)
        end
    end
    return table.concat(parts, " ")
end

-- OnEventToMethod: dispatch OnEvent into self[event] handler ---------------

function OnEventToMethod(self, event, ...)
    local handler = self[event]
    if type(handler) == "function" then
        return handler(self, ...)
    end
end

-- Frame title helpers (substitute for Ascension's PortraitFrame_SetTitle) --

function BasicFrame_SetTitle(frame, title)
    if frame.TitleText then
        frame.TitleText:SetText(title)
    elseif frame.title then
        frame.title:SetText(title)
    elseif _G[frame:GetName() .. "Title"] then
        _G[frame:GetName() .. "Title"]:SetText(title)
    elseif _G[frame:GetName() .. "TitleText"] then
        _G[frame:GetName() .. "TitleText"]:SetText(title)
    end
end

PortraitFrame_SetTitle = BasicFrame_SetTitle

-- Clipboard fallback: 3.3.5a has no clipboard API, so spawn a popup that
-- exposes the text in a selectable EditBox the user can Ctrl+C from.

local function ensureCopyPopup()
    if DevConsoleCopyPopup then return DevConsoleCopyPopup end

    local f = CreateFrame("Frame", "DevConsoleCopyPopup", UIParent)
    f:SetSize(520, 220)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    f:Hide()

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, -16)
    title:SetText("Copy to Clipboard")
    f.Title = title

    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOP", title, "BOTTOM", 0, -6)
    hint:SetText("Press Ctrl+C, then close this window.")
    f.Hint = hint

    local scroll = CreateFrame("ScrollFrame", "$parentScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 20, -52)
    scroll:SetPoint("BOTTOMRIGHT", -36, 40)

    local edit = CreateFrame("EditBox", "$parentEdit", scroll)
    edit:SetMultiLine(true)
    edit:SetMaxLetters(99999)
    edit:EnableMouse(true)
    edit:SetAutoFocus(true)
    edit:SetFontObject(ChatFontNormal)
    edit:SetWidth(440)
    edit:SetScript("OnEscapePressed", function() f:Hide() end)
    scroll:SetScrollChild(edit)
    f.EditBox = edit

    local close = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    close:SetSize(80, 22)
    close:SetPoint("BOTTOM", 0, 12)
    close:SetText("Close")
    close:SetScript("OnClick", function() f:Hide() end)

    return f
end

function Internal_CopyToClipboard(text)
    local popup = ensureCopyPopup()
    popup.EditBox:SetText(tostring(text))
    popup.EditBox:HighlightText()
    popup.EditBox:SetFocus()
    popup:Show()
end

-- Glue detection ------------------------------------------------------------

function InGlue()
    return WorldFrame == nil
end

-- Backport SetShown / IsForbidden / GetDebugName for 3.3.5a frames ----------

local function patchMeta(frame)
    local mt = getmetatable(frame)
    if not mt or not mt.__index then return end
    local idx = mt.__index
    if type(idx) == "table" then
        if not idx.SetShown then
            function idx:SetShown(shown)
                if shown then self:Show() else self:Hide() end
            end
        end
        if not idx.IsForbidden then
            function idx:IsForbidden() return false end
        end
        if not idx.GetDebugName then
            function idx:GetDebugName()
                return self:GetName() or tostring(self)
            end
        end
        if not idx.SetEnabled and (idx.Enable and idx.Disable) then
            function idx:SetEnabled(enabled)
                if enabled then self:Enable() else self:Disable() end
            end
        end
    end
end

-- Patch the major frame types so SetShown/IsForbidden are universally available.
for _, frameType in ipairs({
    "Frame", "Button", "EditBox", "ScrollFrame", "ScrollingMessageFrame",
    "Slider", "StatusBar", "MessageFrame", "CheckButton", "Cooldown",
    "PlayerModel", "GameTooltip", "SimpleHTML", "ColorSelect",
}) do
    local ok, sample = pcall(CreateFrame, frameType)
    if ok and sample then
        patchMeta(sample)
        sample:Hide()
        sample:SetParent(nil)
    end
end

-- Patch FontString and Texture metatables (created via Frame methods, not CreateFrame).
do
    local host = CreateFrame("Frame")
    local fs = host:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    if fs then patchMeta(fs) end
    local tex = host:CreateTexture(nil, "ARTWORK")
    if tex then patchMeta(tex) end
    host:Hide()
    host:SetParent(nil)
end

-- GetMouseFocus is native in 3.3.5a — no shim needed.

-- ConvertSecondsToUnits (used by EventTrace for clock formatting) -----------

if not ConvertSecondsToUnits then
    function ConvertSecondsToUnits(seconds)
        seconds = seconds or 0
        local h = math.floor(seconds / 3600)
        local m = math.floor((seconds % 3600) / 60)
        local s = math.floor(seconds % 60)
        local ms = seconds - math.floor(seconds)
        return { hours = h, minutes = m, seconds = s, milliseconds = ms }
    end
end

-- Atlas / TextureKit no-op shims --------------------------------------------
-- 3.3.5a has no atlas system. Treat SetAtlas as a no-op so call sites work.

Const = Const or {}
Const.TextureKit = Const.TextureKit or { IgnoreAtlasSize = "IgnoreAtlasSize" }

do
    local ok, sample = pcall(CreateFrame, "Frame")
    if ok and sample then
        local tex = sample:CreateTexture()
        local mt = getmetatable(tex)
        if mt and type(mt.__index) == "table" and not mt.__index.SetAtlas then
            function mt.__index:SetAtlas(_, _)
                -- no-op: atlas system absent on 3.3.5a
            end
        end
        sample:Hide()
        sample:SetParent(nil)
    end
end

-- CreateFramePool (used by EventTraceItemMixin for arg rows) ----------------
-- Minimal implementation: acquire returns a hidden frame; Release / ReleaseAll
-- hide it and mark it available for reuse.

if not CreateFramePool then
    function CreateFramePool(frameType, parent, template)
        local pool = {
            _frames = {},
            _inUse = {},
            _frameType = frameType or "Frame",
            _parent = parent,
            _template = template,
        }
        function pool:Acquire()
            for i, frame in ipairs(self._frames) do
                if not self._inUse[frame] then
                    self._inUse[frame] = true
                    frame:Show()
                    return frame
                end
            end
            local frame = CreateFrame(self._frameType, nil, self._parent, self._template)
            table.insert(self._frames, frame)
            self._inUse[frame] = true
            return frame
        end
        function pool:Release(frame)
            if self._inUse[frame] then
                frame:Hide()
                frame:SetParent(self._parent)
                frame:ClearAllPoints()
                self._inUse[frame] = nil
            end
        end
        function pool:ReleaseAll()
            for _, frame in ipairs(self._frames) do
                if self._inUse[frame] then
                    frame:Hide()
                    frame:SetParent(self._parent)
                    frame:ClearAllPoints()
                    self._inUse[frame] = nil
                end
            end
        end
        function pool:ReleaseAllWithParent(p)
            for frame in pairs(self._inUse) do
                if frame:GetParent() == p then
                    frame:Hide()
                    frame:SetParent(self._parent)
                    frame:ClearAllPoints()
                    self._inUse[frame] = nil
                end
            end
        end
        return pool
    end
end

-- EventTrace string globals -------------------------------------------------

EVENT_TRACE_LOG_WHILE_HIDDEN = EVENT_TRACE_LOG_WHILE_HIDDEN or "Log While Hidden"
EVENT_TRACE_SHOW_ARGS        = EVENT_TRACE_SHOW_ARGS        or "Show Args"
EVENT_TRACE_SHOW_COUNT       = EVENT_TRACE_SHOW_COUNT       or "Show Count"
SHOW_FILTERS                 = SHOW_FILTERS                 or "Filters"
SHOW_LOG                     = SHOW_LOG                     or "Log"
START                        = START                        or "Start"
PAUSE                        = PAUSE                        or "Pause"

-- FindScriptEvents fallback (used by Lookup command) -----------------------

if not FindScriptEvents then
    -- Simplified: just return a fixed list of well-known 3.3.5a events that
    -- contain the search string. We don't have an authoritative event index
    -- on Ebonhold; this is a best-effort grep.
    function FindScriptEvents(search)
        local results = {}
        if type(search) ~= "string" then return results end
        local lower = search:lower()
        for event in pairs(DevConsoleKnownEvents or {}) do
            if event:lower():find(lower, 1, true) then
                results[#results + 1] = event
            end
        end
        table.sort(results)
        return results
    end
end
