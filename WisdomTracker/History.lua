local _, addon = ...
local window
local ROW_HEIGHT = 28
local CONTENT_WIDTH = 618
local CHECK_WIDTH = 106
local SIDE_WIDTH = 204
local CATEGORIES = { "All", "Dungeons", "Raids" }

-- ZONE_CHANGE identifies the map, so wings sharing a map share one tab.
local INSTANCE_MAPS = {
    Dungeons = {
        [33] = "Shadowfang Keep", [34] = "The Stockade", [36] = "The Deadmines",
        [43] = "Wailing Caverns", [47] = "Razorfen Kraul", [48] = "Blackfathom Deeps",
        [70] = "Uldaman", [90] = "Gnomeregan", [109] = "The Temple of Atal'Hakkar",
        [129] = "Razorfen Downs", [189] = "Scarlet Monastery", [209] = "Zul'Farrak",
        [229] = "Blackrock Spire", [230] = "Blackrock Depths", [289] = "Scholomance",
        [329] = "Stratholme", [349] = "Maraudon", [389] = "Ragefire Chasm", [429] = "Dire Maul",
        [2959] = "City of Dalaran", [2970] = "The Drowned City", [2974] = "Blackmaw Hold",
        [2994] = "Alcaz Prison", [2998] = "Excavation Site: Wetlands", [2999] = "Ruins of Lordaeron",
        [3001] = "The Shaper's Terrace", [3039] = "Krol'dok Stronghold", [3065] = "The Hall of Thanes",
    },
    Raids = {
        [249] = "Onyxia's Lair", [309] = "Zul'Gurub", [409] = "Molten Core",
        [469] = "Blackwing Lair", [509] = "Ruins of Ahn'Qiraj", [531] = "Temple of Ahn'Qiraj",
        [533] = "Naxxramas", [2981] = "Hyjal Summit", [3052] = "The Barrow Deeps",
    },
}

-- Older imports used these labels for non-mob targets and unknown casters.
local excluded = { Player = true, Pet = true, ["Unknown source"] = true }

local function RecordBuff(entries, mapID, zone, id, spell, mob)
    local key = zone .. "\031BUFF\031" .. spell
    local entry = entries[key]
    if not entry then
        entry = { zone = zone, spell = spell, kind = "BUFF", id = id, mobs = {} }
        entries[key] = entry
    end
    entry.mapID = mapID or entry.mapID
    entry.mobs[mob] = true
end

-- Saved per character. Reimporting a log or revisiting a dungeon adds only
-- new spells and mob names. Keep history when WoW rotates old text logs.
function addon.ImportHistory(db)
    if type(db.history) ~= "table" then db.history = {} end
    if not db.offensiveHistoryOnly then
        for key, entry in pairs(db.history) do
            for name in pairs(excluded) do entry.mobs[name] = nil end
            if entry.kind ~= "BUFF" or not next(entry.mobs) then db.history[key] = nil end
        end
        db.offensiveHistoryOnly = true
    end
    if not addon.dispelImport then return end
    local guid = UnitGUID("player")
    if (issecretvalue and issecretvalue(guid)) or not guid then return end
    for _, data in ipairs(addon.dispelImport) do
        local owner, zone, mob, id, spell, kind, mapID = unpack(data)
        if owner == guid and kind == "BUFF" and not excluded[mob] then
            RecordBuff(db.history, mapID, zone, id, spell, mob)
        end
    end
    addon.dispelImport = nil
end

local function Label(parent, font, x, y, width)
    local text = parent:CreateFontString(nil, "OVERLAY", font)
    text:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    text:SetWidth(width)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    return text
end

local function ShowSpell(row)
    local entry = row.entry
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()
    GameTooltip:SetSpellByID(entry.id)
    if GameTooltip:NumLines() == 0 then
        GameTooltip:SetText(entry.spell)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(entry.zone, 1, 0.82, 0)
    GameTooltip:AddLine("Buff removed from", 0.6, 0.8, 1)
    for _, name in ipairs(row.names) do GameTooltip:AddLine(name, 1, 1, 1) end
    GameTooltip:AddLine("Spell ID " .. entry.id, 0.65, 0.65, 0.65)
    GameTooltip:Show()
end

local function PaintHighlight(row)
    local checked = window.db.dispelHighlights[row.entry.id] == true
    row.check:SetChecked(checked)
    row.gold:SetShown(checked)
    row.checkGlow:SetShown(checked)
    local size = checked and 18 or 22
    row.icon:SetSize(size, size)
end

local function ToggleHighlight(check)
    local id = check:GetParent().entry.id
    addon.SetDispelHighlight(id, check:GetChecked())
    -- The same spell can appear in several instances. Keep scroll position.
    for _, row in ipairs(window.rows) do
        if row.entry.id == id then PaintHighlight(row) end
    end
end

local function ShowHighlightTip(check)
    local entry = check:GetParent().entry
    GameTooltip:SetOwner(check, "ANCHOR_LEFT")
    GameTooltip:SetText("Highlight Dispel")
    GameTooltip:AddLine("Give " .. entry.spell .. " a gold border on enemy nameplates.", 1, 1, 1, true)
    GameTooltip:AddLine("Applies to spell ID " .. entry.id .. " in every instance.", 0.8, 0.8, 0.8)
    if not window.db.dispel then
        GameTooltip:AddLine("Use /wt dispel on to show buffs.", 1, 0.82, 0)
    end
    GameTooltip:Show()
end

local function MakeRow(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(CONTENT_WIDTH, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
    if index % 2 == 0 then
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 1, 1, 0.045)
    end
    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 0.82, 0.3, 0.14)
    row.zone = Label(row, "GameFontHighlightSmall", 5, -8, 130)
    row.gold = row:CreateTexture(nil, "BORDER")
    row.gold:SetSize(22, 22)
    row.gold:SetPoint("LEFT", 142, 0)
    row.gold:SetColorTexture(1, 0.8, 0)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetPoint("CENTER", row.gold, "CENTER")
    row.spell = Label(row, "GameFontNormal", 171, -7, 148)
    row.mob = Label(row, "GameFontHighlightSmall", 327, -8, 185)
    row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    row.check:SetSize(26, 26)
    row.check:SetPoint("CENTER", row, "RIGHT", -CHECK_WIDTH / 2, 0)
    row.checkGlow = row:CreateTexture(nil, "BORDER")
    row.checkGlow:SetSize(22, 22)
    row.checkGlow:SetPoint("CENTER", row.check, "CENTER")
    row.checkGlow:SetColorTexture(1, 0.8, 0, 0.45)
    row.check:SetScript("OnClick", ToggleHighlight)
    row.check:SetScript("OnEnter", ShowHighlightTip)
    row.check:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnEnter", ShowSpell)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

-- Build the index only when the library opens. Old imports have names but no map IDs.
local function IndexLibrary(frame, db)
    local byMap, byName = {}, {}
    frame.instances, frame.items = {}, {}
    for category, maps in pairs(INSTANCE_MAPS) do
        for id, fallback in pairs(maps) do
            local name = GetRealZoneText and GetRealZoneText(id)
            if not name or name == "" then name = fallback end
            local instance = { name = name, category = category, total = 0 }
            byMap[id], byName[name], byName[fallback] = instance, instance, instance
            table.insert(frame.instances, instance)
        end
    end
    -- Merge for display without saving the bundled library as personal observations.
    local entries = {}
    for _, data in ipairs(addon.library) do
        local mapID, zone, id, spell, mobs = unpack(data)
        for _, mob in ipairs(mobs) do RecordBuff(entries, mapID, zone, id, spell, mob) end
    end
    for _, entry in pairs(db.history) do
        for mob in pairs(entry.mobs) do
            RecordBuff(entries, entry.mapID, entry.zone, entry.id, entry.spell, mob)
        end
    end
    for _, entry in pairs(entries) do
        local instance = byMap[entry.mapID] or byName[entry.zone]
        if not instance then
            -- Keep outdoor zones and newly added maps accessible under All.
            instance = { name = entry.zone, total = 0 }
            byName[entry.zone] = instance
            table.insert(frame.instances, instance)
        end
        instance.total = instance.total + 1
        local names = {}
        for name in pairs(entry.mobs) do names[#names + 1] = name end
        table.sort(names)
        local search = table.concat({instance.name, entry.zone, entry.spell, entry.id, table.concat(names, " ")}, " ")
        table.insert(frame.items, { entry = entry, names = names, instance = instance, search = search:lower() })
    end
    table.sort(frame.instances, function(a, b)
        if (a.total > 0) ~= (b.total > 0) then return a.total > 0 end
        return a.name < b.name
    end)
    table.sort(frame.items, function(a, b)
        if a.instance ~= b.instance then return a.instance.name < b.instance.name end
        return a.entry.spell < b.entry.spell
    end)
end

local function MakeTab(parent, width, x, y, withCount)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, ROW_HEIGHT)
    button:SetPoint("TOPLEFT", x, y)
    button.selection = button:CreateTexture(nil, "BACKGROUND")
    button.selection:SetAllPoints()
    button.selection:SetColorTexture(1, 0.72, 0.18, 0.18)
    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.08)
    button.label = Label(button, "GameFontHighlightSmall", 8, -8, width - (withCount and 44 or 16))
    if withCount then
        button.count = Label(button, "GameFontNormalSmall", width - 36, -8, 28)
        button.count:SetJustifyH("RIGHT")
    else
        button.label:SetJustifyH("CENTER")
    end
    return button
end

local function PaintTab(button, text, active, count)
    button.selection:SetShown(active)
    local r, g, b = 1, 1, 1
    if active then
        r, g, b = 1, 0.83, 0.41
    elseif count == 0 then
        r, g, b = 0.6, 0.6, 0.6
    end
    button.label:SetText(text)
    button.label:SetTextColor(r, g, b)
    if button.count then
        button.count:SetText(tostring(count))
        button.count:SetTextColor(r, g, b)
    end
end

local function ShowResult(frame, index, item, query)
    local row = frame.rows[index] or MakeRow(frame.content, index)
    frame.rows[index] = row
    local entry, names = item.entry, item.names
    row.entry, row.names = entry, names
    PaintHighlight(row)
    row.zone:SetText(item.instance.name)
    row.icon:SetTexture(C_Spell.GetSpellTexture(entry.id) or 134400)
    row.spell:SetText(entry.spell)
    -- Expose a matching mob even if it would normally be one of the +N names.
    local mob = names[1]
    for _, name in ipairs(names) do
        if name:lower():find(query, 1, true) then
            mob = name
            break
        end
    end
    row.mob:SetText(mob .. (#names > 1 and "  |cffffcc00+" .. (#names - 1) .. "|r" or ""))
    row:Show()
end

local function Refresh(frame)
    local query = frame.search:GetText():lower():match("^%s*(.-)%s*$")
    local count, total, matches = 0, 0, 0
    for _, instance in ipairs(frame.instances) do instance.matches = 0 end
    for _, item in ipairs(frame.items) do
        local instance = item.instance
        if frame.category == "All" or instance.category == frame.category then
            local selected = not frame.selected or frame.selected == instance
            if selected then total = total + 1 end
            if item.search:find(query, 1, true) then
                matches = matches + 1
                instance.matches = instance.matches + 1
                if selected then
                    count = count + 1
                    ShowResult(frame, count, item, query)
                end
            end
        end
    end
    for i = count + 1, #frame.rows do frame.rows[i]:Hide() end
    for _, tab in ipairs(frame.instanceTabs) do
        if tab.instance then
            PaintTab(tab, tab.instance.name, frame.selected == tab.instance, tab.instance.matches)
        end
    end
    local title = frame.category == "All" and "All instances" or "All " .. frame.category:lower()
    PaintTab(frame.allTab, title, not frame.selected, matches)
    frame.content:SetHeight(math.max(1, count * ROW_HEIGHT))
    frame.scroll:SetVerticalScroll(0)
    frame.count:SetText(count .. " of " .. total .. " entries")
    if total == 0 then
        frame.empty:SetText("No offensive dispels observed here yet.")
    elseif frame.selected and matches > 0 then
        frame.empty:SetText("No matches here. Select " .. title .. " to see matches elsewhere.")
    else
        frame.empty:SetText("No matching dispels. Try another search.")
    end
    frame.empty:SetShown(count == 0)
end

local function SelectCategory(frame, category)
    frame.category, frame.selected = category, nil
    for _, tab in ipairs(frame.categoryTabs) do
        PaintTab(tab, tab.category, tab.category == category)
    end
    local index = 0
    for _, instance in ipairs(frame.instances) do
        if category == "All" or instance.category == category then
            index = index + 1
            local tab = frame.instanceTabs[index]
            if not tab then
                tab = MakeTab(frame.sideContent, SIDE_WIDTH, 0, -(index - 1) * ROW_HEIGHT, true)
                tab:SetScript("OnClick", function(self)
                    frame.selected = self.instance
                    Refresh(frame)
                end)
                frame.instanceTabs[index] = tab
            end
            tab.instance = instance
            tab:Show()
        end
    end
    for i = index + 1, #frame.instanceTabs do
        frame.instanceTabs[i].instance = nil
        frame.instanceTabs[i]:Hide()
    end
    frame.sideContent:SetHeight(math.max(1, index * ROW_HEIGHT))
    frame.sideScroll:SetVerticalScroll(0)
    Refresh(frame)
end

local function ScrollArea(frame, x, y, width, rows)
    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", x, y)
    scroll:SetSize(width, ROW_HEIGHT * rows)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(width, 1)
    scroll:SetScrollChild(content)
    return scroll, content
end

local function CreateHistoryWindow()
    local frame = CreateFrame("Frame", "WisdomTrackerHistoryFrame", UIParent, "BasicFrameTemplateWithInset")
    frame:Hide()
    frame:SetSize(920, 552)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetScript("OnHide", function()
        frame.search:ClearFocus()
        for _, row in ipairs(frame.rows) do
            if GameTooltip:IsOwned(row) or GameTooltip:IsOwned(row.check) then GameTooltip:Hide() end
        end
    end)
    table.insert(UISpecialFrames, "WisdomTrackerHistoryFrame")
    frame.rows, frame.categoryTabs, frame.instanceTabs = {}, {}, {}
    Label(frame, "GameFontNormal", 16, -6, 550):SetText("WisdomTracker  /  Offensive Dispel Library")
    Label(frame, "GameFontNormal", 18, -36, 830):SetText(
        "This library is not exhaustive. It covers only buffs observed being dispelled from hostile mobs to date.")

    for i, category in ipairs(CATEGORIES) do
        local tab = MakeTab(frame, 88, 18 + (i - 1) * 91, -60, false)
        tab.category = category
        tab:SetScript("OnClick", function(self) SelectCategory(frame, self.category) end)
        frame.categoryTabs[i] = tab
    end
    Label(frame, "GameFontHighlightSmall", 304, -68, 154):SetText("Find instance, spell or mob")
    frame.search = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    frame.search:SetSize(224, 24)
    frame.search:SetPoint("TOPLEFT", 466, -62)
    frame.search:SetAutoFocus(false)
    frame.search:SetMaxLetters(80)
    frame.search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
    frame.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    frame.count = Label(frame, "GameFontHighlightSmall", 744, -68, 148)
    frame.count:SetJustifyH("RIGHT")

    frame.allTab = MakeTab(frame, SIDE_WIDTH, 18, -95, true)
    frame.allTab:SetScript("OnClick", function()
        frame.selected = nil
        Refresh(frame)
    end)
    frame.sideScroll, frame.sideContent = ScrollArea(frame, 18, -123, SIDE_WIDTH, 13)
    Label(frame, "GameFontNormalSmall", 265, -103, 130):SetText("INSTANCE")
    Label(frame, "GameFontNormalSmall", 402, -103, 177):SetText("REMOVED BUFF")
    Label(frame, "GameFontNormalSmall", 587, -103, 185):SetText("MOB")
    local checkLabel = Label(frame, "GameFontNormalSmall", 260 + CONTENT_WIDTH - CHECK_WIDTH, -103, CHECK_WIDTH)
    checkLabel:SetJustifyH("CENTER")
    checkLabel:SetText("Highlight Dispel")
    frame.scroll, frame.content = ScrollArea(frame, 260, -123, CONTENT_WIDTH, 13)
    frame.empty = Label(frame, "GameFontHighlight", 260, -245, CONTENT_WIDTH)
    frame.empty:SetJustifyH("CENTER")
    Label(frame, "GameFontHighlightSmall", 18, -502, 830):SetText(
        "Hover a row for spell details and all mobs. Check a buff to give it a gold border on enemy nameplates.")
    Label(frame, "GameFontNormalSmall", 18, -523, 830):SetText(
        "Use /wt dispel on to show dispellable buffs on enemy nameplates." ..
        (addon.importTime and "    Last personal import: " .. addon.importTime or ""))
    frame.search:SetScript("OnTextChanged", function() if frame.category then Refresh(frame) end end)
    return frame
end

function addon.ShowHistory(db)
    addon.ImportHistory(db)
    window = window or CreateHistoryWindow()
    window.db = db
    IndexLibrary(window, db)
    window.category = nil
    window.search:SetText("")
    SelectCategory(window, "All")
    window:Show()
    window:Raise()
end
