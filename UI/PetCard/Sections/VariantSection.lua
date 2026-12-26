local _, addon = ...

local L = addon.L

local VariantSection = {}
VariantSection.__index = VariantSection

local service = addon.Services.JetBattlePets
local tooltip = addon.UI.VariantTooltip

local function HideTooltip(button)
  tooltip:Hide(button)
end

function VariantSection:Create(parent)
  local button = CreateFrame("Button", nil, parent)
  local section = setmetatable({ Frame = button }, self)

  button:SetHeight(24)

  button:SetNormalFontObject(GameFontNormal)
  button:SetHighlightFontObject(GameFontHighlight)

  button:Hide()

  local divider = button:CreateTexture(nil, "ARTWORK")

  divider:SetHeight(1)

  divider:SetPoint("TOPLEFT", -8, 0)
  divider:SetPoint("TOPRIGHT", 8, 0)

  divider:SetColorTexture(0.45, 0.37, 0.18, 0.8)

  button:SetScript("OnEnter", function()
    tooltip:Show(button, parent:GetParent(),
      section.speciesID, section.displayID)
  end)

  button:SetScript("OnLeave", HideTooltip)
  button:SetScript("OnHide", HideTooltip)

  button:SetScript("OnClick", function()
    if service:ToggleViewer(section.speciesID) then
      HideTooltip(button)
    end
  end)

  return section
end

function VariantSection:SetPet(pet)
  local speciesID = pet and tonumber(pet.speciesID)
  local displayID = pet and tonumber(pet.displayID)

  local count = service:GetVariantCount(speciesID)

  if count < 2 or speciesID ~= self.speciesID
      or displayID ~= self.displayID then
    HideTooltip(self.Frame)
  end

  self.speciesID = count > 1 and speciesID or nil
  self.displayID = displayID

  if self.speciesID then
    self.Frame:SetText(string.format(L["PET_VARIANTS"], count))
  end

  self.Frame:SetShown(count > 1)
end

function VariantSection:GetFrame()
  return self.Frame
end

addon.UI.PetCard.VariantSection = VariantSection
