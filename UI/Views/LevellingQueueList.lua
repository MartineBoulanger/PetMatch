local _, addon = ...

local LevellingQueueList = {}

local CONTENT_WIDTH = 230
local CONTENT_HEIGHT = 515

local ROW_HEIGHT = 48
local ROW_SPACING = 1
local ROW_PITCH = ROW_HEIGHT + ROW_SPACING

function LevellingQueueList:Create(parent)
  local frame =
      addon.UI.Components.ScrollBox:Create(
        parent,
        {
          width = CONTENT_WIDTH + 3,
          height = CONTENT_HEIGHT,
          contentGap = 5,
        }
      )

  self.Frame = frame
  self.Rows = {}
  self.VisibleRows = {}
  self.FreeRows = {}
  self.PetGUIDs = {}
  self.QueueIndices = {}
  frame.items = {}

  -- Keep the actual rows inside a fixed, clipped viewport. Only the
  -- empty scroll child grows with the queue; the row coordinates stay small.
  local viewport = CreateFrame("Frame", nil, frame.ScrollFrame)
  viewport:SetAllPoints(frame.ScrollFrame)
  viewport:SetClipsChildren(true)
  viewport:EnableMouse(false)
  viewport:SetFrameLevel(frame.ScrollFrame:GetFrameLevel() + 2)

  self.Viewport = viewport

  local indicatorLayer = CreateFrame("Frame", nil, viewport)
  indicatorLayer:SetAllPoints(viewport)
  indicatorLayer:EnableMouse(false)
  indicatorLayer:SetFrameLevel(viewport:GetFrameLevel() + 10)

  self.DropIndicator = indicatorLayer:CreateTexture(nil, "OVERLAY")
  self.DropIndicator:SetHeight(1)
  self.DropIndicator:SetColorTexture(1, 0.82, 0, 1)
  self.DropIndicator:Hide()

  frame.ScrollFrame:HookScript("OnVerticalScroll", function()
    self:Render()
  end)

  frame.ScrollFrame:HookScript("OnSizeChanged", function()
    self:Render()
  end)

  frame:HookScript("OnShow", function()
    self:Refresh()
  end)

  frame:HookScript("OnHide", function()
    self:CancelDrag()
    self:ReleaseRows()
    self.NeedsRefresh = true
  end)

  self:Refresh()
  frame:Show()

  return frame
end

function LevellingQueueList:RevealPet(petGUID)
  if not petGUID or not self.Frame or not self.Frame:IsVisible() or self.DraggedRow then
    return
  end

  local scroll = self.Frame.ScrollFrame
  local height = self.Viewport:GetHeight()

  if height <= 0 then
    return
  end

  -- The displayed list can omit queue entries without journal data.
  for index, guid in ipairs(self.PetGUIDs) do
    if guid == petGUID then
      local top = (index - 1) * ROW_PITCH
      local bottom = top + ROW_HEIGHT
      local offset = scroll:GetVerticalScroll()

      if top < offset then
        scroll:SetVerticalScroll(top)
      elseif bottom > offset + height then
        scroll:SetVerticalScroll(bottom - height)
      else
        return
      end

      self.Frame.UpdateScrollRange()

      return
    end
  end
end

function LevellingQueueList:ShowDropIndicator(displayIndex, insertAfter)
  local offset = self.Frame.ScrollFrame:GetVerticalScroll()
  local y = offset - (displayIndex - 1) * ROW_PITCH

  if insertAfter then
    y = y - ROW_HEIGHT
  end

  self.DropIndicator:ClearAllPoints()
  self.DropIndicator:SetPoint("TOPLEFT", self.Viewport, "TOPLEFT", 0, y)
  self.DropIndicator:SetPoint("TOPRIGHT", self.Viewport, "TOPRIGHT", 0, y)
  self.DropIndicator:Show()
end

function LevellingQueueList:GetDropPosition()
  local viewport = self.Viewport

  if not viewport or not viewport:IsVisible() then
    return nil, nil
  end

  local x, y = GetCursorPosition()
  local scale = viewport:GetEffectiveScale()

  x, y = x / scale, y / scale

  local left, right = viewport:GetLeft(), viewport:GetRight()
  local top, bottom = viewport:GetTop(), viewport:GetBottom()

  if not left or not right or not top or not bottom
      or x < left or x > right or y > top or y < bottom then
    return nil, nil
  end

  local offset = self.Frame.ScrollFrame:GetVerticalScroll() + top - y
  local displayIndex = math.floor(offset / ROW_PITCH) + 1
  local withinRow = offset % ROW_PITCH
  local queueIndex = self.QueueIndices[displayIndex]

  if not queueIndex or withinRow > ROW_HEIGHT then
    return nil, nil
  end

  return queueIndex, withinRow > ROW_HEIGHT / 2, displayIndex
end

function LevellingQueueList:BeginExternalDrag()
  if self.DraggedRow then
    return
  end

  self.Frame:SetScript("OnUpdate", function()
    local drag = addon.UI.Components.LevellingQueueDrag

    if not drag or not drag:IsDragging()
        or drag:GetSource() ~= "petJournal" then
      self:EndExternalDrag()
      return
    end

    self:UpdateRowDrag()
  end)
end

function LevellingQueueList:EndExternalDrag()
  if self.DraggedRow then
    return
  end

  self.Frame:SetScript("OnUpdate", nil)
  self.DropIndicator:Hide()
  self.DropTargetIndex = nil
  self.DropInsertAfter = nil
end

function LevellingQueueList:GetInsertIndex()
  local targetIndex, insertAfter = self:GetDropPosition()

  if not targetIndex then
    return nil
  end

  if insertAfter then
    return targetIndex + 1
  end

  return targetIndex
end

function LevellingQueueList:BeginRowDrag(row)
  if not row then
    return
  end

  self.DraggedRow = row
  self.DraggedGUID = row.PetGUID
  self.DraggedProfile = addon.Profiles:GetCurrentProfile()

  row.Frame:SetAlpha(0.35)

  addon.UI.Components.DragCursor:Start()

  self.Frame:SetScript(
    "OnUpdate",
    function()
      self:UpdateRowDrag()
    end
  )
end

function LevellingQueueList:UpdateRowDrag()
  local drag = addon.UI.Components.LevellingQueueDrag

  if not drag or not drag:IsDragging() then
    self.DropTargetIndex = nil
    self.DropInsertAfter = nil
    self.DropIndicator:Hide()
    return
  end

  local targetIndex, insertAfter, displayIndex = self:GetDropPosition()

  if not targetIndex then
    self.DropTargetIndex = nil
    self.DropInsertAfter = nil
    self.DropIndicator:Hide()
    return
  end

  self.DropTargetIndex = targetIndex
  self.DropInsertAfter = insertAfter

  self:ShowDropIndicator(displayIndex, insertAfter)
end

local function GetBattleSlotUnderMouse()
  if type(GetMouseFoci) ~= "function" then
    return nil
  end

  local mouseFoci = GetMouseFoci()

  if type(mouseFoci) ~= "table" then
    return nil
  end

  for _, focus in ipairs(mouseFoci) do
    local frame = focus

    for _ = 1, 8 do
      if not frame then
        break
      end

      local name = frame.GetName and frame:GetName()

      if name then
        local slotIndex =
            name:match(
              "^PetMatchLoadoutPet([123])$"
            )

        if slotIndex then
          return tonumber(
            slotIndex
          )
        end
      end

      frame =
          frame.GetParent
          and frame:GetParent()
          or nil
    end
  end

  return nil
end

function LevellingQueueList:CancelDrag()
  self.Frame:SetScript("OnUpdate", nil)
  self.DropIndicator:Hide()

  if self.DraggedRow then
    self.DraggedRow.Frame:SetAlpha(1)
    self:ReleaseDetachedDragRow()

    local drag = addon.UI.Components.LevellingQueueDrag

    if drag and drag:GetSource() == "levellingQueue" then
      drag:Clear()
    end
  end

  self.DraggedRow = nil
  self.DraggedGUID = nil
  self.DraggedProfile = nil

  self.DropTargetIndex = nil
  self.DropInsertAfter = nil
end

function LevellingQueueList:FinishRowDrag(row)
  if self.DraggedRow ~= row then
    return
  end

  local draggedGUID = self.DraggedGUID
  local profile = self.DraggedProfile
  local targetIndex, insertAfter = self:GetDropPosition()

  self.Frame:SetScript("OnUpdate", nil)

  addon.UI.Components.DragCursor:Stop()

  self.DropIndicator:Hide()

  row.Frame:SetAlpha(1)

  self:ReleaseDetachedDragRow()

  self.DraggedRow = nil
  self.DraggedGUID = nil
  self.DraggedProfile = nil

  self.DropTargetIndex = nil
  self.DropInsertAfter = nil

  -- A recycled row is not a queue index. Resolve the original GUID
  -- against the current queue, even if it changed during the drag.
  local service = addon.Services.LevellingQueue
  local currentIndex = service:GetIndex(draggedGUID)

  if profile == addon.Profiles:GetCurrentProfile() and currentIndex then
    local battleSlotIndex = GetBattleSlotUnderMouse()
    local petList = addon.ModuleManager and addon.ModuleManager.PetList

    if battleSlotIndex and petList and petList.HandleLevellingQueueDrop
        and petList:HandleLevellingQueueDrop(battleSlotIndex) then
      self:Render()
      return
    end

    if targetIndex then
      local newIndex = targetIndex + (insertAfter and 1 or 0)

      if currentIndex < newIndex then
        newIndex = newIndex - 1
      end

      newIndex = math.max(1, math.min(service:GetCount(), newIndex))

      if newIndex ~= currentIndex then
        service:Move(draggedGUID, newIndex)
      end
    end
  end

  self:Render()
end

function LevellingQueueList:AcquireRow()
  local row = table.remove(self.FreeRows)

  if not row then
    row = addon.UI.Components.LevellingQueueRow:Create(self.Viewport, self)

    self.Rows[#self.Rows + 1] = row
    self.Frame.items[#self.Frame.items + 1] = row
  end

  return row
end

function LevellingQueueList:ReleaseRow(displayIndex, row)
  self.VisibleRows[displayIndex] = nil
  row:Clear()
  self.FreeRows[#self.FreeRows + 1] = row
end

function LevellingQueueList:ReleaseDetachedDragRow()
  for _, row in pairs(self.VisibleRows) do
    if row == self.DraggedRow then
      return
    end
  end

  if self.DraggedRow then
    self.DraggedRow:Clear()
    self.FreeRows[#self.FreeRows + 1] = self.DraggedRow
  end
end

function LevellingQueueList:ReleaseRows()
  for index, row in pairs(self.VisibleRows) do
    self:ReleaseRow(index, row)
  end
end

function LevellingQueueList:PositionRow(row, y)
  local frame = row.Frame

  frame:ClearAllPoints()

  frame:SetPoint("TOPLEFT", self.Viewport, "TOPLEFT", 0, y)
  frame:SetPoint("TOPRIGHT", self.Viewport, "TOPRIGHT", 0, y)
end

function LevellingQueueList:Render(force)
  if self.Updating or self.NeedsRefresh or not self.Frame:IsVisible() then
    return
  end

  local offset = self.Frame.ScrollFrame:GetVerticalScroll() or 0
  local height = self.Viewport:GetHeight()

  if height <= 0 then
    return
  end

  local first = math.max(1, math.floor(offset / ROW_PITCH) + 1)
  local last = math.min(#self.PetGUIDs, math.floor((offset + height) / ROW_PITCH) + 1)
  local draggedIndex

  -- Reserve the drag source until OnDragStop, even while scrolling.
  -- All other rows are released before acquiring new ones.
  for index, row in pairs(self.VisibleRows) do
    if row == self.DraggedRow then
      if index >= first and index <= last
          and self.PetGUIDs[index] == self.DraggedGUID then
        draggedIndex = index
      else
        self.VisibleRows[index] = nil
      end
    elseif index < first or index > last
        or row.PetGUID ~= self.PetGUIDs[index] then
      self:ReleaseRow(index, row)
    end
  end

  for index = first, last do
    local petGUID = self.PetGUIDs[index]
    local row = self.VisibleRows[index]

    if not row and self.DraggedRow and petGUID == self.DraggedGUID then
      row = self.DraggedRow
      draggedIndex = index
    end

    local needsPet = not row or force

    if not row then
      row = self:AcquireRow()
    end

    self.VisibleRows[index] = row
    self:PositionRow(row, offset - (index - 1) * ROW_PITCH)

    if needsPet then
      local pet = addon.Services.PetJournal:GetPet(petGUID)

      if pet then
        row:SetPet({
          index = self.QueueIndices[index],
          petGUID = petGUID,
          pet = pet,
        })
      elseif row ~= self.DraggedRow then
        self:ReleaseRow(index, row)
      end
    end
  end

  if self.DraggedRow and not draggedIndex then
    -- Don't move a dragged frame thousands of pixels outside the viewport.
    self:PositionRow(self.DraggedRow, ROW_HEIGHT + ROW_SPACING)
  end
end

function LevellingQueueList:Refresh()
  if not self.Frame then
    return
  end

  if not self.Frame:IsVisible() then
    self.NeedsRefresh = true
    return
  end

  local service = addon.Services.LevellingQueue
  local journal = addon.Services.PetJournal

  if not service or not journal then
    return
  end

  self.Updating = true

  local profile = addon.Profiles:GetCurrentProfile()

  if self.Profile and self.Profile ~= profile then
    self:CancelDrag()
    self:ReleaseRows()
    self.Frame.ScrollFrame:SetVerticalScroll(0)
  end

  self.Profile = profile

  -- Store only the GUID and its true queue index. Full pet data and
  -- expensive breed/XP/skin work are requested only for visible rows.
  local cachedPets = journal:GetAll()

  wipe(self.PetGUIDs)
  wipe(self.QueueIndices)

  for queueIndex, petGUID in ipairs(service:GetAll()) do
    if cachedPets[petGUID] or C_PetJournal.GetPetInfoByPetID(petGUID) then
      local displayIndex = #self.PetGUIDs + 1

      self.PetGUIDs[displayIndex] = petGUID
      self.QueueIndices[displayIndex] = queueIndex
    end
  end

  self.Frame.Content:SetHeight(math.max(1, #self.PetGUIDs * ROW_PITCH - ROW_SPACING))
  self.Frame.UpdateScrollRange()

  self.Updating = false
  self.NeedsRefresh = false

  self:Render(true)
end

addon.UI.Views.LevellingQueueList = LevellingQueueList
