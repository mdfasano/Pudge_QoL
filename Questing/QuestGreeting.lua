-- NPCs with several quests: works through the quest list one quest at a time.
-- Finished quests are turned in first, then new quests are accepted.
-- Covers both the quest greeting screen and the gossip menu that lists quests
-- (for example, trainers). Hold Shift at the NPC to skip.
local addonName, ns = ...
ns.RegisterFeature("questGreeting", "NPCs with several quests: handle each one (hold Shift to skip)", "questing")

local MAX_STEPS = 40          -- safety limit per NPC visit
local steps = 0
local lastRun = 0

local function GreetingShown()
    return QuestFrameGreetingPanel and QuestFrameGreetingPanel:IsShown()
end

local function GossipShown()
    return GossipFrame and GossipFrame:IsShown()
end

local function IsReadyToTurnIn(questID)
    return questID and C_QuestLog and C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID)
end

-- Shared guard: skip while Shift is held, ignore duplicate triggers, cap the steps
local function CanAct()
    if IsShiftKeyDown() then return false end
    if GetTime() - lastRun < 0.2 then return false end
    if steps >= MAX_STEPS then return false end
    lastRun = GetTime()
    return true
end

-- Quest greeting screen (several quests from one NPC)
local function HandleGreeting()
    if not CanAct() then return false end

    if ns.IsEnabled("questTurnIn") and GetActiveQuestID then
        for i = 1, GetNumActiveQuests() do
            if IsReadyToTurnIn(GetActiveQuestID(i)) then
                steps = steps + 1
                SelectActiveQuest(i)
                return true
            end
        end
    end

    if ns.IsEnabled("questAccept") then
        for i = 1, GetNumAvailableQuests() do
            local isTrivial, _, _, _, questID = GetAvailableQuestInfo(i)
            if not ns.SkipTrivialQuest(questID, isTrivial) then
                steps = steps + 1
                SelectAvailableQuest(i)
                return true
            end
        end
    end

    return false
end

-- Gossip menu (quests listed alongside other options)
local function HandleGossip()
    if not CanAct() then return false end
    local gossip = C_GossipInfo
    if not gossip then return false end

    if ns.IsEnabled("questTurnIn") and gossip.GetActiveQuests then
        for _, q in ipairs(gossip.GetActiveQuests() or {}) do
            if q.isComplete then
                steps = steps + 1
                gossip.SelectActiveQuest(q.questID)
                return true
            end
        end
    end

    if ns.IsEnabled("questAccept") and gossip.GetAvailableQuests then
        for _, q in ipairs(gossip.GetAvailableQuests() or {}) do
            if not ns.SkipTrivialQuest(q.questID, q.isTrivial) then
                steps = steps + 1
                gossip.SelectAvailableQuest(q.questID)
                return true
            end
        end
    end

    return false
end

-- Runs after a quest is accepted or turned in. The list usually comes back
-- on its own, so pick up the next quest once it's showing again.
local function ContinueAfterQuest()
    -- The list can take a moment to come back, so check a few times shortly after
    for _, delay in ipairs({ 0.1, 0.25, 0.5 }) do
        C_Timer.After(delay, function()
            if GreetingShown() then
                HandleGreeting()
            elseif GossipShown() then
                HandleGossip()
            end
        end)
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("QUEST_GREETING")   -- several quests from one NPC
frame:RegisterEvent("GOSSIP_SHOW")      -- gossip menu, which can list quests
frame:RegisterEvent("GOSSIP_CLOSED")
frame:RegisterEvent("QUEST_FINISHED")   -- each quest screen closes
frame:RegisterEvent("QUEST_ACCEPTED")   -- a quest was accepted
frame:RegisterEvent("QUEST_TURNED_IN")  -- a quest was turned in
frame:SetScript("OnEvent", function(_, event)
    if event == "QUEST_GREETING" then
        C_Timer.After(0, HandleGreeting)
    elseif event == "GOSSIP_SHOW" then
        C_Timer.After(0, HandleGossip)
    elseif event == "GOSSIP_CLOSED" then
        steps = 0
    elseif event == "QUEST_ACCEPTED" or event == "QUEST_TURNED_IN" then
        ContinueAfterQuest()
    elseif event == "QUEST_FINISHED" then
        -- If the list is back on screen, carry on with the next quest
        C_Timer.After(0.3, function()
            if GreetingShown() then
                HandleGreeting()
            elseif GossipShown() then
                HandleGossip()
            elseif not (QuestFrame and QuestFrame:IsShown()) then
                steps = 0   -- the visit is over
            end
        end)
    end
end)
