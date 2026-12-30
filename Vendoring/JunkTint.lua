-- Tints bag items on the junk list (grey) and the loot filter list (red).
-- Filtered wins when an item is on both lists.
local addonName, ns = ...
ns.RegisterFeature("junkTint", "Tint junk (grey) and filtered (red) items in bags", "vendoring")

local JUNK_COLOR   = { 0.35, 0.35, 0.35, 0.6 }   -- grey, semi-transparent
local FILTER_COLOR = { 1.0, 0.2, 0.2, 0.45 }     -- red, semi-transparent

local GetItemIDAt = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID

local function IsJunk(itemID)
    local junk = ns.char and ns.char.junkItems
    return itemID ~= nil and junk ~= nil and junk[itemID] ~= nil
end

-- Loot filter: { [itemID] = true or item name }
local function IsFiltered(itemID)
    local filter = ns.char and ns.char.lootFilter
    return itemID ~= nil and filter ~= nil and filter[itemID] ~= nil
end

-- Tint color for an item, or nil when it should not be tinted
local function TintColorFor(itemID)
    if IsFiltered(itemID) then return FILTER_COLOR end
    if IsJunk(itemID) then return JUNK_COLOR end
    return nil
end

-- One overlay texture per bag button, created on first use
local function GetTint(button)
    if not button.pudgeJunkTint then
        local tex = button:CreateTexture(nil, "OVERLAY", nil, 7)
        tex:SetAllPoints(button)
        tex:Hide()
        button.pudgeJunkTint = tex
    end
    return button.pudgeJunkTint
end

-- Bag frames that hold item buttons
local function GetBagFrames()
    local frames = {}
    if ContainerFrameCombinedBags then table.insert(frames, ContainerFrameCombinedBags) end
    for i = 1, (NUM_CONTAINER_FRAMES or 13) do
        local f = _G["ContainerFrame" .. i]
        if f then table.insert(frames, f) end
    end
    return frames
end

-- Calls fn(button) for every bag item button we can find
local function ForEachBagButton(fn)
    for _, frame in ipairs(GetBagFrames()) do
        if frame.EnumerateValidItems then
            -- The iterator yields (index, button) on some clients and only the button on others
            for first, second in frame:EnumerateValidItems() do
                local button = second or first
                if type(button) ~= "number" and button then fn(button) end   -- skip index values
            end
        else
            for _, child in ipairs({ frame:GetChildren() }) do
                if child.GetBagID and child.GetID then fn(child) end
            end
        end
    end
end

-- Shows, recolors or hides the tint on every bag button. Called by Vendoring.lua, AutoLoot.lua and the triggers below.
function PudgeQoL_RefreshJunkTint()
    local enabled = ns.IsEnabled("junkTint")
    ForEachBagButton(function(button)
        local tint = GetTint(button)
        local color = nil
        if enabled and button.GetBagID and button.GetID then
            local bag, slot = button:GetBagID(), button:GetID()
            if bag ~= nil and slot ~= nil then
                color = TintColorFor(GetItemIDAt(bag, slot))
            end
        end
        if color then
            tint:SetColorTexture(unpack(color))
            tint:Show()
        else
            tint:Hide()
        end
    end)
end

local function RefreshSoon()
    C_Timer.After(0.1, PudgeQoL_RefreshJunkTint)
end

-- Refresh whenever a bag frame is shown, since its buttons may only exist from then on
local hooked = {}
local function HookBagFrames()
    for _, frame in ipairs(GetBagFrames()) do
        if not hooked[frame] then
            frame:HookScript("OnShow", RefreshSoon)
            hooked[frame] = true
        end
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")          -- once per login or reload
frame:RegisterEvent("BAG_UPDATE_DELAYED")    -- when items move, are added, or are sold
frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        HookBagFrames()
        C_Timer.After(1, PudgeQoL_RefreshJunkTint)
    else
        PudgeQoL_RefreshJunkTint()
    end
end)

-- Bag frames can be created after login, so hook them when bags are toggled too
if ToggleAllBags then hooksecurefunc("ToggleAllBags", HookBagFrames) end
if OpenAllBags then hooksecurefunc("OpenAllBags", HookBagFrames) end
