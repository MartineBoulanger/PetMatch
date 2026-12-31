local _, addon                           = ...

local L                                  = addon.L
local PetList                            = {}

PetList.Hooked                           = false
PetList.TagMenuInstalled                 = false
PetList.LoaderFrame                      = nil

local BREED_LABEL_RIGHT_OFFSET           = -8
local NAME_RIGHT_SPACING                 = 8
local STATUS_ICON_SIZE                   = 12
local STATUS_ICON_SPACING                = 3
local STATUS_BREED_SPACING               = 3
local COMPACT_NAME_SPACING               = 4

local TEAM_ICON_TEXTURE                  = "Interface\\Icons\\Tracking_WildPet"
local LEVELING_ICON_TEXTURE              = "Interface\\Addons\\PetMatch\\Media\\levelingarrow"

local RefreshAllTeamSetupSlotVisuals     =
    addon.PetJournalModules.BattleSlots.RefreshAllTeamSetupSlotVisuals
local RefreshPendingBattleSlotVisual     =
    addon.PetJournalModules.BattleSlots.RefreshPendingBattleSlotVisual
local RefreshAllPendingBattleSlotVisuals =
    addon.PetJournalModules.BattleSlots.RefreshAllPendingBattleSlotVisuals
local BuildRandomSpecialSlot             = addon.PetJournalModules.BattleSlots.BuildRandomSpecialSlot
local GetRaidMarkerTexture               = addon.PetJournalModules.BattleSlots.GetRaidMarkerTexture
local RefreshAllBattleSlotTagVisuals     =
    addon.PetJournalModules.BattleSlots.RefreshAllBattleSlotTagVisuals
local RefreshAllBattleSlotBreedVisuals   =
    addon.PetJournalModules.BattleSlots.RefreshAllBattleSlotBreedVisuals

local function IsBreedVisible()
  return addon.Settings:GetUI("petListBreedPosition") ~= "hidden"
end

local function GetBreedPosition()
  return addon.Settings:GetUI("petListBreedPosition") or "right"
end

local function UsesRightSideBreed()
  return IsBreedVisible() and GetBreedPosition() == "right"
end

local UsesCompactRows = addon.PetJournalModules.Layout.UsesCompactRows
local GetPetJournalScrollBox = addon.PetJournalModules.Layout.GetPetJournalScrollBox
local MovePetJournalScrollBoxUp = addon.PetJournalModules.Layout.MovePetJournalScrollBoxUp
local GetPetIcon = addon.PetJournalModules.Layout.GetPetIcon
local GetPetLevelBackground = addon.PetJournalModules.Layout.GetPetLevelBackground
local SaveNameAnchors = addon.PetJournalModules.Layout.SaveNameAnchors
local RestoreNameAnchors = addon.PetJournalModules.Layout.RestoreNameAnchors
local ApplyRowLayout = addon.PetJournalModules.Layout.ApplyRowLayout
local ApplyScrollBoxRowExtent = addon.PetJournalModules.Layout.ApplyScrollBoxRowExtent

local function GetPetGUID(elementData)
  return type(elementData) == "table" and elementData.petID or nil
end

local function GetOwnerPetGUID(owner)
  if not owner then
    return nil
  end

  if owner.petID then
    return owner.petID
  end

  local parent =
      owner.GetParent
      and owner:GetParent()

  if parent and parent.petID then
    return parent.petID
  end

  return nil
end

local function GetOwnerSpeciesID(owner)
  if not owner then
    return nil
  end

  if owner.speciesID then
    return tonumber(owner.speciesID)
  end

  local parent =
      owner.GetParent and owner:GetParent()

  if parent and parent.speciesID then
    return tonumber(parent.speciesID)
  end

  return nil
end

local RefreshPetJournal = addon.PetJournalModules.RefreshManager.RefreshPetJournal

local function CreateBreedLabel(button)
  if button.PetMatchBreedLabel then
    return button.PetMatchBreedLabel
  end

  local label =
      button:CreateFontString(
        nil,
        "OVERLAY",
        "GameFontHighlightSmall"
      )

  label:SetJustifyH("RIGHT")
  label:SetWordWrap(false)
  label:SetNonSpaceWrap(false)
  label:SetMaxLines(1)
  label:SetText("")
  label:Hide()

  button.PetMatchBreedLabel =
      label

  return label
end

local function UpdateBreedLabelSize(breedLabel)
  if not breedLabel then
    return
  end

  breedLabel:SetWidth(0)
  breedLabel:SetWordWrap(false)
  breedLabel:SetNonSpaceWrap(false)
  breedLabel:SetMaxLines(1)

  local width =
      math.ceil(
        breedLabel:GetUnboundedStringWidth()
        or breedLabel:GetStringWidth()
        or 0
      )

  local height =
      math.ceil(
        breedLabel:GetStringHeight()
        or 0
      )

  breedLabel:SetSize(
    math.max(width + 4, 1),
    math.max(height, 1)
  )
end

local function CreateStatusIcon(button, key, tooltip)
  button.PetMatchStatusIcons =
      button.PetMatchStatusIcons or {}

  if button.PetMatchStatusIcons[key] then
    return button.PetMatchStatusIcons[key]
  end

  local frame =
      CreateFrame(
        "Frame",
        nil,
        button
      )

  frame:SetSize(
    STATUS_ICON_SIZE,
    STATUS_ICON_SIZE
  )

  frame:EnableMouse(true)

  frame.Texture =
      frame:CreateTexture(
        nil,
        "OVERLAY"
      )

  frame.Texture:SetAllPoints()
  frame.Texture:SetTexCoord(
    0.08,
    0.92,
    0.08,
    0.92
  )

  frame.TooltipText = tooltip

  frame:SetScript(
    "OnEnter",
    function(self)
      if not self.TooltipText then
        return
      end

      GameTooltip:SetOwner(
        self,
        "ANCHOR_RIGHT"
      )

      GameTooltip:SetText(
        self.TooltipText,
        1,
        1,
        1
      )

      GameTooltip:Show()
    end
  )

  frame:SetScript(
    "OnLeave",
    function()
      GameTooltip:Hide()
    end
  )

  frame:Hide()

  button.PetMatchStatusIcons[key] =
      frame

  return frame
end

local function GetTeamIcon(button)
  local icon =
      CreateStatusIcon(
        button,
        "team",
        L["USED_IN_TEAM"]
      )

  icon.Texture:SetTexture(
    TEAM_ICON_TEXTURE
  )

  icon.Texture:SetTexCoord(
    0.08,
    0.92,
    0.08,
    0.92
  )

  return icon
end

local function GetTagIcon(button)
  local icon =
      CreateStatusIcon(
        button,
        "tag",
        nil
      )

  icon.Texture:SetTexCoord(
    0,
    1,
    0,
    1
  )

  return icon
end

local function GetLevelingIcon(button)
  local icon =
      CreateStatusIcon(
        button,
        "leveling",
        L["IN_LEVELLING_QUEUE"]
      )

  icon.Texture:SetTexture(
    LEVELING_ICON_TEXTURE
  )

  icon.Texture:SetTexCoord(
    0,
    1,
    0,
    1
  )

  return icon
end

local function ClearStatusIcons(button)
  if not button.PetMatchStatusIcons then
    return
  end

  for _, icon in pairs(
    button.PetMatchStatusIcons
  ) do
    icon:ClearAllPoints()
    icon:Hide()
  end
end

local function ClearBreedLabel(button)
  if button.PetMatchBreedLabel then
    button.PetMatchBreedLabel:SetText("")
    button.PetMatchBreedLabel:ClearAllPoints()
    button.PetMatchBreedLabel:Hide()
  end
end

local function ClearPetMatchDisplay(button)
  ClearBreedLabel(button)
  ClearStatusIcons(button)
  if button.PetMatchIndependentListRow then ApplyRowLayout(button) else RestoreNameAnchors(button) end
end

local function UpdateTeamIcon(button, petGUID)
  local icon = GetTeamIcon(button)

  local teamService =
      addon.Services
      and addon.Services.Team

  local isInTeam =
      teamService
      and type(
        teamService.IsPetInAnyTeam
      ) == "function"
      and teamService:IsPetInAnyTeam(
        petGUID
      )

  icon:SetShown(
    isInTeam == true
  )

  return isInTeam == true
      and icon
      or nil
end

local function UpdateTagIcon(button, petGUID)
  local icon = GetTagIcon(button)

  local tagService =
      addon.Services
      and addon.Services.PetTag

  local definition =
      tagService
      and tagService:GetTagDefinition(
        petGUID
      )

  if not definition then
    icon.Texture:SetTexture(nil)
    icon.TooltipText = nil
    icon:Hide()

    return nil
  end

  local texture =
      GetRaidMarkerTexture(
        definition.id
      )

  if not texture then
    icon.Texture:SetTexture(nil)
    icon.TooltipText = nil
    icon:Hide()

    return nil
  end

  icon.Texture:SetTexture(
    texture
  )

  icon.Texture:SetTexCoord(
    0,
    1,
    0,
    1
  )

  icon.TooltipText =
      string.format(
        "Pet tag: %s",
        definition.name
        or L["UNKNOWN"]
      )

  icon:Show()

  return icon
end

local function UpdateLevelingIcon(button, petGUID)
  local icon = GetLevelingIcon(button)
  local queueService = addon.Services and addon.Services.LevellingQueue
  local petService = addon.Services and addon.Services.PetJournal

  if not queueService or not petService or not petGUID then
    icon:Hide()
    return nil
  end

  local pet = petService:GetPet(petGUID)

  if not pet then
    icon:Hide()
    return nil
  end

  local level = tonumber(pet.level)

  local showIcon =
      level ~= nil
      and level < 25
      and queueService:Contains(
        petGUID
      )

  icon:SetShown(
    showIcon == true
  )

  return showIcon and icon or nil
end

local function GetFavoriteIcon(button)
  if not button then
    return nil
  end

  local dragButton = button.dragButton

  if not dragButton then
    return nil
  end

  return dragButton.favorite
      or dragButton.Favorite
      or dragButton.favoriteIcon
      or dragButton.FavoriteIcon
end

local function PositionFavoriteIcon(button)
  local favoriteIcon = GetFavoriteIcon(button)

  if not favoriteIcon then
    return
  end

  local icon = GetPetIcon(button)
  favoriteIcon:ClearAllPoints()

  if not icon then
    return
  end

  if not UsesCompactRows() then
    favoriteIcon:SetPoint(
      "TOPLEFT",
      icon,
      "TOPLEFT",
      -5,
      8
    )
  else
    favoriteIcon:SetPoint(
      "TOPLEFT",
      icon,
      "TOPLEFT",
      -12,
      4
    )
  end
end

local function ApplyNameRightAnchor(button, rightRegion)
  if not button.name then
    return
  end

  if button.PetMatchIndependentListRow then
    ApplyRowLayout(button)
    if rightRegion then
      local point, relative, relativePoint, x, y = button.name:GetPoint(1)
      button.name:ClearAllPoints()
      button.name:SetPoint(point, relative, relativePoint, x, y)
      button.name:SetPoint("RIGHT", rightRegion, "LEFT", -NAME_RIGHT_SPACING, y)
    end
    return
  end
  SaveNameAnchors(button)

  button.name:ClearAllPoints()

  if UsesCompactRows() then
    local levelBackground = GetPetLevelBackground(button)
    local icon = GetPetIcon(button)
    local leftRegion = levelBackground or icon

    if leftRegion then
      button.name:SetPoint(
        "LEFT",
        leftRegion,
        "RIGHT",
        COMPACT_NAME_SPACING,
        0
      )
    else
      button.name:SetPoint(
        "LEFT",
        button,
        "LEFT",
        2,
        0
      )
    end

    button.name:SetPoint(
      "TOP",
      button,
      "TOP",
      0,
      0
    )

    button.name:SetPoint(
      "BOTTOM",
      button,
      "BOTTOM",
      0,
      0
    )
  else
    local anchors = button.PetMatchOriginalNameAnchors
    local firstAnchor = anchors and anchors[1]

    if firstAnchor then
      button.name:SetPoint(
        firstAnchor[1],
        firstAnchor[2],
        firstAnchor[3],
        firstAnchor[4],
        firstAnchor[5]
      )
    end
  end

  if rightRegion then
    button.name:SetPoint(
      "RIGHT",
      rightRegion,
      "LEFT",
      -NAME_RIGHT_SPACING,
      0
    )
  end

  button.name:SetJustifyH("LEFT")
  button.name:SetJustifyV("MIDDLE")
end

local function UpdateNewLabel(button)
  local label = button.PetMatchNew

  if not button.PetMatchShowGift then
    if label then
      label:Hide()
      button.PetMatchNewGlow:Hide()
    end

    return
  end

  if not label then
    -- Match Blizzard_PetCollection.xml, including the localized label.
    label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")

    label:SetDrawLayer("OVERLAY", 2)
    label:SetWordWrap(false)
    label:SetJustifyH("CENTER")
    label:SetText(NEW_CAPS)
    label:SetShadowColor(NEW_FEATURE_SHADOW_COLOR:GetRGBA())

    button.PetMatchNew = label

    local glow = button:CreateTexture(nil, "OVERLAY", nil, 2)

    glow:SetAtlas("collections-newglow")
    glow:SetPoint("TOPLEFT", label, "TOPLEFT", -20, 10)
    glow:SetPoint("BOTTOMRIGHT", label, "BOTTOMRIGHT", 20, -10)

    button.PetMatchNewGlow = glow
  end

  label:ClearAllPoints()
  label:SetPoint("RIGHT", button, "RIGHT", -15, 0)
  label:Show()

  button.PetMatchNewGlow:Show()

  return label
end

local function LayoutRightSide(
    button, breedLabel, tagIcon, levelingIcon, teamIcon
)
  if breedLabel then
    breedLabel:ClearAllPoints()

    breedLabel:SetPoint(
      "RIGHT",
      button,
      "RIGHT",
      BREED_LABEL_RIGHT_OFFSET,
      0
    )
  end

  if tagIcon then
    tagIcon:ClearAllPoints()
  end

  if levelingIcon then
    levelingIcon:ClearAllPoints()
  end

  if teamIcon then
    teamIcon:ClearAllPoints()
  end

  local rightRegion
  local rightPoint
  local rightOffset

  if breedLabel then
    rightRegion = breedLabel
    rightPoint = "LEFT"
    rightOffset = -STATUS_BREED_SPACING
  else
    rightRegion = button
    rightPoint = "RIGHT"
    rightOffset = BREED_LABEL_RIGHT_OFFSET
  end

  if teamIcon then
    teamIcon:SetPoint(
      "RIGHT",
      rightRegion,
      rightPoint,
      rightOffset,
      0
    )

    rightRegion = teamIcon
    rightPoint = "LEFT"
    rightOffset = -STATUS_ICON_SPACING
  end

  if levelingIcon then
    levelingIcon:SetPoint(
      "RIGHT",
      rightRegion,
      rightPoint,
      rightOffset,
      0
    )

    rightRegion = levelingIcon
    rightPoint = "LEFT"
    rightOffset = -STATUS_ICON_SPACING
  end

  if tagIcon then
    tagIcon:SetPoint(
      "RIGHT",
      rightRegion,
      rightPoint,
      rightOffset,
      0
    )

    rightRegion = tagIcon
  end

  local leftMostRegion =
      tagIcon
      or levelingIcon
      or teamIcon
      or breedLabel

  ApplyNameRightAnchor(
    button,
    leftMostRegion
  )
end

local function UpdatePetNameColor(button, petGUID)
  if not button or not button.name
      or not petGUID then
    return
  end

  local _, _, _, _, quality =
      C_PetJournal.GetPetStats(
        petGUID
      )

  local color = addon.Constants.PET_RARITY_COLORS[quality]

  if color then
    button.name:SetTextColor(
      color.r,
      color.g,
      color.b
    )
  else
    button.name:SetTextColor(
      1,
      1,
      1
    )
  end
end

local function InstallLevellingDrag(button)
  if not button
      or button.PetMatchLevellingDragInstalled then
    return
  end

  button.PetMatchLevellingDragInstalled = true

  button:RegisterForDrag(
    "LeftButton"
  )

  button:HookScript(
    "OnDragStart",
    function(control)
      local petGUID = control.petID or control.petGUID

      if not petGUID then
        return
      end

      local queueService = addon.Services.LevellingQueue

      if not queueService then
        return
      end

      --------------------------------------------------
      -- Only allow pets that can actually
      -- enter the queue.
      --------------------------------------------------
      if queueService:Contains(petGUID) then
        return
      end

      local allowed = queueService:CanAdd(petGUID)

      if not allowed then
        return
      end

      addon.UI.Components.LevellingQueueDrag:
          Start(
            petGUID,
            "petJournal"
          )
    end
  )

  button:HookScript(
    "OnDragStop",
    function()
      C_Timer.After(
        0,
        function()
          local drag = addon.UI.Components.LevellingQueueDrag

          if drag and drag:GetSource() == "petJournal" then
            drag:Clear()

            if type(ClearCursor) == "function" then
              ClearCursor()
            end
          end
        end
      )
    end
  )
end

local function InstallUncollectedPetContextMenu(button)
  if not button
      or button.PetMatchUncollectedMenuInstalled then
    return
  end

  button.PetMatchUncollectedMenuInstalled = true

  button:HookScript(
    "OnMouseUp",
    function(self, mouseButton)
      if mouseButton ~= "RightButton" then
        return
      end

      ------------------------------------------------
      -- Owned pets use Blizzard's normal menu
      ------------------------------------------------
      if self.petID then
        return
      end

      ------------------------------------------------
      -- Uncollected pet
      ------------------------------------------------
      local speciesID = tonumber(self.speciesID)

      if not speciesID then
        return
      end

      local hiddenPetService = addon.Services.HiddenPet

      if not hiddenPetService then
        return
      end

      MenuUtil.CreateContextMenu(
        self,
        function(owner, root)
          root:CreateTitle(L["PETMATCH"])

          root:CreateButton(
            L["PET_NOTES"],
            function()
              local dialog = addon.UI.Dialogs.PetNotesDialog

              if not dialog then
                return
              end

              local petName

              if C_PetJournal.GetPetInfoBySpeciesID then
                petName = C_PetJournal.GetPetInfoBySpeciesID(
                  speciesID
                )
              end

              dialog:Show(nil, speciesID, petName)
            end
          )

          if hiddenPetService:IsSpeciesHidden(speciesID) then
            root:CreateButton(
              L["UNHIDE_PET"],
              function()
                hiddenPetService:UnhideSpecies(speciesID)
                RefreshPetJournal()
              end
            )
          else
            root:CreateButton(
              L["HIDE_PET"],
              function()
                hiddenPetService:HideSpecies(speciesID)
                RefreshPetJournal()
              end
            )
          end
        end
      )
    end
  )
end

local function UpdatePetButton(button, elementData)
  if not button then
    return
  end

  ApplyRowLayout(button)

  InstallUncollectedPetContextMenu(button)

  local petGUID = GetPetGUID(elementData)

  local newLabel = UpdateNewLabel(button)
  if not petGUID then
    button.petGUID = nil
    ClearPetMatchDisplay(button)
    return
  end

  button.petGUID = petGUID
  InstallLevellingDrag(button)

  local tooltip = addon.UI.Components.PetTooltip

  if tooltip and button.dragButton then
    if not button.PetMatchDragTooltipProvider then
      button.PetMatchDragTooltipProvider = function()
        if button.petID then return "petGUID", button.petID end
        if button.speciesID then return "speciesID", button.speciesID end
      end
    end
    tooltip:Attach(
      button.dragButton,

      button.PetMatchDragTooltipProvider,

      "ANCHOR_RIGHT"
    )
  end

  if newLabel then
    ClearBreedLabel(button)
    ClearStatusIcons(button)
    ApplyNameRightAnchor(button, newLabel)
    return
  end

  local breedLabel

  if UsesRightSideBreed() then
    local breed =
        addon.Services.Breed:GetJournalBreed(petGUID)

    if breed then
      breedLabel = CreateBreedLabel(button)
      breedLabel:SetText(breed)
      UpdateBreedLabelSize(breedLabel)
      breedLabel:Show()
    else
      ClearBreedLabel(button)
    end
  else
    ClearBreedLabel(button)
  end

  local teamIcon =
      UpdateTeamIcon(
        button,
        petGUID
      )

  local levelingIcon =
      UpdateLevelingIcon(
        button,
        petGUID
      )

  local tagIcon =
      UpdateTagIcon(
        button,
        petGUID
      )

  UpdatePetNameColor(
    button,
    petGUID
  )

  LayoutRightSide(
    button,
    breedLabel,
    tagIcon,
    levelingIcon,
    teamIcon
  )

  if not button.PetMatchIndependentListRow and UsesCompactRows()
      and button.subName
      and button.subName:IsShown() then
    button.name:SetPoint(
      "TOP",
      button,
      "TOP",
      0,
      -2
    )

    button.name:SetPoint(
      "BOTTOM",
      button,
      "CENTER",
      0,
      0
    )

    button.subName:ClearAllPoints()

    button.subName:SetPoint(
      "TOPLEFT",
      button.name,
      "BOTTOMLEFT",
      0,
      0
    )

    button.subName:SetPoint(
      "RIGHT",
      button.name,
      "RIGHT",
      0,
      0
    )

    button.subName:SetFontObject(
      "GameFontHighlightSmall"
    )
  end

  PositionFavoriteIcon(button)
end

addon.PetJournalModules.UpdatePetButton = UpdatePetButton

local function RefreshVisiblePetMembershipIcons()
  if InCombatLockdown() then
    return
  end

  if not PetJournal or not PetJournal:IsVisible() then
    return
  end

  local scrollBox = GetPetJournalScrollBox()

  if not scrollBox
      or type(scrollBox.ForEachFrame) ~= "function" then
    return
  end

  scrollBox:ForEachFrame(function(button)
    if not button or button.PetMatchShowGift
        or not button:IsVisible() then
      return
    end

    local petGUID = button.petID

    if not petGUID then
      return
    end

    local statusIcons = button.PetMatchStatusIcons

    if not statusIcons or not statusIcons.team then
      return
    end

    local wasShown = statusIcons.team:IsShown()
    local teamIcon = UpdateTeamIcon(button, petGUID)
    local isShown = teamIcon ~= nil

    --------------------------------------------------
    -- No layout changes required
    --------------------------------------------------
    if wasShown == isShown then
      return
    end

    --------------------------------------------------
    -- Reuse existing visible regions
    --------------------------------------------------
    local breedLabel = button.PetMatchBreedLabel
    local tagIcon = statusIcons.tag
    local levelingIcon = statusIcons.leveling

    if breedLabel and not breedLabel:IsShown() then
      breedLabel = nil
    end

    if tagIcon and not tagIcon:IsShown() then
      tagIcon = nil
    end

    if levelingIcon and not levelingIcon:IsShown() then
      levelingIcon = nil
    end

    --------------------------------------------------
    -- Update icon positions and name anchors
    --------------------------------------------------
    LayoutRightSide(
      button,
      breedLabel,
      tagIcon,
      levelingIcon,
      teamIcon
    )

    --------------------------------------------------
    -- Preserve compact rows with custom pet names
    --------------------------------------------------
    if UsesCompactRows()
        and button.name
        and button.subName
        and button.subName:IsShown() then
      button.name:SetPoint(
        "TOP",
        button,
        "TOP",
        0,
        -2
      )

      button.name:SetPoint(
        "BOTTOM",
        button,
        "CENTER",
        0,
        0
      )
    end
  end)
end

local function BuildTagMenuText(definition)
  if type(definition) ~= "table" then
    return L["UNKNOWN"]
  end

  local texture = GetRaidMarkerTexture(definition.id)
  local name = definition.name or L["UNKNOWN"]

  if not texture then
    return name
  end

  return string.format(
    "|T%s:14:14:0:0|t %s",
    texture,
    name
  )
end

local function GetQueuePetState(petGUID)
  if not petGUID then
    return nil
  end

  local service = addon.Services and addon.Services.LevellingQueue

  if not service then
    return nil
  end

  local petService = addon.Services and addon.Services.PetJournal

  if not petService then
    return nil
  end

  local pet = petService:GetPet(petGUID)

  if not pet then
    return nil
  end

  local level =
      tonumber(
        pet.level
      )

  local canBattle = pet.canBattle == true
  local inQueue = service:Contains(petGUID)

  return {
    pet = pet,
    level = level,
    canBattle = canBattle,
    inQueue = inQueue,
    canAdd =
        canBattle
        and level ~= nil
        and level < 25
        and not inQueue,
  }
end

local function RefreshPendingBattleSlotState(slotIndex)
  RefreshPendingBattleSlotVisual(slotIndex)

  local updateButton = addon.UI.Actions.UpdateTeamButton

  if updateButton and updateButton.Refresh then
    updateButton:Refresh()
  end
end

local function HandleLevellingQueueDrop(slotIndex)
  local drag =
      addon.UI
      and addon.UI.Components
      and addon.UI.Components.LevellingQueueDrag

  if not drag
      or not drag:IsDragging()
      or drag:GetSource() ~= "levellingQueue" then
    return false
  end

  local petGUID = drag:GetPetGUID()

  if not petGUID then
    return false
  end

  --------------------------------------------------
  -- Replace special slot with a physical pet
  --------------------------------------------------
  local teamSetup = addon.Services.TeamSetup

  if teamSetup and teamSetup:IsActive() then
    teamSetup:SetNormalSlot(slotIndex)
  end

  --------------------------------------------------
  -- Load pet into Blizzard battle slot
  --------------------------------------------------
  local success = addon.Services.BattleSlot:
  SetSlot(
    slotIndex,
    petGUID
  )

  if not success then
    return false
  end

  if type(PetJournal_UpdatePetLoadOut) == "function" then
    PetJournal_UpdatePetLoadOut()
  end

  --------------------------------------------------
  -- Refresh PetMatch slot state
  --------------------------------------------------
  RefreshPendingBattleSlotState(slotIndex)

  drag:Clear()

  if type(ClearCursor) == "function" then
    ClearCursor()
  end

  return true
end

function PetList:HandleLevellingQueueDrop(slotIndex)
  return HandleLevellingQueueDrop(slotIndex)
end

function PetList:RefreshTeamSetupVisuals()
  RefreshAllTeamSetupSlotVisuals()
  RefreshAllPendingBattleSlotVisuals()
end

local function GetBattleSlotIndexFromOwner(owner)
  if not owner then
    return nil
  end

  local frame = owner

  for _ = 1, 4 do
    if not frame then
      break
    end

    local name = frame.GetName and frame:GetName()

    if name then
      local slotIndex =
          name:match("^PetMatchLoadoutPet([123])$")

      if slotIndex then
        return tonumber(slotIndex)
      end
    end

    frame = frame.GetParent and frame:GetParent() or nil
  end

  return nil
end

function PetList:InstallPetContextMenu()
  if self.PetMenuInstalled then
    return true
  end

  if not Menu or type(Menu.ModifyMenu) ~= "function" then
    return false
  end

  self.BuildContextMenu = function(_, owner, root)
    local battleSlotIndex = GetBattleSlotIndexFromOwner(owner)
    local teamSetup = addon.Services.TeamSetup

    if battleSlotIndex and teamSetup
        and teamSetup:IsActive() then
      root:CreateDivider()

      local slotMenu =
          root:CreateButton(
            L["SET_PET_SLOT"]
          )

      slotMenu:CreateButton(
        L["USE_CURRENT_PET"],
        function()
          local success =
              teamSetup:SetNormalSlot(battleSlotIndex)

          if success then
            RefreshPendingBattleSlotState(battleSlotIndex)
          end
        end
      )

      slotMenu:CreateDivider()

      local randomMenu =
          slotMenu:CreateButton(
            L["RANDOM_PET"]
          )

      randomMenu:CreateButton(
        L["ANY_PET"],
        function()
          local success =
              teamSetup:SetSpecialSlot(
                battleSlotIndex,
                BuildRandomSpecialSlot(
                  0
                )
              )

          if success then
            RefreshPendingBattleSlotState(
              battleSlotIndex
            )
          end
        end
      )

      local families = {
        { L["FAM_HUM"], 1 },
        { L["FAM_DRA"], 2 },
        { L["FAM_FLY"], 3 },
        { L["FAM_UND"], 4 },
        { L["FAM_CRI"], 5 },
        { L["FAM_MAG"], 6 },
        { L["FAM_ELE"], 7 },
        { L["FAM_BEA"], 8 },
        { L["FAM_AQU"], 9 },
        { L["FAM_MEC"], 10 },
      }

      for _, family in ipairs(families) do
        local name = family[1]
        local petType = family[2]

        randomMenu:CreateButton(
          name,
          function()
            local success =
                teamSetup:SetSpecialSlot(
                  battleSlotIndex,
                  BuildRandomSpecialSlot(
                    petType
                  )
                )

            if success then
              RefreshPendingBattleSlotState(
                battleSlotIndex
              )
            end
          end
        )
      end

      slotMenu:CreateButton(
        L["LEVELLING_PET"],
        function()
          local dialog =
              addon.UI.Dialogs.LevellingSlotDialog

          if not dialog then
            return
          end

          dialog:Show(battleSlotIndex)
        end
      )
    end

    root:CreateDivider()

    local petGUID = GetOwnerPetGUID(owner)
    local speciesID = GetOwnerSpeciesID(owner)

    --------------------------------------------------
    -- Pet Notes
    --------------------------------------------------
    if petGUID or speciesID then
      root:CreateButton(
        L["PET_NOTES"],
        function()
          local dialog = addon.UI.Dialogs.PetNotesDialog

          if not dialog then
            return
          end

          local petService = addon.Services.PetJournal
          local pet = petGUID and petService
              and petService:GetPet(petGUID)

          local resolvedSpeciesID =
              speciesID or (pet and tonumber(pet.speciesID))

          if not resolvedSpeciesID then
            return
          end

          local petName = pet and pet.name

          if not petName and C_PetJournal.GetPetInfoBySpeciesID then
            petName = C_PetJournal.GetPetInfoBySpeciesID(
              resolvedSpeciesID
            )
          end

          dialog:Show(
            petGUID,
            resolvedSpeciesID,
            petName
          )
        end
      )
    end

    --------------------------------------------------
    -- Hidden Pet
    -------------------------------------------------
    local hiddenPetService = addon.Services.HiddenPet

    if hiddenPetService then
      ------------------------------------------------
      -- Owned pet
      ------------------------------------------------
      if petGUID then
        if hiddenPetService:IsHidden(petGUID) then
          root:CreateButton(
            L["UNHIDE_PET"],
            function()
              hiddenPetService:Unhide(petGUID)
              RefreshPetJournal()
            end
          )
        else
          root:CreateButton(
            L["HIDE_PET"],
            function()
              hiddenPetService:Hide(petGUID)
              RefreshPetJournal()
            end
          )
        end

        ------------------------------------------------
        -- Uncollected pet
        ------------------------------------------------
      elseif speciesID then
        if hiddenPetService:IsSpeciesHidden(speciesID) then
          root:CreateButton(
            L["UNHIDE_PET"],
            function()
              hiddenPetService:UnhideSpecies(speciesID)
              RefreshPetJournal()
            end
          )
        else
          root:CreateButton(
            L["HIDE_PET"],
            function()
              hiddenPetService:HideSpecies(speciesID)
              RefreshPetJournal()
            end
          )
        end
      end
    end

    --------------------------------------------------
    -- Everything below requires an owned pet
    --------------------------------------------------
    if not petGUID then
      return
    end

    --------------------------------------------------
    -- Pet Tag
    --------------------------------------------------
    local tagService = addon.Services.PetTag

    if tagService then
      local submenu = root:CreateButton(L["PET_TAG"])

      for _, definition in ipairs(
        tagService:GetDefinitions()
      ) do
        local tagID = definition.id

        submenu:CreateRadio(
          BuildTagMenuText(definition),

          function(id)
            return tagService:
            HasTag(petGUID, id)
          end,

          function(id)
            tagService:SetTag(petGUID, id)
            RefreshPetJournal()
            RefreshAllBattleSlotTagVisuals()
            RefreshAllBattleSlotBreedVisuals()
          end,

          tagID
        )
      end

      local currentTag = tagService:GetTag(petGUID)

      if currentTag then
        submenu:CreateDivider()
        submenu:CreateButton(
          L["REMOVE_TAG"],
          function()
            tagService:ClearTag(petGUID)
            RefreshPetJournal()
            RefreshAllBattleSlotTagVisuals()
            RefreshAllBattleSlotBreedVisuals()
          end
        )
      end
    end

    --------------------------------------------------
    -- Levelling Queue
    --------------------------------------------------
    local queueService = addon.Services.LevellingQueue

    if not queueService then
      return
    end

    local state = GetQueuePetState(petGUID)

    if not state then
      return
    end

    --------------------------------------------------
    -- Already in queue
    --------------------------------------------------
    if state.inQueue then
      local queueMenu = root:CreateButton(L["LEVELLING_QUEUE"])
      local index = queueService:GetIndex(petGUID)
      local count = queueService:GetCount()

      --------------------------------------------------
      -- Move Up
      --------------------------------------------------
      local moveUp =
          queueMenu:CreateButton(
            L["MOVE_UP"],
            function()
              queueService:MoveUp(petGUID)
            end
          )

      moveUp:SetEnabled(
        index ~= nil
        and index > 1
      )

      --------------------------------------------------
      -- Move Down
      --------------------------------------------------
      local moveDown =
          queueMenu:CreateButton(
            L["MOVE_DOWN"],
            function()
              queueService:
                  MoveDown(
                    petGUID
                  )
            end
          )
      moveDown:SetEnabled(
        index ~= nil
        and index < count
      )

      queueMenu:CreateDivider()

      --------------------------------------------------
      -- Remove
      --------------------------------------------------
      queueMenu:CreateButton(
        L["REMOVE_FROM_QUEUE"],
        function()
          queueService:Remove(petGUID)
          RefreshPetJournal()
        end
      )
      return
    end

    --------------------------------------------------
    -- Not in queue
    --------------------------------------------------
    if state.canAdd then
      root:CreateButton(
        L["ADD_TO_QUEUE"],

        function()
          local success, errorMessage = queueService:Add(petGUID)
          if not success then
            addon.Logger:Warn(
              errorMessage
              or L["QUEUE_ERROR"]
            )
            return
          end
          RefreshPetJournal()
        end
      )
    end
  end

  self.PetMenuInstalled = true

  return true
end

function PetList:InstallHook()
  if self.Hooked then
    return true
  end

  if not addon.PetJournalModules.Independent:Ensure() then return false end

  hooksecurefunc(
    C_PetJournal,
    "SetPetLoadOutInfo",
    function(slot, petGUID)
      if slot ~= 1 then
        return
      end

      -- Team loading is handled by BattleSlotService.
      if addon.Services.BattleSlot
          and addon.Services.BattleSlot.IsLoadingTeam then
        return
      end

      local summonedPetService = addon.Services.SummonedPet

      if not summonedPetService then
        return
      end

      local previousSummonedPetGUID = C_PetJournal.GetSummonedPetGUID()

      summonedPetService:HandleManualSlotChange(
        petGUID, previousSummonedPetGUID
      )
    end
  )

  self.Hooked = true

  return true
end

function PetList:ApplyBreedDisplay()
  local letBattlePetBreedIDShowName = false -- independent rows render the suffix themselves

  addon.Services.Breed:
      SetJournalNameDisplayEnabled(letBattlePetBreedIDShowName)

  addon.PetJournalModules.RefreshManager.RefreshImmediately()
end

function PetList:ApplyPetListLayout(deferRefresh)
  MovePetJournalScrollBoxUp()
  ApplyScrollBoxRowExtent()
  if not deferRefresh then
    addon.PetJournalModules.RefreshManager.RefreshImmediately()
  end
end

function PetList:Refresh()
  RefreshPetJournal()
end

function PetList:OnAddonLoaded(name)
  if name == "Blizzard_Collections" then
    self:InstallHook()
    self:InstallPetContextMenu()
    self:ApplyPetListLayout(true)
    self:ApplyBreedDisplay()
    return
  end

  if name == "BattlePetBreedID" then
    addon.Services.Breed:ClearCache()
    self:ApplyBreedDisplay()
  end
end

function PetList:OnSettingChanged(key)
  if key == "ui.compactPetListRows" then
    self:ApplyPetListLayout()
    return
  end

  if key ~= "ui.petListBreedPosition" then
    return
  end

  self:ApplyBreedDisplay()
end

function PetList:RegisterRefreshEvent(eventName, callback)
  if not eventName then
    return
  end

  addon.EventBus:Register(
    eventName,

    function()
      if callback then
        callback()
      else
        RefreshPetJournal()
      end
    end
  )
end

local breedRefreshQueued = false

local function FlushBattleSlotBreedRefresh()
  breedRefreshQueued = false
  RefreshAllBattleSlotBreedVisuals()
end

function PetList:Initialize()
  addon.EventBus:Register(
    addon.Events.SETTINGS_CHANGED,
    function(key)
      self:OnSettingChanged(key)

      if key == "ui.petListBreedPosition" then
        RefreshAllBattleSlotBreedVisuals()
      end
    end
  )

  addon.EventBus:Register(
    addon.Events.PET_JOURNAL_UPDATED,

    function()
      addon.Services.Breed:ClearCache()
      RefreshPetJournal()
      RefreshAllBattleSlotTagVisuals()
      RefreshAllBattleSlotBreedVisuals()
    end
  )

  addon.EventBus:Register(
    addon.Events.TEAM_LOADED,

    function()
      RefreshAllPendingBattleSlotVisuals()
      RefreshAllBattleSlotTagVisuals()
      RefreshAllBattleSlotBreedVisuals()
    end
  )

  addon.EventBus:Register(
    addon.Events.TEAM_SETUP_CHANGED,
    function()
      self:RefreshTeamSetupVisuals()
    end
  )

  addon.EventBus:Register(
    addon.Events.TEAM_SETUP_SLOT_CHANGED,
    function(slotIndex)
      RefreshPendingBattleSlotState(slotIndex)
    end
  )

  hooksecurefunc(
    C_PetJournal,
    "SetPetLoadOutInfo",
    function()
      if not breedRefreshQueued then
        breedRefreshQueued = true
        C_Timer.After(0, FlushBattleSlotBreedRefresh)
      end
    end
  )

  self:RegisterRefreshEvent(
    addon.Events.TEAM_UPDATED,
    RefreshVisiblePetMembershipIcons
  )

  self:RegisterRefreshEvent(
    addon.Events.TEAM_DELETED,
    RefreshVisiblePetMembershipIcons
  )

  self:RegisterRefreshEvent(
    addon.Events.PET_ADDED_TO_TEAM,
    RefreshVisiblePetMembershipIcons
  )

  self:RegisterRefreshEvent(
    addon.Events.LEVELLING_QUEUE_CHANGED
  )

  self.LoaderFrame =
      CreateFrame("Frame")

  self.LoaderFrame:RegisterEvent(
    "ADDON_LOADED"
  )

  self.LoaderFrame:SetScript(
    "OnEvent",

    function(_, _, name)
      self:OnAddonLoaded(name)
    end
  )
end

function PetList:Enable()
  self:InstallHook()
  self:InstallPetContextMenu()
  self:ApplyPetListLayout(true)
  self:ApplyBreedDisplay()
end

addon.ModuleManager:Register(
  "PetList",
  PetList
)
