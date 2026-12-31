local _, addon = ...

local UI = {}

addon.PetJournalModules.Independent = UI

local function hide(frame)
  if not frame then
    return
  end

  frame:Hide()

  frame:HookScript('OnShow', function(self) self:Hide() end)
end

-- Fallback menu actions use GUIDs, never a recycled row or journal index.
local function canManagePet(guid, cage)
  if type(guid) ~= "string" or guid == "" or InCombatLockdown()
      or C_PetBattles.IsInBattle() or not C_PetJournal.IsJournalUnlocked()
      or C_PetJournal.IsJournalReadOnly()
      or not C_PetJournal.GetPetInfoByPetID(guid)
      or C_PetJournal.PetIsSlotted(guid) then
    return false
  end

  if cage then
    return C_PetJournal.PetIsTradable(guid)
        and not C_PetJournal.PetIsHurt(guid)
  end

  return C_PetJournal.PetCanBeReleased(guid)
end

local function performPetAction(guid, cage)
  if not canManagePet(guid, cage) then
    return
  end

  if cage then
    if PetJournal_SetPendingCage then
      PetJournal_SetPendingCage(guid)
    end

    C_PetJournal.CagePetByID(guid)
  else
    C_PetJournal.ReleasePetByID(guid)
  end
end

local function confirmPetAction(guid, cage, name)
  if not canManagePet(guid, cage) then
    return
  end

  local setting = cage and "cageConfirmationMode" or "releaseConfirmationMode"

  if addon.Settings:Get(setting) == "skip" then
    performPetAction(guid, cage)
    return
  end

  local key = "PETMATCH_CONFIRM_COLLECTION_ACTION"

  if not StaticPopupDialogs[key] then
    StaticPopupDialogs[key] = {
      text = "%s",
      button1 = YES,
      button2 = NO,
      timeout = 0,
      whileDead = true,
      hideOnEscape = true,
      OnAccept = function(_, data)
        if data then performPetAction(data.guid, data.cage) end
      end,
    }
  end

  StaticPopup_Show(key,
    (cage and (BATTLE_PET_PUT_IN_CAGE or "Put in Cage") or (BATTLE_PET_RELEASE or "Release Pet")) .. ": " .. name .. "?",
    nil, { guid = guid, cage = cage })
end

local function canRename(guid)
  return guid and not InCombatLockdown()
      and not C_PetBattles.IsInBattle()
      and C_PetJournal.IsJournalUnlocked()
      and not C_PetJournal.IsJournalReadOnly()
      and C_PetJournal.GetPetInfoByPetID(guid) ~= nil
end

local function renamePet(guid)
  if not canRename(guid) then
    return
  end

  local key = "PETMATCH_RENAME_COLLECTION_PET"

  if not StaticPopupDialogs[key] then
    StaticPopupDialogs[key] = {
      text = RENAME or "Rename",
      button1 = ACCEPT,
      button2 = CANCEL,
      button3 = DEFAULT or "Default",
      OnAlt = function(_, data)
        if data and canRename(data.guid) then
          C_PetJournal.SetCustomName(data.guid, "")
        end
      end,
      hasEditBox = true,
      maxLetters = 16,
      timeout = 0,
      whileDead = true,
      hideOnEscape = true,
      OnShow = function(self, data)
        self.EditBox:SetText(data.name or "")
        self.EditBox:HighlightText()
        self.EditBox:SetFocus()
      end,
      OnAccept = function(self, data)
        if data and canRename(data.guid) then
          C_PetJournal.SetCustomName(data.guid, self.EditBox:GetText())
        end
      end,
      EditBoxOnEnterPressed = function(self) self:GetParent():GetButton1():Click() end,
      EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    }
  end

  local _, customName = C_PetJournal.GetPetInfoByPetID(guid)

  StaticPopup_Show(key, nil, nil, { guid = guid, name = customName })
end

local function menu(owner)
  if not MenuUtil then
    return
  end

  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateTitle(owner.name:GetText() or 'PetMatch')

    if owner.petID then
      local guid = owner.petID

      if C_PetJournal.PetNeedsFanfare and C_PetJournal.PetNeedsFanfare(guid) then
        local open = root:CreateButton(UNWRAP or "Unwrap", function()
          if not InCombatLockdown() and C_PetJournal.PetNeedsFanfare(guid)
              and C_PetJournal.ClearFanfare then
            C_PetJournal.ClearFanfare(guid)
          end
        end)

        open:SetEnabled(not InCombatLockdown() and not C_PetJournal.IsJournalReadOnly())
      end

      root:CreateButton(
        C_PetJournal.GetSummonedPetGUID() == guid
        and (BATTLE_PET_DISMISS or 'Dismiss')
        or (BATTLE_PET_SUMMON or 'Summon'),
        function()
          if not InCombatLockdown() then
            C_PetJournal.SummonPetByGUID(guid)
          end
        end)

      if not owner.slotIndex then
        local guid = owner.petID

        local rename = root:CreateButton(RENAME or "Rename", function()
          renamePet(guid)
        end)

        rename:SetEnabled(canRename(guid) and type(C_PetJournal.SetCustomName) == "function")

        if C_PetJournal.SetFavorite then
          local favorite = owner.PetMatchItem and owner.PetMatchItem.isFavorite

          root:CreateButton(
            favorite and (BATTLE_PET_UNFAVORITE or 'Remove Favorite')
            or (BATTLE_PET_FAVORITE or 'Set Favorite'),
            function()
              C_PetJournal.SetFavorite(guid, favorite and 0 or 1)
            end)
        end

        local name = owner.PetMatchItem and owner.PetMatchItem.name
            or owner.name:GetText() or ""

        local release = root:CreateButton(BATTLE_PET_RELEASE or "Release Pet",
          function()
            confirmPetAction(guid, false, name)
          end)

        release:SetEnabled(canManagePet(guid, false))

        local cage = root:CreateButton(BATTLE_PET_PUT_IN_CAGE or "Put in Cage",
          function()
            confirmPetAction(guid, true, name)
          end)

        cage:SetEnabled(canManagePet(guid, true))
      end
    end

    if owner.slotIndex and owner.petID then
      local slot, guid = owner.slotIndex, owner.petID

      root:CreateButton('Remove pet', function()
        if not InCombatLockdown()
            and not C_PetBattles.IsInBattle()
            and not C_PetJournal.IsJournalReadOnly()
            and C_PetJournal.GetPetLoadOutInfo(slot) == guid then
          C_PetJournal.SetPetLoadOutInfo(slot, '')
        end
      end)
    end

    if addon.ModuleManager.PetList
        and addon.ModuleManager.PetList.BuildContextMenu then
      addon.ModuleManager.PetList:BuildContextMenu(owner, root)
    end
  end)
end

local function updateSelection(b)
  local key = b.petID or b.speciesID
  addon.UI.Components.PetRow:SetSelected(b.PetMatchVisual, key ~= nil and key == UI.selectedKey)
end

function UI:SelectRow(item)
  self.RevealGUID, self.RevealSpecies = nil, nil
  self.selectedKey = item.petID or item.speciesID

  if self.ScrollBox then
    self.ScrollBox:ForEachFrame(updateSelection)
  end

  local queue = addon.UI.Views.LevellingQueueList

  if queue and queue.VisibleRows then
    for _, row in pairs(queue.VisibleRows) do
      row:UpdateSelection()
    end
  end
end

function UI:SelectPetByGUID(guid)
  if PetJournal_SelectPet then
    self:SelectRow({ petID = guid })
    PetJournal_SelectPet(PetJournal, guid)
  elseif PetJournal_ShowPetCard then
    -- Neither loadout slots nor queue positions are journal indices.
    for index, entry in ipairs(addon.Services.PetJournalFilterData:GetRows() or {}) do
      if entry[1] == guid then
        self:SelectRow({ petID = guid })
        PetJournal_ShowPetCard(index)

        return
      end
    end
  end
end

local function row(parent, name)
  local b

  if not name then
    local visual = addon.UI.Components.PetRow:Create(parent)

    b = visual.Frame

    b.icon = visual.Icon
    b.PetMatchVisual = visual

    addon.UI.Components.PetRow:CreateLabels(visual)

    b.name = visual.Name
    b.PetMatchLevel = visual.Level

    b.PetMatchIndependentListRow = true

    local favorite = b:CreateTexture(nil, "OVERLAY", nil, 7)

    favorite:SetTexture(addon.UI.Theme.Icons.Favorite)
    favorite:SetVertexColor(1, 0.82, 0)
    favorite:SetSize(20, 20)
    favorite:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)

    favorite:Hide()

    b.PetMatchFavorite = favorite

    b.family = b:CreateTexture(nil, 'BACKGROUND', nil, 2)
    b.family:SetPoint('RIGHT', -4, 0)
    b.family:SetSize(40, 40)
    b.family:SetAlpha(.20)
  else
    local visual = addon.UI.Components.PetRow:Create(parent, name)

    b = visual.Frame
    b.icon = visual.Icon
    b.PetMatchVisual = visual
  end

  b:SetHeight(46)
  b:RegisterForClicks('LeftButtonUp', 'RightButtonUp')

  b.name = b.name or b:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
  b.name:ClearAllPoints()
  b.name:SetPoint('LEFT', b.icon, 'RIGHT', 8, 4)
  b.name:SetPoint('RIGHT', -8, 0)
  b.name:SetJustifyH('LEFT')
  b.name:SetWordWrap(false)

  b.subName = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
  b.subName:SetPoint('TOPLEFT', b.name, 'BOTTOMLEFT')
  b.subName:Hide()

  b.dragButton = CreateFrame('Button', nil, b)
  b.dragButton:SetAllPoints(b.icon)
  b.dragButton:EnableMouse(false)

  b.dragButton.level = b:CreateFontString(nil, 'OVERLAY', 'GameFontNormalSmall')
  b.dragButton.level:SetPoint('BOTTOMRIGHT', b.icon, 'BOTTOMRIGHT', 0, 0)

  if b.PetMatchIndependentListRow then
    b.dragButton.level:ClearAllPoints()
    b.dragButton.level:SetPoint('BOTTOMRIGHT', b.icon, 'BOTTOMRIGHT', 0, 0)
  end

  b:RegisterForDrag('LeftButton')

  b:SetScript('OnDragStart', function(self)
    if InCombatLockdown() or not self.petID then
      return
    end

    local pet = addon.Services.PetJournal:GetPet(self.petID)

    if not pet or not pet.canBattle then
      return
    end

    UI.DragPet = self.petID

    if C_PetJournal.PickupPet then
      C_PetJournal.PickupPet(self.petID)
    end
  end)

  b:SetScript('OnDragStop', function()
    local guid = UI.DragPet
    UI.DragPet = nil

    if guid and UI.Slots and not InCombatLockdown() then
      for i, slot in pairs(UI.Slots) do
        if slot:IsVisible() and slot:IsMouseOver() then
          addon.Services.BattleSlot:SetSlot(i, guid)
          break
        end
      end

      local panel = addon.UI.Views.LevellingQueuePanel

      if panel and panel.ListBackground and panel.ListBackground:IsVisible()
          and panel.ListBackground:IsMouseOver() then
        panel:HandleExternalDrop()
      end
    end

    if guid then
      ClearCursor()
    end
  end)

  b:SetScript('OnClick', function(self, key)
    if key == 'LeftButton' and SpellIsTargeting() then
      if self.petID and (self.slotIndex or (self.PetMatchItem
            and self.PetMatchItem.canBattle)) then
        C_PetJournal.SpellTargetBattlePet(self.petID)
      end

      return
    end

    if key == 'RightButton' then
      if self.petID or self.slotIndex then
        menu(self)
      end

      return
    end

    if self.slotIndex then
      if self.petID then
        UI:SelectPetByGUID(self.petID)
        addon.UI.Views.LevellingQueueList:RevealPet(self.petID)
      end

      return
    end

    if self.petID or self.speciesID then
      UI:SelectRow(self)

      addon.UI.Views.LevellingQueueList:RevealPet(self.petID)

      if self.journalIndex and PetJournal_ShowPetCard then
        PetJournal_ShowPetCard(self.journalIndex)
      end
    end
  end)

  if not name then
    local iconButton = b.dragButton

    iconButton:EnableMouse(true)

    iconButton:RegisterForDrag('LeftButton')
    iconButton:RegisterForClicks('LeftButtonUp', 'RightButtonUp')

    iconButton:SetScript('OnDragStart', function()
      b:GetScript('OnDragStart')(b)
    end)

    iconButton:SetScript('OnDragStop', function()
      b:GetScript('OnDragStop')(b)
    end)

    iconButton:SetScript('OnClick', function(_, key)
      b:GetScript('OnClick')(b, key)
    end)
  end

  addon.SkinManager:ApplyIndependentJournalVisual(name and "slot" or "row", b.PetMatchVisual)

  return b
end

function UI:Bind(b, item)
  b.PetMatchItem = item
  b.PetMatchShowGift = item.needsFanfare

  if b.PetMatchFavorite then
    b.PetMatchFavorite:SetShown(not b.PetMatchShowGift and item.petID ~= nil and item.isFavorite == true)
  end

  b.petID = item.petID
  b.speciesID = item.speciesID
  b.journalIndex = item.index

  updateSelection(b)

  local compact = addon.Settings:GetUI("compactPetListRows") == true

  local hasLevel = not b.PetMatchShowGift and item.canBattle == true and item.level and item.level > 0

  local name = item.customName and item.customName ~= "" and item.customName or item.name

  if compact and hasLevel then
    name = name .. " (" .. item.level .. ")"
  end

  if not b.PetMatchShowGift and item.petID and addon.Settings:GetUI("petListBreedPosition") == "afterName" then
    local breed = addon.Services.Breed:GetJournalBreed(item.petID)

    if breed then
      name = name .. " (" .. breed .. ")"
    end
  end

  b.name:SetText(name)
  b.name:SetTextColor(1, .82, 0)

  local color = not b.PetMatchShowGift and addon.Constants.PET_RARITY_COLORS[item.rarity]

  if b.PetMatchVisual then
    addon.UI.Components.PetRow:SetRarityColor(b.PetMatchVisual, color)

    b.PetMatchLevel:SetText(hasLevel and ((addon.L["LEVEL"] or "Level") .. " " .. item.level) or "")
    b.PetMatchLevel:SetShown(not compact and not not hasLevel)
  end

  -- Use the same gift texture as Blizzard's selected pet card.
  b.icon:SetTexture(b.PetMatchShowGift and COLLECTIONS_FANFARE_ICON or item.icon or 134400)
  b.icon:SetDesaturated(not item.isOwned)

  b.dragButton.level:SetText('')
  b.dragButton.level:Hide()

  if b.family then
    b.family:SetShown(not b.PetMatchShowGift)
    b.family:SetTexture(addon.Constants.PET_FAMILY_ICONS[item.petType])
  end

  b.subName:SetText(item.name or "")
  b.subName:SetTextColor(1, 1, 1)
  b.subName:SetShown(not b.PetMatchShowGift and not compact and item.customName ~= nil
    and item.customName ~= "" and item.customName ~= item.name)

  if addon.PetJournalModules.UpdatePetButton then
    addon.PetJournalModules.UpdatePetButton(b, item)
  end

  if self.AttachTooltip then
    self:AttachTooltip(b)
  end
end

-- Keep external selection separate from ordinary row clicks and native indices.
function UI:RequestReveal(guid, species)
  if not PetJournal:IsVisible() or (not guid and not species) then
    return
  end

  self.RevealGUID, self.RevealSpecies = guid, species

  addon.Services.PetJournalFilterData:InvalidateRows()
  addon.PetJournalFilterExtension:RequestRefresh()
end

function UI:MatchesReveal(guid, species)
  if self.RevealGUID then
    return guid == self.RevealGUID
  end

  return self.RevealSpecies ~= nil and species == self.RevealSpecies
end

local function isRowFullyVisible(box, item)
  local top, bottom = box:GetTop(), box:GetBottom()

  if not top or not bottom then
    return false
  end

  -- The scroll box also keeps partially clipped rows bound.
  local visible = false

  box:ForEachFrame(function(button)
    if button.PetMatchItem == item then
      local rowTop, rowBottom = button:GetTop(), button:GetBottom()
      visible = rowTop and rowBottom and rowTop <= top and rowBottom >= bottom
    end
  end)

  return visible
end

function UI:FinishReveal(items)
  if not self.RevealGUID and not self.RevealSpecies then
    return
  end

  for index, item in ipairs(items) do
    if self:MatchesReveal(item.petID, item.speciesID) then
      self:SelectRow(item)

      if not isRowFullyVisible(self.ScrollBox, item) then
        self.ScrollBox:ScrollToElementDataIndex(index, ScrollBoxConstants.AlignBegin)
      end

      return
    end
  end
end

function UI:Ensure()
  if self.ScrollBox then
    return self.ScrollBox
  end

  if not PetJournal or not PetJournal.ScrollBox then
    return
  end

  local native = PetJournal.ScrollBox
  local box = CreateFrame('Frame', nil, PetJournal, 'WowScrollBoxList')

  box:SetAllPoints(native)

  local bar = CreateFrame('EventFrame', nil, PetJournal, 'MinimalScrollBar')
  bar:SetPoint('TOPLEFT', box, 'TOPRIGHT', 8, 0)
  bar:SetPoint('BOTTOMLEFT', box, 'BOTTOMRIGHT', 8, 0)

  local view = CreateScrollBoxListLinearView()
  view:SetElementExtent(addon.Settings:GetUI("compactPetListRows") and 30 or 48)
  view:SetElementInitializer('PetMatchIndependentRowTemplate', function(frame, data)
    if not frame.PetMatchRow then
      frame.PetMatchRow = row(frame)
      frame.PetMatchRow:SetAllPoints()
    end

    UI:Bind(frame.PetMatchRow, data)
  end)

  ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)

  addon.SkinManager:ApplyScrollBar(bar)

  -- Expose actual rows to existing membership refresh logic.
  local each = box.ForEachFrame

  box.ForEachFrame = function(self, callback)
    each(self,
      function(frame)
        if frame.PetMatchRow then
          callback(frame.PetMatchRow)
        end
      end)
  end

  self.ScrollBox = box
  box.PetMatchExtent = addon.Settings:GetUI("compactPetListRows") and 30 or 48

  hide(native)
  hide(PetJournal.ScrollBar or PetJournal.scrollBar)

  self.Slots = {}

  for i = 1, 3 do
    local original = _G['PetJournalLoadoutPet' .. i]

    if original then
      local b = row(PetJournal, 'PetMatchLoadoutPet' .. i)
      b:SetAllPoints(original)
      b.slotIndex = i
      b:SetFrameLevel(original:GetFrameLevel() + 2)

      self.Slots[i] = b

      addon.PetJournalModules.SlotVisual:Create(b)

      b:SetScript('OnReceiveDrag',
        function()
          local drag = addon.UI.Components.LevellingQueueDrag
          local guid = UI.DragPet

          if guid and not InCombatLockdown() then
            UI.DragPet = nil
            addon.Services.BattleSlot:SetSlot(i, guid)
            ClearCursor()
          elseif drag then
            addon.ModuleManager.PetList:HandleLevellingQueueDrop(i)
          end
        end)

      hide(original)
    end
  end

  local events = CreateFrame('Frame'); self.Events = events

  for _, event in ipairs({ 'PET_JOURNAL_LIST_UPDATE', 'PET_JOURNAL_PET_DELETED', 'PET_BATTLE_CLOSE' }) do
    pcall(events.RegisterEvent, events, event)
  end

  events:SetScript('OnEvent', function()
    UI:QueueSlots()
  end)

  hooksecurefunc(C_PetJournal, 'SetPetLoadOutInfo', function()
    UI:QueueSlots()
  end)

  hooksecurefunc(C_PetJournal, 'SetAbility', function()
    UI:QueueSlots()
  end)

  if type(PetJournal_SelectPet) == "function" then
    hooksecurefunc("PetJournal_SelectPet", function(journal, guid)
      if journal == PetJournal and type(guid) == "string" then
        UI:RequestReveal(guid)
      end
    end)
  end

  if type(PetJournal_SelectSpecies) == "function" then
    hooksecurefunc("PetJournal_SelectSpecies", function(journal, species)
      if journal == PetJournal and type(species) == "number" then
        UI:RequestReveal(nil, species)
      end
    end)
  end

  if type(C_PetJournal.ClearFanfare) == "function" then
    hooksecurefunc(C_PetJournal, "ClearFanfare", function(petGUID)
      addon.Services.LevellingQueue:HandleUnwrap(petGUID)
      addon.Services.PetJournal:ScheduleScan()
      addon.Services.PetJournalFilterData:InvalidateRows()

      if PetJournal:IsVisible() then
        addon.PetJournalFilterExtension:RequestRefresh()
      end
    end)
  end

  PetJournal:HookScript('OnHide', function()
    UI.RevealGUID, UI.RevealSpecies = nil, nil
    addon.Services.PetJournalFilterData:InvalidateRows()
  end)

  PetJournal:HookScript('OnShow',
    function()
      UI:QueueSlots()

      if addon.PetJournalFilterExtension then
        addon.PetJournalFilterExtension:RequestRefresh()
      end
    end)

  self:QueueSlots()

  return box
end

function UI:QueueSlots()
  if self.pending or not PetJournal:IsVisible() then
    return
  end

  self.pending = true

  C_Timer.After(0, function()
    self.pending = false; self:RefreshSlots()
  end)
end

function UI:RefreshSlots()
  if not self.Slots or not PetJournal:IsVisible() then
    return
  end

  local changed = false

  for i, b in pairs(self.Slots) do
    if addon.PetJournalModules.SlotVisual:Refresh(b, i) then
      changed = true
    end

    if self.AttachTooltip and not b.__PetMatchTooltipAttached then
      self:AttachTooltip(b)
    end
  end

  if not changed then
    return
  end

  local badges = addon.PetJournalModules.BattleSlots
  badges.RefreshAllBattleSlotTagVisuals()
  badges.RefreshAllBattleSlotBreedVisuals()
end

function UI:GetSlot(i)
  self:Ensure(); return self.Slots and self.Slots[i]
end
