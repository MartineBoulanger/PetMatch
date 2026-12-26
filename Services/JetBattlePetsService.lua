local _, addon = ...

local JetBattlePetsService = {}

-- Resolve Jet at call time so either addon can load first.
function JetBattlePetsService:IsAvailable()
  local jet = _G.JetBattlePets

  return C_AddOns.IsAddOnLoaded("JetBattlePets") and jet ~= nil
      and jet.journal ~= nil
      and type(jet.journal.GetDisplayIndexProbabilityText) == "function"
end

function JetBattlePetsService:GetVariantCount(speciesID)
  speciesID = tonumber(speciesID)

  if not speciesID or speciesID <= 0 or not self:IsAvailable() then
    return 0
  end

  return C_PetJournal.GetNumDisplays(speciesID) or 0
end

-- Keep the journal index paired with its probability even if a model is missing.
function JetBattlePetsService:GetVariants(speciesID, currentDisplayID)
  speciesID = tonumber(speciesID)
  currentDisplayID = tonumber(currentDisplayID)

  local variants = {}
  local count = self:GetVariantCount(speciesID)

  if count == 0 then
    return variants
  end

  local journal = addon.Services.PetJournal
  journal:EnsureIndex()

  local pets = journal.OwnedPetsBySpeciesID[speciesID] or {}

  -- Random-display pets can appear as any variant, as in Jet's viewer.
  local ownsAll =
      #pets > 0 and C_PetJournal.PetUsesRandomDisplay(speciesID)

  local owned = {}

  for _, guid in ipairs(pets) do
    local displayID = select(6, C_PetJournal.GetPetInfoByPetID(guid))

    if displayID then
      owned[displayID] = true
    end
  end

  for index = 1, count do
    local displayID = C_PetJournal.GetDisplayIDByIndex(speciesID, index)

    variants[index] = {
      displayID = displayID,
      isOwned = ownsAll or owned[displayID] == true,
      isCurrent = displayID ~= nil and displayID == currentDisplayID,
      probabilityText = _G.JetBattlePets.journal:GetDisplayIndexProbabilityText(speciesID, index),
    }
  end

  return variants
end

function JetBattlePetsService:CanShowViewer()
  local jet = _G.JetBattlePets
  local viewer = _G.JetBattlePetsVariantModelsWindowFrame

  return self:IsAvailable() and jet.settings ~= nil
      and jet.settings.SHOW_VARIANT_MODEL_VIEWER == true
      and viewer ~= nil and type(viewer.SetModels) == "function"
end

function JetBattlePetsService:ToggleViewer(speciesID)
  speciesID = tonumber(speciesID)

  if not self:CanShowViewer() or self:GetVariantCount(speciesID) < 2 then
    return false
  end

  _G.JetBattlePetsVariantModelsWindowFrame:SetModels(speciesID)

  return true
end

addon.Services.JetBattlePets = JetBattlePetsService
