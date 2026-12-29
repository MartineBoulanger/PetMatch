local _, addon = ...

addon.Blizzard = addon.Blizzard or {}

local L = addon.L

local Blizzard = {}

local layeringUpdatePending = false

Blizzard.Hooked = false

local function UpdateLoadoutTitle(team)
  local titleText = _G.PetJournalLoadoutBorderSlotHeaderText

  if not titleText then
    return
  end

  local title = BATTLE_PET_SLOTS or L["SLOT_DEFAULT_NAME"]

  if team and type(team.name) == "string" and team.name ~= "" then
    title = team.name
  end

  titleText:SetText(title)
end

local function GetPetButtonTooltipValue(control)
  if type(control.petID) == "string" and control.petID ~= "" then
    return "petGUID", control.petID
  end

  local speciesID = tonumber(control.speciesID)

  if speciesID then
    return "speciesID", speciesID
  end

  return nil
end

local function GetSearchAbilityHighlights(control)
  if not PetJournal or not PetJournal.searchBox then
    return nil
  end

  local filterExtension = addon.PetJournalFilterExtension

  local searchText = filterExtension
      and filterExtension:GetSearchText() or ""

  searchText = string.lower(tostring(searchText))
  searchText = searchText:match("^%s*(.-)%s*$") or ""

  if searchText == "" then
    return nil
  end

  --------------------------------------------------
  -- Determine species
  --------------------------------------------------
  local speciesID = tonumber(control.speciesID)

  if not speciesID and type(control.petID) == "string" and control.petID ~= "" then
    speciesID = select(1, C_PetJournal.GetPetInfoByPetID(control.petID))
  end

  speciesID = tonumber(speciesID)

  if not speciesID then
    return nil
  end

  --------------------------------------------------
  -- Get all six abilities
  --------------------------------------------------
  local abilityIDs = {}
  local abilityLevels = {}

  C_PetJournal.GetPetAbilityList(
    speciesID,
    abilityIDs,
    abilityLevels
  )

  local matches = nil
  local abilitySearch = addon.AbilitySearch

  for _, abilityID in ipairs(abilityIDs) do
    if abilitySearch:Matches(abilityID, searchText) then
      matches = matches or {}
      matches[tonumber(abilityID)] = true
    end
  end

  return matches
end

local function UpdatePetMatchLayering()
  local panels = addon.UI and addon.UI.Views
      and addon.UI.Views.Panels

  if panels
      and type(panels.UpdateLayering) == "function" then
    panels:UpdateLayering()
  end
end

local function SchedulePetMatchLayering()
  if InCombatLockdown() then
    return
  end

  if not PetJournal or not PetJournal:IsVisible() then
    return
  end

  if layeringUpdatePending then
    return
  end

  layeringUpdatePending = true

  C_Timer.After(0, function()
    layeringUpdatePending = false

    if InCombatLockdown() then
      return
    end

    if not PetJournal or not PetJournal:IsVisible() then
      return
    end

    UpdatePetMatchLayering()
  end)
end

local function AutoOpenPvENotes()
  local enabled =
      addon.Settings:Get("autoOpenNotesOnPvEBattle")

  if not enabled then
    return
  end

  --------------------------------------------------
  -- Only PvE battles
  --------------------------------------------------
  if C_PetBattles.IsPlayerNPC(
        Enum.BattlePetOwner.Enemy) ~= true then
    return
  end

  local teamService = addon.Services.Team

  if not teamService then
    return
  end

  local team = teamService:GetLoadedTeam()

  if not team then
    return
  end

  local notes =
      addon.Utils:Trim(team.notes or "")

  if notes == "" then
    return
  end

  if not addon.UI or not addon.UI.Dialogs
      or not addon.UI.Dialogs.TeamNotesDialog then
    return
  end

  addon.UI.Dialogs.TeamNotesDialog:Show(team)
end

local function AutoOpenPetJournalAfterBattle()
  local enabled =
      addon.Settings:Get("autoOpenPetJournalAfterBattle")

  if enabled == false then
    return
  end

  C_Timer.After(
    0.5,
    function()
      ----------------------------------------------
      -- Ensure Blizzard Collections is loaded
      ----------------------------------------------
      if not C_AddOns.IsAddOnLoaded("Blizzard_Collections") then
        local loaded = C_AddOns.LoadAddOn("Blizzard_Collections")

        if not loaded then
          return
        end
      end

      ----------------------------------------------
      -- Open Pet Journal
      ----------------------------------------------
      if not CollectionsJournal or not PetJournal then
        return
      end

      ShowUIPanel(CollectionsJournal)

      if CollectionsJournal_SetTab then
        CollectionsJournal_SetTab(CollectionsJournal, 2)
      end
    end
  )
end

local function InitializePetCollectionButton()
  local petCount = PetJournal and PetJournal.PetCount

  if not petCount then
    return
  end

  if petCount.PetMatchInitialized then
    return
  end

  petCount.PetMatchInitialized = true

  petCount:EnableMouse(true)

  petCount:SetScript(
    "OnMouseUp",
    function(_, button)
      if button ~= "LeftButton" then
        return
      end

      local dialog = addon.UI and addon.UI.Dialogs
          and addon.UI.Dialogs.PetCollectionDialog

      if not dialog then
        return
      end

      dialog:Show()
    end
  )

  petCount:HookScript(
    "OnEnter",
    function()
      if petCount.Label then
        petCount.Label:SetTextColor(
          1,
          0.82,
          0
        )
      end

      GameTooltip:SetOwner(
        petCount,
        "ANCHOR_RIGHT"
      )

      GameTooltip:SetText(
        L["PET_COLLECTION_TITLE"]
      )

      GameTooltip:AddLine(
        L["PET_COLLECTION_TOOLTIP"],
        1,
        1,
        1,
        true
      )

      GameTooltip:Show()
    end
  )

  petCount:HookScript(
    "OnLeave",
    function()
      if petCount.Label then
        petCount.Label:SetTextColor(
          1,
          1,
          1
        )
      end

      GameTooltip:Hide()
    end
  )
end

local function LayoutPetCardXP(card)
  local xpBar = card.xpBar

  if not xpBar then
    return
  end

  xpBar:ClearAllPoints()
  xpBar:SetPoint("BOTTOM", card, "BOTTOM", 0, 22)

  local quality = card.QualityFrame

  if not quality or xpBar.PetMatchQualityHooked then
    return
  end

  local point, relative, relativePoint, x, y = quality:GetPoint(1)

  if not point then
    return
  end

  -- Always offset from the original anchor, including after repeated pet swaps.
  local function UpdateQualityPosition()
    quality:ClearAllPoints()
    quality:SetPoint(point, relative, relativePoint, x, y + (xpBar:IsShown() and 5 or 0))
  end

  xpBar.PetMatchQualityHooked = true

  xpBar:HookScript("OnShow", UpdateQualityPosition)
  xpBar:HookScript("OnHide", UpdateQualityPosition)

  UpdateQualityPosition()
end

local function ApplyCompactPetCardLayout()
  if not PetJournalPetCard
      or not PetJournalPetCardInset
      or not PetJournalPetCardBG
      or not PetJournalPetCardPetInfo
      or not PetJournalPetCardHealthFrame
      or not PetJournalPetCardTypeInfo
      or not PetJournalPetCardAbilitiesBG1
      or not PetJournalPetCard.modelScene then
    return
  end

  PetJournalPetCardInset:SetHeight(150)
  PetJournalPetCardBG:SetHeight(146)

  LayoutPetCardXP(PetJournalPetCard)

  PetJournalPetCardHealthFrame:ClearAllPoints()
  PetJournalPetCardHealthFrame:SetPoint(
    "TOPLEFT",
    PetJournalPetCardPetInfo,
    "BOTTOMLEFT",
    6,
    -7
  )

  PetJournalPetCard.modelScene:ClearAllPoints()
  PetJournalPetCard.modelScene:SetPoint(
    "TOPLEFT",
    PetJournalPetCard,
    "TOPLEFT",
    55,
    -7
  )

  PetJournalPetCardAbilitiesBG1:ClearAllPoints()
  PetJournalPetCardAbilitiesBG1:SetPoint(
    "TOPRIGHT",
    PetJournalPetCard,
    "TOPRIGHT",
    -119,
    -37
  )

  PetJournalPetCardTypeInfo:ClearAllPoints()
  PetJournalPetCardTypeInfo:SetPoint(
    "TOPRIGHT",
    PetJournalPetCard,
    "TOPRIGHT",
    -12,
    -7
  )
end

local function UpdatePetLoadoutRarityColors()
  for slot = 1, 3 do
    local petGUID = C_PetJournal.GetPetLoadOutInfo(slot)

    local slotFrame = _G["PetMatchLoadoutPet" .. slot]

    if slotFrame and slotFrame.name then
      local color = nil

      if petGUID then
        local _, _, _, _, quality = C_PetJournal.GetPetStats(petGUID)
        color = addon.Constants.PET_RARITY_COLORS[quality]
      end

      if color then
        slotFrame.name:SetTextColor(
          color.r,
          color.g,
          color.b
        )
      else
        slotFrame.name:SetTextColor(1, 0.82, 0)
      end
    end
  end
end

local function ShowPetJournalLoadout()
  if not PetJournal or not PetJournal:IsShown() then
    return
  end

  local frames = {
    PetJournalLoadout,
    PetJournalLoadoutBorder,
    PetJournalFindBattle,
  }

  for _, frame in ipairs(frames) do
    if frame and not frame:IsShown() then
      frame:Show()
    end
  end
end

local function InitializeLoadoutVisibility()
  local restoring = false

  local function RestoreLoadout()
    if restoring then
      return
    end

    if not PetJournal or not PetJournal:IsShown() then
      return
    end

    restoring = true
    ShowPetJournalLoadout()
    restoring = false
  end

  local frames = {
    PetJournalLoadout,
    PetJournalLoadoutBorder,
    PetJournalFindBattle,
  }

  for _, frame in ipairs(frames) do
    if frame then
      frame:HookScript("OnHide", RestoreLoadout)
    end
  end
end

function Blizzard:UpdateLoadoutTitle(team)
  UpdateLoadoutTitle(team)
end

function Blizzard:Initialize()
  if self.Hooked then
    return
  end

  if not PetJournal then
    return
  end

  self.Hooked = true
  addon.PetJournalModules.Independent:Ensure()

  local teamSetupPanel = addon.UI and addon.UI.Views
      and addon.UI.Views.TeamSetupPanel

  if teamSetupPanel then
    teamSetupPanel:Initialize()
  end

  local unloadTeamButton = addon.UI and addon.UI.Actions
      and addon.UI.Actions.UnloadTeamButton

  if unloadTeamButton then
    unloadTeamButton:Show()
  end

  PetJournal:HookScript(
    "OnShow",
    function()
      addon.UI.Host:Update()
      ApplyCompactPetCardLayout()
      local team = addon.Services.Team and addon.Services.Team:GetLoadedTeam()
      UpdateLoadoutTitle(team)
      UpdatePetLoadoutRarityColors()
    end
  )

  PetJournal:HookScript(
    "OnHide",
    function()
      addon.UI.Host:Update()
    end
  )

  InitializeLoadoutVisibility()
  InitializePetCollectionButton()
  ApplyCompactPetCardLayout()

  --------------------------------------------------
  -- Blizzard panel changes
  --------------------------------------------------
  hooksecurefunc(
    "ShowUIPanel",
    function()
      SchedulePetMatchLayering()
    end
  )

  hooksecurefunc(
    "HideUIPanel",
    function()
      SchedulePetMatchLayering()
    end
  )

  hooksecurefunc(
    "UpdateUIPanelPositions",
    function()
      SchedulePetMatchLayering()
    end
  )

  hooksecurefunc(
    "PetJournal_UpdatePetLoadOut",
    UpdatePetLoadoutRarityColors
  )

  addon.EventBus:Register(
    addon.Events.TEAM_LOADED,
    function(team)
      UpdateLoadoutTitle(team)
    end
  )

  addon.EventBus:Register(
    addon.Events.TEAM_DELETED,
    function(team, wasActive)
      if wasActive then
        UpdateLoadoutTitle(nil)
      end

      local card = addon.UI.Components.TargetTeamCard

      if card and card.SavedTeam == team then
        card:Clear()
      end
    end
  )

  addon.EventBus:Register(
    addon.Events.PROFILE_CHANGED,
    function()
      local team = addon.Services.Team:GetLoadedTeam()
      UpdateLoadoutTitle(team)
    end
  )

  addon.PetJournalModules.Independent.AttachTooltip = function(_, button)
    addon.UI.Components.PetTooltip:Attach(
      button,
      GetPetButtonTooltipValue,
      "ANCHOR_RIGHT",
      button.slotIndex and "battleSlots" or "petList",
      GetSearchAbilityHighlights
    )
  end

  if addon.Services.PetBattleTarget then
    addon.Services.PetBattleTarget:Initialize()
  end

  if addon.Services.PetJournal then
    addon.Services.PetJournal:Initialize()
  end

  if addon.Services.LevellingQueue then
    addon.Services.LevellingQueue:Initialize()
  end

  if addon.Services.TeamSetup then
    addon.Services.TeamSetup:Initialize()
  end

  if addon.Services.LoadoutMonitor then
    addon.Services.LoadoutMonitor:Initialize()
  end

  local teamService = addon.Services.Team
  local activeTeam = teamService and teamService:GetActive()
  UpdateLoadoutTitle(activeTeam)
end

function Blizzard:IsCollectionsLoaded()
  if C_AddOns and type(C_AddOns.IsAddOnLoaded)
      == "function" then
    return C_AddOns.IsAddOnLoaded(
      "Blizzard_Collections"
    )
  end

  if type(IsAddOnLoaded) == "function" then
    return IsAddOnLoaded(
      "Blizzard_Collections"
    )
  end

  return PetJournal ~= nil
end

--------------------------------------------------
-- Pet Battle
--------------------------------------------------
local petBattleFrame = CreateFrame("Frame")
petBattleFrame:RegisterEvent("PET_BATTLE_OPENING_START")
petBattleFrame:RegisterEvent("PET_BATTLE_FINAL_ROUND")
petBattleFrame:RegisterEvent("PET_BATTLE_CLOSE")
petBattleFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
petBattleFrame:SetScript(
  "OnEvent",
  function(_, event, ...)
    if event == "PET_BATTLE_OPENING_START" then
      addon.Services.TeamStatistics:StartBattle()
      AutoOpenPvENotes()
    elseif event == "PET_BATTLE_FINAL_ROUND" then
      addon.Services.TeamStatistics:SetBattleResult(...)
    elseif event == "PET_BATTLE_CLOSE" then
      addon.Services.TeamStatistics:EndBattle()
      addon.Services.BattleSlot:ScheduleLevellingReplacement(0.1)

      AutoOpenPetJournalAfterBattle()
    elseif event == "PLAYER_REGEN_ENABLED" then
      addon.Services.BattleSlot:ScheduleLevellingReplacement()
    end
  end
)

--------------------------------------------------
-- Target changes
--------------------------------------------------
local targetFrame = CreateFrame("Frame")
targetFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
targetFrame:SetScript(
  "OnEvent",
  function(_, event)
    if event ~= "PLAYER_TARGET_CHANGED" then
      return
    end

    local targetService = addon.Services.TargetTeam

    if not targetService then
      return
    end

    local targetTeamCard = addon.UI and addon.UI.Components.TargetTeamCard
    local result = targetService:ResolveCurrentTarget()

    --------------------------------------------------
    -- No valid target
    --------------------------------------------------
    if not result.npcID then
      if targetTeamCard then
        targetTeamCard:ClearSuggestedTarget()
      end

      return
    end

    --------------------------------------------------
    -- No saved team
    --
    -- TargetTeamCard may show a suggested team.
    --------------------------------------------------
    if result.type == "none" then
      if targetTeamCard then
        targetTeamCard:HandleTargetChanged(result)
      end

      return
    end

    --------------------------------------------------
    -- Saved team exists
    --
    -- Suggested mode must no longer be shown.
    --------------------------------------------------
    if targetTeamCard then
      targetTeamCard:ClearSuggestedTarget()
    end

    --------------------------------------------------
    -- From here on, only the existing saved-team
    -- loading feature applies.
    --------------------------------------------------
    local mode =
        addon.Settings:Get("targetTeamLoadMode") or "off"

    if mode == "off" then
      local loadButton = addon.UI and addon.UI.Actions
          and addon.UI.Actions.TargetTeamLoadButton

      if loadButton then
        loadButton:Hide()
      end

      return
    end

    targetService:HandleResolvedTarget(result)
  end
)

--------------------------------------------------
-- Combat
--------------------------------------------------
local combatFrame = CreateFrame("Frame")
combatFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
combatFrame:SetScript(
  "OnEvent",
  function(_, event)
    if event ~= "PLAYER_REGEN_DISABLED" then
      return
    end

    if PetJournal and PetJournal:IsShown() then
      HideUIPanel(CollectionsJournal)
    end
  end
)

--------------------------------------------------
-- Addon loading
--------------------------------------------------
local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript(
  "OnEvent",
  function(_, event, name)
    if event == "ADDON_LOADED"
        and name == "Blizzard_Collections" then
      Blizzard:Initialize()
    end
  end
)

addon.Blizzard = Blizzard
