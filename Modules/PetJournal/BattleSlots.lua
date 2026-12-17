local _, addon                   = ...

addon.PetJournalModules          = addon.PetJournalModules or {}

local RAID_MARKER_TEXTURE_FORMAT = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_%d"
local RANDOM_PET_ICON            = "Interface\\Icons\\INV_Misc_Dice_02"
local LEVELING_PET_ICON          = "Interface\\AddOns\\PetMatch\\Media\\levelingicon"
local PendingSlotOverlays        = {}
local BattleSlotTagOverlays      = {}
local BattleSlotBreedLabels      = {}
local TeamSetupSlotIndicators    = {}

local function GetBattleSlotBreedLabel(slotIndex)
  local existing = BattleSlotBreedLabels[slotIndex]

  if existing then
    return existing
  end

  local slotFrame =
      _G["PetMatchLoadoutPet"
      .. tostring(slotIndex)]

  if not slotFrame then
    return nil
  end

  local label =
      slotFrame:CreateFontString(
        nil,
        "OVERLAY",
        "GameFontHighlight"
      )

  label:SetPoint(
    "TOP",
    slotFrame.icon or slotFrame.Icon or slotFrame,
    "BOTTOM",
    0,
    -4
  )

  label:SetJustifyH("CENTER")
  label:SetText("")
  label:Hide()

  BattleSlotBreedLabels[slotIndex] = label

  return label
end

local function GetPendingSpecialSlotIcon(specialSlot)
  if type(specialSlot) ~= "table" then
    return nil
  end

  if specialSlot.type == "leveling"
      or specialSlot.type == "levelingQueue" then
    return LEVELING_PET_ICON
  end

  if specialSlot.type == "random" then
    local petType =
        tonumber(
          specialSlot.petType
        )
        or 0

    if petType > 0 then
      return addon.Constants.PET_FAMILY_ICONS[petType]
    end

    return RANDOM_PET_ICON
  end

  return nil
end

local function GetTeamSetupSlotIndicator(slotIndex)
  local existing = TeamSetupSlotIndicators[slotIndex]

  if existing then
    return existing
  end

  local slotFrame =
      _G["PetMatchLoadoutPet" .. tostring(slotIndex)]

  if not slotFrame then
    return nil
  end

  local indicator =
      CreateFrame(
        "Frame",
        nil,
        slotFrame
      )

  indicator:SetAllPoints(slotFrame)
  indicator:SetFrameLevel(
    slotFrame:GetFrameLevel() + 5
  )

  indicator.Top =
      indicator:CreateTexture(
        nil,
        "OVERLAY"
      )

  indicator.Top:SetColorTexture(
    0.2,
    0.8,
    1,
    0.9
  )

  indicator.Top:SetPoint(
    "TOPLEFT",
    indicator,
    "TOPLEFT",
    1,
    -2
  )

  indicator.Top:SetPoint(
    "TOPRIGHT",
    indicator,
    "TOPRIGHT",
    -1,
    -2
  )

  indicator.Top:SetHeight(2)

  indicator.Bottom =
      indicator:CreateTexture(
        nil,
        "OVERLAY"
      )

  indicator.Bottom:SetColorTexture(
    0.2,
    0.8,
    1,
    0.9
  )

  indicator.Bottom:SetPoint(
    "BOTTOMLEFT",
    indicator,
    "BOTTOMLEFT",
    1,
    2
  )

  indicator.Bottom:SetPoint(
    "BOTTOMRIGHT",
    indicator,
    "BOTTOMRIGHT",
    -1,
    2
  )

  indicator.Bottom:SetHeight(2)

  indicator.Left =
      indicator:CreateTexture(
        nil,
        "OVERLAY"
      )

  indicator.Left:SetColorTexture(
    0.2,
    0.8,
    1,
    0.9
  )

  indicator.Left:SetPoint(
    "TOPLEFT",
    indicator,
    "TOPLEFT",
    1,
    -1
  )

  indicator.Left:SetPoint(
    "BOTTOMLEFT",
    indicator,
    "BOTTOMLEFT",
    1,
    1
  )

  indicator.Left:SetWidth(2)

  indicator.Right =
      indicator:CreateTexture(
        nil,
        "OVERLAY"
      )

  indicator.Right:SetColorTexture(
    0.2,
    0.8,
    1,
    0.9
  )

  indicator.Right:SetPoint(
    "TOPRIGHT",
    indicator,
    "TOPRIGHT",
    -1,
    -1
  )

  indicator.Right:SetPoint(
    "BOTTOMRIGHT",
    indicator,
    "BOTTOMRIGHT",
    -1,
    1
  )

  indicator.Right:SetWidth(2)

  indicator:EnableMouse(false)
  indicator:Hide()

  TeamSetupSlotIndicators[slotIndex] = indicator

  return indicator
end

local function RefreshTeamSetupSlotVisual(slotIndex)
  local teamSetup = addon.Services.TeamSetup
  local indicator = GetTeamSetupSlotIndicator(slotIndex)

  if not indicator then
    return
  end

  local active = teamSetup and teamSetup:IsActive()
  indicator:SetShown(active == true)
end

local function RefreshAllTeamSetupSlotVisuals()
  for slotIndex = 1, 3 do
    RefreshTeamSetupSlotVisual(slotIndex)
  end
end

local function GetPendingSlotOverlay(slotIndex)
  local existing = PendingSlotOverlays[slotIndex]

  if existing then
    return existing
  end

  local slotFrame =
      _G[
      "PetMatchLoadoutPet"
      .. tostring(slotIndex)
      ]

  if not slotFrame then
    return nil
  end

  local overlay =
      CreateFrame(
        "Frame",
        nil,
        slotFrame
      )

  overlay:SetSize(
    20,
    20
  )

  overlay:SetPoint(
    "TOPRIGHT",
    slotFrame,
    "TOPRIGHT",
    -4,
    -4
  )

  --------------------------------------------------
  -- Hide the normal pet behind the special icon
  --------------------------------------------------
  overlay.Background =
      overlay:CreateTexture(
        nil,
        "BACKGROUND"
      )

  overlay.Background:SetAllPoints()
  overlay.Background:SetColorTexture(
    0.03,
    0.03,
    0.03,
    0.75
  )

  --------------------------------------------------
  -- Special-slot icon
  --------------------------------------------------
  overlay.Icon =
      overlay:CreateTexture(
        nil,
        "ARTWORK"
      )

  overlay.Icon:SetPoint(
    "TOPLEFT",
    overlay,
    "TOPLEFT",
    2,
    -2
  )

  overlay.Icon:SetPoint(
    "BOTTOMRIGHT",
    overlay,
    "BOTTOMRIGHT",
    -2,
    2
  )

  overlay.Icon:SetTexCoord(
    0.08,
    0.92,
    0.08,
    0.92
  )

  overlay:Hide()

  PendingSlotOverlays[slotIndex] = overlay

  return overlay
end

local function GetBattleSlotTagOverlay(slotIndex)
  local existing = BattleSlotTagOverlays[slotIndex]

  if existing then
    return existing
  end

  local slotFrame = _G["PetMatchLoadoutPet" .. tostring(slotIndex)]

  if not slotFrame then
    return nil
  end

  local overlay =
      CreateFrame(
        "Frame",
        nil,
        slotFrame
      )

  overlay:SetSize(
    18,
    18
  )

  overlay:SetFrameLevel(
    slotFrame:GetFrameLevel()
    + 10
  )

  overlay.Icon = overlay:CreateTexture(
    nil,
    "OVERLAY"
  )

  overlay.Icon:SetAllPoints()

  overlay.Icon:SetTexCoord(
    0,
    1,
    0,
    1
  )

  overlay:Hide()

  BattleSlotTagOverlays[slotIndex] = overlay

  return overlay
end

local function LayoutBattleSlotBadges(slotIndex)
  local slotFrame = _G["PetMatchLoadoutPet" .. tostring(slotIndex)]

  if not slotFrame then
    return
  end

  local specialOverlay = PendingSlotOverlays[slotIndex]
  local tagOverlay = BattleSlotTagOverlays[slotIndex]
  -- local hasSpecial = specialOverlay and specialOverlay:IsShown()
  local hasTag = tagOverlay and tagOverlay:IsShown()

  if tagOverlay then
    tagOverlay:ClearAllPoints()

    tagOverlay:SetPoint(
      "TOPRIGHT",
      slotFrame,
      "TOPRIGHT",
      -4,
      -4
    )
  end

  if specialOverlay then
    specialOverlay:ClearAllPoints()

    if hasTag then
      specialOverlay:SetPoint(
        "RIGHT",
        tagOverlay,
        "LEFT",
        -2,
        0
      )
    else
      specialOverlay:SetPoint(
        "TOPRIGHT",
        slotFrame,
        "TOPRIGHT",
        -4,
        -4
      )
    end
  end
end

local function RefreshPendingBattleSlotVisual(slotIndex)
  local teamSetup = addon.Services.TeamSetup

  if not teamSetup then
    return
  end

  local overlay = GetPendingSlotOverlay(slotIndex)

  if not overlay then
    return
  end

  local specialSlot = teamSetup:GetSlot(slotIndex)

  if type(specialSlot) ~= "table" then
    overlay:Hide()
    LayoutBattleSlotBadges(slotIndex)

    return
  end

  local icon = GetPendingSpecialSlotIcon(specialSlot)

  if not icon then
    overlay:Hide()
    LayoutBattleSlotBadges(slotIndex)

    return
  end

  overlay.Icon:SetTexture(icon)
  overlay:Show()

  LayoutBattleSlotBadges(slotIndex)
end

local function RefreshAllPendingBattleSlotVisuals()
  for slotIndex = 1, 3 do
    RefreshPendingBattleSlotVisual(slotIndex)
  end
end

local function BuildRandomSpecialSlot(petType)
  petType = tonumber(petType) or 0

  return {
    type = "random",
    petType = petType,
    rawPetTag =
        "ZR"
        .. tostring(
          petType
        ),
  }
end

local function GetRaidMarkerTexture(tagID)
  tagID = tonumber(tagID)

  if not tagID or tagID < 1 or tagID > 8 then
    return nil
  end

  return string.format(
    RAID_MARKER_TEXTURE_FORMAT,
    tagID
  )
end

local function RefreshBattleSlotTagVisual(slotIndex)
  local overlay = GetBattleSlotTagOverlay(slotIndex)

  if not overlay then
    return
  end

  local battleSlot = addon.Services.BattleSlot
  local tagService = addon.Services.PetTag

  if not battleSlot or not tagService then
    overlay:Hide()
    return
  end

  local slotInfo = battleSlot:GetSlotLoadout(slotIndex)
  local petGUID = slotInfo and slotInfo.petGUID

  if not petGUID then
    overlay:Hide()
    return
  end

  local definition = tagService:GetTagDefinition(petGUID)

  if not definition then
    overlay:Hide()
    return
  end

  local texture = GetRaidMarkerTexture(definition.id)

  if not texture then
    overlay:Hide()
    return
  end

  overlay.Icon:SetTexture(
    texture
  )

  overlay:Show()
end

local function RefreshAllBattleSlotTagVisuals()
  for slotIndex = 1, 3 do
    RefreshBattleSlotTagVisual(slotIndex)
    LayoutBattleSlotBadges(slotIndex)
  end
end

local function RefreshBattleSlotBreedVisual(slotIndex)
  local label = GetBattleSlotBreedLabel(slotIndex)

  if not label then
    return
  end

  if addon.Settings:GetUI("petListBreedPosition") == "hidden" then
    label:SetText("")
    label:Hide()
    return
  end

  local battleSlot = addon.Services.BattleSlot
  local breedService = addon.Services.Breed

  if not battleSlot or not breedService then
    label:SetText("")
    label:Hide()
    return
  end

  local slotInfo = battleSlot:GetSlotLoadout(slotIndex)
  local petGUID = slotInfo and slotInfo.petGUID

  if not petGUID then
    label:SetText("")
    label:Hide()
    return
  end

  local breed = breedService:GetJournalBreed(petGUID)

  if not breed then
    label:SetText("")
    label:Hide()
    return
  end

  label:SetText(breed)
  label:Show()
end

local function RefreshAllBattleSlotBreedVisuals()
  for slotIndex = 1, 3 do
    RefreshBattleSlotBreedVisual(slotIndex)
  end
end



addon.PetJournalModules.BattleSlots = {
  RefreshAllTeamSetupSlotVisuals = RefreshAllTeamSetupSlotVisuals,
  RefreshPendingBattleSlotVisual = RefreshPendingBattleSlotVisual,
  RefreshAllPendingBattleSlotVisuals = RefreshAllPendingBattleSlotVisuals,
  BuildRandomSpecialSlot = BuildRandomSpecialSlot,
  GetRaidMarkerTexture = GetRaidMarkerTexture,
  RefreshAllBattleSlotTagVisuals = RefreshAllBattleSlotTagVisuals,
  RefreshAllBattleSlotBreedVisuals = RefreshAllBattleSlotBreedVisuals,
}
