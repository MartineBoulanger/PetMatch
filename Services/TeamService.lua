local _, addon = ...

local L = addon.L

local TeamService = {
  LoadedTeam = nil,
}

local function GetProfile()
  return addon.Profiles:GetCurrentProfile()
end

local function SortTeams(teams, sortMode)
  table.sort(teams, function(left, right)
    if sortMode == "manual" then
      local leftOrder = tonumber(left.order) or math.huge
      local rightOrder = tonumber(right.order) or math.huge

      if leftOrder ~= rightOrder then
        return leftOrder < rightOrder
      end
    elseif sortMode == "modified" then
      local leftModified = left.modified or 0
      local rightModified = right.modified or 0

      if leftModified ~= rightModified then
        return leftModified > rightModified
      end
    elseif sortMode == "favorites" then
      local leftFavorite = left.favorite == true
      local rightFavorite = right.favorite == true

      if leftFavorite ~= rightFavorite then
        return leftFavorite
      end
    end

    return string.lower(left.name or "")
        < string.lower(right.name or "")
  end)
end

local function GetFolderOrderValue(team)
  return tonumber(team.order) or 0
end

function TeamService:GetPreferencesFromSpecialSlots(specialSlots)
  local preferences = {}

  for slot = 1, 3 do
    local specialSlot = specialSlots[slot]

    if type(specialSlot) == "table"
        and specialSlot.type == "leveling" then
      preferences.minXP = specialSlot.minimumLevel
      preferences.maxXP = specialSlot.maximumLevel
      preferences.minHP = specialSlot.minimumHealth
      break
    end
  end

  return preferences
end

function TeamService:GetTeams()
  local profile = GetProfile()

  if not profile or not profile.teams then
    return {}
  end

  return profile.teams
end

function TeamService:GetAllTeams()
  local profile = addon.Profiles:GetCurrentProfile()

  if not profile or not profile.teams then
    return {}
  end

  return profile.teams
end

function TeamService:GetFolders()
  local profile = GetProfile()
  profile.folders = profile.folders or {}

  return profile.folders
end

function TeamService:Create(name)
  local team = addon.Models.Team:Create(name)
  local siblings = self:GetTeamsInFolder(team.folderID)

  team.order = #siblings + 1

  self:GetTeams()[team.id] = team

  addon.EventBus:Fire(addon.Events.TEAM_CREATED, team)

  return team
end

function TeamService:Get(id)
  return self:GetTeams()[id]
end

function TeamService:SetActive(id)
  local team = self:Get(id)

  if not team then
    return false
  end

  local profile = GetProfile()
  profile.activeTeam = id

  self:SetSelected(id)

  return true
end

function TeamService:GetActive()
  local profile = GetProfile()

  if not profile.activeTeam then
    return nil
  end

  return self:Get(profile.activeTeam)
end

function TeamService:GetLoadedTeam()
  local loaded = self.LoadedTeam

  if not loaded then
    return nil
  end

  if loaded.profileName ~= addon.Profiles:GetCurrentProfileName() then
    return nil
  end

  return self:Get(loaded.teamID)
end

function TeamService:AddToFolder(teamID, folderID)
  local team = self:Get(teamID)

  if not team then
    return false
  end

  team.folderID = folderID
  team.modified = time()

  return true
end

-- A caged pet gets a new GUID when learned again. Keep its species with
-- the saved slot, even while the original instance is unavailable.
local function RememberSpecies(team, slot)
  local guid = team.pets[slot]

  team.speciesIDs = team.speciesIDs or {}
  team.speciesIDs[slot] = guid and addon.Services.PetJournal:GetSpeciesID(guid) or nil
end

local function RememberTeamSpecies(team)
  for slot = 1, 3 do
    RememberSpecies(team, slot)
  end
end

local function IsReserved(team, guid)
  for slot = 1, 3 do
    if team.pets[slot] == guid then return true end
  end

  return false
end

local function RestorePets(team, journal)
  local changed = false
  for slot = 1, 3 do
    local guid = team.pets[slot]
    if guid and not (team.specialSlots and team.specialSlots[slot]) then
      local pet = journal.Cache[guid]

      if pet then
        team.speciesIDs = team.speciesIDs or {}
        team.speciesIDs[slot] = pet.speciesID
      elseif team.speciesIDs and team.speciesIDs[slot] then
        local species = team.speciesIDs[slot]
        local best

        for _, candidate in ipairs(journal.OwnedPetsBySpeciesID[species] or {}) do
          local copy = journal.Cache[candidate]

          if copy and copy.canBattle and not IsReserved(team, candidate)
              and (not best or copy.level > best.level
                or (copy.level == best.level and copy.quality > best.quality)) then
            best = copy
          end
        end

        if best and not C_PetJournal.GetPetInfoByPetID(guid) then
          team.pets[slot] = best.petGUID
          changed = true
        end
      end
    end
  end

  return changed
end

addon.EventBus:Register(addon.Events.PET_JOURNAL_UPDATED, function()
  local current = GetProfile()

  for _, profile in pairs(addon.DB.profiles) do
    for _, team in pairs(profile.teams or {}) do
      if team.pets and RestorePets(team, addon.Services.PetJournal) and profile == current then
        addon.EventBus:Fire(addon.Events.TEAM_UPDATED, team)
      end
    end
  end
end)

-- Older saves may only have a dead GUID. Let the player confirm a
-- replacement from the corresponding battle slot, never guess a species.
function TeamService:GetRepairPet(team, slot)
  local old = team.pets and team.pets[slot]

  if not old or (team.specialSlots and team.specialSlots[slot])
      or C_PetJournal.GetPetInfoByPetID(old) then
    return
  end

  local guid = addon.Services.BattleSlot:GetSlot(slot)

  if not guid or IsReserved(team, guid) then
    return
  end

  local pet = addon.Services.PetJournal:GetPet(guid)

  if not pet or not pet.canBattle then
    return
  end

  local species = team.speciesIDs and team.speciesIDs[slot]

  if species and species ~= pet.speciesID then
    return
  end

  local saved = team.abilities and team.abilities[slot]
  if saved then
    local ids = C_PetJournal.GetPetAbilityList(pet.speciesID)

    if not ids then
      return
    end

    for i = 1, 3 do
      if saved[i] and saved[i] ~= 0
          and saved[i] ~= ids[i]
          and saved[i] ~= ids[i + 3] then
        return
      end
    end
  end

  return pet
end

function TeamService:SetPet(teamID, slot, petGUID)
  local team = self:Get(teamID)

  if not team then
    return false
  end

  if slot < 1 or slot > 3 then
    return false
  end

  team.pets[slot] = petGUID

  RememberSpecies(team, slot)

  team.modified = time()

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    team
  )

  return true
end

function TeamService:GetPets(teamID)
  local team = self:Get(teamID)

  if not team then
    return {}
  end

  return team.pets
end

function TeamService:AddPet(teamID, slot, petGUID)
  local team = self:Get(teamID)

  if not team then
    return false
  end

  if slot < 1 or slot > 3 then
    return false
  end

  if not addon.Services.PetJournal:GetPet(
        petGUID
      ) then
    return false
  end

  team.pets[slot] = petGUID

  RememberSpecies(team, slot)

  team.modified = time()

  addon.EventBus:Fire(
    addon.Events.PET_ADDED_TO_TEAM,
    team,
    slot,
    petGUID
  )

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    team
  )

  return true
end

function TeamService:Delete(teamID)
  local teams = self:GetTeams()
  local team = teams[teamID]

  if not team then
    return false
  end

  local wasSelected = self:GetSelectedID() == teamID
  teams[teamID] = nil

  local loaded = self.LoadedTeam

  local wasLoaded = loaded ~= nil
      and loaded.profileName == addon.Profiles:GetCurrentProfileName()
      and loaded.teamID == teamID
  if wasLoaded then
    self.LoadedTeam = nil
  end

  local profile = addon.Profiles:GetCurrentProfile()

  local wasActive = profile.activeTeam == teamID
  if wasActive then
    profile.activeTeam = nil
  end

  if wasSelected then
    self:SelectForUI(nil)
  end

  addon.EventBus:Fire(
    addon.Events.TEAM_DELETED,
    team,
    wasLoaded or wasActive
  )

  return true
end

function TeamService:CreateFromBattleSlots(name, folderID, pendingSpecialSlots)
  name = addon.Utils:Trim(name or "")

  if name == "" then
    return nil, L["TEAM_NAME_ERROR"]
  end

  if folderID and not addon.Services.Folder:Get(folderID) then
    return nil, L["FOLDER_NOT_FOUND"]
  end

  pendingSpecialSlots = type(pendingSpecialSlots) == "table"
      and pendingSpecialSlots or {}

  local loadout =
      addon.Services.BattleSlot:GetCurrentLoadout()

  local hasSlot = false

  for slot = 1, 3 do
    local pending = pendingSpecialSlots[slot]

    if loadout.pets[slot] or type(pending) == "table" then
      hasSlot = true
      break
    end
  end

  if not hasSlot then
    return nil, L["EMPTY_PET_SLOTS"]
  end

  local team = self:Create(name)

  if not team then
    return nil, L["UNABLE_TEAM_CREATE"]
  end

  team.pets = {}
  team.abilities = {}
  team.breeds = {}
  team.specialSlots = {}

  for slot = 1, 3 do
    local pending = pendingSpecialSlots[slot]

    ------------------------------------------------
    -- Special slot
    ------------------------------------------------
    if type(pending) == "table" then
      team.specialSlots[slot] = {
        type = pending.type,
        petType = pending.petType,
        rawPetTag = pending.rawPetTag,
        level = pending.level,
        rarity = pending.rarity,
        minimumLevel = pending.minimumLevel,
        maximumLevel = pending.maximumLevel,
        minimumHealth = pending.minimumHealth,
      }

      ------------------------------------------------
      -- Normal current pet
      ------------------------------------------------
    else
      team.pets[slot] = loadout.pets[slot]

      local abilities = loadout.abilities[slot]

      if abilities then
        team.abilities[slot] = {
          [1] = abilities[1],
          [2] = abilities[2],
          [3] = abilities[3],
        }
      end
    end
  end

  team.preferences =
      self:GetPreferencesFromSpecialSlots(team.specialSlots)

  team.targetNPCIDs = {}

  local targetNPCIDs =
      addon.Services.TeamSetup:GetTargetNPCIDs()

  for _, npcID in ipairs(targetNPCIDs) do
    team.targetNPCIDs[#team.targetNPCIDs + 1] = npcID
  end

  team.folderID = folderID

  RememberTeamSpecies(team)

  team.modified = time()

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    team
  )

  return team
end

function TeamService:Load(teamID)
  local team = self:Get(teamID)

  if not team then
    return false, L["NO_TEAM_FOUND"]
  end

  local profile = GetProfile()
  local preserveCurrentDuplicates = profile.activeTeam == teamID

  local rescanned = false
  for slot = 1, 3 do
    local guid = team.pets[slot]
    if guid and not (team.specialSlots and team.specialSlots[slot])
        and not C_PetJournal.GetPetInfoByPetID(guid) then
      if not rescanned then
        addon.Services.PetJournal:Scan()
        rescanned = true
      end

      if not C_PetJournal.GetPetInfoByPetID(team.pets[slot]) then
        return false, string.format(L["MISSING_TEAM_SLOT"], slot)
      end
    end
  end

  local success, errorMessage =
      addon.Services.BattleSlot:LoadPets(
        team.pets,
        team.abilities,
        team.specialSlots,
        preserveCurrentDuplicates
      )

  if not success then
    return false, errorMessage
  end

  addon.Services.TeamSetup:SetSlots(team.specialSlots)
  addon.Services.TeamSetup:SetTargetNPCIDs(team.targetNPCIDs)

  self:SetActive(team.id)

  self.LoadedTeam = {
    profileName = addon.Profiles:GetCurrentProfileName(),
    teamID = team.id,
  }

  addon.EventBus:Fire(
    addon.Events.TEAM_LOADED,
    team
  )

  return true
end

function TeamService:Rename(teamID, name)
  local team = self:Get(teamID)

  if not team then
    return nil, L["NO_TEAM_FOUND"]
  end

  name = addon.Utils:Trim(name or "")

  if name == "" then
    return nil, L["TEAM_NAME_ERROR"]
  end

  team.name = name
  team.modified = time()

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    team
  )

  return team
end

function TeamService:SetNotes(teamID, notes)
  local team = self:Get(teamID)

  if not team then
    return nil, L["NO_TEAM_FOUND"]
  end

  notes = tostring(notes or "")

  team.notes = notes
  team.modified = time()

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    team
  )

  return team
end

function TeamService:SetScript(teamID, script)
  local team = self:Get(teamID)

  if not team then
    return nil, L["NO_TEAM_FOUND"]
  end

  team.script = addon.Utils:Trim(script or "")
  team.modified = time()

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    team
  )

  return team
end

function TeamService:ReplacePetsFromBattleSlots(teamID, pendingSpecialSlots)
  local team = self:Get(teamID)

  if not team then
    return nil, L["NO_TEAM_FOUND"]
  end

  pendingSpecialSlots = type(pendingSpecialSlots) == "table"
      and pendingSpecialSlots or {}

  local loadout =
      addon.Services.BattleSlot:GetCurrentLoadout()

  local newPets = {}
  local newAbilities = {}
  local newBreeds = {}
  local newSpecialSlots = {}

  local hasSlot = false

  for slot = 1, 3 do
    local pending = pendingSpecialSlots[slot]

    ------------------------------------------------
    -- Explicit special slot
    ------------------------------------------------
    if type(pending) == "table" then
      newSpecialSlots[slot] = {
        type = pending.type,
        petType = pending.petType,
        rawPetTag = pending.rawPetTag,
        level = pending.level,
        rarity = pending.rarity,
        minimumLevel = pending.minimumLevel,
        maximumLevel = pending.maximumLevel,
        minimumHealth = pending.minimumHealth,
      }

      hasSlot = true

      ------------------------------------------------
      -- Normal current pet
      ------------------------------------------------
    else
      local petGUID = loadout.pets[slot]

      if petGUID then
        newPets[slot] = petGUID

        hasSlot = true

        local abilities = loadout.abilities[slot]

        if abilities then
          newAbilities[slot] = {
            [1] = abilities[1],
            [2] = abilities[2],
            [3] = abilities[3],
          }
        end
      end
    end
  end

  if not hasSlot then
    return nil, L["EMPTY_PET_SLOTS"]
  end

  team.pets = newPets

  RememberTeamSpecies(team)

  team.abilities = newAbilities
  team.breeds = newBreeds
  team.specialSlots = newSpecialSlots
  team.preferences =
      self:GetPreferencesFromSpecialSlots(newSpecialSlots)

  team.targetNPCIDs = {}

  local targetNPCIDs =
      addon.Services.TeamSetup:GetTargetNPCIDs()

  for _, npcID in ipairs(targetNPCIDs) do
    team.targetNPCIDs[#team.targetNPCIDs + 1] = npcID
  end

  team.modified = time()

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    team
  )

  return team
end

function TeamService:Edit(teamID, name, replacePets)
  local team, errorMessage = self:Rename(teamID, name)

  if not team then
    return nil, errorMessage
  end

  if replacePets then
    local setupSlots = addon.Services.TeamSetup:GetSlots()

    team, errorMessage = self:ReplacePetsFromBattleSlots(
      teamID, setupSlots
    )

    if not team then
      return nil, errorMessage
    end
  end

  return team
end

function TeamService:NormalizeFolderOrder(folderID)
  local teams = self:GetTeamsInFolder(folderID)

  for index, team in ipairs(teams) do
    team.order = index
  end
end

function TeamService:MoveToFolder(teamID, folderID)
  local team = self:Get(teamID)

  if not team then
    return nil, L["NO_TEAM_FOUND"]
  end

  if folderID and not addon.Services.Folder:Get(folderID) then
    return nil, L["FOLDER_NOT_FOUND"]
  end

  if team.folderID == folderID then
    return team
  end

  local oldFolderID = team.folderID

  local destination = self:GetTeamsInFolder(folderID)

  team.folderID = folderID
  team.order = #destination + 1
  team.modified = time()

  self:NormalizeFolderOrder(oldFolderID)

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    team
  )

  return team
end

function TeamService:GetTeamsInFolder(folderID)
  local result = {}

  for _, team in pairs(self:GetTeams()) do
    if team.folderID == folderID then
      table.insert(result, team)
    end
  end

  table.sort(result, function(left, right)
    local leftOrder = GetFolderOrderValue(left)
    local rightOrder = GetFolderOrderValue(right)

    if leftOrder ~= rightOrder then
      return leftOrder < rightOrder
    end

    return string.lower(left.name or "")
        < string.lower(right.name or "")
  end)

  return result
end

function TeamService:GetVisibleTeams(folderKey)
  folderKey =
      folderKey or addon.Services.Folder.ALL

  local result = {}

  for _, team in pairs(self:GetTeams()) do
    local matchesFolder = false

    if folderKey
        == addon.Services.Folder.ALL then
      matchesFolder = true
    elseif folderKey
        == addon.Services.Folder.FAVORITES then
      matchesFolder = team.favorite == true
    elseif folderKey
        == addon.Services.Folder.UNSORTED then
      matchesFolder = team.folderID == nil
    else
      matchesFolder = team.folderID == folderKey
    end

    local matchesSearch =
        addon.Services.Search:MatchesTeam(team)

    if matchesFolder and matchesSearch then
      table.insert(result, team)
    end
  end

  SortTeams(
    result,
    self:GetSortMode()
  )

  return result
end

function TeamService:SelectForUI(teamID)
  if teamID == nil then
    addon.Settings:Set("selectedTeamID", nil)

    addon.EventBus:Fire(
      addon.Events.TEAM_SELECTED,
      nil,
      nil
    )

    return nil
  end

  local team = self:Get(teamID)

  if not team then
    return nil
  end

  addon.Settings:Set("selectedTeamID", teamID)

  addon.EventBus:Fire(
    addon.Events.TEAM_SELECTED,
    team,
    nil
  )

  return team
end

function TeamService:GetSelectedID()
  local teamID = addon.Settings:Get("selectedTeamID")

  if teamID and self:Get(teamID) then
    return teamID
  end

  return nil
end

function TeamService:GetSelected()
  local teamID = self:GetSelectedID()

  if not teamID then
    return nil
  end

  return self:Get(teamID)
end

function TeamService:SetSortMode(sortMode)
  local validModes = {
    manual = true,
    name = true,
    modified = true,
    favorites = true,
  }

  if not validModes[sortMode] then
    return false
  end

  addon.Settings:Set("teamSortMode", sortMode)

  addon.EventBus:Fire(
    addon.Events.TEAM_SORT_CHANGED,
    sortMode
  )

  return true
end

function TeamService:GetSortMode()
  return addon.Settings:Get("teamSortMode") or "name"
end

function TeamService:SetFavorite(teamID, favorite)
  local team = self:Get(teamID)

  if not team then
    return nil, L["NO_TEAM_FOUND"]
  end

  favorite = favorite == true

  if team.favorite == favorite then
    return team
  end

  team.favorite = favorite
  team.modified = time()

  addon.EventBus:Fire(
    addon.Events.TEAM_FAVORITE_CHANGED,
    team,
    favorite
  )

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    team
  )

  return team
end

function TeamService:ToggleFavorite(teamID)
  local team = self:Get(teamID)

  if not team then
    return nil, L["NO_TEAM_FOUND"]
  end

  return self:SetFavorite(
    teamID,
    not team.favorite
  )
end

function TeamService:AddTag(teamID, tagID)
  local team = self:Get(teamID)

  if not team then
    return nil, L["NO_TEAM_FOUND"]
  end

  tagID = tonumber(tagID)
  if not addon.Services.PetTag:GetDefinition(tagID) then
    return nil, L["TAG_NOT_FOUND"]
  end

  team.tags = team.tags or {}

  if team.tags[tagID] then
    return team
  end

  team.tags[tagID] = true
  team.modified = time()

  addon.EventBus:Fire(
    addon.Events.TEAM_TAGS_CHANGED,
    team
  )

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    team
  )

  return team
end

function TeamService:RemoveTag(teamID, tagID)
  local team = self:Get(teamID)

  if not team then
    return nil, L["NO_TEAM_FOUND"]
  end

  tagID = tonumber(tagID)
  team.tags = team.tags or {}

  if not team.tags[tagID] then
    return team
  end

  team.tags[tagID] = nil
  team.modified = time()

  addon.EventBus:Fire(
    addon.Events.TEAM_TAGS_CHANGED,
    team
  )

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    team
  )

  return team
end

function TeamService:ToggleTag(teamID, tagID)
  local team = self:Get(teamID)

  if not team then
    return nil, L["NO_TEAM_FOUND"]
  end

  tagID = tonumber(tagID)
  team.tags = team.tags or {}

  if team.tags[tagID] then
    return self:RemoveTag(teamID, tagID)
  end

  return self:AddTag(teamID, tagID)
end

function TeamService:HasTag(team, tagID)
  return team ~= nil
      and team.tags ~= nil
      and team.tags[tonumber(tagID)] == true
end

function TeamService:BuildFromImport(importData, resolvedPetsBySpeciesID)
  if type(importData) ~= "table" then
    return nil, L["INVALID_IMPORT_DATA"], {}
  end

  local team = {
    name = addon.Utils:Trim(importData.name or ""),
    pets = {},
    abilities = {},
    breeds = {},
    specialSlots = {},
    preferences = {},
    folderID = importData.folderID,
    favorite = importData.favorite == true,
    notes = importData.notes or "",
    script = importData.script or "",
    targetNPCIDs = importData.npcIDs or {},
    importSource = importData.format or "unknown",
  }

  if type(importData.preferences) == "table" then
    team.preferences = {
      minHP = importData.preferences.minHP,
      allowMM = importData.preferences.allowMM,
      expectedDD = importData.preferences.expectedDD,
      maxHP = importData.preferences.maxHP,
      minXP = importData.preferences.minXP,
      maxXP = importData.preferences.maxXP,
    }
  end

  if team.name == "" then
    team.name = L["IMPORTED_TEAM"]
  end

  local missingSpecies = {}
  local usedPetGUIDs = {}

  for slot = 1, 3 do
    local slotData = importData.slots and importData.slots[slot]

    if slotData then
      if slotData.special then
        local minimumLevel = slotData.minimumLevel
        local maximumLevel = slotData.maximumLevel
        local minimumHealth = slotData.minimumHealth

        --------------------------------------------------
        -- Rematch leveling preferences apply to
        -- Levelling Slots.
        --------------------------------------------------
        if slotData.type == "leveling"
            and type(team.preferences) == "table" then
          minimumLevel = minimumLevel or team.preferences.minXP
          maximumLevel = maximumLevel or team.preferences.maxXP
          minimumHealth = minimumHealth or team.preferences.minHP
        end

        team.specialSlots[slot] = {
          type = slotData.type,
          petType = slotData.petType,
          level = slotData.level,
          rarity = slotData.rarity,
          minimumLevel = minimumLevel,
          maximumLevel = maximumLevel,
          minimumHealth = minimumHealth,
          rawPetTag = slotData.rawPetTag,
        }
      elseif slotData.speciesID then
        local speciesID = tonumber(slotData.speciesID)

        if speciesID then
          local petGUID =
              addon.Services.PetJournal:FindOwnedPetForImport(
                speciesID,
                slotData.breedID,
                usedPetGUIDs
              )

          if petGUID then
            team.pets[slot] = petGUID
            usedPetGUIDs[petGUID] = true
          else
            missingSpecies[#missingSpecies + 1] = speciesID
          end
        end

        team.abilities[slot] = slotData.abilities or {}
        team.breeds[slot] = slotData.breedID or 0
      end
    end
  end

  return team, nil, missingSpecies
end

function TeamService:CreateFromImport(importData, options)
  options = options or {}

  local importedTeam, errorMessage, missingSpecies =
      self:BuildFromImport(importData, options.resolvedPetsBySpeciesID)

  if not importedTeam then
    return nil, errorMessage, missingSpecies
  end

  local conflictMode = options.conflictMode or "replace"

  local team =
      self:FindByName(
        importedTeam.name,
        importedTeam.folderID
      )

  if team then
    if conflictMode == "skip" then
      return nil, L["TEAM_EXISTS"], missingSpecies
    elseif conflictMode == "keep" then
      local uniqueName =
          self:GetUniqueName(
            importedTeam.name,
            importedTeam.folderID
          )

      team = self:Create(uniqueName)

      if not team then
        return nil, L["UNABLE_TEAM_CREATE"], missingSpecies
      end
    elseif conflictMode == "replace" then
      -- Gebruik het bestaande team.
    else
      return nil, L["UNKNOWN_CONFLICT"], missingSpecies
    end
  else
    team = self:Create(importedTeam.name)

    if not team then
      return nil, L["UNABLE_TEAM_CREATE"], missingSpecies
    end
  end

  team.pets = importedTeam.pets

  RememberTeamSpecies(team)

  team.abilities = importedTeam.abilities
  team.breeds = importedTeam.breeds
  team.specialSlots = importedTeam.specialSlots
  team.preferences = importedTeam.preferences
  team.targetNPCIDs = importedTeam.targetNPCIDs
  team.folderID = importedTeam.folderID
  team.favorite = importedTeam.favorite
  team.notes = importedTeam.notes
  team.script = importedTeam.script
  team.importSource = importedTeam.importSource
  team.modified = time()

  addon.EventBus:Fire(addon.Events.TEAM_UPDATED, team)
  addon.EventBus:Fire(addon.Events.TEAM_IMPORTED, team, missingSpecies)

  return team, nil, missingSpecies
end

function TeamService:OverrideFromImport(teamID, importData)
  local existingTeam = self:Get(teamID)

  if not existingTeam then
    return nil, L["NO_TEAM_SELECTED"], {}
  end

  local importedTeam, errorMessage, missingSpecies =
      self:BuildFromImport(importData)

  if not importedTeam then
    return nil, errorMessage, missingSpecies
  end

  existingTeam.name = importedTeam.name
  existingTeam.pets = importedTeam.pets

  RememberTeamSpecies(existingTeam)

  existingTeam.abilities = importedTeam.abilities
  existingTeam.breeds = importedTeam.breeds
  existingTeam.specialSlots = importedTeam.specialSlots
  existingTeam.preferences = importedTeam.preferences
  existingTeam.targetNPCIDs = importedTeam.targetNPCIDs
  existingTeam.folderID = importedTeam.folderID
  existingTeam.favorite = importedTeam.favorite
  existingTeam.notes = importedTeam.notes
  existingTeam.script = importedTeam.script
  existingTeam.importSource = importedTeam.importSource
  existingTeam.modified = time()

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    existingTeam
  )

  addon.EventBus:Fire(
    addon.Events.TEAM_IMPORTED,
    existingTeam,
    missingSpecies
  )

  return existingTeam, nil, missingSpecies
end

function TeamService:LoadFromImport(importData)
  local importedTeam, errorMessage, missingSpecies =
      self:BuildFromImport(importData)

  if not importedTeam then
    return false, errorMessage, missingSpecies
  end

  local success, loadError =
      addon.Services.BattleSlot:LoadPets(
        importedTeam.pets,
        importedTeam.abilities,
        importedTeam.specialSlots
      )

  if not success then
    return false, loadError, missingSpecies
  end

  self.LoadedTeam = nil

  self:ClearActive()

  -- GetCurrentTeam also falls back to the selected saved team.
  self:SelectForUI(nil)

  addon.Services.TeamSetup:SetSlots(importedTeam.specialSlots)
  addon.Services.TeamSetup:SetTargetNPCIDs(importedTeam.targetNPCIDs)

  addon.EventBus:Fire(
    addon.Events.TEAM_LOADED,
    importedTeam
  )

  return true, nil, missingSpecies
end

function TeamService:FindByName(name, folderID)
  local normalizedName =
      string.lower(addon.Utils:Trim(name or ""))

  for _, team in pairs(self:GetTeams()) do
    local teamName =
        string.lower(addon.Utils:Trim(team.name or ""))

    local sameFolder = team.folderID == folderID

    if teamName == normalizedName and sameFolder then
      return team
    end
  end

  return nil
end

function TeamService:GetUniqueName(name, folderID)
  if not self:FindByName(name, folderID) then
    return name
  end

  local index = 2
  local candidate

  repeat
    candidate = string.format(
      "%s (%d)",
      name,
      index
    )

    index = index + 1
  until not self:FindByName(
      candidate,
      folderID
    )

  return candidate
end

function TeamService:SetSelected(id)
  if addon.Settings:Get("selectedTeamID") ~= id then
    addon.Settings:Set("selectedTeamID", id)
  end

  local team = self:Get(id)

  addon.EventBus:Fire(
    addon.Events.TEAM_SELECTED,
    team
  )
end

function TeamService:IsPetInAnyTeam(petGUID)
  if type(petGUID) ~= "string"
      or petGUID == "" then
    return false
  end

  for _, team in pairs(
    self:GetTeams()
  ) do
    if type(team) == "table"
        and type(team.pets) == "table" then
      for slot = 1, 3 do
        if team.pets[slot] == petGUID then
          return true
        end
      end
    end
  end

  return false
end

function TeamService:GetIndex(teamID)
  local team = self:Get(teamID)

  if not team then
    return nil
  end

  local teams = self:GetTeamsInFolder(team.folderID)

  for index, currentTeam in ipairs(teams) do
    if currentTeam.id == teamID then
      return index
    end
  end

  return nil
end

function TeamService:Move(teamID, newIndex)
  local team = self:Get(teamID)

  if not team then
    return false, L["NO_TEAM_FOUND"]
  end

  local teams = self:GetTeamsInFolder(team.folderID)
  local currentIndex

  for index, currentTeam in ipairs(teams) do
    if currentTeam.id == teamID then
      currentIndex = index
      break
    end
  end

  if not currentIndex then
    return false
  end

  newIndex = tonumber(newIndex)

  if not newIndex then
    return false
  end

  newIndex =
      math.max(
        1,
        math.min(
          #teams,
          math.floor(newIndex)
        )
      )

  if newIndex == currentIndex then
    return true
  end

  local movedTeam =
      table.remove(
        teams,
        currentIndex
      )

  table.insert(
    teams,
    newIndex,
    movedTeam
  )

  for index, currentTeam in ipairs(teams) do
    currentTeam.order = index
  end

  movedTeam.modified = time()

  self:SetSortMode("manual")

  addon.EventBus:Fire(
    addon.Events.TEAM_UPDATED,
    movedTeam
  )

  return true
end

function TeamService:MoveUp(teamID)
  local index = self:GetIndex(teamID)

  if not index or index <= 1 then
    return false
  end

  return self:Move(teamID, index - 1)
end

function TeamService:MoveDown(teamID)
  local team = self:Get(teamID)

  if not team then
    return false
  end

  local teams = self:GetTeamsInFolder(team.folderID)
  local index = self:GetIndex(teamID)

  if not index or index >= #teams then
    return false
  end

  return self:Move(
    teamID,
    index + 1
  )
end

function TeamService:ClearActive()
  local profile = GetProfile()

  if not profile then
    return false
  end

  profile.activeTeam = nil

  return true
end

addon.Services.Team = TeamService
