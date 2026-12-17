-- Native AuraContainer approach from ClassicNameplatesPlus 1.0.14 (Wurmschwanz).
-- The client matches auras and controls icon visibility; Lua never reads them.
local _, addon = ...
local DEBUFFS = {
    { key = "wisdom", name = "Judgement of Wisdom",
        ids = { [20186] = true, [20354] = true, [20355] = true } },
    { key = "crusader", name = "Judgement of the Crusader",
        ids = { [21183] = true, [20188] = true, [20300] = true, [20301] = true,
            [20302] = true, [20303] = true, [20304] = true, [20305] = true } },
    { key = "light", name = "Judgement of Light",
        ids = { [20185] = true, [20344] = true, [20345] = true, [20346] = true } },
}
local SIZE = 22
local GAP = 3
local RAID_MARKER_SPACE = 28
local _, playerClass = UnitClass("player")
-- Match dispel types even when the player's group lacks the corresponding dispel.
local DISPEL_FILTER = "HELPFUL|DISPELLABLE|INCLUDE_NAME_PLATE_ONLY"
local DISPEL_ICONS_PER_ROW = 4
local byPlate, byUnit = {}, {}
local lastError, reportedError

local function Settings()
    if type(WisdomTrackerDB) ~= "table" then WisdomTrackerDB = {} end
    for _, debuff in ipairs(DEBUFFS) do
        if type(WisdomTrackerDB[debuff.key]) ~= "boolean" then
            WisdomTrackerDB[debuff.key] = true
        end
    end
    if type(WisdomTrackerDB.dispel) ~= "boolean" then WisdomTrackerDB.dispel = false end
    if type(WisdomTrackerDB.dispelHighlights) ~= "table" then WisdomTrackerDB.dispelHighlights = {} end
    if WisdomTrackerDB.position ~= "left" and WisdomTrackerDB.position ~= "right" then
        WisdomTrackerDB.position = "left"
    end
    return WisdomTrackerDB
end

local function Candidates(debuff)
    return { includeSpellIDs = Settings()[debuff.key] and debuff.ids or {} }
end

local function ReportError(message)
    lastError = message
    if not reportedError then
        reportedError = true
        print("|cffffcc00WisdomTracker:|r " .. message .. " Use /wisdomtracker for status.")
    end
end

local function IsSecret(value)
    if type(issecretvalue) == "function" and issecretvalue(value) then return true end
    if type(issecret) == "function" and issecret(value) then return true end
    return false
end

local function IsUnit(unit)
    return not IsSecret(unit) and type(unit) == "string" and unit:match("^nameplate%d+$") ~= nil
end

local function CreateIcon(button)
    button:SetSize(SIZE, SIZE)
    button:EnableMouse(false)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    button:SetIcon(icon)
    return icon
end

local function InitializeButton(button)
    CreateIcon(button):SetAllPoints(button)
end

local function InitializeGoldButton(button)
    -- Keep the gold border inside the existing nameplate layout.
    local border = button:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints(button)
    border:SetColorTexture(1, 0.8, 0)
    local icon = CreateIcon(button)
    icon:SetPoint("TOPLEFT", button, "TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
end

-- Separate native groups let the client match casters even in combat.
local sources = {
    { suffix = "", filter = "HARMFUL|!CROWD_CONTROL", initialize = InitializeButton },
}
if playerClass == "PALADIN" then
    sources[1].filter = "HARMFUL|!PLAYER|!CROWD_CONTROL"
    sources[2] = { suffix = "_mine", filter = "HARMFUL|PLAYER|!CROWD_CONTROL",
        initialize = InitializeGoldButton }
end

local function HealthBarAnchor(plate)
    local frame = plate.UnitFrame
    -- Early NAME_PLATE_CREATED events can arrive before the health bar exists.
    return frame and (frame.healthBar or frame.HealthBarsContainer or frame) or plate
end

local function Position(entry, unit)
    local anchor = HealthBarAnchor(entry.plate)
    local side = Settings().position
    local offset = GAP
    if side == "left" then
        offset = -GAP
        if unit then
            local readable, index = pcall(GetRaidTargetIndex, unit)
            -- Leave room if the client restricts access to the marker index.
            if not readable or IsSecret(index) or index ~= nil then
                offset = offset - RAID_MARKER_SPACE
            end
        end
    end
    if entry.anchor == anchor and entry.side == side and entry.offset == offset then return end
    entry.container:ClearAllPoints()
    if side == "left" then
        entry.container:SetPoint("RIGHT", anchor, "LEFT", offset, 0)
    else
        entry.container:SetPoint("LEFT", anchor, "RIGHT", offset, 0)
    end
    entry.anchor, entry.side, entry.offset = anchor, side, offset
end

local function TryPosition(entry, unit)
    local ok, err = pcall(Position, entry, unit)
    if not ok then ReportError("Could not position judgement display: " .. tostring(err)) end
    return ok
end

local function Prepare(plate)
    if byPlate[plate] then return byPlate[plate] end
    local container
    local ok, err = pcall(function()
        container = CreateFrame("AuraContainer", nil, plate, "CustomAuraContainerTemplate")
        -- A renderable starting rectangle avoids empty initial layouts.
        container:SetSize(SIZE, SIZE)
        if container.SetFlowLayoutAnchorPoint then
            container:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
        end
        for _, debuff in ipairs(DEBUFFS) do
            for _, source in ipairs(sources) do
                container:AddAuraGroup(debuff.key .. source.suffix, source.filter, {
                    maxFrameCount = 1,
                    candidateFilters = Candidates(debuff),
                    initializeFrame = source.initialize,
                    layout = { elementWidth = SIZE, elementHeight = SIZE,
                        elementSpacing = GAP, groupSpacing = GAP, lineSpacing = 0 },
                })
            end
        end
        container:Hide()
    end)
    if not ok then
        if container then pcall(container.Hide, container) end
        ReportError("Native judgement display unavailable: " .. tostring(err))
        return nil
    end
    local entry = { container = container, plate = plate }
    if not TryPosition(entry) then return nil end
    byPlate[plate] = entry
    return entry
end

local function ReleaseDisplay(container, label)
    pcall(container.Hide, container)
    -- AuraContainer:SetUnit expects a string and uses "none" for an unbound unit.
    local ok, err = pcall(container.SetUnit, container, "none")
    if not ok then ReportError("Could not release " .. label .. " display: " .. tostring(err)) end
end

local function UpdateDispels(entry)
    local container = entry.dispels
    local db = Settings()
    if not db.dispel then
        if container then ReleaseDisplay(container, "dispel") end
        return
    end

    local ok, err = pcall(function()
        local highlights = db.dispelHighlights
        if not container then
            container = CreateFrame("AuraContainer", nil, entry.plate, "CustomAuraContainerTemplate")
            container:Hide()
            container:SetSize(SIZE, SIZE)
            container:SetFlowLayoutAnchorPoint("BOTTOMLEFT")
            container:SetFlowLayoutGrowthDirection(AnchorUtil.FlowDirection.Right, AnchorUtil.FlowDirection.Up)
            container:SetFlowLayoutMaximumLineSize(DISPEL_ICONS_PER_ROW * (SIZE + GAP) - GAP)
            -- Let the client partition the buffs. Lua never reads live aura IDs.
            local function AddGroup(key, filters, initialize)
                container:AddAuraGroup(key, DISPEL_FILTER, {
                    candidateFilters = filters,
                    initializeFrame = initialize,
                    layout = { elementWidth = SIZE, elementHeight = SIZE,
                        elementSpacing = GAP, groupSpacing = GAP, lineSpacing = GAP },
                })
            end
            AddGroup("highlight", { includeSpellIDs = highlights }, InitializeGoldButton)
            AddGroup("dispel", { excludeSpellIDs = highlights }, InitializeButton)
            entry.dispels = container
            entry.dispelHighlights = highlights
        elseif entry.dispelHighlights ~= highlights then
            container:SetAuraGroupCandidateFilters("highlight", { includeSpellIDs = highlights })
            container:SetAuraGroupCandidateFilters("dispel", { excludeSpellIDs = highlights })
            entry.dispelHighlights = highlights
        end

        local anchor = HealthBarAnchor(entry.plate)
        if entry.dispelAnchor ~= anchor then
            container:ClearAllPoints()
            container:SetPoint("BOTTOMLEFT", anchor, "TOPRIGHT", GAP, GAP)
            entry.dispelAnchor = anchor
        end
        container:SetUnit(entry.unit)
        container:Show()
    end)
    if not ok then
        if container then pcall(container.Hide, container) end
        ReportError("Could not show dispellable buffs: " .. tostring(err))
    end
end

function addon.SetDispelHighlight(id, enabled)
    if InCombatLockdown and InCombatLockdown() then
        print("WisdomTracker: change dispel highlights outside combat.")
        return
    end
    local db = Settings()
    -- Replace the set so cached nameplates refresh their filters on reuse.
    local highlights = {}
    for spellID in pairs(db.dispelHighlights) do highlights[spellID] = true end
    highlights[id] = enabled or nil
    db.dispelHighlights = highlights
    if db.dispel then
        for _, entry in pairs(byUnit) do UpdateDispels(entry) end
    end
end

local function Detach(unit)
    local entry = byUnit[unit]
    byUnit[unit] = nil
    if not entry or entry.unit ~= unit then return end
    entry.unit = nil
    -- Keep our own reference; plate lookup can fail after unit removal.
    ReleaseDisplay(entry.container, "judgement")
    if entry.dispels then ReleaseDisplay(entry.dispels, "dispel") end
end

local function Attach(unit)
    if not IsUnit(unit) then return end
    if not C_NamePlate or not C_NamePlate.GetNamePlateForUnit then
        ReportError("Nameplate API unavailable on this client.")
        return
    end
    local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    if not ok or not plate then return end
    if plate.IsForbidden then
        local readable, forbidden = pcall(plate.IsForbidden, plate)
        if not readable or IsSecret(forbidden) or forbidden then return end
    end
    if UnitCanAttack then
        local readable, attackable = pcall(UnitCanAttack, "player", unit)
        if readable and not IsSecret(attackable) and attackable == false then
            Detach(unit)
            return
        end
    end
    if byUnit[unit] and byUnit[unit].plate ~= plate then Detach(unit) end
    local entry = Prepare(plate)
    if not entry then return end
    if entry.unit and entry.unit ~= unit then Detach(entry.unit) end
    entry.unit, byUnit[unit] = unit, entry
    UpdateDispels(entry)
    if entry.settingsFailed then return end
    if not TryPosition(entry, unit) then return end
    local bound, err = pcall(entry.container.SetUnit, entry.container, unit)
    if not bound then
        pcall(entry.container.Hide, entry.container)
        ReportError("Could not bind Wisdom display: " .. tostring(err))
        return
    end
    local shown, showError = pcall(entry.container.Show, entry.container)
    if not shown then ReportError("Could not show Wisdom display: " .. tostring(showError)) end
end

local function Refresh()
    if not C_NamePlate or not C_NamePlate.GetNamePlates then return end
    local ok, plates = pcall(C_NamePlate.GetNamePlates)
    if not ok or type(plates) ~= "table" then return end
    for _, plate in ipairs(plates) do
        local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
        if IsUnit(unit) then Attach(unit) end
    end
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "NAME_PLATE_CREATED", "NAME_PLATE_UNIT_ADDED",
    "NAME_PLATE_UNIT_REMOVED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
    "UNIT_FACTION", "RAID_TARGET_UPDATE" }) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, unit)
    if event == "NAME_PLATE_CREATED" then
        if unit and not (InCombatLockdown and InCombatLockdown()) then Prepare(unit) end
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        if IsUnit(unit) then Detach(unit) end
    elseif event == "NAME_PLATE_UNIT_ADDED" or event == "UNIT_FACTION" then
        Attach(unit)
    elseif event == "RAID_TARGET_UPDATE" then
        for nameplateUnit, entry in pairs(byUnit) do TryPosition(entry, nameplateUnit) end
    else
        if event == "PLAYER_ENTERING_WORLD" then addon.ImportHistory(Settings()) end
        Refresh()
    end
end)

SLASH_WISDOMTRACKER1 = "/wisdomtracker"
SLASH_WISDOMTRACKER2 = "/wt"
SlashCmdList.WISDOMTRACKER = function(message)
    if (message or ""):lower():match("^%s*dispells%s*$") then
        addon.ShowHistory(Settings())
        return
    end
    local key, value = (message or ""):lower():match("^%s*(%S+)%s+(%S+)%s*$")
    if key == "position" and (value == "left" or value == "right") then
        if InCombatLockdown and InCombatLockdown() then
            print("WisdomTracker: change icon position outside combat.")
            return
        end
        Settings().position = value
        for _, entry in pairs(byPlate) do
            local ok, err = pcall(Position, entry, entry.unit)
            if not ok then
                ReportError("Position update failed; /reload to apply saved position: " .. tostring(err))
            end
        end
        print("WisdomTracker: judgement icons anchored to the " .. value .. ".")
        return
    end
    if key == "dispel" and (value == "on" or value == "off") then
        if InCombatLockdown and InCombatLockdown() then
            print("WisdomTracker: change tracking settings outside combat.")
            return
        end
        Settings().dispel = value == "on"
        for _, entry in pairs(byUnit) do UpdateDispels(entry) end
        print("WisdomTracker: dispellable buffs " .. value .. ".")
        return
    end
    local selected
    for _, debuff in ipairs(DEBUFFS) do
        if debuff.key == key then selected = debuff end
    end
    if selected and (value == "on" or value == "off") then
        if InCombatLockdown and InCombatLockdown() then
            print("WisdomTracker: change tracking settings outside combat.")
            return
        end
        Settings()[key] = value == "on"
        for _, entry in pairs(byPlate) do
            local ok, err = pcall(function()
                for _, source in ipairs(sources) do
                    entry.container:SetAuraGroupCandidateFilters(key .. source.suffix, Candidates(selected))
                end
            end)
            if not ok then
                -- Avoid stale selections if this client cannot update them.
                pcall(entry.container.Hide, entry.container)
                entry.settingsFailed = true
                ReportError("Filter update failed; /reload to apply saved settings: " .. tostring(err))
            elseif entry.settingsFailed then
                -- Another group may still need rebuilding after an earlier failure.
                pcall(entry.container.Hide, entry.container)
            end
        end
        print("WisdomTracker: " .. selected.name .. " " .. value .. ".")
        return
    end
    local count = 0
    for _ in pairs(byUnit) do count = count + 1 end
    print("|cffffcc00WisdomTracker 1.10:|r " .. count .. " nameplates bound.")
    print("Position: " .. Settings().position .. " - /wt position left|right")
    for _, debuff in ipairs(DEBUFFS) do
        print(debuff.name .. ": " .. (Settings()[debuff.key] and "on" or "off"))
    end
    print("/wt wisdom on|off - /wt crusader on|off - /wt light on|off (saved per character)")
    print("Dispellable buffs: " .. (Settings().dispel and "on" or "off") .. " - /wt dispel on|off")
    print("Offensive dispel library: /wt dispells")
    if playerClass == "PALADIN" then
        print("Your judgements have a |cffffcc00gold border|r. Other paladins' judgements have no border.")
    end
    if lastError then print("Last error: " .. lastError) end
end
