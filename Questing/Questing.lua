-- Creates the Questing section on the Pudge QoL options panel.
local addonName, ns = ...
ns.RegisterGroup("questing", "Questing")

-- True when auto-accept should leave this quest to the player.
-- isTrivial comes from the quest list entry when the caller has one.
function ns.SkipTrivialQuest(questID, isTrivial)
    if not ns.IsEnabled("questSkipTrivial") then return false end
    if isTrivial == nil and questID and C_QuestLog and C_QuestLog.IsQuestTrivial then
        isTrivial = C_QuestLog.IsQuestTrivial(questID)
    end
    return isTrivial and true or false
end
