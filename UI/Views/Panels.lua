local _, addon = ...

local L = addon.L
local Panels = {}

local PANEL_WIDTH = 275
local PANEL_HEIGHT = 606
local CONTENT_GAP = 5
local TAB_HEIGHT = 28

local closeButton = addon.UI.Base.CloseButton

function Panels:BringToFront()
  if not self.Frame or InCombatLockdown() then
    return
  end

  self.Frame:SetFrameStrata("HIGH")
  self.Frame:SetFrameLevel(100)

  closeButton:Sync(self.CloseButton)
end

function Panels:SendBehindCenterPanel()
  if not self.Frame or InCombatLockdown() then
    return
  end

  self.Frame:SetFrameStrata("LOW")
  self.Frame:SetFrameLevel(1)

  closeButton:Sync(self.CloseButton)
end

function Panels:HookCenterFrame(centerFrame)
  if not centerFrame then
    return
  end

  if centerFrame.__PetMatchLayerHooked then
    return
  end

  centerFrame.__PetMatchLayerHooked = true

  centerFrame:HookScript(
    "OnMouseDown",
    function()
      self:SendBehindCenterPanel()
    end
  )
end

function Panels:UpdateLayering()
  if not self.Frame or not self.Frame:IsShown() then
    return
  end

  local centerFrame = GetUIPanel and GetUIPanel("center") or nil

  if centerFrame then
    self:HookCenterFrame(centerFrame)
    self:SendBehindCenterPanel()
  else
    self:BringToFront()
  end
end

function Panels:CreateCloseButton()
  if not self.Frame or InCombatLockdown() then
    return
  end

  if self.CloseButton then
    return self.CloseButton
  end

  self.CloseButton = closeButton:Create(self.Frame, function()
    if InCombatLockdown() then
      return
    end

    if not self:Hide() then
      return
    end

    if CollectionsJournal then
      HideUIPanel(CollectionsJournal)
    elseif PetJournal then
      local parent = PetJournal:GetParent()

      if parent then
        HideUIPanel(parent)
      else
        PetJournal:Hide()
      end
    end
  end, { name = "PetMatchCloseButton" })

  return self.CloseButton
end

function Panels:UpdateBlizzardCloseButton()
  local closeButton = CollectionsJournal
      and CollectionsJournal.CloseButton

  if not closeButton then
    return
  end

  local petMatchVisible = self.Frame
      and self.Frame:IsVisible()

  closeButton:SetAlpha(
    petMatchVisible and 0 or 1
  )
end

function Panels:UpdatePosition()
  if not self.Frame
      or not PetJournal then
    return
  end

  self.Frame:ClearAllPoints()

  self.Frame:SetPoint(
    "TOPLEFT",
    PetJournal,
    "TOPRIGHT",
    -6,
    0
  )

  addon.SkinManager:PositionMainFrame(self.Frame)
end

function Panels:Create()
  if self.Frame then
    return self.Frame
  end

  assert(
    PetJournal,
    L["PETMATCH_UNAVAILABLE"]
  )

  local frame =
      CreateFrame(
        "Frame",
        "PetMatchPanels",
        UIParent,
        "DefaultPanelTemplate"
      )

  frame:SetFrameStrata("HIGH")
  self.NormalFrameStrata = frame:GetFrameStrata()

  frame:EnableMouse(true)

  frame:HookScript(
    "OnMouseDown",
    function()
      self:BringToFront()
    end
  )

  frame:SetSize(
    PANEL_WIDTH,
    PANEL_HEIGHT
  )

  self.Frame = frame
  self:UpdatePosition()

  addon.SkinManager:ApplyMainFrame(frame)

  --------------------------------------------------
  -- Blizzard title
  --------------------------------------------------
  if frame.TitleContainer
      and frame.TitleContainer.TitleText then
    frame.TitleContainer.TitleText:SetText(
      L["PETMATCH"]
    )
  elseif type(frame.SetTitle) == "function" then
    frame:SetTitle(
      L["PETMATCH"]
    )
  end

  --------------------------------------------------
  -- Existing content frame
  --------------------------------------------------
  self.ContentFrame =
      CreateFrame(
        "Frame",
        nil,
        frame
      )

  self.ContentFrame:SetPoint(
    "TOPLEFT",
    frame.TitleContainer,
    "BOTTOMLEFT",
    0,
    -4
  )

  self.ContentFrame:SetPoint(
    "TOPRIGHT",
    frame,
    "TOPRIGHT",
    -4,
    0
  )

  self.ContentFrame:SetPoint(
    "BOTTOMLEFT",
    frame,
    "BOTTOMLEFT",
    0,
    4
  )

  self.ContentFrame:SetPoint(
    "BOTTOMRIGHT",
    frame,
    "BOTTOMRIGHT",
    -4,
    4
  )

  --------------------------------------------------
  -- Teams
  --------------------------------------------------
  self.TeamsFrame =
      CreateFrame(
        "Frame",
        nil,
        self.ContentFrame
      )

  self.TeamsFrame:SetAllPoints(
    self.ContentFrame
  )

  --------------------------------------------------
  -- Levelling Queue
  --------------------------------------------------
  self.LevellingQueueFrame =
      CreateFrame(
        "Frame",
        nil,
        self.ContentFrame
      )

  self.LevellingQueueFrame:SetAllPoints(
    self.ContentFrame
  )

  self.LevellingQueueFrame:Hide()

  --------------------------------------------------
  -- Options
  --------------------------------------------------
  self.OptionsFrame =
      CreateFrame(
        "Frame",
        nil,
        self.ContentFrame
      )

  self.OptionsFrame:SetAllPoints(
    self.ContentFrame
  )

  self.OptionsFrame:Hide()

  --------------------------------------------------
  -- Options marble background
  --------------------------------------------------
  self.OptionsBackground =
      CreateFrame(
        "Frame",
        nil,
        self.OptionsFrame,
        "BackdropTemplate"
      )

  self.OptionsBackground:SetBackdrop({
    bgFile = "Interface\\FrameGeneral\\UI-Background-Marble",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 128,
    edgeSize = 12,
    insets = {
      left = 3,
      right = 3,
      top = 3,
      bottom = 3,
    },
  })

  self.OptionsBackground:SetBackdropColor(
    0.55,
    0.55,
    0.55,
    0.95
  )

  self.OptionsBackground:SetBackdropBorderColor(
    0.35,
    0.35,
    0.35,
    1
  )

  --------------------------------------------------
  -- Apply selected UI skin
  --------------------------------------------------
  -- addon.SkinManager:ApplyBackdrop(self.OptionsBackground)
  addon.SkinManager:ApplyListPanel(self.OptionsBackground)

  self.OptionsBackground:SetPoint(
    "TOPLEFT",
    self.OptionsFrame,
    "TOPLEFT",
    -22,
    2
  )

  self.OptionsBackground:SetPoint(
    "BOTTOMRIGHT",
    self.OptionsFrame,
    "BOTTOMRIGHT",
    -20,
    0
  )

  --------------------------------------------------
  -- Options list
  --------------------------------------------------
  self.OptionsList =
      addon.UI.Views.OptionsList:Create(
        self.OptionsBackground
      )

  self.OptionsList:ClearAllPoints()

  self.OptionsList:SetPoint(
    "TOPLEFT",
    self.OptionsBackground,
    "TOPLEFT",
    3,
    -3
  )

  self.OptionsList:SetPoint(
    "BOTTOMRIGHT",
    self.OptionsBackground,
    "BOTTOMRIGHT",
    -3,
    3
  )

  --------------------------------------------------
  -- Levelling Queue
  --------------------------------------------------
  self.LevellingQueuePanel =
      addon.UI.Views.LevellingQueuePanel:Create(
        self.LevellingQueueFrame
      )

  self.LevellingQueuePanel:SetAllPoints()
  self.LevellingQueuePanel:SetPoint(
    "TOPLEFT",
    self.LevellingQueueFrame,
    "TOPLEFT",
    -2,
    -2
  )

  self.LevellingQueuePanel:SetPoint(
    "BOTTOMRIGHT",
    self.LevellingQueueFrame,
    "BOTTOMRIGHT",
    0,
    0
  )

  --------------------------------------------------
  -- Team controls
  --------------------------------------------------
  self.TeamListControls =
      addon.UI.Actions.TeamListControls:Create(
        self.TeamsFrame
      )

  self.TeamListControls:ClearAllPoints()
  self.TeamListControls:SetPoint(
    "TOPLEFT",
    self.TeamsFrame,
    "TOPLEFT",
    -20,
    5
  )

  --------------------------------------------------
  -- New folder
  --------------------------------------------------
  self.NewFolderButton =
      self:CreateNewFolderButton(
        self.TeamsFrame
      )

  --------------------------------------------------
  -- Companion addons sit beside the Pet Journal's help button.
  --------------------------------------------------
  self:CreateAddonButtons(PetJournal)

  self.TeamListBackground =
      CreateFrame(
        "Frame",
        nil,
        self.TeamsFrame,
        "BackdropTemplate"
      )

  --------------------------------------------------
  -- Team list background
  --------------------------------------------------
  self.TeamListBackground:SetBackdrop({
    bgFile = "Interface\\FrameGeneral\\UI-Background-Marble",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 128,
    edgeSize = 12,
    insets = {
      left = 3,
      right = 3,
      top = 3,
      bottom = 3,
    },
  })

  self.TeamListBackground:SetBackdropColor(
    0.55,
    0.55,
    0.55,
    0.95
  )

  self.TeamListBackground:SetBackdropBorderColor(
    0.35,
    0.35,
    0.35,
    1
  )

  --------------------------------------------------
  -- Apply selected UI skin
  --------------------------------------------------
  -- addon.SkinManager:ApplyBackdrop(self.TeamListBackground)
  addon.SkinManager:ApplyListPanel(self.TeamListBackground)

  self.TeamListBackground:SetPoint(
    "TOPLEFT",
    self.TeamListControls,
    "BOTTOMLEFT",
    0,
    -CONTENT_GAP
  )

  self.TeamListBackground:SetPoint(
    "TOPRIGHT",
    self.TeamListControls,
    "BOTTOMRIGHT",
    0,
    -CONTENT_GAP
  )

  self.TeamListBackground:SetPoint(
    "BOTTOMLEFT",
    self.NewFolderButton,
    "TOPLEFT",
    0,
    -1
  )

  self.TeamListBackground:SetPoint(
    "BOTTOMRIGHT",
    self.NewFolderButton,
    "TOPRIGHT",
    0,
    -1
  )

  --------------------------------------------------
  -- Team list
  --------------------------------------------------
  self.TeamListFrame =
      addon.UI.Views.TeamList:Create(
        self.TeamsFrame
      )

  self.TeamListFrame:ClearAllPoints()

  self.TeamListFrame:SetPoint(
    "TOPLEFT",
    self.TeamListBackground,
    "TOPLEFT",
    4,
    -4
  )

  self.TeamListFrame:SetPoint(
    "TOPRIGHT",
    self.TeamListBackground,
    "TOPRIGHT",
    -4,
    -4
  )

  self.TeamListFrame:SetPoint(
    "BOTTOMLEFT",
    self.TeamListBackground,
    "BOTTOMLEFT",
    4,
    4
  )

  self.TeamListFrame:SetPoint(
    "BOTTOMRIGHT",
    self.TeamListBackground,
    "BOTTOMRIGHT",
    -4,
    4
  )

  --------------------------------------------------
  -- Tabs
  --------------------------------------------------
  self:CreateTabs(frame)
  self:SelectTab("teams")

  self:CreateCloseButton()

  frame:HookScript("OnShow", function()
    self:UpdateBlizzardCloseButton()
  end)

  frame:HookScript("OnHide", function()
    self:UpdateBlizzardCloseButton()
  end)

  frame:Hide()

  return frame
end

function Panels:CreateTabs(parent)
  self.Tabs = {}

  --------------------------------------------------
  -- Teams
  --------------------------------------------------
  local teamsTab =
      CreateFrame(
        "Button",
        nil,
        parent,
        "PanelTabButtonTemplate"
      )

  teamsTab:SetText(L["TEAMS"])
  teamsTab:SetHeight(TAB_HEIGHT)

  teamsTab:SetScript(
    "OnClick",
    function()
      self:SelectTab("teams")
    end
  )

  self.Tabs.teams = {
    button = teamsTab,
    frame = self.TeamsFrame,
  }

  --------------------------------------------------
  -- Levelling Queue
  --------------------------------------------------
  local levellingTab =
      CreateFrame(
        "Button",
        nil,
        parent,
        "PanelTabButtonTemplate"
      )

  levellingTab:SetText(L["LEVELLING"])
  levellingTab:SetHeight(TAB_HEIGHT)

  levellingTab:SetScript(
    "OnClick",
    function()
      self:SelectTab(
        "levelling"
      )
    end
  )

  self.Tabs.levelling = {
    button = levellingTab,
    frame = self.LevellingQueueFrame,
  }

  --------------------------------------------------
  -- Options
  --------------------------------------------------
  local optionsTab =
      CreateFrame(
        "Button",
        nil,
        parent,
        "PanelTabButtonTemplate"
      )

  optionsTab:SetText(L["OPTIONS"])
  optionsTab:SetHeight(TAB_HEIGHT)

  optionsTab:SetScript(
    "OnClick",
    function()
      self:SelectTab(
        "options"
      )
    end
  )

  self.Tabs.options = {
    button = optionsTab,
    frame = self.OptionsFrame,
  }

  --------------------------------------------------
  -- Position
  --------------------------------------------------
  optionsTab:SetPoint(
    "BOTTOMRIGHT",
    parent,
    "BOTTOMRIGHT",
    -12,
    -25
  )

  levellingTab:SetPoint(
    "RIGHT",
    optionsTab,
    "LEFT",
    -3,
    0
  )

  teamsTab:SetPoint(
    "RIGHT",
    levellingTab,
    "LEFT",
    -3,
    0
  )

  --------------------------------------------------
  -- Frame levels
  --------------------------------------------------
  local tabLevel = parent:GetFrameLevel() + 20

  teamsTab:SetFrameLevel(tabLevel)
  levellingTab:SetFrameLevel(tabLevel)
  optionsTab:SetFrameLevel(tabLevel)

  addon.SkinManager:ApplyTab(teamsTab)
  addon.SkinManager:ApplyTab(levellingTab)
  addon.SkinManager:ApplyTab(optionsTab)
end

function Panels:SelectTab(tabKey)
  if InCombatLockdown() then
    return
  end

  if not self.Tabs then
    return
  end

  for key, tab in pairs(self.Tabs) do
    local selected = key == tabKey
    tab.frame:SetShown(selected)

    if selected then
      PanelTemplates_SelectTab(tab.button)
    else
      PanelTemplates_DeselectTab(tab.button)
    end

    if tab.button.PetMatchUpdateSkin then
      tab.button:PetMatchUpdateSkin(selected)
    end
  end

  self.SelectedTab = tabKey

  if tabKey == "levelling"
      and addon.UI.Views.LevellingQueuePanel
      and addon.UI.Views.LevellingQueuePanel.Refresh then
    addon.UI.Views.LevellingQueuePanel:Refresh()
  end
end

function Panels:Show()
  if InCombatLockdown() then
    return
  end

  local frame = self:Create()

  if self.TeamList
      and addon.UI.Views.TeamList.Refresh then
    addon.UI.Views.TeamList:Refresh()
  end

  frame:Show()

  self:UpdateBlizzardCloseButton()
  self:UpdateLayering()
end

function Panels:Hide()
  if not self.Frame then
    return false
  end

  if InCombatLockdown() then
    return false
  end

  self.Frame:Hide()

  return true
end

function Panels:CreateNewFolderButton(parent)
  local button =
      addon.UI.Base.Button:Create(
        parent,
        {
          text = L["NEW_FOLDER"],
          width = 120,
          height = 22,

          onClick = function()
            addon.UI.Dialogs.FolderDialog:
                ShowCreate()
          end,
        }
      )

  button:ClearAllPoints()

  button:SetPoint(
    "BOTTOMLEFT",
    parent,
    "BOTTOMLEFT",
    -20,
    0
  )

  self.NewFolderButton = button

  return button
end

function Panels:CreateAddonButtons(journal)
  local previous = journal.MainHelpButton or PetJournalTutorialButton

  if not previous then
    return
  end

  local helpButton = previous
  local size = 26
  -- Scale Blizzard's border and highlight from their 32px reference size.
  local scale = size / 32

  local function createButton(name, toggle)
    if not C_AddOns.IsAddOnLoaded(name) then
      return
    end

    local button = CreateFrame("Button", nil, journal)
    button:SetSize(size, size)
    button:SetFrameLevel(previous:GetFrameLevel())

    local first = previous == helpButton
    local spacing = ((first and 32 or size) + size) / 2 + 1

    button:SetPoint("CENTER", previous, "CENTER", spacing, first and 2 or 0)

    previous = button

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetColorTexture(0, 0, 0, 1)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("CENTER")
    icon:SetSize(size - 2, size - 2)
    icon:SetTexture(C_AddOns.GetAddOnMetadata(name, "IconTexture") or 134400)

    local mask = button:CreateMaskTexture()
    mask:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(icon)

    background:SetAllPoints(icon)
    background:AddMaskTexture(mask)
    icon:AddMaskTexture(mask)

    local ring = button:CreateTexture(nil, "OVERLAY")
    ring:SetSize(64 * scale, 64 * scale)
    ring:SetPoint("CENTER", button, "CENTER", 12 * scale, -13 * scale)
    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetPoint("CENTER", button, "CENTER", -scale, scale)
    highlight:SetSize(46 * scale, 46 * scale)
    highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    highlight:SetBlendMode("ADD")

    button:SetScript("OnClick", toggle)
    button:SetScript("OnEnter", function(owner)
      GameTooltip:SetOwner(owner, "ANCHOR_TOP")
      GameTooltip:SetText(C_AddOns.GetAddOnMetadata(name, "Title") or name, 1, 0.82, 0)
      GameTooltip:AddLine(L["TOGGLE_ADDON_TOOLTIP"], 1, 1, 1, true)
      GameTooltip:Show()
    end)

    button:SetScript("OnLeave", function()
      GameTooltip:Hide()
    end)

    return button
  end

  self.PMLButton = createButton("PetMastersLeagueLogs", function()
    local pml = _G.PetMastersLeagueLogs
    if pml and pml.Toggle then
      pml.Toggle()
    end
  end)

  self.PFFHButton = createButton("PetFamilyFamiliarHelper", function()
    if _G.PFFH_Toggle then
      _G.PFFH_Toggle()
    end
  end)
end

function Panels:Refresh()
  if addon.UI.Views.TeamList.Refresh then
    addon.UI.Views.TeamList:Refresh()
  end
end

addon.UI.Views.Panels = Panels
