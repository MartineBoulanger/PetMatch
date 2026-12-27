local _, addon = ...

local L = addon.L

local TeamCard = {}
TeamCard.IconOptions = {
  { key = "showMenuIcon",       label = "SHOW_MENU_ICON",       button = "MenuButton" },
  { key = "showFavoriteIcon",   label = "SHOW_FAVORITE_ICON",   button = "FavoriteButton" },
  { key = "showNotesIcon",      label = "SHOW_NOTES_ICON",      button = "NotesButton",     field = "notes" },
  { key = "showScriptIcon",     label = "SHOW_SCRIPT_ICON",     button = "ScriptButton",    field = "script" },
  { key = "showStatisticsIcon", label = "SHOW_STATISTICS_ICON", button = "StatisticsButton" },
}

local PendingTargetNames = {}

local CARD_WIDTH = 230
local CARD_HEIGHT_NORMAL = 28
local CARD_HEIGHT_LARGE = 34
local SLOT_SPACING = 0
local SLOT_START_X = 2

local function ApplyVisualState(frame)
  if frame.Loaded and not frame.PetMatchElvUITeamCardSkinned then
    frame:SetBackdropBorderColor(1, 0.82, 0, 1)
    return
  end

  --------------------------------------------------
  -- ElvUI skin
  --------------------------------------------------
  if frame.PetMatchElvUITeamCardSkinned then
    frame:SetBackdropColor(0.06, 0.06, 0.06, 0.90)

    if frame.Loaded or frame.Selected then
      -- Selected: blue border
      frame:SetBackdropBorderColor(0.15, 0.55, 1, 1)
    elseif frame.Hovered then
      -- Hover: subtle blue border
      frame:SetBackdropBorderColor(0.15, 0.55, 1, 0.85)
    else
      -- Normal: black border
      frame:SetBackdropBorderColor(0, 0, 0, 1)
    end

    return
  end

  --------------------------------------------------
  -- EllesmereUI skin
  --------------------------------------------------
  if frame.PetMatchEllesmereUITeamCardSkinned then
    if frame.Selected then
      frame:SetBackdropBorderColor(0.25, 1, 0.85, 1)
    elseif frame.Hovered then
      frame:SetBackdropBorderColor(0.25, 1, 0.85, 0.85)
    else
      frame:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
    end

    return
  end

  --------------------------------------------------
  -- Default PetMatch skin
  --------------------------------------------------
  if frame.Selected then
    frame:SetBackdropBorderColor(0.20, 0.70, 1.00, 1.00)
  else
    frame:SetBackdropColor(0.04, 0.04, 0.04, 0.70)
    frame:SetBackdropBorderColor(0.35, 0.35, 0.35, 1.00)
  end
end

local function GetCardHeight()
  local mode = addon.Settings:GetUI("teamCardHeightMode") or "normal"

  if mode == "large" then
    return CARD_HEIGHT_LARGE
  end

  return CARD_HEIGHT_NORMAL
end

local function IsLargeCard()
  return addon.Settings:GetUI("teamCardHeightMode") == "large"
end

local function GetTargetName(team)
  if type(team) ~= "table" or type(team.targetNPCIDs) ~= "table" then
    return nil
  end

  local npcID = tonumber(team.targetNPCIDs[1])

  if not npcID then
    return nil
  end

  local targetService = addon.Services.PetBattleTarget

  if not targetService then
    return nil
  end

  -- Localized Blizzard name, cached name,
  -- or hardcoded fallback.
  local name = targetService:GetName(npcID)

  -- Register pending tooltip updates if Blizzard
  -- has not yet provided a localized name.
  if not targetService.NameCache[npcID] then
    local hyperlink = string.format(
      "unit:Creature-0-0-0-0-%d-0000000000",
      npcID
    )

    local data = C_TooltipInfo.GetHyperlink(hyperlink)

    if data and data.dataInstanceID
        and not (issecretvalue
          and issecretvalue(data.dataInstanceID)) then
      PendingTargetNames[data.dataInstanceID] = npcID
    end
  end

  return name
end

local function GetFolderColor(hex)
  if type(hex) ~= "string" then
    return nil
  end

  hex = hex:gsub("^#", "")

  if #hex == 8 then
    hex = hex:sub(3)
  end

  if #hex ~= 6 or not hex:match("^%x+$") then
    return nil
  end

  return
      tonumber(hex:sub(1, 2), 16) / 255,
      tonumber(hex:sub(3, 4), 16) / 255,
      tonumber(hex:sub(5, 6), 16) / 255
end

function TeamCard:Create(parent, team, folderColor)
  assert(parent, L["PARENT_TEAM_ERROR"])
  assert(team, L["TEAM_CARD_ERROR"])

  local frame = CreateFrame(
    "Button",
    nil,
    parent,
    "BackdropTemplate"
  )

  frame:RegisterForClicks(
    "LeftButtonUp",
    "RightButtonUp"
  )

  frame:RegisterForDrag("LeftButton")

  frame:SetScript(
    "OnDragStart",
    function(self)
      self.WasDragged = true

      local started =
          addon.UI.Components.DragDrop:StartTeam(
            self.Team,
            self
          )

      if started == false then
        self.WasDragged = false
        return
      end

      local teamList = addon.UI.Views.TeamList

      if teamList then
        teamList:BeginTeamDrag(self)
      end
    end
  )

  frame:SetScript(
    "OnDragStop",
    function(self)
      local teamList = addon.UI.Views.TeamList

      if teamList then
        teamList:FinishTeamDrag()
      end

      addon.UI.Components.DragDrop:StopTeam()

      C_Timer.After(
        0,
        function()
          self.WasDragged = false
        end
      )
    end
  )

  frame:SetSize(CARD_WIDTH, GetCardHeight())

  frame:SetBackdrop({
    bgFile = "Interface\\FrameGeneral\\UI-Background-Marble",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 128,
    edgeSize = 8,
    insets = {
      left = 3,
      right = 3,
      top = 3,
      bottom = 3,
    },
  })

  frame:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)

  frame.BackgroundGradient = frame:CreateTexture(
    nil,
    "BACKGROUND",
    nil,
    1
  )

  frame.BackgroundGradient:SetPoint("TOPLEFT", 1, -1)
  frame.BackgroundGradient:SetPoint("BOTTOMRIGHT", -1, 1)

  frame.BackgroundGradient:SetColorTexture(1, 1, 1, 1)

  frame.BackgroundGradient:SetGradient(
    "VERTICAL",
    CreateColor(0.015, 0.015, 0.015, 0.70),
    CreateColor(0.13, 0.13, 0.13, 0.8)
  )

  frame.Highlight =
      frame:CreateTexture(
        nil,
        "HIGHLIGHT"
      )

  frame.Highlight:SetAtlas(
    "PetList-ButtonHighlight",
    true
  )

  frame.Highlight:SetPoint(
    "TOPLEFT",
    frame,
    "TOPLEFT",
    0,
    0
  )

  frame.Highlight:SetPoint(
    "BOTTOMRIGHT",
    frame,
    "BOTTOMRIGHT",
    0,
    0
  )

  frame.Highlight:SetBlendMode(
    "BLEND"
  )

  frame:SetHighlightTexture(
    frame.Highlight
  )

  frame.Team = team
  frame.Selected = false
  frame.Hovered = false
  frame.PetSlots = {}
  frame.FolderColor = folderColor

  for slotIndex = 1, 3 do
    local petSlot = addon.UI.Components.PetSlot:Create(frame)
    local petSlotFrame = petSlot:GetFrame()

    if IsLargeCard() then
      petSlotFrame:SetHeight(
        CARD_HEIGHT_LARGE - 8
      )
      petSlotFrame:SetWidth(
        26
      )
    else
      petSlotFrame:SetHeight(
        CARD_HEIGHT_NORMAL - 4
      )
    end

    petSlotFrame:SetPoint(
      "LEFT",
      frame,
      "LEFT",
      SLOT_START_X
      + ((slotIndex - 1)
        * (
          petSlotFrame:GetWidth()
          + SLOT_SPACING
        )),
      0
    )

    frame.PetSlots[slotIndex] = petSlot
  end

  frame.Title = frame:CreateFontString(
    nil,
    "OVERLAY",
    "GameFontNormalSmall"
  )

  if IsLargeCard() then
    frame.Title:SetWordWrap(true)
    frame.Title:SetNonSpaceWrap(false)
    frame.Title:SetMaxLines(2)
  else
    frame.Title:SetWordWrap(false)
    frame.Title:SetNonSpaceWrap(false)
    frame.Title:SetMaxLines(1)
  end

  frame.Title:ClearAllPoints()

  frame.Title:SetJustifyH("LEFT")
  frame.Title:SetJustifyV("MIDDLE")

  frame.Target =
      frame:CreateFontString(
        nil,
        "OVERLAY",
        "GameFontHighlightSmall"
      )

  frame.Target:SetJustifyH("LEFT")
  frame.Target:SetJustifyV("MIDDLE")

  frame.Target:SetWordWrap(false)
  frame.Target:SetNonSpaceWrap(false)
  frame.Target:SetMaxLines(1)

  frame.Target:SetTextColor(
    1,
    1,
    1,
    1
  )

  frame.Target:SetText("")
  frame.Target:Hide()

  local menu = addon.UI.Actions.TeamContextMenu

  local function CreateActionButton(texture, label, action)
    local button = CreateFrame("Button", nil, frame)
    button:SetSize(16, 22)

    if texture then
      button.Icon = button:CreateTexture(nil, "ARTWORK")
      button.Icon:SetSize(15, 15)
      button.Icon:SetPoint("CENTER")
      button.Icon:SetTexture(texture)
    end

    button:SetScript("OnClick", function(owner)
      if frame.Team then
        GameTooltip:Hide()
        action(frame.Team, owner)
      end
    end)

    button:SetScript("OnEnter", function(owner)
      if frame.Team then
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        GameTooltip:SetText(label(frame.Team))
        GameTooltip:Show()
      end
    end)

    button:SetScript("OnLeave", function()
      GameTooltip:Hide()
    end)

    return button
  end

  frame.MenuButton = CreateActionButton(nil,
    function()
      return L["TEAM_MENU"]
    end,
    function(team, owner)
      menu:Show(owner, team)
    end)

  frame.MenuButton.Text = frame.MenuButton:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  frame.MenuButton.Text:SetPoint("CENTER", 0, 5)
  frame.MenuButton.Text:SetText(addon.UI.Theme.Icons.Menu)

  frame.FavoriteButton = CreateActionButton(addon.UI.Theme.Icons.Favorite,
    function(team)
      return menu:FavoriteLabel(team)
    end,
    function(team)
      menu:ToggleFavorite(team)
    end)

  frame.FavoriteButton.Icon:SetSize(30, 30)
  frame.FavoriteButton.Icon:ClearAllPoints()
  frame.FavoriteButton.Icon:SetPoint("CENTER", 2, -3)

  frame.NotesButton = CreateActionButton(addon.UI.Theme.Icons.Notes,
    function(team)
      return menu:NotesLabel(team)
    end,
    function(team)
      addon.UI.Dialogs.TeamNotesDialog:Show(team)
    end)

  frame.ScriptButton = CreateActionButton(addon.UI.Theme.Icons.Script,
    function(team)
      return menu:ScriptLabel(team)
    end,
    function(team)
      addon.UI.Dialogs.TeamScriptDialog:Show(team)
    end)

  for _, button in ipairs({ frame.NotesButton, frame.ScriptButton }) do
    local plus = button:CreateFontString(nil, "OVERLAY")
    plus:SetFont(STANDARD_TEXT_FONT, 13, "OUTLINE")
    plus:SetPoint("CENTER", button.Icon, "BOTTOMRIGHT", -3, 2)
    plus:SetTextColor(0.2, 1, 0.2)
    plus:SetText("+")
    button.AddIndicator = plus
  end

  frame.StatisticsButton = CreateActionButton(addon.UI.Theme.Icons.Statistics,
    function()
      return L["STATISTICS"]
    end,
    function(team)
      addon.UI.Dialogs.TeamStatisticsDialog:Show(team)
    end)

  function frame:LayoutIcons()
    local inset = 3

    for _, option in ipairs(TeamCard.IconOptions) do
      local button = self[option.button]
      local visible = addon.Settings:GetUI(option.key)

      if option.field then
        button.AddIndicator:SetShown(visible and addon.Utils:Trim(self.Team[option.field] or "") == "")
      elseif visible and button == self.StatisticsButton then
        visible = addon.Services.TeamStatistics:HasStats(self.Team)
      end

      button:SetShown(visible)
      button:ClearAllPoints()

      if visible then
        button:SetPoint("RIGHT", self, "RIGHT", -inset, 0)
        inset = inset + button:GetWidth()
      end
    end

    return inset + 3
  end

  function frame:RefreshState()
    local team = self.Team

    if not team then
      return
    end

    if team.favorite then
      self.FavoriteButton.Icon:SetDesaturated(false)
      self.FavoriteButton.Icon:SetAlpha(1)
    else
      self.FavoriteButton.Icon:SetDesaturated(true)
      self.FavoriteButton.Icon:SetAlpha(0.4)
    end
  end

  function frame:SetTeam(newTeam)
    self.Team = newTeam
    local textInset = self:LayoutIcons()

    local title = newTeam.name or "Unnamed Team"

    self.Title:SetText(title)

    local r, g, b = GetFolderColor(self.FolderColor)

    if r then
      self.Title:SetTextColor(r, g, b, 1)
    else
      self.Title:SetTextColor(1, 0.82, 0, 1)
    end

    local targetName = GetTargetName(newTeam)

    self.Title:ClearAllPoints()
    self.Target:ClearAllPoints()

    if targetName then
      --------------------------------------------------
      -- With target:
      -- same layout for Normal and Large
      --------------------------------------------------
      self.Title:SetWordWrap(false)
      self.Title:SetNonSpaceWrap(false)
      self.Title:SetMaxLines(1)

      self.Target:SetText(
        targetName
      )

      self.Target:Show()

      self.Title:ClearAllPoints()
      self.Target:ClearAllPoints()

      if IsLargeCard() then
        self.Title:SetPoint(
          "BOTTOMLEFT",
          self,
          "LEFT",
          86,
          3
        )
      else
        self.Title:SetPoint(
          "TOPLEFT",
          self,
          "TOPLEFT",
          80,
          -2
        )
      end

      self.Title:SetPoint(
        "RIGHT",
        self,
        "RIGHT",
        -textInset,
        0
      )

      if IsLargeCard() then
        self.Target:SetPoint(
          "TOPLEFT",
          self.Title,
          "BOTTOMLEFT",
          0,
          -5
        )
      else
        self.Target:SetPoint(
          "TOPLEFT",
          self.Title,
          "BOTTOMLEFT",
          0,
          -2
        )
      end

      self.Target:SetPoint(
        "RIGHT",
        self,
        "RIGHT",
        -textInset,
        0
      )
    else
      --------------------------------------------------
      -- No target:
      -- allow team name to wrap to 2 lines
      --------------------------------------------------
      self.Target:SetText("")
      self.Target:Hide()

      self.Title:SetWordWrap(true)
      self.Title:SetNonSpaceWrap(false)
      self.Title:SetMaxLines(2)

      if IsLargeCard() then
        self.Title:SetPoint(
          "LEFT",
          self,
          "LEFT",
          86,
          0
        )
      else
        self.Title:SetPoint(
          "LEFT",
          self,
          "LEFT",
          80,
          0
        )
      end

      self.Title:SetPoint(
        "RIGHT",
        self,
        "RIGHT",
        -textInset,
        0
      )
    end

    --------------------------------------------------
    -- Favorite
    --------------------------------------------------
    if newTeam.favorite then
      self.FavoriteButton.Icon:SetDesaturated(false)
      self.FavoriteButton.Icon:SetVertexColor(
        1,
        0.82,
        0
      )
      self.FavoriteButton.Icon:SetAlpha(1)
    else
      self.FavoriteButton.Icon:SetDesaturated(true)
      self.FavoriteButton.Icon:SetVertexColor(
        0.7,
        0.7,
        0.7
      )
      self.FavoriteButton.Icon:SetAlpha(0.45)
    end

    --------------------------------------------------
    -- Pet slots
    --------------------------------------------------
    for slotIndex = 1, 3 do
      local petSlot = self.PetSlots[slotIndex]

      local specialSlot =
          newTeam.specialSlots
          and newTeam.specialSlots[slotIndex]

      if specialSlot then
        petSlot:SetSpecialSlot(
          specialSlot
        )
      else
        petSlot:SetPet(
          newTeam.pets
          and newTeam.pets[slotIndex]
          or nil,
          newTeam,
          slotIndex
        )
      end
    end

    self:RefreshState()
  end

  function frame:SetLoaded(loaded)
    self.Loaded = loaded

    if not self.PetMatchElvUITeamCardSkinned then
      addon.UI.Components.PetRow:SetSelectionGlow(self, self.Highlight, loaded)
    end

    ApplyVisualState(self)
  end

  function frame:SetSelected(selected)
    self.Selected = selected == true
    ApplyVisualState(self)
  end

  frame:SetScript("OnEnter", function(self)
    self.Hovered = true
    ApplyVisualState(self)
  end)

  frame:SetScript("OnLeave", function(self)
    self.Hovered = false
    ApplyVisualState(self)
  end)

  frame:SetScript("OnClick", function(self, button)
    if self.WasDragged then
      return
    end

    local team = self.Team

    if not team then
      return
    end

    if button == "RightButton" then
      addon.UI.Actions.TeamContextMenu:Show(
        self,
        team
      )

      return
    end

    if button ~= "LeftButton" then
      return
    end

    local success, errorMessage =
        addon.Services.Team:Load(team.id)

    if not success then
      addon.Logger:Warn(
        errorMessage or L["UNABLE_LOAD_TEAM"]
      )

      return
    end

    -- TeamService:Load owns selection and TEAM_LOADED notification.
  end)

  frame:SetTeam(team)

  addon.SkinManager:ApplyTeamCard(frame)

  ApplyVisualState(frame)

  return frame
end

function TeamCard:IsIconSetting(key)
  for _, option in ipairs(self.IconOptions) do
    if key == "ui." .. option.key then
      return true
    end
  end

  return false
end

local targetLoaderFrame = CreateFrame("Frame")

targetLoaderFrame:RegisterEvent("TOOLTIP_DATA_UPDATE")

targetLoaderFrame:SetScript(
  "OnEvent",
  function(_, _, dataInstanceID)
    local npcID = PendingTargetNames[dataInstanceID]

    if not npcID then
      return
    end

    local hyperlink =
        string.format(
          "unit:Creature-0-0-0-0-%d-0000000000",
          npcID
        )

    local data =
        C_TooltipInfo.GetHyperlink(hyperlink)

    if not data then
      return
    end

    for _, line in ipairs(data.lines or {}) do
      if line.type == Enum.TooltipDataLineType.UnitName then
        local leftText = line.leftText

        if leftText and issecretvalue(leftText) then
          PendingTargetNames[dataInstanceID] = nil
          return
        end

        if leftText and not issecretvalue(leftText) then
          local targetService = addon.Services.PetBattleTarget

          if targetService then
            targetService.NameCache[npcID] = leftText
          end

          PendingTargetNames[dataInstanceID] = nil

          local teamList = addon.UI and addon.UI.Views and addon.UI.Views.TeamList

          if teamList and type(teamList.Refresh) == "function" then
            teamList:Refresh()
          end

          return
        end
      end
    end
  end
)

addon.UI.Components.TeamCard = TeamCard
