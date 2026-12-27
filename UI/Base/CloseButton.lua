local _, addon = ...

local CloseButton = {}

-- Recompute from the owner, even when a window moves down the dialog stack.
function CloseButton:Sync(button)
  if not button then
    return
  end

  local owner = button:GetParent()
  local level = owner:GetFrameLevel()

  if owner.TitleContainer then
    level = math.max(level, owner.TitleContainer:GetFrameLevel())
  end

  button:SetFrameStrata(owner:GetFrameStrata())
  button:SetFrameLevel(level + 2)
end

function CloseButton:Create(owner, onClick, options)
  options = options or {}

  local button = CreateFrame("Button", options.name, owner, "UIPanelCloseButton")

  button:SetPoint("TOPRIGHT", owner, "TOPRIGHT", 0, 0)
  button:SetScript("OnClick", onClick)

  addon.SkinManager:ApplyCloseButton(button)

  local function Refresh()
    self:Sync(button)
    button:SetShown(not options.isVisible or options.isVisible())
  end

  Refresh()

  owner:HookScript("OnShow", Refresh)

  return button
end

addon.UI.Base.CloseButton = CloseButton
