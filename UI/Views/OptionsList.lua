local _, addon = ...

local L = addon.L
local OptionsList = {}

local CONTENT_WIDTH = 235
local CONTENT_HEIGHT = 545

local SECTION_SPACING = 0
local CONTENT_PADDING = 0
local ACCORDION_CONTENT_PADDING = 8
local OPTION_CONTENT_WIDTH = CONTENT_WIDTH - ACCORDION_CONTENT_PADDING * 2
local OPTION_DIVIDER_SPACING = 10
local OPTION_DIVIDER_HEIGHT = 1

local FOLDERS_SECTION_HEIGHT = 74
local TEAMS_SECTION_HEIGHT = 226
local BREED_SECTION_HEIGHT = 104
local PET_LIST_SECTION_HEIGHT = 86
local TEAM_CARDS_SECTION_HEIGHT = 246
local PET_CARDS_SECTION_HEIGHT = 386
local LEVELLING_QUEUE_SECTION_HEIGHT = 174
local SUMMONED_PET_SECTION_HEIGHT = 104
local FILTERS_SECTION_HEIGHT = 186
local PVE_BATTLE_SECTION_HEIGHT = 86
local PET_CONFIRMATIONS_SECTION_HEIGHT = 286

function OptionsList:Create(parent)
  local frame =
      addon.UI.Components.ScrollBox:Create(
        parent,
        {
          width = CONTENT_WIDTH,
          height = CONTENT_HEIGHT,
          contentGap = 4
        }
      )

  frame:SetPoint("TOPLEFT")

  self.Frame = frame

  frame.items = {}

  self.ExpandedSections = {
    folders = false,
    teams = false,
    petBreeds = false,
    petList = false,
    teamCards = false,
    petCards = false,
    levellingQueue = false,
    summonedPet = false,
    filters = false,
    petBattles = false,
    petConfirmations = false,
  }

  self:RegisterEvents()
  self:Refresh()

  frame:Show()

  return frame
end

function OptionsList:RegisterEvents()
  if self.EventsRegistered then
    return
  end

  self.EventsRegistered = true

  addon.EventBus:Register(
    addon.Events.SETTINGS_CHANGED,
    function(key)
      if not self.Frame then
        return
      end

      local teamCard = addon.UI.Components.TeamCard

      if key == "ui.showFolderTabs" then
        self:RefreshFolderTabs()
      elseif key == "duplicateTeamMode" then
        self:RefreshDuplicateMode()
      elseif key == "ui.petListBreedPosition" then
        self:RefreshBreedMode()
      elseif key == "ui.compactPetListRows" then
        self:RefreshPetListMode()
      elseif key == "ui.teamCardHeightMode" then
        self:RefreshTeamCardHeightMode()
      elseif teamCard:IsIconSetting(key) then
        self:RefreshTeamCardIcons()
      elseif key == "petCardInteractionMode" then
        self:RefreshPetCardMode()
      elseif key == "petCardPetListEnabled"
          or key == "petCardTeamsEnabled"
          or key == "petCardLevellingQueueEnabled"
          or key == "petCardTargetEnabled"
          or key == "petCardBattleSlotsEnabled" then
        self:RefreshPetCardVisibilityMode()
      elseif key == "ui.petCardBackground" then
        self:RefreshPetCardBackgroundMode()
      elseif key == "levellingQueueAutoAddMode"
          or key == "levellingQueueAutoLoadNext" then
        self:RefreshLevellingQueueAutoAddMode()
      elseif key == "summonedPetMode" then
        self:RefreshSummonedPetMode()
      elseif key == "ui.petTypeFilterDisplayMode" then
        self:RefreshPetTypeFilterMode()
      elseif key == "statusBarClearMode" then
        self:RefreshStatusBarMode()
      elseif key == "autoOpenNotesOnPvEBattle"
          or key == "autoOpenPetJournalAfterBattle" then
        self:RefreshPetBattlesMode()
      elseif key == "targetTeamLoadMode" then
        self:RefreshTargetTeamLoadMode()
      elseif key == "cageConfirmationMode" then
        self:RefreshCageConfirmationMode()
      elseif key == "releaseConfirmationMode" then
        self:RefreshReleaseConfirmationMode()
      end
    end
  )

  --------------------------------------------------
  -- Profile changed
  --------------------------------------------------
  addon.EventBus:Register(
    addon.Events.PROFILE_CHANGED,
    function()
      if not self.Frame then
        return
      end

      self:Refresh()
    end
  )
end

function OptionsList:ClearItems()
  if not self.Frame then
    return
  end

  for _, item in ipairs(self.Frame.items or {}) do
    item:Hide()
    item:ClearAllPoints()
    item:SetParent(nil)
  end

  self.Frame.items = {}

  -- Folders Option
  self.FoldersAccordion = nil
  self.FolderTabsCheckbox = nil

  -- Duplicate Teams Option
  self.TeamsAccordion = nil
  self.SkipButton = nil
  self.ReplaceButton = nil
  self.KeepButton = nil

  -- Pet Breeds Option
  self.BreedAccordion = nil
  self.RightBreedButton = nil
  self.AfterNameBreedButton = nil
  self.HiddenBreedButton = nil

  -- Pet List Option
  self.PetListAccordion = nil
  self.NormalRowsButton = nil
  self.CompactRowsButton = nil

  -- Team Card Option
  self.TeamCardAccordion = nil
  self.TeamCardNormalHeightButton = nil
  self.TeamCardLargeHeightButton = nil
  self.TeamIconCheckboxes = nil

  -- Pet Card Option
  self.PetCardsAccordion = nil
  self.PetCardHoverButton = nil
  self.PetCardClickButton = nil
  self.PetCardBothButton = nil

  -- Pet Card Visibility Option
  self.PetCardPetListCheckbox = nil
  self.PetCardTeamsCheckbox = nil
  self.PetCardLevellingQueueCheckbox = nil
  self.PetCardTargetsCheckbox = nil
  self.PetCardBattleSlotsCheckbox = nil

  -- Pet Card Background Option
  self.PetCardMarbleButton = nil
  self.PetCardPetIconButton = nil
  self.PetCardPetPortraitButton = nil
  self.PetCardPetFamilyButton = nil
  self.PetCardPetExpansionButton = nil

  -- Levelling Queue Option
  self.LevellingQueueAccordion = nil
  self.LevellingQueueAutoAddEnabledButton = nil
  self.LevellingQueueAutoAddDisabledButton = nil
  self.LevellingQueueAutoLoadNextCheckbox = nil

  -- Summoned Pet Option
  self.SummonedPetAccordion = nil
  self.AutoDismissPetButton = nil
  self.KeepSummonedPetButton = nil
  self.RestorePreviousPetButton = nil

  -- Pet Type Filter Option
  self.FiltersAccordion = nil
  self.PetTypeFilterBothButton = nil
  self.PetTypeFilterMenuButton = nil
  self.PetTypeFilterBarButton = nil

  -- Status Bar Option
  self.StatusBarAllButton = nil
  self.StatusBarFiltersButton = nil

  -- Pet Battles Option
  self.PetBattlesAccordion = nil
  self.AutoOpenPvENotesCheckbox = nil
  self.AutoOpenPetJournalCheckbox = nil

  -- Targets Option
  self.TargetDisabledModeButton = nil
  self.TargetButtonModeButton = nil
  self.TargetAutoModeButton = nil
  self.TargetConfirmModeButton = nil

  -- Cage Confirmation
  self.PetConfirmationsAccordion = nil
  self.CageDefaultButton = nil
  self.CageSkipButton = nil

  -- Release Confirmation
  self.ReleaseDefaultButton = nil
  self.ReleaseSkipButton = nil
end

function OptionsList:GetSections()
  return {
    {
      key = "folders",
      title = L["FOLDERS"],
      contentHeight = FOLDERS_SECTION_HEIGHT,
      build = function(content)
        return self:BuildFolderTabOptions(content)
      end,
    },
    {
      key = "teams",
      title = L["TEAMS"],
      contentHeight = TEAMS_SECTION_HEIGHT,
      build = function(content)
        return self:BuildOptionGroup(content,
          self.BuildDuplicateTeamOptions,
          self.BuildTargetOptions
        )
      end,
    },
    {
      key = "petBreeds",
      title = L["PET_BREEDS"],
      contentHeight = BREED_SECTION_HEIGHT,
      build = function(content)
        return self:BuildBreedOptions(content)
      end,
    },
    {
      key = "petList",
      title = L["PET_LIST"],
      contentHeight = PET_LIST_SECTION_HEIGHT,
      build = function(content)
        return self:BuildPetListOptions(content)
      end,
    },
    {
      key = "teamCards",
      title = L["TEAM_CARDS"],
      contentHeight = TEAM_CARDS_SECTION_HEIGHT,
      build = function(content)
        return self:BuildTeamCardOptions(content)
      end,
    },
    {
      key = "petCards",
      title = L["PET_CARDS"],
      contentHeight = PET_CARDS_SECTION_HEIGHT,
      build = function(content)
        return self:BuildOptionGroup(content,
          self.BuildPetCardOptions,
          self.BuildPetCardVisibilityOptions,
          self.BuildPetCardBackgroundOptions
        )
      end,
    },
    {
      key = "levellingQueue",
      title = L["LEVELLING_QUEUE"],
      contentHeight = LEVELLING_QUEUE_SECTION_HEIGHT,
      build = function(content)
        return self:BuildLevellingQueueOptions(content)
      end,
    },
    {
      key = "summonedPet",
      title = L["SUMMONED_PET"],
      contentHeight = SUMMONED_PET_SECTION_HEIGHT,
      build = function(content)
        return self:BuildSummonedPetOptions(content)
      end,
    },
    {
      key = "filters",
      title = L["FILTERS"],
      contentHeight = FILTERS_SECTION_HEIGHT,
      build = function(content)
        return self:BuildOptionGroup(content,
          self.BuildPetTypeFilterOptions,
          self.BuildStatusBarOptions
        )
      end,
    },
    {
      key = "petBattles",
      title = L["PET_BATTLES"],
      contentHeight = PVE_BATTLE_SECTION_HEIGHT,
      build = function(content)
        return self:BuildPetBattlesOptions(content)
      end,
    },
    {
      key = "petConfirmations",
      title = L["PET_CONFIRMATIONS"],
      contentHeight = PET_CONFIRMATIONS_SECTION_HEIGHT,
      build = function(content)
        return self:BuildOptionGroup(content,
          self.BuildCageConfirmationOptions,
          self.BuildReleaseConfirmationOptions
        )
      end,
    },
  }
end

function OptionsList:CreateSection(section, currentOffset)
  local expanded = self.ExpandedSections[section.key] == true

  local accordion = addon.UI.Components.Accordion:Create(
    self.Frame.Content,
    {
      title = section.title,
      width = CONTENT_WIDTH,
      expanded = expanded,
      contentHeight = section.contentHeight,
      contentPadding = ACCORDION_CONTENT_PADDING,
      onToggle = function(control, isExpanded)
        self.ExpandedSections[section.key] = isExpanded

        if isExpanded then
          self:FitSectionContent(control)
        end

        self:UpdateContentHeight()
      end,
    }
  )

  accordion.SectionKey = section.key
  accordion:ClearAllPoints()

  accordion:SetPoint(
    "TOPLEFT",
    self.Frame.Content,
    "TOPLEFT",
    0,
    -currentOffset
  )

  accordion:SetPoint(
    "TOPRIGHT",
    self.Frame.Content,
    "TOPRIGHT",
    0,
    -currentOffset
  )

  table.insert(
    self.Frame.items,
    accordion
  )

  local content = accordion:GetContentFrame()
  accordion.OptionsLast = section.build(content)
  self:FitSectionContent(accordion)

  if section.key == "folders" then
    self.FoldersAccordion = accordion
  end

  if section.key == "teams" then
    self.TeamsAccordion = accordion
  end

  if section.key == "petBreeds" then
    self.BreedAccordion = accordion
  end

  if section.key == "petList" then
    self.PetListAccordion = accordion
  end

  if section.key == "teamCards" then
    self.TeamCardAccordion = accordion
  end

  if section.key == "petCards" then
    self.PetCardsAccordion = accordion
  end

  if section.key == "levellingQueue" then
    self.LevellingQueueAccordion = accordion
  end

  if section.key == "summonedPet" then
    self.SummonedPetAccordion = accordion
  end

  if section.key == "filters" then
    self.FiltersAccordion = accordion
  end

  if section.key == "petBattles" then
    self.PetBattlesAccordion = accordion
  end

  if section.key == "petConfirmations" then
    self.PetConfirmationsAccordion = accordion
  end

  return currentOffset + self:GetSectionLayoutHeight(accordion) + SECTION_SPACING
end

-- Use the configured height and expansion state, not the frame's
-- possibly stale rendered height during its first expansion.
function OptionsList:GetSectionLayoutHeight(accordion)
  local height = accordion.HeaderHeight
  local contentHeight = accordion:GetContentHeight()

  if accordion:IsExpanded() and contentHeight > 0 then
    height = height + accordion.ContentPadding + contentHeight
  end

  return height
end

local function GetOptionHeight(region)
  local height = region:GetHeight() or 0

  if region.GetStringHeight then
    height = math.max(height, region:GetStringHeight() or 0)
  end

  return height
end

-- Every option is stacked using TOPLEFT -> previous BOTTOMLEFT.
-- Measure this chain without relying on GetTop/GetBottom while
-- the content is hidden or its screen coordinates are being updated.
function OptionsList:FitSectionContent(accordion)
  local content = accordion:GetContentFrame()
  local region = accordion.OptionsLast
  local height = 0
  local visited = {}

  if not region then
    return
  end

  while region ~= content do
    if visited[region] then
      return
    end

    visited[region] = true

    local relativeTo, relativePoint, offsetY

    for index = 1, region:GetNumPoints() do
      local point, relative, anchor, _, y = region:GetPoint(index)

      if point == "TOPLEFT" then
        relativeTo, relativePoint, offsetY = relative, anchor, y
        break
      end
    end

    if not relativeTo
        or (relativeTo == content and relativePoint ~= "TOPLEFT")
        or (relativeTo ~= content and relativePoint ~= "BOTTOMLEFT") then
      return
    end

    local regionHeight = GetOptionHeight(region)

    if regionHeight <= 0 then
      return
    end

    height = height + regionHeight - (offsetY or 0)
    region = relativeTo
  end

  local requiredHeight = math.ceil(height) + ACCORDION_CONTENT_PADDING

  -- The manually configured section heights are minimums. Only grow
  -- when a translation or skin actually needs more space.
  if requiredHeight > accordion:GetContentHeight() then
    accordion:SetContentHeight(requiredHeight)
  end
end

function OptionsList:CreateOptionDescription(parent, text, divider)
  local description = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")

  if divider then
    description:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -OPTION_DIVIDER_SPACING)
  else
    description:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
  end

  description:SetWidth(OPTION_CONTENT_WIDTH)
  description:SetJustifyH("LEFT")
  description:SetJustifyV("TOP")
  description:SetWordWrap(true)
  description:SetText(text)

  return description
end

function OptionsList:CreateOptionDivider(parent, previous)
  local divider = parent:CreateTexture(nil, "ARTWORK")

  divider:SetHeight(OPTION_DIVIDER_HEIGHT)
  divider:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -OPTION_DIVIDER_SPACING)
  divider:SetWidth(OPTION_CONTENT_WIDTH)
  divider:SetColorTexture(0.35, 0.35, 0.35, 1)

  return divider
end

function OptionsList:BuildOptionGroup(parent, ...)
  local last

  for index = 1, select("#", ...) do
    local build = select(index, ...)
    local divider = last and self:CreateOptionDivider(parent, last)
    last = build(self, parent, divider)
  end

  return last
end

function OptionsList:CreateRadioButton(parent, label, settingKey, mode, refreshCallback)
  local button = CreateFrame(
    "CheckButton",
    nil,
    parent,
    "UIRadioButtonTemplate"
  )

  button.text:SetText(label)

  button:SetScript(
    "OnClick",
    function()
      if settingKey:sub(1, 3) == "ui." then
        addon.Settings:SetUI(
          settingKey:sub(4),
          mode
        )
      else
        addon.Settings:Set(
          settingKey,
          mode
        )
      end


      if refreshCallback then
        refreshCallback(self)
      end
    end
  )

  button.PetMatchIsRadioButton = true
  addon.SkinManager:ApplyCheckButton(button)

  return button
end

function OptionsList:CreateCheckbox(parent, label, settingKey, refreshCallback)
  local button =
      CreateFrame(
        "CheckButton",
        nil,
        parent,
        "UICheckButtonTemplate"
      )

  button:SetSize(24, 24)

  button.text:SetText(
    label
  )

  button.text:SetPoint(
    "LEFT",
    button,
    "LEFT",
    28,
    0
  )

  button:SetScript(
    "OnClick",
    function()
      local checked = button:GetChecked() == true

      if settingKey:sub(1, 3) == "ui." then
        addon.Settings:SetUI(
          settingKey:sub(4),
          checked
        )
      else
        addon.Settings:Set(
          settingKey,
          checked
        )
      end

      if refreshCallback then
        refreshCallback(self)
      end
    end
  )

  addon.SkinManager:ApplyCheckButton(button)

  return button
end

-----------------------------------------------------------------------------
-- Options build functions
-----------------------------------------------------------------------------

function OptionsList:BuildFolderTabOptions(parent)
  local description = self:CreateOptionDescription(parent, L["FOLDER_TABS_DESCRIPTION"])

  self.FolderTabsCheckbox = self:CreateCheckbox(
    parent, L["SHOW_FOLDER_TABS"], "ui.showFolderTabs", self.RefreshFolderTabs
  )

  self.FolderTabsCheckbox:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -7)

  self:RefreshFolderTabs()

  return self.FolderTabsCheckbox
end

function OptionsList:BuildDuplicateTeamOptions(parent, divider)
  local description = self:CreateOptionDescription(parent, L["DUPLICATED_TEAMS_DESCRIPTION"], divider)

  self.SkipButton =
      self:CreateRadioButton(
        parent,
        L["SKIP_EXISTING"],
        "duplicateTeamMode",
        "skip",
        self.RefreshDuplicateMode
      )

  self.SkipButton:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -7
  )

  self.ReplaceButton =
      self:CreateRadioButton(
        parent,
        L["REPLACE_EXISTING"],
        "duplicateTeamMode",
        "replace",
        self.RefreshDuplicateMode
      )

  self.ReplaceButton:SetPoint(
    "TOPLEFT",
    self.SkipButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self.KeepButton =
      self:CreateRadioButton(
        parent,
        L["KEEP_BOTH"],
        "duplicateTeamMode",
        "keep",
        self.RefreshDuplicateMode
      )

  self.KeepButton:SetPoint(
    "TOPLEFT",
    self.ReplaceButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self:RefreshDuplicateMode()
  return self.KeepButton
end

function OptionsList:BuildBreedOptions(parent)
  local description =
      parent:CreateFontString(
        nil,
        "OVERLAY",
        "GameFontHighlightSmall"
      )

  description:SetPoint(
    "TOPLEFT",
    parent,
    "TOPLEFT",
    0,
    0
  )

  description:SetWidth(OPTION_CONTENT_WIDTH)

  description:SetJustifyH("LEFT")
  description:SetJustifyV("TOP")
  description:SetWordWrap(true)

  description:SetText(
    L["PET_BREEDS_DESCRIPTION"]
  )

  self.RightBreedButton =
      self:CreateRadioButton(
        parent,
        L["RIGHT_SIDE"],
        "ui.petListBreedPosition",
        "right",
        self.RefreshBreedMode
      )

  self.RightBreedButton:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -7
  )

  self.AfterNameBreedButton =
      self:CreateRadioButton(
        parent,
        L["AFTER_NAME"],
        "ui.petListBreedPosition",
        "afterName",
        self.RefreshBreedMode
      )

  self.AfterNameBreedButton:SetPoint(
    "TOPLEFT",
    self.RightBreedButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self.HiddenBreedButton =
      self:CreateRadioButton(
        parent,
        L["HIDDEN"],
        "ui.petListBreedPosition",
        "hidden",
        self.RefreshBreedMode
      )

  self.HiddenBreedButton:SetPoint(
    "TOPLEFT",
    self.AfterNameBreedButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self:RefreshBreedMode()
  return self.HiddenBreedButton
end

function OptionsList:BuildPetListOptions(parent)
  local description =
      parent:CreateFontString(
        nil,
        "OVERLAY",
        "GameFontHighlightSmall"
      )

  description:SetPoint(
    "TOPLEFT",
    parent,
    "TOPLEFT",
    0,
    0
  )

  description:SetWidth(OPTION_CONTENT_WIDTH)

  description:SetJustifyH("LEFT")
  description:SetJustifyV("TOP")
  description:SetWordWrap(true)

  description:SetText(
    L["PET_LIST_DESCRIPTION"]
  )

  self.NormalRowsButton =
      self:CreateRadioButton(
        parent,
        L["NORMAL_ROWS"],
        "ui.compactPetListRows",
        false,
        self.RefreshPetListMode
      )

  self.NormalRowsButton:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -7
  )

  self.CompactRowsButton =
      self:CreateRadioButton(
        parent,
        L["COMPACT_ROWS"],
        "ui.compactPetListRows",
        true,
        self.RefreshPetListMode
      )

  self.CompactRowsButton:SetPoint(
    "TOPLEFT",
    self.NormalRowsButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self:RefreshPetListMode()
  return self.CompactRowsButton
end

function OptionsList:BuildTeamCardOptions(parent)
  local description =
      parent:CreateFontString(
        nil,
        "OVERLAY",
        "GameFontHighlightSmall"
      )

  description:SetPoint(
    "TOPLEFT",
    parent,
    "TOPLEFT",
    0,
    0
  )

  description:SetWidth(OPTION_CONTENT_WIDTH)

  description:SetJustifyH("LEFT")
  description:SetJustifyV("TOP")
  description:SetWordWrap(true)

  description:SetText(
    L["TEAM_CARDS_DESCRIPTION"]
  )

  self.TeamCardNormalHeightButton =
      self:CreateRadioButton(
        parent,
        L["NORMAL_HEIGHT"],
        "ui.teamCardHeightMode",
        "normal",
        self.RefreshTeamCardHeightMode
      )

  self.TeamCardNormalHeightButton:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -7
  )

  self.TeamCardLargeHeightButton =
      self:CreateRadioButton(
        parent,
        L["LARGE_HEIGHT"],
        "ui.teamCardHeightMode",
        "large",
        self.RefreshTeamCardHeightMode
      )

  self.TeamCardLargeHeightButton:SetPoint(
    "TOPLEFT",
    self.TeamCardNormalHeightButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self:RefreshTeamCardHeightMode()

  local divider = self:CreateOptionDivider(parent, self.TeamCardLargeHeightButton)
  local previous = self:CreateOptionDescription(parent, L["TEAM_ICON_DESCRIPTION"], divider)

  self.TeamIconCheckboxes = {}
  local iconOptions = addon.UI.Components.TeamCard.IconOptions

  for index, option in ipairs(iconOptions) do
    local checkbox = self:CreateCheckbox(parent, L[option.label], "ui." .. option.key, self.RefreshTeamCardIcons)

    checkbox:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, index == 1 and -5 or 4)

    self.TeamIconCheckboxes[option.key] = checkbox

    previous = checkbox
  end

  self:RefreshTeamCardIcons()

  return previous
end

function OptionsList:BuildPetCardOptions(parent, divider)
  local description = self:CreateOptionDescription(parent, L["PET_CARD_DESCRIPTION"], divider)

  self.PetCardHoverButton =
      self:CreateRadioButton(
        parent,
        L["SHOW_ON_HOVER"],
        "petCardInteractionMode",
        "hover",
        self.RefreshPetCardMode
      )

  self.PetCardHoverButton:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -7
  )

  self.PetCardClickButton =
      self:CreateRadioButton(
        parent,
        L["SHOW_ON_CLICK"],
        "petCardInteractionMode",
        "click",
        self.RefreshPetCardMode
      )

  self.PetCardClickButton:SetPoint(
    "TOPLEFT",
    self.PetCardHoverButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self.PetCardBothButton =
      self:CreateRadioButton(
        parent,
        L["SHOW_ON_BOTH"],
        "petCardInteractionMode",
        "both",
        self.RefreshPetCardMode
      )

  self.PetCardBothButton:SetPoint(
    "TOPLEFT",
    self.PetCardClickButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self:RefreshPetCardMode()
  return self.PetCardBothButton
end

function OptionsList:BuildPetCardVisibilityOptions(parent, divider)
  local description = self:CreateOptionDescription(parent, L["PET_CARD_VISIBILITY_DESCRIPTION"], divider)

  self.PetCardPetListCheckbox =
      self:CreateCheckbox(
        parent,
        L["JOURNAL_LIST"],
        "petCardPetListEnabled",
        self.RefreshPetCardVisibility
      )

  self.PetCardPetListCheckbox:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -5
  )

  self.PetCardTeamsCheckbox =
      self:CreateCheckbox(
        parent,
        L["TEAM_PETS"],
        "petCardTeamsEnabled",
        self.RefreshPetCardVisibility
      )

  self.PetCardTeamsCheckbox:SetPoint(
    "TOPLEFT",
    self.PetCardPetListCheckbox,
    "BOTTOMLEFT",
    0,
    4
  )

  self.PetCardLevellingQueueCheckbox =
      self:CreateCheckbox(
        parent,
        L["QUEUE_PETS"],
        "petCardLevellingQueueEnabled",
        self.RefreshPetCardVisibility
      )

  self.PetCardLevellingQueueCheckbox:SetPoint(
    "TOPLEFT",
    self.PetCardTeamsCheckbox,
    "BOTTOMLEFT",
    0,
    4
  )

  self.PetCardTargetsCheckbox =
      self:CreateCheckbox(
        parent,
        L["TARGET_PETS"],
        "petCardTargetEnabled",
        self.RefreshPetCardVisibility
      )

  self.PetCardTargetsCheckbox:SetPoint(
    "TOPLEFT",
    self.PetCardLevellingQueueCheckbox,
    "BOTTOMLEFT",
    0,
    4
  )

  self.PetCardBattleSlotsCheckbox = self:CreateCheckbox(
    parent, L["PET_BATTLE_SLOTS"], "petCardBattleSlotsEnabled"
  )
  self.PetCardBattleSlotsCheckbox:SetPoint("TOPLEFT", self.PetCardTargetsCheckbox, "BOTTOMLEFT", 0, 4)

  self:RefreshPetCardVisibilityMode()
  return self.PetCardBattleSlotsCheckbox
end

function OptionsList:BuildPetCardBackgroundOptions(parent, divider)
  local description = self:CreateOptionDescription(parent, L["PET_CARD_BACKGROUND_DESCRIPTION"], divider)

  self.PetCardMarbleButton = self:CreateRadioButton(
    parent,
    L["MARBLE"],
    "ui.petCardBackground",
    "marble",
    self.RefreshPetCardBackgroundMode
  )

  self.PetCardMarbleButton:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -7
  )

  self.PetCardPetIconButton = self:CreateRadioButton(
    parent,
    L["PET_ICON"],
    "ui.petCardBackground",
    "petIcon",
    self.RefreshPetCardBackgroundMode
  )

  self.PetCardPetIconButton:SetPoint(
    "TOPLEFT",
    self.PetCardMarbleButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self.PetCardPetPortraitButton = self:CreateRadioButton(
    parent,
    L["PET_PORTRAIT"],
    "ui.petCardBackground",
    "petPortrait",
    self.RefreshPetCardBackgroundMode
  )

  self.PetCardPetPortraitButton:SetPoint(
    "TOPLEFT",
    self.PetCardPetIconButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self.PetCardPetFamilyButton = self:CreateRadioButton(
    parent,
    L["PET_FAMILY"],
    "ui.petCardBackground",
    "petFamily",
    self.RefreshPetCardBackgroundMode
  )

  self.PetCardPetFamilyButton:SetPoint(
    "TOPLEFT",
    self.PetCardPetPortraitButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self.PetCardPetExpansionButton = self:CreateRadioButton(
    parent,
    L["PET_EXPANSION"],
    "ui.petCardBackground",
    "petExpansion",
    self.RefreshPetCardBackgroundMode
  )

  self.PetCardPetExpansionButton:SetPoint(
    "TOPLEFT",
    self.PetCardPetFamilyButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self:RefreshPetCardBackgroundMode()
  return self.PetCardPetExpansionButton
end

function OptionsList:BuildLevellingQueueOptions(parent)
  local description =
      parent:CreateFontString(
        nil,
        "OVERLAY",
        "GameFontHighlightSmall"
      )

  description:SetPoint(
    "TOPLEFT",
    parent,
    "TOPLEFT",
    0,
    0
  )

  description:SetWidth(OPTION_CONTENT_WIDTH)

  description:SetJustifyH("LEFT")
  description:SetJustifyV("TOP")
  description:SetWordWrap(true)

  description:SetText(
    L["QUEUE_DESCRIPTION"]
  )

  self.LevellingQueueAutoAddEnabledButton =
      self:CreateRadioButton(
        parent,
        L["AUTO_ADD_PET"],
        "levellingQueueAutoAddMode",
        "enabled",
        self.RefreshLevellingQueueAutoAddMode
      )

  self.LevellingQueueAutoAddEnabledButton:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -7
  )

  self.LevellingQueueAutoAddDisabledButton =
      self:CreateRadioButton(
        parent,
        L["NOT_AUTO_PET_ADD"],
        "levellingQueueAutoAddMode",
        "disabled",
        self.RefreshLevellingQueueAutoAddMode
      )

  self.LevellingQueueAutoAddDisabledButton:SetPoint(
    "TOPLEFT",
    self.LevellingQueueAutoAddEnabledButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  local divider = self:CreateOptionDivider(parent, self.LevellingQueueAutoAddDisabledButton)
  local nextDescription = self:CreateOptionDescription(parent, L["QUEUE_AUTO_LOAD_NEXT_DESCRIPTION"], divider)

  self.LevellingQueueAutoLoadNextCheckbox = self:CreateCheckbox(
    parent,
    L["QUEUE_AUTO_LOAD_NEXT"],
    "levellingQueueAutoLoadNext",
    self.RefreshLevellingQueueAutoAddMode
  )
  self.LevellingQueueAutoLoadNextCheckbox:SetPoint("TOPLEFT", nextDescription, "BOTTOMLEFT", 0, -4)

  self:RefreshLevellingQueueAutoAddMode()
  return self.LevellingQueueAutoLoadNextCheckbox
end

function OptionsList:BuildSummonedPetOptions(parent)
  local description =
      parent:CreateFontString(
        nil,
        "OVERLAY",
        "GameFontHighlightSmall"
      )

  description:SetPoint(
    "TOPLEFT",
    parent,
    "TOPLEFT",
    0,
    0
  )

  description:SetWidth(OPTION_CONTENT_WIDTH)

  description:SetJustifyH("LEFT")
  description:SetJustifyV("TOP")
  description:SetWordWrap(true)

  description:SetText(
    L["SUMMONED_PET_DESCRIPTION"]
  )

  self.AutoDismissPetButton =
      self:CreateRadioButton(
        parent,
        L["AUTO_DISMISS"],
        "summonedPetMode",
        "dismiss",
        self.RefreshSummonedPetMode
      )

  self.AutoDismissPetButton:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -7
  )

  self.KeepSummonedPetButton =
      self:CreateRadioButton(
        parent,
        L["KEEP_PET"],
        "summonedPetMode",
        "keep",
        self.RefreshSummonedPetMode
      )

  self.KeepSummonedPetButton:SetPoint(
    "TOPLEFT",
    self.AutoDismissPetButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self.RestorePreviousPetButton =
      self:CreateRadioButton(
        parent,
        L["RESTORE_PET"],
        "summonedPetMode",
        "restore",
        self.RefreshSummonedPetMode
      )

  self.RestorePreviousPetButton:SetPoint(
    "TOPLEFT",
    self.KeepSummonedPetButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self:RefreshSummonedPetMode()
  return self.RestorePreviousPetButton
end

function OptionsList:BuildPetTypeFilterOptions(parent, divider)
  local description = self:CreateOptionDescription(parent, L["PET_TYPE_DESCRIPTION"], divider)

  self.PetTypeFilterBothButton =
      self:CreateRadioButton(
        parent,
        L["FILTER_BAR_AND_MENU"],
        "ui.petTypeFilterDisplayMode",
        "both",
        self.RefreshPetTypeFilterMode
      )

  self.PetTypeFilterBothButton:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -7
  )

  self.PetTypeFilterMenuButton =
      self:CreateRadioButton(
        parent,
        L["FILTER_MENU_ONLY"],
        "ui.petTypeFilterDisplayMode",
        "menu",
        self.RefreshPetTypeFilterMode
      )

  self.PetTypeFilterMenuButton:SetPoint(
    "TOPLEFT",
    self.PetTypeFilterBothButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self.PetTypeFilterBarButton =
      self:CreateRadioButton(
        parent,
        L["FILTER_BAR_ONLY"],
        "ui.petTypeFilterDisplayMode",
        "bar",
        self.RefreshPetTypeFilterMode
      )

  self.PetTypeFilterBarButton:SetPoint(
    "TOPLEFT",
    self.PetTypeFilterMenuButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self:RefreshPetTypeFilterMode()
  return self.PetTypeFilterBarButton
end

function OptionsList:BuildStatusBarOptions(parent, divider)
  local description = self:CreateOptionDescription(parent, L["STATUS_BAR_DESCRIPTION"], divider)

  self.StatusBarAllButton =
      self:CreateRadioButton(
        parent,
        L["FILTERS_AND_SORTING"],
        "statusBarClearMode",
        "all",
        self.RefreshStatusBarMode
      )

  self.StatusBarAllButton:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -7
  )

  self.StatusBarFiltersButton =
      self:CreateRadioButton(
        parent,
        L["FILTERS_ONLY"],
        "statusBarClearMode",
        "filters",
        self.RefreshStatusBarMode
      )

  self.StatusBarFiltersButton:SetPoint(
    "TOPLEFT",
    self.StatusBarAllButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self:RefreshStatusBarMode()
  return self.StatusBarFiltersButton
end

function OptionsList:BuildPetBattlesOptions(parent)
  local description =
      parent:CreateFontString(
        nil,
        "OVERLAY",
        "GameFontHighlightSmall"
      )

  description:SetPoint(
    "TOPLEFT",
    parent,
    "TOPLEFT",
    0,
    0
  )

  description:SetWidth(OPTION_CONTENT_WIDTH)

  description:SetJustifyH("LEFT")
  description:SetJustifyV("TOP")
  description:SetWordWrap(true)

  description:SetText(
    L["PET_BATTLES_DESCRIPTION"]
  )

  self.AutoOpenPvENotesCheckbox =
      self:CreateCheckbox(
        parent,
        L["OPEN_NOTES"],
        "autoOpenNotesOnPvEBattle",
        self.RefreshPetBattlesMode
      )

  self.AutoOpenPvENotesCheckbox:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -5
  )

  self.AutoOpenPetJournalCheckbox =
      self:CreateCheckbox(
        parent,
        L["OPEN_JOURNAL"],
        "autoOpenPetJournalAfterBattle",
        self.RefreshPetBattlesMode
      )

  self.AutoOpenPetJournalCheckbox:SetPoint(
    "TOPLEFT",
    self.AutoOpenPvENotesCheckbox,
    "BOTTOMLEFT",
    0,
    4
  )

  self:RefreshPetBattlesMode()
  return self.AutoOpenPetJournalCheckbox
end

function OptionsList:BuildTargetOptions(parent, divider)
  local description = self:CreateOptionDescription(parent, L["TARGETS_DESCRIPTION"], divider)

  self.TargetDisabledModeButton =
      self:CreateRadioButton(
        parent,
        L["TARGETS_DISABLED"],
        "targetTeamLoadMode",
        "off",
        self.RefreshTargetTeamLoadMode
      )

  self.TargetDisabledModeButton:SetPoint(
    "TOPLEFT",
    description,
    "BOTTOMLEFT",
    0,
    -7
  )

  self.TargetButtonModeButton =
      self:CreateRadioButton(
        parent,
        L["SHOW_LOAD_TEAM"],
        "targetTeamLoadMode",
        "button",
        self.RefreshTargetTeamLoadMode
      )

  self.TargetButtonModeButton:SetPoint(
    "TOPLEFT",
    self.TargetDisabledModeButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self.TargetAutoModeButton =
      self:CreateRadioButton(
        parent,
        L["AUTO_LOAD_TEAM"],
        "targetTeamLoadMode",
        "auto",
        self.RefreshTargetTeamLoadMode
      )

  self.TargetAutoModeButton:SetPoint(
    "TOPLEFT",
    self.TargetButtonModeButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self.TargetConfirmModeButton =
      self:CreateRadioButton(
        parent,
        L["CONFIRM_LOAD_TEAM"],
        "targetTeamLoadMode",
        "confirm",
        self.RefreshTargetTeamLoadMode
      )

  self.TargetConfirmModeButton:SetPoint(
    "TOPLEFT",
    self.TargetAutoModeButton,
    "BOTTOMLEFT",
    0,
    -2
  )

  self:RefreshTargetTeamLoadMode()
  return self.TargetConfirmModeButton
end

function OptionsList:BuildCageConfirmationOptions(parent, divider)
  local description = self:CreateOptionDescription(parent, L["CAGE_CONFIRMATION_DESCRIPTION"], divider)

  self.CageDefaultButton = self:CreateRadioButton(
    parent,
    L["DEFAULT_BLIZZARD_BEHAVIOUR"],
    "cageConfirmationMode",
    "default",
    self.RefreshCageConfirmationMode
  )

  self.CageDefaultButton:SetPoint(
    "TOPLEFT", description, "BOTTOMLEFT", 0, -7
  )

  self.CageSkipButton = self:CreateRadioButton(
    parent,
    L["TURN_CONFIRMATION_OFF"],
    "cageConfirmationMode",
    "skip",
    self.RefreshCageConfirmationMode
  )

  self.CageSkipButton:SetPoint(
    "TOPLEFT", self.CageDefaultButton, "BOTTOMLEFT", 0, -2
  )

  local warning = parent:CreateFontString(
    nil, "OVERLAY", "GameFontHighlightSmall"
  )

  warning:SetPoint(
    "TOPLEFT", self.CageSkipButton, "BOTTOMLEFT", 0, -12
  )
  warning:SetWidth(OPTION_CONTENT_WIDTH)
  warning:SetJustifyH("LEFT")
  warning:SetJustifyV("TOP")
  warning:SetWordWrap(true)
  warning:SetText(L["CAGE_CONFIRMATION_WARNING"])

  self:RefreshCageConfirmationMode()
  return warning
end

function OptionsList:BuildReleaseConfirmationOptions(parent, divider)
  local description = self:CreateOptionDescription(parent, L["RELEASE_CONFIRMATION_DESCRIPTION"], divider)

  self.ReleaseDefaultButton = self:CreateRadioButton(
    parent,
    L["DEFAULT_BLIZZARD_BEHAVIOUR"],
    "releaseConfirmationMode",
    "default",
    self.RefreshReleaseConfirmationMode
  )

  self.ReleaseDefaultButton:SetPoint(
    "TOPLEFT", description, "BOTTOMLEFT", 0, -7
  )

  self.ReleaseSkipButton = self:CreateRadioButton(
    parent,
    L["TURN_CONFIRMATION_OFF"],
    "releaseConfirmationMode",
    "skip",
    self.RefreshReleaseConfirmationMode
  )

  self.ReleaseSkipButton:SetPoint(
    "TOPLEFT", self.ReleaseDefaultButton, "BOTTOMLEFT", 0, -2
  )

  local warning = parent:CreateFontString(
    nil, "OVERLAY", "GameFontHighlightSmall"
  )

  warning:SetPoint(
    "TOPLEFT", self.ReleaseSkipButton, "BOTTOMLEFT", 0, -12
  )
  warning:SetWidth(OPTION_CONTENT_WIDTH)
  warning:SetJustifyH("LEFT")
  warning:SetJustifyV("TOP")
  warning:SetWordWrap(true)
  warning:SetText(L["RELEASE_CONFIRMATION_WARNING"])

  self:RefreshReleaseConfirmationMode()
  return warning
end

-----------------------------------------------------------------------------
-- Options refresh functions
-----------------------------------------------------------------------------

function OptionsList:RefreshFolderTabs()
  if self.FolderTabsCheckbox then
    self.FolderTabsCheckbox:SetChecked(addon.Settings:GetUI("showFolderTabs") == true)
  end
end

function OptionsList:RefreshDuplicateMode()
  if not self.SkipButton
      or not self.ReplaceButton
      or not self.KeepButton then
    return
  end

  local mode = addon.Settings:Get("duplicateTeamMode")

  self.SkipButton:SetChecked(
    mode == "skip"
  )

  self.ReplaceButton:SetChecked(
    mode == "replace"
  )

  self.KeepButton:SetChecked(
    mode == "keep"
  )
end

function OptionsList:RefreshBreedMode()
  if not self.RightBreedButton then
    return
  end

  local mode = addon.Settings:GetUI("petListBreedPosition")

  self.RightBreedButton:SetChecked(
    mode == "right"
  )

  self.AfterNameBreedButton:SetChecked(
    mode == "afterName"
  )

  self.HiddenBreedButton:SetChecked(
    mode == "hidden"
  )
end

function OptionsList:RefreshPetListMode()
  if not self.NormalRowsButton
      or not self.CompactRowsButton then
    return
  end

  local compact = addon.Settings:GetUI("compactPetListRows") == true

  self.NormalRowsButton:SetChecked(
    not compact
  )

  self.CompactRowsButton:SetChecked(
    compact
  )
end

function OptionsList:RefreshTeamCardHeightMode()
  if not self.TeamCardNormalHeightButton
      or not self.TeamCardLargeHeightButton then
    return
  end

  local mode = addon.Settings:GetUI("teamCardHeightMode") or "normal"

  self.TeamCardNormalHeightButton:
      SetChecked(
        mode == "normal"
      )

  self.TeamCardLargeHeightButton:
      SetChecked(
        mode == "large"
      )
end

function OptionsList:RefreshTeamCardIcons()
  if not self.TeamIconCheckboxes then
    return
  end

  for key, checkbox in pairs(self.TeamIconCheckboxes) do
    checkbox:SetChecked(addon.Settings:GetUI(key))
  end
end

function OptionsList:RefreshPetCardMode()
  if not self.PetCardHoverButton
      or not self.PetCardClickButton
      or not self.PetCardBothButton then
    return
  end

  local mode = addon.Settings:Get("petCardInteractionMode") or "hover"

  self.PetCardHoverButton:SetChecked(
    mode == "hover"
  )

  self.PetCardClickButton:SetChecked(
    mode == "click"
  )

  self.PetCardBothButton:SetChecked(
    mode == "both"
  )
end

function OptionsList:RefreshPetCardVisibilityMode()
  if self.PetCardPetListCheckbox then
    self.PetCardPetListCheckbox:SetChecked(
      addon.Settings:Get("petCardPetListEnabled") ~= false
    )
  end

  if self.PetCardTeamsCheckbox then
    self.PetCardTeamsCheckbox:SetChecked(
      addon.Settings:Get("petCardTeamsEnabled") ~= false
    )
  end

  if self.PetCardLevellingQueueCheckbox then
    self.PetCardLevellingQueueCheckbox:SetChecked(
      addon.Settings:Get("petCardLevellingQueueEnabled") ~= false
    )
  end

  if self.PetCardBattleSlotsCheckbox then
    self.PetCardBattleSlotsCheckbox:SetChecked(addon.Settings:Get("petCardBattleSlotsEnabled") ~= false)
  end

  if self.PetCardTargetsCheckbox then
    self.PetCardTargetsCheckbox:SetChecked(
      addon.Settings:Get("petCardTargetEnabled") ~= false
    )
  end
end

function OptionsList:RefreshPetCardBackgroundMode()
  if not self.PetCardMarbleButton
      or not self.PetCardPetIconButton
      or not self.PetCardPetPortraitButton
      or not self.PetCardPetFamilyButton
      or not self.PetCardPetExpansionButton then
    return
  end

  local mode = addon.Settings:GetUI("petCardBackground")

  self.PetCardMarbleButton:SetChecked(mode == "marble")
  self.PetCardPetIconButton:SetChecked(mode == "petIcon")
  self.PetCardPetPortraitButton:SetChecked(mode == "petPortrait")
  self.PetCardPetFamilyButton:SetChecked(mode == "petFamily")
  self.PetCardPetExpansionButton:SetChecked(mode == "petExpansion")
end

function OptionsList:RefreshLevellingQueueAutoAddMode()
  if not self.LevellingQueueAutoAddEnabledButton
      or not self.LevellingQueueAutoAddDisabledButton then
    return
  end

  local mode =
      addon.Settings:Get("levellingQueueAutoAddMode") or "disabled"

  self.LevellingQueueAutoAddEnabledButton:SetChecked(
    mode == "enabled"
  )

  self.LevellingQueueAutoAddDisabledButton:SetChecked(
    mode == "disabled"
  )

  if self.LevellingQueueAutoLoadNextCheckbox then
    self.LevellingQueueAutoLoadNextCheckbox:SetChecked(
      addon.Settings:Get("levellingQueueAutoLoadNext") == true
    )
  end
end

function OptionsList:RefreshSummonedPetMode()
  if not self.AutoDismissPetButton
      or not self.KeepSummonedPetButton
      or not self.RestorePreviousPetButton then
    return
  end

  local mode = addon.Settings:Get("summonedPetMode") or "keep"

  self.AutoDismissPetButton:SetChecked(
    mode == "dismiss"
  )

  self.KeepSummonedPetButton:SetChecked(
    mode == "keep"
  )

  self.RestorePreviousPetButton:SetChecked(
    mode == "restore"
  )
end

function OptionsList:RefreshPetTypeFilterMode()
  if not self.PetTypeFilterBothButton
      or not self.PetTypeFilterMenuButton
      or not self.PetTypeFilterBarButton then
    return
  end

  local mode =
      addon.Settings:GetUI("petTypeFilterDisplayMode") or "both"

  self.PetTypeFilterBothButton:SetChecked(mode == "both")
  self.PetTypeFilterMenuButton:SetChecked(mode == "menu")
  self.PetTypeFilterBarButton:SetChecked(mode == "bar")
end

function OptionsList:RefreshStatusBarMode()
  if not self.StatusBarAllButton
      or not self.StatusBarFiltersButton then
    return
  end

  local mode = addon.Settings:Get("statusBarClearMode") or "all"

  self.StatusBarAllButton:SetChecked(
    mode == "all"
  )

  self.StatusBarFiltersButton:SetChecked(
    mode == "filters"
  )
end

function OptionsList:RefreshPetBattlesMode()
  if self.AutoOpenPvENotesCheckbox then
    self.AutoOpenPvENotesCheckbox:SetChecked(
      addon.Settings:Get("autoOpenNotesOnPvEBattle") == true
    )
  end

  if self.AutoOpenPetJournalCheckbox then
    self.AutoOpenPetJournalCheckbox:SetChecked(
      addon.Settings:Get("autoOpenPetJournalAfterBattle") ~= false
    )
  end
end

function OptionsList:RefreshTargetTeamLoadMode()
  if not self.TargetDisabledModeButton
      or not self.TargetButtonModeButton
      or not self.TargetAutoModeButton
      or not self.TargetConfirmModeButton then
    return
  end

  local mode = addon.Settings:Get("targetTeamLoadMode") or "off"

  self.TargetDisabledModeButton:
      SetChecked(
        mode == "off"
      )

  self.TargetButtonModeButton:
      SetChecked(
        mode == "button"
      )

  self.TargetAutoModeButton:
      SetChecked(
        mode == "auto"
      )

  self.TargetConfirmModeButton:
      SetChecked(
        mode == "confirm"
      )
end

function OptionsList:RefreshCageConfirmationMode()
  if not self.CageDefaultButton or not self.CageSkipButton then
    return
  end

  local mode = addon.Settings:Get("cageConfirmationMode") or "default"

  self.CageDefaultButton:SetChecked(mode == "default")
  self.CageSkipButton:SetChecked(mode == "skip")
end

function OptionsList:RefreshReleaseConfirmationMode()
  if not self.ReleaseDefaultButton or not self.ReleaseSkipButton then
    return
  end

  local mode = addon.Settings:Get("releaseConfirmationMode") or "default"

  self.ReleaseDefaultButton:SetChecked(mode == "default")
  self.ReleaseSkipButton:SetChecked(mode == "skip")
end

-----------------------------------------------------------------------------
-- Panel update and refresh functions
-----------------------------------------------------------------------------

function OptionsList:UpdateContentHeight()
  if not self.Frame then
    return
  end

  local currentOffset = CONTENT_PADDING

  for _, item in ipairs(
    self.Frame.items or {}
  ) do
    item:ClearAllPoints()

    item:SetPoint(
      "TOPLEFT",
      self.Frame.Content,
      "TOPLEFT",
      0,
      -currentOffset
    )

    item:SetPoint(
      "TOPRIGHT",
      self.Frame.Content,
      "TOPRIGHT",
      0,
      -currentOffset
    )

    currentOffset =
        currentOffset
        + self:GetSectionLayoutHeight(item)
        + SECTION_SPACING
  end

  self.Frame.Content:SetHeight(
    math.max(
      1,
      currentOffset
      + CONTENT_PADDING
    )
  )

  if self.Frame.RefreshScrollBar then
    self.Frame:RefreshScrollBar()
  end
end

function OptionsList:Refresh()
  if self.Refreshing then
    return
  end

  if not self.Frame then
    return
  end

  self.Refreshing = true

  self:ClearItems()

  local sections = self:GetSections()
  local currentOffset = CONTENT_PADDING

  for _, section in ipairs(sections) do
    currentOffset =
        self:CreateSection(
          section,
          currentOffset
        )
  end

  self.Frame.Content:SetHeight(
    math.max(
      1,
      currentOffset
      + CONTENT_PADDING
    )
  )

  self.Refreshing = false
end

addon.UI.Views.OptionsList = OptionsList
