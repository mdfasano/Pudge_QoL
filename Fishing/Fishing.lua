-- Fishing: flashes a warning on screen when you start fishing with full bags.
local addonName, ns = ...
ns.RegisterGroup("fishing", "Fishing")
ns.RegisterFeature("fishingFullBags", "Warn when you start fishing with full bags", "fishing")

local WARNING = "Bags are full!"
local FISHING_SPELL_IDS = { 7620, 131474 }   -- classic and current Fishing casts

local GetFreeSlots = (C_Container and C_Container.GetContainerNumFreeSlots) or GetContainerNumFreeSlots

local function SpellName(spellID)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(spellID) end
    if GetSpellInfo then return (GetSpellInfo(spellID)) end
end

-- Fishing has many spell IDs across ranks and clients but one localized name,
-- so casts are matched by name.
local fishingNames = {}
for _, id in ipairs(FISHING_SPELL_IDS) do
    local name = SpellName(id)
    if name then fishingNames[name] = true end
end

-- Free slots in general-purpose bags (family 0). Profession and reagent bags
-- only take some items, so a catch can still fail while they have room.
local function FreeGeneralSlots()
    local total = 0
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local free, family = GetFreeSlots(bag)
        if free and (family == nil or family == 0) then total = total + free end
    end
    return total
end

local function ShowWarning()
    if RaidNotice_AddMessage and RaidWarningFrame then
        RaidNotice_AddMessage(RaidWarningFrame, WARNING, ChatTypeInfo["RAID_WARNING"])
    else
        UIErrorsFrame:AddMessage(WARNING, 1, 0.1, 0.1)
    end
end

local frame = CreateFrame("Frame")
frame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")   -- Fishing is a channeled cast
frame:SetScript("OnEvent", function(_, _, _, _, spellID)
    if not ns.IsEnabled("fishingFullBags") then return end
    local name = spellID and SpellName(spellID)
    if not (name and fishingNames[name]) then return end
    if FreeGeneralSlots() == 0 then ShowWarning() end
end)
