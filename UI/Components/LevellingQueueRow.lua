local _, addon = ...

local L = addon.L

local LevellingQueueRow = {}

LevellingQueueRow.__index = LevellingQueueRow

local ROW_HEIGHT = 48
local ICON_SIZE = 36

local function GetQualityColor(quality)
  quality = tonumber(quality) or 0

  local color = addon.Constants.PET_RARITY_COLORS[quality]

  if not color then
    return 1, 1, 1
  end

  return
      color.r or 1,
      color.g or 1,
      color.b or 1
end

function LevellingQueueRow:IsItemTargeting()
  local panel = addon.UI.Views.LevellingQueuePanel
  return panel and panel.PendingItemID ~= nil
end

local function HandleSpecialPetClick(petGUID)
  if not petGUID then
    return false
  end

  if not SpellIsTargeting() then
    return false
  end

  local pet =
      addon.Services.PetJournal:GetPet(petGUID)

  if not pet or pet.canBattle ~= true then
    return false
  end

  C_PetJournal.SpellTargetBattlePet(petGUID)

  return true
end

local function UpdateVisualState(instance)
  local frame = instance.Frame

  if not frame or not instance.PetMatchElvUILevellingSkinned then
    return
  end

  if instance.ItemTargeting then
    frame:SetBackdropBorderColor(1, 0.82, 0, 1)
  elseif instance.Selected then
    frame:SetBackdropBorderColor(0.15, 0.55, 1, 1)
  elseif instance.Hovered then
    frame:SetBackdropBorderColor(0.15, 0.55, 1, 0.85)
  else
    frame:SetBackdropBorderColor(0, 0, 0, 1)
  end
end

function LevellingQueueRow:Create(parent, list)
  local instance =
      setmetatable(
        {},
        LevellingQueueRow
      )

  instance.List = list

  local visual = addon.UI.Components.PetRow:Create(parent)

  for key, value in pairs(visual) do instance[key] = value end
  local frame = instance.Frame

  frame:SetHeight(
    ROW_HEIGHT
  )

  frame:RegisterForClicks(
    "LeftButtonUp",
    "RightButtonUp"
  )

  frame:RegisterForDrag(
    "LeftButton"
  )

  --------------------------------------------------
  -- Blizzard-style row
  --------------------------------------------------
  instance.Frame = frame

  --------------------------------------------------
  -- Name
  --------------------------------------------------
  addon.UI.Components.PetRow:CreateLabels(instance)

  --------------------------------------------------
  -- Experience
  --------------------------------------------------
  instance.XPBar =
      CreateFrame(
        "StatusBar",
        nil,
        frame
      )

  instance.XPBar:SetSize(
    130,
    8
  )

  instance.XPBar:SetPoint(
    "BOTTOMLEFT",
    instance.Icon,
    "BOTTOMRIGHT",
    8,
    0
  )

  instance.XPBar:SetFrameLevel(
    frame:GetFrameLevel() + 5
  )


  instance.XPBar:SetStatusBarTexture(
    "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill"
  )

  instance.XPBar:SetStatusBarColor(0, 0.55, 0.75, 1)

  instance.XPBar:SetMinMaxValues(
    0,
    1
  )

  instance.XPBar:SetValue(0)

  instance.XPBarBackground =
      instance.XPBar:CreateTexture(
        nil,
        "BACKGROUND"
      )

  instance.XPBarBackground:SetAllPoints(
    instance.XPBar
  )

  instance.XPBarBackground:SetColorTexture(
    0.26,
    0.26,
    0.26,
    0.7
  )

  instance.XPBarBorder =
      instance.XPBar:CreateTexture(
        nil,
        "OVERLAY"
      )

  instance.XPBarBorder:SetTexture(
    "Interface\\Tooltips\\UI-StatusBar-Border"
  )

  instance.XPBarBorder:SetPoint(
    "TOPLEFT",
    instance.XPBar,
    "TOPLEFT",
    -2,
    2
  )

  instance.XPBarBorder:SetPoint(
    "BOTTOMRIGHT",
    instance.XPBar,
    "BOTTOMRIGHT",
    2,
    -2
  )

  --------------------------------------------------
  -- Experience text
  --------------------------------------------------
  instance.XPText =
      instance.XPBar:CreateFontString(
        nil,
        "OVERLAY",
        "GameFontHighlightSmall"
      )

  instance.XPText:SetPoint(
    "CENTER",
    instance.XPBar,
    "CENTER",
    0,
    0
  )

  instance.XPText:SetJustifyH("CENTER")

  --------------------------------------------------
  -- Breed
  --------------------------------------------------
  instance.Breed =
      frame:CreateFontString(
        nil,
        "OVERLAY",
        "GameFontHighlightSmall"
      )

  instance.Breed:SetPoint(
    "RIGHT",
    frame,
    "RIGHT",
    -8,
    0
  )

  instance.Breed:SetWidth(38)
  instance.Breed:SetJustifyH("RIGHT")

  instance.Breed:SetTextColor(
    1,
    1,
    1,
    1
  )

  --------------------------------------------------
  -- Family
  --------------------------------------------------
  instance.Family =
      frame:CreateTexture(
        nil,
        "BACKGROUND",
        nil,
        2
      )

  instance.Family:SetSize(
    ICON_SIZE + 4,
    ICON_SIZE + 4
  )

  instance.Family:SetPoint(
    "RIGHT",
    frame,
    "RIGHT",
    -4,
    0
  )

  instance.Family:SetAlpha(
    0.20
  )

  --------------------------------------------------
  -- Tooltip
  --------------------------------------------------
  if addon.UI.Components.PetTooltip then
    addon.UI.Components.PetTooltip:
        Attach(
          frame,

          function(control)
            if not control.petGUID then
              return nil
            end

            return "petGUID",
                control.petGUID
          end,

          "ANCHOR_RIGHT",
          "queue"
        )

    addon.UI.Components.PetTooltip:
        SetClickBlocker(
          frame,
          function()
            return SpellIsTargeting() == true
          end
        )
  end

  frame:SetScript(
    "OnClick",
    function(_, button)
      if button == "LeftButton" and instance.PetGUID then
        if SpellIsTargeting() then
          HandleSpecialPetClick(instance.PetGUID)
        else
          addon.PetJournalModules.Independent:SelectPetByGUID(instance.PetGUID)
        end
      elseif button == "RightButton" then
        instance:OpenContextMenu()
      end
    end
  )

  --------------------------------------------------
  -- Drag
  --------------------------------------------------
  frame:SetScript(
    "OnDragStart",
    function()
      instance:StartDrag()
    end
  )

  frame:SetScript(
    "OnDragStop",
    function()
      instance:StopDrag()
    end
  )

  frame:SetScript("OnReceiveDrag", function()
    local panel = addon.UI.Views.LevellingQueuePanel

    if panel then
      panel:HandleExternalDrop()
    end
  end)

  frame:HookScript("OnMouseUp", function(_, button)
    if button ~= "LeftButton" then
      return
    end

    local panel = addon.UI.Views.LevellingQueuePanel

    if panel then
      panel:HandleExternalDrop()
    end
  end)

  addon.SkinManager:ApplyLevellingQueueRow(instance)
  addon.SkinManager:ApplyLevellingXPBar(instance)
  addon.SkinManager:ApplyPetIcon(instance)

  frame:HookScript("OnEnter", function()
    local drag = addon.UI.Components.LevellingQueueDrag

    if drag and drag:IsDragging()
        and drag:GetSource() == "petJournal" then
      addon.UI.Views.LevellingQueueList:BeginExternalDrag()
    end

    instance.Hovered = true
    UpdateVisualState(instance)
  end)

  frame:HookScript("OnLeave", function()
    instance.Hovered = false
    UpdateVisualState(instance)
  end)

  frame:Hide()

  return instance
end

function LevellingQueueRow:UpdateSelection()
  self.Selected = self.PetGUID ~= nil
      and self.PetGUID == addon.PetJournalModules.Independent.selectedKey

  addon.UI.Components.PetRow:SetSelected(self, self.Selected)

  UpdateVisualState(self)
end

function LevellingQueueRow:SetPet(item)
  local pet = item and item.pet

  if not pet then
    self:Clear()
    return
  end

  self.Item = item
  self.PetGUID = item.petGUID
  self.Index = item.index
  self.Frame.petGUID = item.petGUID

  self:UpdateSelection()

  self.Icon:SetTexture(pet.icon)

  self.Name:SetText(pet.name or L["UNKNOWN"])

  local r, g, b = GetQualityColor(pet.quality)

  self.Name:SetTextColor(
    r,
    g,
    b,
    1
  )

  --------------------------------------------------
  -- Default rarity border
  --------------------------------------------------
  if self.IconBorder then
    self.IconBorder:SetVertexColor(r, g, b, 1)
  end

  --------------------------------------------------
  -- ElvUI rarity border
  --------------------------------------------------
  if self.RarityBorder and self.PetMatchElvUIIconSkinned then
    self.RarityBorder:SetBackdropBorderColor(r, g, b, 1)
    self.RarityBorder:Show()
  end

  local level = tonumber(pet.level) or 0
  local xp = tonumber(pet.xp) or 0
  local maxXP = tonumber(pet.maxXP) or 0

  if maxXP > 0 and level < 25 then
    self.XPBar:SetMinMaxValues(
      0,
      maxXP
    )

    self.XPBar:SetValue(
      math.min(
        xp,
        maxXP
      )
    )

    local percentage = 0

    if maxXP > 0 then
      percentage =
          math.floor(
            (xp / maxXP) * 100
            + 0.5
          )
    end

    self.XPText:SetFormattedText(
      "%d/%d (%d%%)",
      xp,
      maxXP,
      percentage
    )

    self.XPBar:Show()
  else
    self.XPBar:SetMinMaxValues(
      0,
      1
    )

    self.XPBar:SetValue(0)
    self.XPText:SetText("")
    self.XPBar:Hide()
  end

  self.Level:SetFormattedText(
    L["LEVEL"] .. " %d",
    level
  )

  self.Level:SetTextColor(
    1,
    1,
    1,
    1
  )

  local showBreed =
      addon.Settings:GetUI("petListBreedPosition") ~= "hidden"

  if showBreed then
    local breed =
        addon.Services.Breed:
        GetJournalBreed(
          item.petGUID
        )

    if breed then
      self.Breed:SetText(
        breed
      )

      self.Breed:Show()
    else
      self.Breed:SetText("")
      self.Breed:Hide()
    end
  else
    self.Breed:SetText("")
    self.Breed:Hide()
  end

  local texture =
      addon.Constants.PET_FAMILY_ICONS[tonumber(pet.petType)]

  if texture then
    self.Family:SetTexture(texture)
    self.Family:Show()
  else
    self.Family:SetTexture(nil)
    self.Family:Hide()
  end

  self.Frame:Show()
end

function LevellingQueueRow:Clear()
  local tooltip = addon.UI.Components.PetTooltip

  if tooltip then
    if tooltip.PinnedOwner == self.Frame then
      tooltip:Unpin()
    else
      tooltip:Hide(self.Frame)
    end
  end

  self.Frame:Hide()
  self.Frame:SetAlpha(1)

  self.Hovered = false

  if self.ItemTargeting then
    self:SetItemTargeting(false)
  else
    UpdateVisualState(self)
  end

  self.Item = nil
  self.PetGUID = nil
  self.Index = nil

  self.Frame.petGUID = nil

  self:UpdateSelection()

  self.Icon:SetTexture(nil)
  self.Name:SetText("")
  self.Level:SetText("")
  self.Family:SetTexture(nil)
  self.Family:Hide()
  self.XPBar:SetValue(0)
  self.XPText:SetText("")
  self.XPBar:Hide()
  self.Breed:SetText("")
  self.Breed:Hide()
end

function LevellingQueueRow:SetItemTargeting(enabled)
  self.ItemTargeting = enabled == true

  if self.PetMatchElvUILevellingSkinned then
    UpdateVisualState(self)
    return
  end

  if self.ItemTargeting then
    self.Frame:SetBackdropBorderColor(1, 0.82, 0, 1)
  else
    self.Frame:SetBackdropBorderColor(0.35, 0.30, 0.20, 0.90)
  end
end

function LevellingQueueRow:OpenContextMenu()
  if not self.PetGUID then
    return
  end

  local petGUID = self.PetGUID

  MenuUtil.CreateContextMenu(
    self.Frame,

    function(_, root)
      local service = addon.Services.LevellingQueue
      local index = service:GetIndex(petGUID)
      local count = service:GetCount()

      --------------------------------------------------
      -- Summon / Dismiss Pet
      --------------------------------------------------
      local isSummoned =
          C_PetJournal.GetSummonedPetGUID() == petGUID

      local summon = root:CreateButton(
        isSummoned and L["DISMISS_LEVELLING_PET"] or L["SUMMON_LEVELLING_PET"],
        function()
          if InCombatLockdown() then
            return
          end

          C_PetJournal.SummonPetByGUID(petGUID)
        end
      )

      summon:SetEnabled(not InCombatLockdown())

      --------------------------------------------------
      -- Pet Notes
      --------------------------------------------------
      local pet = addon.Services.PetJournal:GetPet(petGUID)

      if pet and pet.speciesID then
        root:CreateButton(
          L["PET_NOTES"],
          function()
            local dialog = addon.UI.Dialogs.PetNotesDialog

            if not dialog then
              return
            end

            dialog:Show(
              petGUID,
              pet.speciesID,
              pet.name
            )
          end
        )
      end

      root:CreateDivider()

      --------------------------------------------------
      -- Move Up
      --------------------------------------------------
      local moveUp =
          root:CreateButton(
            L["MOVE_UP"],
            function()
              service:MoveUp(
                petGUID
              )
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
          root:CreateButton(
            L["MOVE_DOWN"],
            function()
              service:MoveDown(
                petGUID
              )
            end
          )

      moveDown:SetEnabled(
        index ~= nil
        and index < count
      )

      root:CreateDivider()

      --------------------------------------------------
      -- Move To Top
      --------------------------------------------------
      local moveToTop = root:CreateButton(
        L["MOVE_TO_TOP"],
        function()
          service:Move(petGUID, 1)
        end
      )

      moveToTop:SetEnabled(
        index ~= nil
        and index > 1
      )

      --------------------------------------------------
      -- Move To Bottom
      --------------------------------------------------
      local moveToBottom = root:CreateButton(
        L["MOVE_TO_BOTTOM"],
        function()
          service:Move(petGUID, count)
        end
      )

      moveToBottom:SetEnabled(
        index ~= nil
        and index < count
      )

      root:CreateDivider()

      --------------------------------------------------
      -- Remove
      --------------------------------------------------
      root:CreateButton(
        L["REMOVE_FROM_QUEUE"],
        function()
          service:Remove(
            petGUID
          )
        end
      )
    end
  )
end

function LevellingQueueRow:StartDrag()
  if self.ItemTargeting then
    return
  end

  if not self.PetGUID or not self.List then
    return
  end

  local drag = addon.UI.Components.LevellingQueueDrag

  if not drag then
    return
  end

  drag:Start(
    self.PetGUID,
    "levellingQueue",
    self.Index
  )

  self.List:BeginRowDrag(self)
end

function LevellingQueueRow:StopDrag()
  if not self.List then
    return
  end

  self.List:FinishRowDrag(
    self
  )

  C_Timer.After(
    0,
    function()
      local drag = addon.UI.Components.LevellingQueueDrag

      if drag then
        drag:Clear()
      end
    end
  )
end

addon.UI.Components.LevellingQueueRow = LevellingQueueRow
