local _, addon = ...

local Host = {}

Host.UpdatePending = false

function Host:Update()
  if not PetJournal then
    return
  end

  --------------------------------------------------
  -- Defer UI changes during combat lockdown
  --------------------------------------------------
  if InCombatLockdown() then
    self.UpdatePending = true
    return
  end

  self.UpdatePending = false

  --------------------------------------------------
  -- Update PetMatch visibility
  --------------------------------------------------
  if PetJournal:IsVisible() then
    addon.UI.Manager:Show()

    if addon.UI.Actions.SaveTeamButton then
      addon.UI.Actions.SaveTeamButton:Show()
    end

    if addon.UI.Actions.UpdateTeamButton then
      addon.UI.Actions.UpdateTeamButton:Show()
    end

    if addon.UI.Actions.PetJournalToolbar then
      addon.UI.Actions.PetJournalToolbar:Show()
    end

    if addon.UI.Actions.RandomPetsButton then
      addon.UI.Actions.RandomPetsButton:Show()
    end
  else
    addon.UI.Manager:Hide()

    if addon.UI.Actions.SaveTeamButton then
      addon.UI.Actions.SaveTeamButton:Hide()
    end

    if addon.UI.Actions.UpdateTeamButton then
      addon.UI.Actions.UpdateTeamButton:Hide()
    end

    if addon.UI.Actions.PetJournalToolbar then
      addon.UI.Actions.PetJournalToolbar:Hide()
    end

    if addon.UI.Actions.RandomPetsButton then
      addon.UI.Actions.RandomPetsButton:Hide()
    end
  end
end

--------------------------------------------------
-- Resume pending UI updates after combat
--------------------------------------------------
local combatFrame = CreateFrame("Frame")

combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

combatFrame:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_REGEN_ENABLED"
      and Host.UpdatePending then
    Host:Update()
  end
end)

--------------------------------------------------
-- Register
--------------------------------------------------
addon.UI.Host = Host
