local _, addon = ...

addon.Settings = addon.Settings or {}
local Settings = {}

local DEFAULT_SETTINGS = {
  -- options for each profile
  scale = 1,
  debug = false,
  selectedFolderKey = "__UNSORTED__",
  selectedTeamID = nil,
  teamSortMode = "name",

  -- options that changes the UI of the addon and the Pet Journal
  ui = {
    theme = "dark",
    petCardBackground = "marble",
    compactPetListRows = false,
    showFolderTabs = false,
    hiddenFolderTabs = {},
    teamCardHeightMode = "normal",
    showMenuIcon = true,
    showFavoriteIcon = true,
    showNotesIcon = false,
    showScriptIcon = false,
    showStatisticsIcon = false,
    petTypeFilterDisplayMode = "both",
    petListBreedPosition = "right",
  },

  -- options panel list options
  duplicateTeamMode = "replace",
  petCardInteractionMode = "hover",
  petCardPetListEnabled = true,
  petCardTeamsEnabled = true,
  petCardLevellingQueueEnabled = true,
  petCardTargetEnabled = true,
  petCardBattleSlotsEnabled = true,
  levellingQueueAutoAddMode = "disabled",
  levellingQueueAutoLoadNext = true,
  summonedPetMode = "keep",
  restorePreviousSummonedPet = false,
  autoOpenNotesOnPvEBattle = false,
  autoOpenPetJournalAfterBattle = true,
  statusBarClearMode = "all",
  targetTeamLoadMode = "off",
  cageConfirmationMode = "default",
  releaseConfirmationMode = "default",
}

local function ApplyDefaults(defaults, target)
  for key, defaultValue in pairs(defaults) do
    if type(defaultValue) == "table" then
      if type(target[key]) ~= "table" then
        target[key] = {}
      end

      ApplyDefaults(
        defaultValue,
        target[key]
      )
    elseif target[key] == nil then
      target[key] = defaultValue
    end
  end
end

function Settings:Initialize()
  local profile = addon.Profiles:GetCurrentProfile()

  profile.settings = profile.settings or {}

  ApplyDefaults(
    DEFAULT_SETTINGS,
    profile.settings
  )
end

function Settings:Get(key)
  local profile = addon.Profiles:GetCurrentProfile()

  profile.settings = profile.settings or {}

  ApplyDefaults(
    DEFAULT_SETTINGS,
    profile.settings
  )

  return profile.settings[key]
end

function Settings:Set(key, value)
  local profile = addon.Profiles:GetCurrentProfile()

  profile.settings = profile.settings or {}

  profile.settings[key] = value

  addon.EventBus:Fire(
    addon.Events.SETTINGS_CHANGED,
    key,
    value
  )
end

function Settings:GetUI(key)
  local profile = addon.Profiles:GetCurrentProfile()

  profile.settings = profile.settings or {}
  profile.settings.ui = profile.settings.ui or {}

  ApplyDefaults(
    DEFAULT_SETTINGS.ui,
    profile.settings.ui
  )

  return profile.settings.ui[key]
end

function Settings:SetUI(key, value)
  local profile =
      addon.Profiles:GetCurrentProfile()

  profile.settings = profile.settings or {}
  profile.settings.ui = profile.settings.ui or {}

  profile.settings.ui[key] = value

  addon.EventBus:Fire(
    addon.Events.SETTINGS_CHANGED,
    "ui." .. key,
    value
  )
end

function Settings:GetGlobal(key)
  local db = addon.DB

  if not db or not db.global or not db.global.settings then
    return nil
  end

  return db.global.settings[key]
end

function Settings:SetGlobal(key, value)
  addon.DB.global.settings[key] = value

  addon.EventBus:Fire(
    addon.Events.SETTINGS_CHANGED,
    "global." .. key,
    value
  )
end

addon.Settings = Settings
addon.ModuleManager:Register(
  "Settings",
  Settings
)
