local _, addon = ...

local Slash = {}

function Slash:Initialize()
  SLASH_PETMATCH1 = "/petmatch"
  SLASH_PETMATCH2 = "/pm"
  SlashCmdList.PETMATCH = function(message)
    local command = (message or ""):match("^%s*(%S+)")
    command = command and command:lower() or "help"
    if command == "resetfilters" then
      local data = addon.Services.PetJournalFilterData
      data:InvalidateSources()
      if data:EnsureOpen(true) then
        addon.PetJournalFilterExtension:RequestRefresh()
        addon.Logger:Info("Blizzard filters reset; PetMatch refresh requested.")
      else
        addon.Logger:Warn("Unable to reset Blizzard filters.")
      end
    else
      addon.Logger:Info("/pm resetfilters - restore Blizzard data filters; /pm help - show commands")
    end
  end
end

addon.Slash = Slash
addon.ModuleManager:Register("Slash", Slash)
