-- Copyright (C) 2026 CalamitousFelicitousness
-- SPDX-License-Identifier: GPL-3.0-or-later

-- Pins favourite products to the top of the Prices page.
-- Prices is a sub-category of InGameMenuStatisticsFrame: productList shows frame.fillTypes, one table of
-- fill types per group. A Favourites group is put in front of the game's groups, so every frame method that
-- reads frame.fillTypes at the list's selected path sees the same product the list shows.

local PriceFavourites = {}

PriceFavourites.SETTINGS_DIR = getUserProfileAppPath() .. "modSettings/"
PriceFavourites.FILENAME = PriceFavourites.SETTINGS_DIR .. "FS25_PriceFavourites.xml"
PriceFavourites.XML_ROOT = "priceFavourites"

-- Favourite fill type names. Names of fill types not in the current game are kept, so disabling a map or
-- mod does not lose them.
PriceFavourites.names = {}

function PriceFavourites.load()
    PriceFavourites.names = {}
    local xmlFile = XMLFile.loadIfExists("priceFavouritesXML", PriceFavourites.FILENAME)
    if xmlFile == nil then
        return
    end
    xmlFile:iterate(PriceFavourites.XML_ROOT .. ".fillType", function(_, key)
        local name = xmlFile:getString(key .. "#name")
        if name ~= nil then
            PriceFavourites.names[name] = true
        end
    end)
    xmlFile:delete()
end

function PriceFavourites.save()
    createFolder(PriceFavourites.SETTINGS_DIR)
    local xmlFile = XMLFile.create("priceFavouritesXML", PriceFavourites.FILENAME, PriceFavourites.XML_ROOT)
    if xmlFile == nil then
        Logging.warning("PriceFavourites: could not write %s", PriceFavourites.FILENAME)
        return
    end
    local names = {}
    for name in pairs(PriceFavourites.names) do
        table.insert(names, name)
    end
    table.sort(names)
    for i, name in ipairs(names) do
        xmlFile:setString(string.format("%s.fillType(%d)#name", PriceFavourites.XML_ROOT, i - 1), name)
    end
    xmlFile:save()
    xmlFile:delete()
end

-- frame.priceFavourites: base = the game's groups, shifted = favourites group + base (nil when there are no
-- favourites), origins[i] = path in base of favourite i.
local function getState(frame)
    if frame.priceFavourites == nil then
        frame.priceFavourites = {}
    end
    return frame.priceFavourites
end

local function isShifted(frame, list)
    local state = frame.priceFavourites
    return list == frame.productList and state ~= nil and state.shifted ~= nil and frame.fillTypes == state.shifted
end

-- frame.fillTypes is nil until the first rebuildTable.
local function getSelectedFillType(frame)
    local section, index = frame.productList:getSelectedPath()
    local group = frame.fillTypes ~= nil and frame.fillTypes[section] or nil
    return group ~= nil and group[index] or nil, section, index
end

-- Runs a game data-source function on the game's own groups, so it gets the group indices it was written for.
-- frame.fillTypes is restored before an error is passed on.
local function callWithBase(frame, func, ...)
    local shifted = frame.fillTypes
    frame.fillTypes = frame.priceFavourites.base
    local ok, result = pcall(func, frame, ...)
    frame.fillTypes = shifted
    if not ok then
        error(result, 0)
    end
    return result
end

function PriceFavourites.apply(frame)
    local state = getState(frame)
    local favourites, origins, seen = {}, {}, {}
    for s, group in ipairs(state.base) do
        for i, fillType in ipairs(group) do
            if PriceFavourites.names[fillType.name] and not seen[fillType.name] then
                seen[fillType.name] = true
                table.insert(favourites, fillType)
                table.insert(origins, { section = s, index = i })
            end
        end
    end
    state.origins = origins
    if #favourites == 0 then
        state.shifted = nil
        frame.fillTypes = state.base
    else
        state.shifted = { favourites }
        for _, group in ipairs(state.base) do
            table.insert(state.shifted, group)
        end
        frame.fillTypes = state.shifted
    end
end

-- Selects fillType in the favourites group if inFavourites and it is there, else in its own group.
function PriceFavourites.select(frame, fillType, inFavourites)
    local shifted = isShifted(frame, frame.productList)
    local first = shifted and not inFavourites and 2 or 1
    for s = first, #frame.fillTypes do
        for i, candidate in ipairs(frame.fillTypes[s]) do
            if candidate == fillType then
                frame.productList:setSelectedItem(s, i, true)
                return
            end
        end
    end
end

function PriceFavourites.toggleSelected(frame)
    local fillType, section, index = getSelectedFillType(frame)
    if fillType == nil then
        return
    end
    local inFavouritesGroup = isShifted(frame, frame.productList) and section == 1
    PriceFavourites.names[fillType.name] = not PriceFavourites.names[fillType.name] or nil
    PriceFavourites.save()
    PriceFavourites.apply(frame)
    frame.productList:reloadData()
    if inFavouritesGroup and frame.priceFavourites.shifted ~= nil then
        -- Removed from the favourites group: stay in the group, on the favourite that took its place.
        frame.productList:setSelectedItem(1, math.min(index, #frame.fillTypes[1]), true)
    else
        PriceFavourites.select(frame, fillType, false)
    end
    frame:updateMenuButtons()
end

-- The game's rebuild reloads the list from its own groups, which moves the selection to another product,
-- so the selected product is taken before it.
function PriceFavourites.rebuildTable(frame, superFunc, ...)
    local selected, section = getSelectedFillType(frame)
    local inFavourites = isShifted(frame, frame.productList) and section == 1
    superFunc(frame, ...)
    getState(frame).base = frame.fillTypes
    PriceFavourites.apply(frame)
    if frame.priceFavourites.shifted ~= nil then
        frame.productList:reloadData()
        if selected ~= nil then
            PriceFavourites.select(frame, selected, inFavourites)
        end
    end
end

function PriceFavourites.onFrameOpen(frame)
    if isShifted(frame, frame.productList) then
        frame.productList:setSelectedItem(1, 1, true)
    end
end

function PriceFavourites.onUpdateMenuButtons(frame)
    local buttons = frame.menuButtonInfo[InGameMenuStatisticsFrame.SUB_CATEGORY.PRICES]
    for i = #buttons, 1, -1 do
        if buttons[i].priceFavourites then
            table.remove(buttons, i)
        end
    end
    local fillType = getSelectedFillType(frame)
    if fillType ~= nil then
        local textKey = PriceFavourites.names[fillType.name] and "priceFavourites_remove" or "priceFavourites_add"
        table.insert(buttons, {
            priceFavourites = true,
            inputAction = InputAction.MENU_ACTIVATE,
            text = g_i18n:getText(textKey),
            callback = function()
                PriceFavourites.toggleSelected(frame)
            end,
        })
    end
    frame:setMenuButtonInfoDirty()
end

function PriceFavourites.getNumberOfSections(frame, superFunc, list)
    if not isShifted(frame, list) then
        return superFunc(frame, list)
    end
    return callWithBase(frame, superFunc, list) + 1
end

function PriceFavourites.getNumberOfItemsInSection(frame, superFunc, list, section)
    if not isShifted(frame, list) then
        return superFunc(frame, list, section)
    elseif section == 1 then
        return #frame.fillTypes[1]
    end
    return callWithBase(frame, superFunc, list, section - 1)
end

function PriceFavourites.getTitleForSectionHeader(frame, superFunc, list, section)
    if not isShifted(frame, list) then
        return superFunc(frame, list, section)
    elseif section == 1 then
        return g_i18n:getText("priceFavourites_section")
    end
    return callWithBase(frame, superFunc, list, section - 1)
end

function PriceFavourites.populateCellForItemInSection(frame, superFunc, list, section, index, cell)
    if not isShifted(frame, list) then
        return superFunc(frame, list, section, index, cell)
    elseif section == 1 then
        local origin = frame.priceFavourites.origins[index]
        return callWithBase(frame, superFunc, list, origin.section, origin.index, cell)
    end
    return callWithBase(frame, superFunc, list, section - 1, index, cell)
end

local frameClass = InGameMenuStatisticsFrame
-- A hot reload runs this file again: wrap the game's functions, not the previous wrappers.
frameClass.priceFavouritesOriginals = frameClass.priceFavouritesOriginals or {
    rebuildTable = frameClass.rebuildTable,
    onFrameOpen = frameClass.onFrameOpen,
    updateMenuButtons = frameClass.updateMenuButtons,
    getNumberOfSections = frameClass.getNumberOfSections,
    getNumberOfItemsInSection = frameClass.getNumberOfItemsInSection,
    getTitleForSectionHeader = frameClass.getTitleForSectionHeader,
    populateCellForItemInSection = frameClass.populateCellForItemInSection,
}
local originals = frameClass.priceFavouritesOriginals

frameClass.rebuildTable = Utils.overwrittenFunction(originals.rebuildTable, PriceFavourites.rebuildTable)
frameClass.onFrameOpen = Utils.appendedFunction(originals.onFrameOpen, PriceFavourites.onFrameOpen)
frameClass.updateMenuButtons = Utils.appendedFunction(originals.updateMenuButtons, PriceFavourites.onUpdateMenuButtons)
frameClass.getNumberOfSections = Utils.overwrittenFunction(originals.getNumberOfSections,
    PriceFavourites.getNumberOfSections)
frameClass.getNumberOfItemsInSection = Utils.overwrittenFunction(originals.getNumberOfItemsInSection,
    PriceFavourites.getNumberOfItemsInSection)
frameClass.getTitleForSectionHeader = Utils.overwrittenFunction(originals.getTitleForSectionHeader,
    PriceFavourites.getTitleForSectionHeader)
frameClass.populateCellForItemInSection = Utils.overwrittenFunction(originals.populateCellForItemInSection,
    PriceFavourites.populateCellForItemInSection)

PriceFavourites.load()
