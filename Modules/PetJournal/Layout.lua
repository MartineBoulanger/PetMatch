local _, addon                 = ...

addon.PetJournalModules        = addon.PetJournalModules or {}

local NORMAL_ROW_HEIGHT        = 48
local COMPACT_ROW_HEIGHT       = 30
local COMPACT_ICON_SIZE        = 30
local COMPACT_LEVEL_SIZE       = 23
local COMPACT_FAMILY_ICON_SIZE = 28
local COMPACT_ICON_LEFT_OFFSET = 2
local COMPACT_LEVEL_OVERLAP    = -6
local COMPACT_NAME_SPACING     = 58
local PET_LIST_TOP_OFFSET      = 4

local function UsesCompactRows()
  return addon.Settings:GetUI("compactPetListRows") == true
end

local function GetPetJournalScrollBox()
  return addon.PetJournalModules.Independent:Ensure()
end

local function MovePetJournalScrollBoxUp()
  local scrollBox = GetPetJournalScrollBox()

  if not scrollBox then
    return
  end

  if scrollBox.PetMatchPositionAdjusted then
    return
  end

  local point,
  relativeTo,
  relativePoint,
  offsetX,
  offsetY = scrollBox:GetPoint(1)

  if point ~= "TOPLEFT" then
    return
  end

  scrollBox:SetPoint(
    "TOPLEFT",
    relativeTo,
    relativePoint,
    offsetX,
    offsetY + PET_LIST_TOP_OFFSET
  )

  scrollBox.PetMatchPositionAdjusted = true
end

local function GetPetIcon(button)
  if not button then
    return nil
  end

  return button.icon
      or button.Icon
      or button.petIcon
      or button.PetIcon
end

local function GetPetLevelText(button)
  return button
      and button.dragButton
      and button.dragButton.level
      or nil
end

local function GetPetLevelBackground(button)
  return button
      and button.dragButton
      and button.dragButton.levelBG
      or nil
end

local function SaveRegionLayout(region)
  if not region then
    return nil
  end

  local layout = {
    width = region:GetWidth(),
    height = region:GetHeight(),
    anchors = {},
  }

  for index = 1, region:GetNumPoints() do
    local point,
    relativeTo,
    relativePoint,
    offsetX,
    offsetY =
        region:GetPoint(index)

    layout.anchors[index] = {
      point,
      relativeTo,
      relativePoint,
      offsetX,
      offsetY,
    }
  end

  return layout
end

local function GetPetFamilyBackground(button)
  if not button then
    return nil
  end

  return button.petTypeIcon
      or button.PetTypeIcon
      or button.petTypeTexture
      or button.PetTypeTexture
      or button.typeIcon
      or button.TypeIcon
end

local function SaveNameAnchors(button)
  if button.PetMatchOriginalNameAnchors
      or not button.name then
    return
  end

  local anchors = {}

  for index = 1,
  button.name:GetNumPoints() do
    local point,
    relativeTo,
    relativePoint,
    offsetX,
    offsetY = button.name:GetPoint(index)

    anchors[index] = {
      point,
      relativeTo,
      relativePoint,
      offsetX,
      offsetY,
    }
  end

  button.PetMatchOriginalNameAnchors = anchors
end

local function RestoreNameAnchors(button)
  if not button.name then
    return
  end

  local anchors = button.PetMatchOriginalNameAnchors

  if not anchors then
    return
  end

  button.name:ClearAllPoints()

  for _, anchor in ipairs(anchors) do
    button.name:SetPoint(
      anchor[1],
      anchor[2],
      anchor[3],
      anchor[4],
      anchor[5]
    )
  end
end

local function SaveOriginalRowLayout(button)
  if button.PetMatchOriginalRowLayout then
    return
  end

  button.PetMatchOriginalRowLayout = {
    icon =
        SaveRegionLayout(
          GetPetIcon(button)
        ),

    familyBackground =
        SaveRegionLayout(
          GetPetFamilyBackground(button)
        ),

    levelBackground =
        SaveRegionLayout(
          GetPetLevelBackground(button)
        ),

    levelText =
        SaveRegionLayout(
          GetPetLevelText(button)
        ),

    subName =
        SaveRegionLayout(
          button.subName
        ),
  }
end

local function RestoreRegionLayout(region, layout)
  if not region or not layout then
    return
  end

  local resize = layout.width and layout.height
      and (region:GetWidth() ~= layout.width
        or region:GetHeight() ~= layout.height)

  local anchors = layout.anchors
  local same = region:GetNumPoints() == #anchors

  if same then
    for index, anchor in ipairs(anchors) do
      local point, relative, relativePoint, x, y = region:GetPoint(index)
      if point ~= anchor[1] or relative ~= anchor[2]
          or relativePoint ~= anchor[3] or x ~= anchor[4] or y ~= anchor[5] then
        same = false
        break
      end
    end
  end

  if same and not resize then return end

  region:ClearAllPoints()

  if layout.width and layout.height then
    region:SetSize(layout.width, layout.height)
  end

  for _, anchor in ipairs(anchors) do
    region:SetPoint(anchor[1], anchor[2], anchor[3], anchor[4], anchor[5])
  end
end

local function RestoreNormalRow(button)
  local layout = button.PetMatchOriginalRowLayout

  if not layout then
    return
  end

  -- Never touch the row width. Blizzard's ScrollBox
  -- owns the horizontal size of every pet row.
  button:SetHeight(
    NORMAL_ROW_HEIGHT
  )

  local icon =
      GetPetIcon(button)

  RestoreRegionLayout(
    icon,
    layout.icon
  )

  RestoreRegionLayout(
    GetPetFamilyBackground(button),
    layout.familyBackground
  )

  RestoreRegionLayout(
    GetPetLevelBackground(button),
    layout.levelBackground
  )

  local levelText = GetPetLevelText(button)

  RestoreRegionLayout(
    levelText,
    layout.levelText
  )

  if levelText then
    levelText:SetWidth(28)
    levelText:SetWordWrap(false)
    levelText:SetNonSpaceWrap(false)
    levelText:SetMaxLines(1)
  end

  local iconBorder = button.iconBorder or button.IconBorder

  if iconBorder and icon then
    iconBorder:ClearAllPoints()
    iconBorder:SetAllPoints(icon)
  end

  RestoreRegionLayout(
    button.subName,
    layout.subName
  )

  if button.subName then
    button.subName:SetFontObject(
      "GameFontHighlightSmall"
    )
  end

  RestoreNameAnchors(button)
end

local function ApplyCompactRow(button)
  SaveOriginalRowLayout(button)

  -- Height only. Do not call SetWidth/SetSize on the row
  -- and do not re-anchor Blizzard's background textures.
  button:SetHeight(
    COMPACT_ROW_HEIGHT
  )

  local icon =
      GetPetIcon(button)

  if icon then
    icon:ClearAllPoints()

    icon:SetSize(
      COMPACT_ICON_SIZE,
      COMPACT_ICON_SIZE
    )

    icon:SetPoint(
      "LEFT",
      button,
      "LEFT",
      COMPACT_ICON_LEFT_OFFSET,
      0
    )
  end

  local iconBorder = button.iconBorder or button.IconBorder

  if iconBorder and icon then
    iconBorder:ClearAllPoints()
    iconBorder:SetAllPoints(icon)
  end

  local levelBackground = GetPetLevelBackground(button)

  if levelBackground and icon then
    levelBackground:ClearAllPoints()

    levelBackground:SetSize(
      COMPACT_LEVEL_SIZE,
      COMPACT_LEVEL_SIZE
    )

    levelBackground:SetPoint(
      "LEFT",
      icon,
      "RIGHT",
      COMPACT_LEVEL_OVERLAP,
      0
    )
  end

  local levelText = GetPetLevelText(button)

  if levelText then
    levelText:ClearAllPoints()

    if levelBackground then
      levelText:SetSize(
        COMPACT_LEVEL_SIZE,
        COMPACT_LEVEL_SIZE
      )

      levelText:SetPoint(
        "CENTER",
        levelBackground,
        "CENTER",
        0,
        0
      )
    elseif icon then
      levelText:SetWidth(
        COMPACT_LEVEL_SIZE
      )

      levelText:SetPoint(
        "LEFT",
        icon,
        "RIGHT",
        0,
        0
      )
    end
  end

  --------------------------------------------------
  -- Pet name
  --------------------------------------------------
  if button.name then
    button.name:ClearAllPoints()

    button.name:SetPoint(
      "LEFT",
      button,
      "LEFT",
      COMPACT_NAME_SPACING,
      0
    )
  end

  local familyBackground = GetPetFamilyBackground(button)

  if familyBackground then
    familyBackground:ClearAllPoints()

    familyBackground:SetSize(
      COMPACT_FAMILY_ICON_SIZE * 2,
      COMPACT_FAMILY_ICON_SIZE
    )

    familyBackground:SetPoint(
      "RIGHT",
      button,
      "RIGHT",
      -2,
      0
    )
  end
end

local function ApplyRowLayout(button)
  if not button then
    return
  end

  if button.PetMatchIndependentListRow then
    local compact = UsesCompactRows()

    if button.PetMatchFavorite then
      button.PetMatchFavorite:ClearAllPoints()
      button.PetMatchFavorite:SetPoint("TOPLEFT", button, "TOPLEFT", 2, compact and 1 or -2)
    end

    button.icon:SetSize(compact and 22 or 36, compact and 22 or 36)
    button.family:SetSize(compact and 28 or 40, compact and 28 or 40)

    local item = not button.PetMatchShowGift and button.PetMatchItem

    local hasLevel = item and item.canBattle == true and item.level and item.level > 0
    local hasCustom = item and item.customName and item.customName ~= "" and item.customName ~= item.name

    -- Center the complete visible text block, not just its first line.
    local nameOffset = 0
    local lineGap = 0

    if not compact then
      lineGap = hasCustom and 2 or 4

      local _, subSize = button.subName:GetFont()
      local _, levelSize = button.PetMatchLevel:GetFont()

      if hasCustom then
        nameOffset = nameOffset + (subSize or 10) + lineGap
      end

      if hasLevel then
        nameOffset = nameOffset + (levelSize or 10) + lineGap
      end

      nameOffset = nameOffset / 2
    end

    button.name:ClearAllPoints()
    button.name:SetPoint("LEFT", button.icon, "RIGHT", 8, nameOffset)
    button.name:SetPoint("RIGHT", button, "RIGHT", -8, nameOffset)

    button.subName:ClearAllPoints()
    button.subName:SetPoint("TOPLEFT", button.name, "BOTTOMLEFT", 0, -lineGap)
    button.subName:SetPoint("TOPRIGHT", button.name, "BOTTOMRIGHT", 0, -lineGap)
    button.subName:SetJustifyH("LEFT")
    button.subName:SetWordWrap(false)
    button.subName:SetShown(not compact and not not hasCustom)

    button.PetMatchLevel:ClearAllPoints()
    button.PetMatchLevel:SetPoint("TOPLEFT",
      hasCustom and button.subName or button.name,
      "BOTTOMLEFT",
      0,
      -lineGap)

    button.PetMatchLevel:SetShown(not compact and not not hasLevel)

    return
  end
  SaveOriginalRowLayout(button)

  if UsesCompactRows() then
    ApplyCompactRow(button)
  else
    RestoreNormalRow(button)
  end
end

local function ApplyScrollBoxRowExtent()
  local scrollBox = GetPetJournalScrollBox()

  if not scrollBox
      or type(scrollBox.GetView)
      ~= "function" then
    return
  end

  local view = scrollBox:GetView()

  if not view
      or type(view.SetElementExtent) ~= "function" then
    return
  end

  local rowHeight =
      UsesCompactRows()
      and COMPACT_ROW_HEIGHT
      or NORMAL_ROW_HEIGHT

  if scrollBox.PetMatchExtent == rowHeight then return end

  view:SetElementExtent(rowHeight)

  -- Reinstall the same provider only on an explicit extent change, so the
  -- view drops cached frame extents without rebuilding collection data.
  local provider = scrollBox:GetDataProvider()

  if provider then
    scrollBox:RemoveDataProvider()
    scrollBox:SetDataProvider(provider)
  end

  scrollBox.PetMatchExtent = rowHeight
  scrollBox:ForEachFrame(function(button)
    if button.PetMatchItem then
      addon.PetJournalModules.Independent:Bind(button, button.PetMatchItem)
    end
  end)

  if type(scrollBox.FullUpdate) == "function" then
    local updateImmediately =
        _G.ScrollBoxConstants
        and _G.ScrollBoxConstants
        .UpdateImmediately
        or nil

    scrollBox:FullUpdate(
      updateImmediately
    )
  end
end

local function ApplyFilterAnchors(scrollBox, inset, topOffset)
  -- Check actual anchors, not cached state: Blizzard or another addon
  -- may have changed them since the previous refresh.
  if scrollBox:GetNumPoints() == 2 then
    local top, bottom = false, false

    for i = 1, 2 do
      local point, relative, relativePoint, x, y = scrollBox:GetPoint(i)

      if relative == inset and point == relativePoint then
        if point == "TOPLEFT" and x == 3 and y == topOffset then top = true end
        if point == "BOTTOMRIGHT" and x == -2 and y == 3 then bottom = true end
      end
    end

    if top and bottom then return end
  end

  scrollBox:ClearAllPoints()
  scrollBox:SetPoint("TOPLEFT", inset, "TOPLEFT", 3, topOffset)
  scrollBox:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -2, 3)
end

addon.PetJournalModules.Layout = {
  ApplyFilterAnchors = ApplyFilterAnchors,
  UsesCompactRows = UsesCompactRows,
  GetPetJournalScrollBox = GetPetJournalScrollBox,
  MovePetJournalScrollBoxUp = MovePetJournalScrollBoxUp,
  GetPetIcon = GetPetIcon,
  GetPetLevelBackground = GetPetLevelBackground,
  SaveNameAnchors = SaveNameAnchors,
  RestoreNameAnchors = RestoreNameAnchors,
  ApplyRowLayout = ApplyRowLayout,
  ApplyScrollBoxRowExtent = ApplyScrollBoxRowExtent,
}
