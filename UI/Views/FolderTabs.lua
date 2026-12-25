local _, addon = ...

local FolderTabs = { Buttons = {}, Offset = 0 }

local SIZE, STEP = 36, 37
local TAB_WIDTH = 40
local TAB_OFFSETS = { elvui = 6, ellesmereui = 5 }
local ICON_LEFT, ICON_RIGHT, ICON_VERTICAL = 2, 13.5, 3.5

local JOURNAL_ICON = 631719 -- PetJournalPortrait
local EDGE, SCROLL_INTERVAL = 18, 0.18

function FolderTabs:Layout(revealIndex)
  local slots = math.max(0, math.floor((self.Frame:GetHeight() + STEP - SIZE) / STEP))
  local capacity = math.max(0, slots - 1)

  self.Capacity = capacity
  self.MaxOffset = math.max(0, #self.Sections - capacity)

  if revealIndex and capacity > 0 then
    self.Offset = math.max(revealIndex - capacity, math.min(self.Offset, revealIndex - 1))
  end

  self.Offset = math.max(0, math.min(self.Offset, self.MaxOffset))

  for index, button in ipairs(self.Buttons) do
    local row = index - self.Offset

    if self.Sections[index] and row > 0 and row <= capacity then
      button:ClearAllPoints()
      button:SetPoint("TOPLEFT", self.Frame, "TOPLEFT", -1, -(row - 1) * STEP)

      button:Show()
    else
      button:Hide()
    end
  end

  -- New Folder follows the last row, independently of the scroll offset.
  self.NewButton:ClearAllPoints()

  local visibleRows = math.min(#self.Sections, capacity)

  self.NewButton:SetPoint("TOPLEFT", self.Frame, "TOPLEFT", -1, -visibleRows * STEP)
  self.NewButton:SetShown(slots > 0)
end

function FolderTabs:UpdateEdgeScroll(elapsed)
  local x, y = GetCursorPosition()
  local scale = self.Frame:GetEffectiveScale()

  x, y = x / scale, y / scale

  local depth = self.Frame:GetTop() - y
  local dx = x - self.Frame:GetLeft()
  local height = math.min(self.Capacity, #self.Sections) * STEP

  local direction = 0

  if dx >= -EDGE and dx <= TAB_WIDTH + EDGE then
    if depth >= -EDGE and depth < EDGE then
      direction = -1
    elseif depth > height - EDGE and depth <= self.Frame:GetHeight() then
      direction = 1
    end
  end

  if direction ~= self.Direction then
    self.Direction = direction
    self.ScrollTime = 0
  end

  if direction ~= 0 then
    self.ScrollTime = self.ScrollTime + elapsed

    if self.ScrollTime >= SCROLL_INTERVAL then
      self.ScrollTime = 0

      local offset = math.max(0, math.min(self.MaxOffset, self.Offset + direction))

      if offset ~= self.Offset then
        self.Offset = offset
        self:Layout()
      end
    end
  end

  return dx, depth, height, direction
end

function FolderTabs:UpdateTeamDrag(elapsed)
  if self.Frame and self.Frame:IsVisible() and self.MaxOffset > 0
      and addon.UI.Components.DragDrop:IsDraggingTeam() then
    self:UpdateEdgeScroll(elapsed)
  else
    self.Direction = nil
  end
end

function FolderTabs:UpdateDrag(elapsed)
  local dx, depth, height, direction = self:UpdateEdgeScroll(elapsed)

  self.Ghost:ClearAllPoints()
  self.Ghost:SetPoint("CENTER", self.Frame, "TOPLEFT", dx + 24, -depth - 8)

  self.Target = nil
  self.Marker:Hide()

  if dx >= -EDGE and dx <= TAB_WIDTH + EDGE and depth >= -EDGE
      and (depth <= height or (self.MaxOffset > 0 and direction == 1)) then
    local row = math.max(1, math.min(self.Capacity, math.floor(depth / STEP) + 1))

    -- Favorites and Unsorted stay pinned above the first movable folder.
    while row <= self.Capacity and self.Sections[self.Offset + row]
      and not self.Sections[self.Offset + row].folder do
      row = row + 1
    end

    -- Dropping at the plus tab means moving to the last visible folder.
    local target = self.Buttons[math.min(#self.Sections, self.Offset + row)]

    if target and target:IsVisible() and target ~= self.Source and target.Section.folder then
      self.Target = target.Section.folderKey

      local below = target.Index > self.Source.Index

      self.Marker:ClearAllPoints()
      self.Marker:SetPoint("LEFT", target, below and "BOTTOMLEFT" or "TOPLEFT", 0, below and -1 or 1)

      self.Marker:Show()
    end
  end

  -- Scrolling can hide the source button before it receives OnDragStop.
  if not IsMouseButtonDown("LeftButton") then
    self:StopDrag(true)
  end
end

function FolderTabs:StopDrag(commit)
  local source = self.Source

  if not source then
    return
  end

  local target = self.Target

  self.Source, self.Target, self.Direction = nil, nil, nil

  self.Frame:SetScript("OnUpdate", nil)

  self.Ghost:Hide()
  self.Marker:Hide()

  source:SetAlpha(1)

  addon.UI.Components.DragCursor:Stop()

  if commit and target then
    local service = addon.Services.Folder
    service:Move(source.Section.folderKey, service:GetIndex(target))
  end
end

-- Rotate the panel template counterclockwise: its top edge meets the panel
-- on the left. Keep the icon and the mouse target outside the template.
local SIDE_POINT = {
  TOPLEFT = "BOTTOMLEFT",
  TOP = "LEFT",
  TOPRIGHT = "TOPLEFT",
  LEFT = "BOTTOM",
  CENTER = "CENTER",
  RIGHT = "TOP",
  BOTTOMLEFT = "BOTTOMRIGHT",
  BOTTOM = "RIGHT",
  BOTTOMRIGHT = "TOPRIGHT",
}

local function RotateTabArtwork(tab)
  -- Read all sizes before changing anchors shared by the caps and middle.
  local pieces = {}

  for _, region in ipairs({ tab:GetRegions() }) do
    if region:IsObjectType("Texture") then
      local piece = { texture = region, width = region:GetWidth(), height = region:GetHeight() }

      for i = 1, region:GetNumPoints() do
        local point, relative, anchor, x, y = region:GetPoint(i)
        piece[i] = { SIDE_POINT[point], relative or tab, SIDE_POINT[anchor or point], -y, x }
      end

      pieces[#pieces + 1] = piece
    end
  end

  for _, piece in ipairs(pieces) do
    local texture = piece.texture
    local ulX, ulY, llX, llY, urX, urY, lrX, lrY = texture:GetTexCoord()

    texture:ClearAllPoints()
    texture:SetSize(piece.height, piece.width)

    for _, point in ipairs(piece) do
      texture:SetPoint(unpack(point))
    end

    texture:SetTexCoord(urX, urY, ulX, ulY, lrX, lrY, llX, llY)
  end
end

-- Draw the bevel in narrow slices of the same icon, without a mask file.
-- The main texture covers the full middle and remains the drag preview source.
local function CreateIconEdges(button, face)
  button.IconEdges = {}

  for _, anchor in ipairs({ "TOPLEFT", "BOTTOMLEFT" }) do
    local direction = anchor == "TOPLEFT" and -1 or 1

    for row = 0, 3 do
      local edge = face:CreateTexture(nil, "OVERLAY", nil, 7)

      edge:SetPoint(anchor, face, anchor, ICON_LEFT, direction * (ICON_VERTICAL + row))
      edge:SetHeight(1)

      table.insert(button.IconEdges, edge)
    end
  end
end

local function SetTabSelected(button, selected)
  local tab = button.Tab

  if selected then
    PanelTemplates_SelectTab(tab)
  else
    PanelTemplates_DeselectTab(tab)
  end

  if tab.PetMatchUpdateSkin then
    tab:PetMatchUpdateSkin(selected)
  end

  -- Grow outwards only, leaving the seam and the other rows in place.
  button:SetWidth(TAB_WIDTH + (selected and 5 or 0))

  if button.IconEdges then
    -- Crop the source instead of stretching it as the tab opens.
    local width = button:GetWidth() - ICON_LEFT - ICON_RIGHT
    local height = SIZE - 2 * ICON_VERTICAL

    local u = 0.44 * math.min(1, width / height)
    local v = 0.44 * math.min(1, height / width)

    local left, top = 0.5 - u, 0.5 - v
    local scale = 2 * v / height

    button.Icon:SetTexCoord(left, 0.5 + u, top + 4 * scale, 0.5 + v - 4 * scale)

    for index, edge in ipairs(button.IconEdges) do
      local row = (index - 1) % 4
      local y = index <= 4 and row or height - row - 1
      local edgeWidth = width - (4 - row)

      edge:SetWidth(edgeWidth)
      edge:SetTexture(button.Icon:GetTexture())
      edge:SetTexCoord(left, left + edgeWidth * scale, top + y * scale, top + (y + 1) * scale)
    end
  end
end

function FolderTabs:CreateButton(isNew)
  local button = CreateFrame("Button", nil, self.Frame)

  button:SetSize(TAB_WIDTH, SIZE)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")

  local tab = CreateFrame("Button", nil, button, "PanelTabButtonTemplate")

  tab:SetAllPoints(button)
  tab:SetText("")
  tab:EnableMouse(false)

  button.Tab = tab

  local defaultSkin = self.Skin == "default"

  if defaultSkin then
    RotateTabArtwork(tab)
  end

  addon.SkinManager:ApplyTab(tab)

  -- The panel template can raise its own frame above the click target.
  -- Keep the upright icon above the tab's artwork in both selection states.
  local face = CreateFrame("Frame", nil, tab)

  face:SetAllPoints(tab)
  face:SetFrameLevel(tab:GetFrameLevel() + 3)
  face:EnableMouse(false)

  button.Icon = face:CreateTexture(nil, "OVERLAY", nil, 7)

  local extraSize = (self.Skin == "elvui" or self.Skin == "ellesmereui") and 4 or 0

  if isNew then
    local offset = defaultSkin and (ICON_LEFT - ICON_RIGHT) / 2 or 0

    button.Icon:SetSize(16 + extraSize, 3)
    button.Icon:SetPoint("CENTER", face, "CENTER", offset, 0)
    button.Icon:SetColorTexture(1, 0.82, 0, 1)

    local vertical = face:CreateTexture(nil, "OVERLAY", nil, 7)

    vertical:SetSize(3, 16 + extraSize)
    vertical:SetPoint("CENTER", button.Icon, "CENTER")
    vertical:SetColorTexture(1, 0.82, 0, 1)

    SetTabSelected(button, false)
  elseif defaultSkin then
    -- The template includes transparent space beyond its outer bevel.
    local inset = ICON_VERTICAL + 4

    CreateIconEdges(button, face)

    button.Icon:SetPoint("TOPLEFT", face, "TOPLEFT", ICON_LEFT, -inset)
    button.Icon:SetPoint("BOTTOMRIGHT", face, "BOTTOMRIGHT", -ICON_RIGHT, inset)
  else
    button.Icon:SetSize(28 + extraSize, 28 + extraSize)
    button.Icon:SetPoint("CENTER")
    button.Icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
  end

  button:SetScript("OnEnter", function()
    tab:LockHighlight()

    if self.Source or addon.UI.Components.DragDrop:IsDraggingTeam() then
      return
    end

    GameTooltip:SetOwner(button, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    GameTooltip:SetPoint("LEFT", button, "RIGHT", 4, 0)
    GameTooltip:SetText(isNew and addon.L["NEW_FOLDER"] or button.Section.label)
    GameTooltip:Show()
  end)

  local function HideTooltip()
    tab:UnlockHighlight()

    if GameTooltip:IsOwned(button) then
      GameTooltip:Hide()
    end
  end

  button:SetScript("OnLeave", HideTooltip)
  button:SetScript("OnHide", HideTooltip)

  if isNew then
    button:RegisterForClicks("LeftButtonUp")

    button:SetScript("OnClick", function()
      HideTooltip()
      addon.UI.Dialogs.FolderDialog:ShowCreate()
    end)

    return button
  end

  button:RegisterForDrag("LeftButton")

  button:SetScript("OnMouseDown", function()
    button.Dragged = nil
  end)

  button:SetScript("OnDragStart", function()
    if not button.Section.folder then
      return
    end

    HideTooltip()

    button.Dragged = true
    self.Source = button

    button:SetAlpha(0.35)

    self.Ghost.Icon:SetTexture(button.Icon:GetTexture())
    self.Ghost:Show()

    addon.UI.Components.DragCursor:Start()

    self.Frame:SetScript("OnUpdate", function(_, elapsed)
      self:UpdateDrag(elapsed)
    end)

    self:UpdateDrag(0)
  end)

  button:SetScript("OnDragStop", function()
    if self.Source == button and not IsMouseButtonDown("LeftButton") then
      self:UpdateDrag(0)
    end
  end)

  button:SetScript("OnClick", function(_, mouseButton)
    if button.Dragged or self.Source then
      return
    end

    HideTooltip()

    local key = button.Section.folderKey

    if mouseButton == "RightButton" then
      addon.UI.Actions.FolderContextMenu:Show(button, key)
    else
      self.List:ToggleFolder(key, true)
    end
  end)

  return button
end

function FolderTabs:Create(parent)
  local frame = CreateFrame("Frame", nil, parent)

  self.Frame = frame

  frame:SetWidth(TAB_WIDTH)

  self.Skin = addon.SkinManager:GetActive()
  local offsetX = TAB_OFFSETS[self.Skin] or 3

  frame:SetPoint("TOPLEFT", parent, "TOPRIGHT", offsetX, 0)
  frame:SetPoint("BOTTOMLEFT", parent, "BOTTOMRIGHT", offsetX, 0)

  frame:EnableMouseWheel(true)

  frame:SetScript("OnMouseWheel", function(_, delta)
    self.Offset = self.Offset - delta
    self:Layout()
  end)

  self.NewButton = self:CreateButton(true)

  frame:SetScript("OnSizeChanged", function()
    self:Layout()
  end)

  frame:SetScript("OnHide", function()
    self:StopDrag(false)
  end)

  local ghost = CreateFrame("Frame", nil, frame)

  ghost:SetFrameStrata("TOOLTIP")

  ghost:SetSize(34, 34)
  ghost:SetAlpha(0.85)

  ghost.Icon = ghost:CreateTexture(nil, "ARTWORK")
  ghost.Icon:SetAllPoints()

  ghost:Hide()

  self.Ghost = ghost

  self.Marker = frame:CreateTexture(nil, "OVERLAY")
  self.Marker:SetColorTexture(1, 0.82, 0, 1)

  local markerWidth = self.Skin == "default" and TAB_WIDTH - 10 or TAB_WIDTH

  self.Marker:SetSize(markerWidth, 3)
  self.Marker:Hide()
end

function FolderTabs:Refresh(list, sections)
  self:StopDrag(false)

  if not addon.Settings:GetUI("showFolderTabs") then
    if self.Frame then
      self.Frame:Hide()
    end

    self.Offset = 0
    self.ExpandedKey = nil

    return
  end

  self.List = list
  self.Sections = {}

  local hidden = addon.Settings:GetUI("hiddenFolderTabs")

  for _, section in ipairs(sections) do
    if not hidden[section.folderKey] then
      table.insert(self.Sections, section)
    end
  end

  if not self.Frame then
    self:Create(list.Frame:GetParent())
  end

  -- Only follow a newly opened folder. Unrelated refreshes preserve manual scrolling.
  local revealIndex

  for index, section in ipairs(self.Sections) do
    local button = self.Buttons[index] or self:CreateButton()

    self.Buttons[index] = button

    button.Index = index
    button.Section = section
    button.Icon:SetTexture(section.folder and section.folder.icon or JOURNAL_ICON)

    local selected = section.folderKey == list.ExpandedFolderKey

    if selected and self.ExpandedKey ~= section.folderKey then
      revealIndex = index
    end

    SetTabSelected(button, selected)

    addon.UI.Components.DragDrop:RegisterFolderTarget(button, section.folderKey)
  end

  self.ExpandedKey = list.ExpandedFolderKey

  self:Layout(revealIndex)

  self.Frame:Show()
end

addon.UI.Views.FolderTabs = FolderTabs
