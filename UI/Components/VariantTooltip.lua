local _, addon = ...

local VariantTooltip = {
  cells = {}
}

local service = addon.Services.JetBattlePets

local OWNED = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t "
local MISSING = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:14:14|t "
local CAPTION_HEIGHT = 38

-- Center our own labels without changing the shared GameTooltip lines.
local function CreateGrid()
  local grid = CreateFrame("Frame", nil, GameTooltip)

  grid:EnableMouse(false)
  grid:Hide()

  grid.title = grid:CreateFontString(nil, "OVERLAY", "GameTooltipHeaderText")
  grid.title:SetPoint("BOTTOM", grid, "TOP", 0, 4)
  grid.title:SetJustifyH("CENTER")
  grid.title:SetTextColor(1, 0.82, 0)
  grid.title:SetText("JET Battle Pets")

  grid.hint = grid:CreateFontString(nil, "OVERLAY", "GameTooltipText")
  grid.hint:SetPoint("BOTTOM", grid, "BOTTOM", 0, 0)
  grid.hint:SetJustifyH("CENTER")
  grid.hint:SetTextColor(1, 1, 1)
  grid.hint:SetText(addon.L["VIEW_PET_VARIANTS"])

  grid:SetScript("OnHide", function()
    VariantTooltip.owner = nil

    for _, cell in ipairs(VariantTooltip.cells) do
      cell.scene:ClearScene()
      cell.scene:Hide()
      cell.label:Hide()
      cell.current:Hide()
    end
  end)

  return grid
end

local function CreateCell(frame)
  local scene =
      CreateFrame("ModelScene", nil, frame, "ModelSceneMixinTemplate")

  scene:EnableMouse(false)
  scene:EnableMouseWheel(false)

  scene:SetViewInsets(0, 0, 0, 0)

  local label = frame:CreateFontString(nil, "OVERLAY", "GameTooltipTextSmall")
  label:SetPoint("TOP", scene, "BOTTOM", 0, -2)

  local current = frame:CreateFontString(nil, "OVERLAY", "GameTooltipTextSmall")
  current:SetPoint("TOP", label, "BOTTOM", 0, -2)
  current:SetTextColor(0.45, 0.85, 1)
  current:SetText(addon.L["CURRENT_PET_VARIANT"])

  return {
    scene = scene,
    label = label,
    current = current
  }
end

function VariantTooltip:Hide(owner)
  if not self.owner or self.owner ~= owner then
    return
  end

  if GameTooltip:GetOwner() == owner then
    GameTooltip:Hide()
  end

  self.grid:Hide()
end

function VariantTooltip:Show(owner, anchor, speciesID, currentDisplayID)
  self:Hide(self.owner)

  local variants = service:GetVariants(speciesID, currentDisplayID)

  if #variants < 2 then
    return
  end

  local tooltip = GameTooltip
  tooltip:Hide()
  tooltip:SetOwner(owner, "ANCHOR_NONE")
  tooltip:ClearLines()
  -- Reserve the normal header line for the centered title.
  tooltip:SetText(" ")

  self.grid = self.grid or CreateGrid()

  local frame = self.grid

  local columns = math.min(4, math.ceil(math.sqrt(#variants)))
  local rows = math.ceil(#variants / columns)

  local scale = tooltip:GetEffectiveScale() / UIParent:GetEffectiveScale()
  local _, fontSize = GameTooltipTextSmall:GetFont()
  local captionHeight = math.max(CAPTION_HEIGHT, 2 * fontSize + 12)

  local size = math.max(1, math.min(120,
    math.floor((UIParent:GetHeight() / scale - 100) / rows) - captionHeight))

  local width = columns * size
  local showHint = service:CanShowViewer()

  frame.hint:SetWidth(width)
  frame.hint:SetShown(showHint)

  local footerHeight = showHint and frame.hint:GetStringHeight() + 4 or 0

  frame:SetSize(width, rows * (size + captionHeight) + footerHeight)

  GameTooltip_InsertFrame(tooltip, frame, 4)

  self.owner = owner

  tooltip:ClearAllPoints()
  tooltip:SetFrameStrata("TOOLTIP")
  tooltip:SetFrameLevel(math.max(1000, anchor:GetFrameLevel() + 100))

  local right =
      (anchor:GetRight() or 0) * anchor:GetEffectiveScale() / UIParent:GetEffectiveScale()

  if right + (frame:GetWidth() + 24) * scale > UIParent:GetWidth() then
    tooltip:SetPoint("TOPRIGHT", anchor, "TOPLEFT", -8, 0)
  else
    tooltip:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 0, 0)
  end

  tooltip:Show()

  -- Jet uses the first scene (the unwrapped pet) for its variant viewer.
  local sceneID = C_PetJournal.GetPetModelSceneInfoBySpeciesID(speciesID)

  for index, variant in ipairs(variants) do
    local cell = self.cells[index] or CreateCell(frame)

    self.cells[index] = cell

    local row = math.floor((index - 1) / columns)
    local rowCount = math.min(columns, #variants - row * columns)

    local x = ((columns - rowCount) / 2 + (index - 1) % columns) * size

    local scene = cell.scene

    scene:ClearAllPoints()
    scene:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -row * (size + captionHeight))

    scene:SetSize(size, size)

    scene:Show()

    cell.label:SetText((variant.isOwned and OWNED or MISSING) .. variant.probabilityText)
    cell.label:Show()

    cell.current:SetShown(variant.isCurrent)

    if sceneID and variant.displayID then
      scene:TransitionToModelSceneID(sceneID, CAMERA_TRANSITION_TYPE_IMMEDIATE,
        CAMERA_MODIFICATION_TYPE_DISCARD, false)

      local actor = scene:GetActorByTag("unwrapped")

      if actor then
        actor:SetModelByCreatureDisplayID(variant.displayID)
        actor:SetAnimation(0, -1)
      end
    end
  end
end

addon.UI.VariantTooltip = VariantTooltip
