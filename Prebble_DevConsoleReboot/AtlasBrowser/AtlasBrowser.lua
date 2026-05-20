-- AtlasBrowser stub.
-- The 9.x atlas system (Blizzard texture-kit + GetAtlasInfo + SetAtlas) does not exist
-- on 3.3.5a. The original Ascension AtlasBrowser is therefore non-functional here, so
-- this file exposes an empty frame that explains the limitation when shown.

function AtlasBrowser_Init(frame)
    frame:RegisterForDrag("LeftButton")
    if frame.Message then
        frame.Message:SetText(
            "Atlas Browser is unavailable on this client.\n\n"
            .. "WotLK / 3.3.5a clients do not ship with Blizzard's atlas system\n"
            .. "(GetAtlasInfo / SetAtlas / TextureKit), so there is nothing to enumerate.\n\n"
            .. "Use the Table Inspector or Event Trace tools instead."
        )
    end
end
