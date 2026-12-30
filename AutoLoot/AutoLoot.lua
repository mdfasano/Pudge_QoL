-- Auto loot: takes every item when the loot window opens.
-- Hold Shift to skip the addon for that corpse and loot manually.
-- Items on this character's loot filter are left on the corpse.
--   /pqolfilter add <item link>     add an item (type the command, then shift-click the item)
--   /pqolfilter remove <item link>  remove an item
--   /pqolfilter list                show the filter
local addonName, ns = ...
ns.RegisterGroup("autoloot", "Auto Loot")
ns.RegisterFeature("autoLoot", "Auto loot (hold Shift to loot manually)", "autoloot")
ns.RegisterFeature("autoLootFilter", "Use the loot filter (leave filtered items on corpses)", "autoloot")

-- How-to text on the Auto Loot settings screen, below the checkboxes
local helpPanel = ns.groups["autoloot"].panel
local helpText = helpPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
helpText:SetPoint("TOPLEFT", 16, -150)
helpText:SetWidth(520)
helpText:SetJustifyH("LEFT")
helpText:SetText([[
Loot filter: leave certain items on corpses.

Add an item: type /pqolfilter add, then shift-click the item in the loot window or your bags.
Add from the delete dialog: when you delete an item, click "Add to loot filter". The dialog stays open, so you can still confirm or cancel the delete.
Remove an item: /pqolfilter remove, then shift-click the item.
See the list: /pqolfilter list

The filter only applies while "Use the loot filter" is checked. Your list is kept either way.

|cffff8000Warning:|r the game's own auto loot can interfere with this addon and cause odd behavior. For best results, turn the game's auto loot off and set its auto loot key to NONE.
]])

-- Returns the numeric item ID from an item link, or nil
local function ItemIDFromLink(link)
    if type(link) ~= "string" then return nil end
    return tonumber(link:match("item:(%d+)"))
end

-- Per-character filter: { [itemID] = true }
local function GetFilter()
    ns.char.lootFilter = ns.char.lootFilter or {}
    return ns.char.lootFilter
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("LOOT_READY")
frame:SetScript("OnEvent", function()
    if not ns.IsEnabled("autoLoot") then return end
    -- Holding Shift skips the addon entirely, so the loot window is left
    -- exactly as the game opens it.
    if IsShiftKeyDown() then return end
    local useFilter = ns.IsEnabled("autoLootFilter")
    local filter = GetFilter()
    -- Slots that will be taken. With the filter on, filtered items stay on the corpse.
    local total = GetNumLootItems()
    local takeable = {}
    for slot = 1, total do
        local itemID = ItemIDFromLink(GetLootSlotLink(slot))
        if not (useFilter and itemID and filter[itemID]) then
            table.insert(takeable, slot)
        end
    end
    -- Nothing left to take (empty corpse, or only filtered items): the game does
    -- not close the loot window by itself in that case, so close it here.
    if #takeable == 0 then
        CloseLoot()
        return
    end
    for i = #takeable, 1, -1 do   -- reverse so slot indexes don't shift
        LootSlot(takeable[i])
    end
    -- Filtered items were left behind, and the game keeps the window open for them.
    -- Nothing else will be taken, so close it now.
    if #takeable < total then
        CloseLoot()
    end
end)

-- /pqolfilter add|remove <item link or item ID>, /pqolfilter list
SLASH_PQOLFILTER1 = "/pqolfilter"
SlashCmdList["PQOLFILTER"] = function(msg)
    if not ns.char then
        print("|cffff8000Pudge QoL:|r the loot filter isn't ready yet. Try again after you log in.")
        return
    end
    local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd:lower()
    local filter = GetFilter()

    if cmd == "add" or cmd == "remove" then
        local itemID = ItemIDFromLink(rest) or tonumber(rest)
        if not itemID then
            print("|cffff8000Pudge QoL:|r usage: /pqolfilter " .. cmd .. " <item link>")
            return
        end
        local label = rest:match("|h%[(.-)%]|h") or ("item " .. itemID)
        if cmd == "add" then
            filter[itemID] = label
            print("|cffff8000Pudge QoL:|r " .. label .. " will no longer be auto-looted on this character.")
        else
            filter[itemID] = nil
            print("|cffff8000Pudge QoL:|r " .. label .. " removed from the loot filter.")
        end
    elseif cmd == "list" then
        local ids = {}
        for id in pairs(filter) do table.insert(ids, id) end
        table.sort(ids)
        if #ids == 0 then
            print("|cffff8000Pudge QoL:|r the loot filter is empty.")
        else
            print("|cffff8000Pudge QoL:|r loot filter:")
            for _, id in ipairs(ids) do
                print("  " .. (type(filter[id]) == "string" and filter[id] or ("item " .. id)) .. " (" .. id .. ")")
            end
        end
    else
        print("|cffff8000Pudge QoL:|r usage: /pqolfilter add|remove <item link>, or /pqolfilter list")
    end
end

-- Delete confirmation dialog: adds an "Add to loot filter" button.
-- The button keeps the dialog open so the delete can still be confirmed or cancelled.
local DELETE_POPUPS = { "DELETE_ITEM", "DELETE_GOOD_ITEM" }
local lastDeleteText

-- Removes WoW colour codes from a string
local function StripColors(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- Finds an item's ID in the bags by its name (the popup gives the name, not a link)
local function ItemIDFromBagName(name)
    local GetSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
    local GetLink = (C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink
    local GetID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
    if not (GetSlots and GetLink and GetID) then return nil end
    for bag = 0, 4 do   -- backpack plus the four bag slots
        for slot = 1, GetSlots(bag) do
            local link = GetLink(bag, slot)
            -- Links look like "...|h[Item Name]|h..."; the name is inside the brackets
            local linkName = type(link) == "string" and link:match("%[(.-)%]")
            if linkName == name then
                return GetID(bag, slot)
            end
        end
    end
    return nil
end

hooksecurefunc("StaticPopup_Show", function(which, text1)
    for _, popup in ipairs(DELETE_POPUPS) do
        if which == popup then
            lastDeleteText = text1
        end
    end
end)

for _, which in ipairs(DELETE_POPUPS) do
    local info = StaticPopupDialogs[which]
    if info then
        info.button3 = "Add to loot filter"
        info.noCloseOnAlt = true
        info.OnAlt = function()
            local text = lastDeleteText
            local name = type(text) == "string" and StripColors(text) or nil
            local itemID = ItemIDFromLink(text) or (name and ItemIDFromBagName(name))
            if not itemID or not ns.char then
                print("|cffff8000Pudge QoL:|r couldn't find that item in your bags, so it wasn't added to the loot filter.")
                return
            end
            GetFilter()[itemID] = name or ("item " .. itemID)
            print("|cffff8000Pudge QoL:|r " .. (name or ("item " .. itemID)) .. " added to the loot filter.")
        end
    end
end
