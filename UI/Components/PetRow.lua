local _, addon = ...

local PetRow = {}

addon.UI.Components.PetRow = PetRow

function PetRow:Create(parent, name)
  local instance = {}
  local frame = CreateFrame("Button", name, parent, "BackdropTemplate")

  local ICON_SIZE = 36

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

  instance.BackgroundGradient = frame:CreateTexture(
    nil,
    "BACKGROUND",
    nil,
    1
  )

  instance.BackgroundGradient:SetPoint("TOPLEFT", 1, -1)
  instance.BackgroundGradient:SetPoint("BOTTOMRIGHT", -1, 1)

  instance.BackgroundGradient:SetColorTexture(1, 1, 1, 1)

  instance.BackgroundGradient:SetGradient(
    "VERTICAL",
    CreateColor(0.015, 0.015, 0.015, 0.70),
    CreateColor(0.13, 0.13, 0.13, 0.8)
  )

  --------------------------------------------------
  -- Blizzard-style hover highlight
  --------------------------------------------------
  instance.Highlight =
      frame:CreateTexture(
        nil,
        "HIGHLIGHT"
      )

  instance.Highlight:SetAtlas(
    "PetList-ButtonHighlight",
    true
  )

  instance.Highlight:SetPoint(
    "TOPLEFT",
    frame,
    "TOPLEFT",
    0,
    0
  )

  instance.Highlight:SetPoint(
    "BOTTOMRIGHT",
    frame,
    "BOTTOMRIGHT",
    0,
    0
  )

  instance.Highlight:SetBlendMode(
    "BLEND"
  )

  frame:SetHighlightTexture(
    instance.Highlight
  )

  instance.Frame = frame
  instance.Icon =
      frame:CreateTexture(
        nil,
        "ARTWORK"
      )

  instance.Icon:SetSize(
    ICON_SIZE,
    ICON_SIZE
  )

  instance.Icon:SetPoint(
    "LEFT",
    frame,
    "LEFT",
    6,
    0
  )

  instance.Icon:SetTexCoord(
    0.08,
    0.92,
    0.08,
    0.92
  )

  --------------------------------------------------
  -- Blizzard pet icon border
  --------------------------------------------------
  instance.IconBorder =
      frame:CreateTexture(
        nil,
        "OVERLAY"
      )

  instance.IconBorder:SetTexture(
    651080
  )

  instance.IconBorder:SetPoint(
    "TOPLEFT",
    instance.Icon,
    "TOPLEFT",
    -3,
    3
  )

  instance.IconBorder:SetPoint(
    "BOTTOMRIGHT",
    instance.Icon,
    "BOTTOMRIGHT",
    3,
    -3
  )

  instance.IconBorder:SetVertexColor(
    0.35,
    0.35,
    0.35,
    1
  )

  return instance
end

function PetRow:SetSelected(visual, selected)
  if visual.PetMatchElvUILevellingSkinned then
    visual.Selected = selected
    if visual.UpdateSelectionBorder then
      visual:UpdateSelectionBorder()
    end

    return
  end

  self:SetSelectionGlow(visual.Frame, visual.Highlight, selected)
end

function PetRow:SetSelectionGlow(visual, highlight, selected)
  if selected and not visual.SelectionGlow then
    local glow = visual:CreateTexture(nil, "OVERLAY", nil, 1)
    glow:SetAllPoints(visual)

    if C_Texture.GetAtlasInfo("PetList-ButtonSelected") then
      glow:SetAtlas("PetList-ButtonSelected")
    else
      glow:SetAtlas("PetList-ButtonHighlight")
      glow:SetVertexColor(1, 0.82, 0)
    end

    visual.SelectionGlow = glow
  end

  if visual.SelectionGlow then
    visual.SelectionGlow:SetShown(selected)
  end

  -- Preserve the skin's hover opacity when a row is recycled.
  if selected and visual.HoverAlpha == nil then
    visual.HoverAlpha = highlight:GetAlpha()
    highlight:SetAlpha(0)
  elseif not selected and visual.HoverAlpha ~= nil then
    highlight:SetAlpha(visual.HoverAlpha)
    visual.HoverAlpha = nil
  end
end

function PetRow:CreateFlatIconBorder(parent, icon, original)
  original:Hide()

  local border = CreateFrame("Frame", nil, parent, "BackdropTemplate")

  border:SetAllPoints(icon)
  border:SetFrameLevel(parent:GetFrameLevel() + 1)

  border:EnableMouse(false)

  border:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
  border:SetBackdropBorderColor(0, 0, 0, 1)

  return border
end

function PetRow:SetRarityColor(visual, color)
  local r, g, b = .35, .35, .35

  if color then
    r, g, b = color.r, color.g, color.b
  end

  if visual.FlatIconBorder then
    visual.FlatIconBorder:SetBackdropBorderColor(r, g, b, 1)
  else
    visual.IconBorder:SetVertexColor(r, g, b, 1)
  end
end

-- Shared queue-style typography; the caller owns data and interactions.
function PetRow:CreateLabels(instance)
  local frame = instance.Frame

  instance.Name = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  instance.Name:SetPoint("TOPLEFT", instance.Icon, "TOPRIGHT", 8, 0)
  instance.Name:SetJustifyH("LEFT")
  instance.Name:SetWordWrap(false)

  instance.Level = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  instance.Level:SetPoint("BOTTOMLEFT", instance.Icon, "BOTTOMRIGHT", 8, 11)
  instance.Level:SetJustifyH("LEFT")
  instance.Level:SetTextColor(1, 1, 1, 1)
end
