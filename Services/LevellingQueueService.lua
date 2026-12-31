local _, addon = ...

local L = addon.L
local LevellingQueueService = {}
LevellingQueueService.Initialized = false

local MAX_PET_LEVEL = 25

--------------------------------------------------
-- Profile
--------------------------------------------------
local function GetProfile()
  return addon.Profiles:GetCurrentProfile()
end

local function EnsureData()
  local profile = GetProfile()

  if not profile then
    return nil
  end

  profile.levellingQueue = profile.levellingQueue or {}
  profile.levellingQueue.pets = profile.levellingQueue.pets or {}
  profile.levellingQueue.knownPets = profile.levellingQueue.knownPets or {}

  if profile.levellingQueue.initialized == nil then
    profile.levellingQueue.initialized = false
  end

  return profile.levellingQueue
end

--------------------------------------------------
-- Pet information
--------------------------------------------------
local function GetPetInfo(petGUID)
  if type(petGUID) ~= "string"
      or petGUID == "" then
    return nil
  end

  local petService = addon.Services.PetJournal

  if not petService then
    return nil
  end

  local pet = petService:GetPet(petGUID)

  if not pet then
    return nil
  end

  return pet
end

local function IsWrapped(petGUID)
  return C_PetJournal.PetNeedsFanfare and C_PetJournal.PetNeedsFanfare(petGUID)
end

local function CanBeLevelled(pet)
  if type(pet) ~= "table" then
    return false
  end

  if pet.canBattle ~= true then
    return false
  end

  local level = tonumber(pet.level)

  if not level then
    return false
  end

  return level < MAX_PET_LEVEL
end

--------------------------------------------------
-- Events
--------------------------------------------------
local function FireChanged()
  addon.EventBus:Fire(
    addon.Events.LEVELLING_QUEUE_CHANGED
  )
end

--------------------------------------------------
-- Get queue
--------------------------------------------------
function LevellingQueueService:GetAll()
  local data = EnsureData()

  if not data then
    return {}
  end

  return data.pets
end

function LevellingQueueService:GetCount()
  return #self:GetAll()
end

-- A journal refresh can temporarily omit pets. Confirm missing GUIDs
-- against a second ownership snapshot and a direct lookup before removal.
function LevellingQueueService:CheckMissingPets(cache)
  local queue = self:GetAll()

  if #queue == 0 or type(cache) ~= "table" or not next(cache)
      or not C_PetJournal.IsJournalUnlocked() then
    self.PendingOwnershipCheck = nil

    return
  end

  local pending = self.PendingOwnershipCheck
  local missing

  for _, guid in ipairs(queue) do
    if not cache[guid] and not C_PetJournal.GetPetInfoByPetID(guid) then
      missing = missing or {}
      missing[guid] = true
    elseif pending then
      pending[guid] = nil
    end
  end

  if not missing then
    self.PendingOwnershipCheck = nil
    return
  end

  if pending then
    for guid in pairs(missing) do
      if not pending[guid] then
        pending = nil
        break
      end
    end

    if pending then
      return
    end
  end

  self.PendingOwnershipCheck = missing
  C_Timer.After(2, function()
    if self.PendingOwnershipCheck ~= missing then
      return
    end

    self.PendingOwnershipCheck = nil

    if self:GetAll() ~= queue or not C_PetJournal.IsJournalUnlocked() then
      return
    end

    local owned = C_PetJournal.GetOwnedPetIDs()

    if type(owned) ~= "table" or #owned == 0 then
      return
    end

    for _, guid in ipairs(owned) do
      missing[guid] = nil
    end

    local changed = false

    for index = #queue, 1, -1 do
      local guid = queue[index]

      if missing[guid] and not C_PetJournal.GetPetInfoByPetID(guid) then
        table.remove(queue, index)
        addon.EventBus:Fire(addon.Events.LEVELLING_QUEUE_PET_REMOVED, guid, index)
        changed = true
      end
    end

    if changed then
      FireChanged()
    end
  end)
end

function LevellingQueueService:RemoveCompletedPets(cache)
  local queue = self:GetAll()
  local changed = false
  local autoLoad = addon.Settings:Get("levellingQueueAutoLoadNext") == true
  local completed

  for index = #queue, 1, -1 do
    local petGUID = queue[index]
    local pet = cache and cache[petGUID] or GetPetInfo(petGUID)
    local level = pet and tonumber(pet.level)

    if level and level >= MAX_PET_LEVEL then
      table.remove(queue, index)

      if autoLoad then
        completed = completed or {}
        completed[petGUID] = true
      end

      addon.EventBus:Fire(
        addon.Events.LEVELLING_QUEUE_PET_REMOVED,
        petGUID,
        index
      )

      changed = true
    end
  end

  local battleSlot = addon.Services.BattleSlot
  if changed then
    if completed and battleSlot then
      battleSlot:QueueCompletedLevellingSlots(completed)
    end

    FireChanged()
  end

  -- Also retry a previously deferred replacement after a journal update.
  if battleSlot then
    battleSlot:ScheduleLevellingReplacement()
  end

  return changed
end

--------------------------------------------------
-- Find
--------------------------------------------------
function LevellingQueueService:GetIndex(petGUID)
  if not petGUID then
    return nil
  end

  for index, queuedGUID in ipairs(self:GetAll()) do
    if queuedGUID == petGUID then
      return index
    end
  end

  return nil
end

function LevellingQueueService:Contains(petGUID)
  return self:GetIndex(petGUID) ~= nil
end

--------------------------------------------------
-- Validation
--------------------------------------------------
function LevellingQueueService:CanAdd(petGUID)
  if not petGUID then
    return false, L["NO_PET_PROVIDED"]
  end

  if self:Contains(petGUID) then
    return false, L["PET_ALREADY_THERE"]
  end

  local pet = GetPetInfo(petGUID)

  if not pet then
    return false, L["NO_PET_FOUND"]
  end

  if pet.canBattle ~= true then
    return false, L["PET_CANNOT_BATTLE"]
  end

  local level = tonumber(pet.level)

  if not level then
    return false, L["LEVEL_PET_ERROR"]
  end

  if level >= MAX_PET_LEVEL then
    return false, L["ONLY_BELOW_25"]
  end

  return true
end

--------------------------------------------------
-- Add
--------------------------------------------------
function LevellingQueueService:Add(petGUID, targetIndex)
  local allowed, errorMessage = self:CanAdd(petGUID)

  if not allowed then
    return false, errorMessage
  end

  local queue = self:GetAll()

  targetIndex = tonumber(targetIndex) or (#queue + 1)
  targetIndex = math.floor(targetIndex)
  targetIndex = math.max(1, math.min(#queue + 1, targetIndex))

  table.insert(queue, targetIndex, petGUID)

  addon.EventBus:Fire(
    addon.Events.LEVELLING_QUEUE_PET_ADDED,
    petGUID,
    targetIndex
  )

  FireChanged()

  return true
end

--------------------------------------------------
-- Remove
--------------------------------------------------
function LevellingQueueService:Remove(petGUID)
  local index = self:GetIndex(petGUID)

  if not index then
    return false
  end

  local queue = self:GetAll()

  table.remove(queue, index)

  addon.EventBus:Fire(
    addon.Events.LEVELLING_QUEUE_PET_REMOVED,
    petGUID,
    index
  )

  FireChanged()

  return true
end

--------------------------------------------------
-- Clear
--------------------------------------------------
function LevellingQueueService:Clear()
  local data = EnsureData()

  if not data then
    return 0
  end

  local queue = data.pets
  local removed = #queue

  if removed == 0 then
    return 0
  end

  --------------------------------------------------
  -- Report the pets from the back, so every index
  -- is still valid while the queue drains.
  --------------------------------------------------
  for index = removed, 1, -1 do
    local petGUID = queue[index]

    queue[index] = nil

    addon.EventBus:Fire(
      addon.Events.LEVELLING_QUEUE_PET_REMOVED,
      petGUID,
      index
    )
  end

  FireChanged()

  return removed
end

--------------------------------------------------
-- Move
--------------------------------------------------
function LevellingQueueService:Move(petGUID, targetIndex)
  local queue = self:GetAll()
  local currentIndex = self:GetIndex(petGUID)

  if not currentIndex then
    return false
  end

  targetIndex = tonumber(targetIndex)

  if not targetIndex then
    return false
  end

  targetIndex = math.floor(targetIndex)
  targetIndex =
      math.max(1, math.min(#queue, targetIndex))

  if currentIndex == targetIndex then
    return true
  end

  table.remove(queue, currentIndex)
  table.insert(queue, targetIndex, petGUID)

  addon.EventBus:Fire(
    addon.Events.LEVELLING_QUEUE_ORDER_CHANGED,
    petGUID,
    currentIndex,
    targetIndex
  )

  FireChanged()

  return true
end

function LevellingQueueService:MoveUp(petGUID)
  local index = self:GetIndex(petGUID)

  if not index or index <= 1 then
    return false
  end

  return self:Move(petGUID, index - 1)
end

function LevellingQueueService:MoveDown(petGUID)
  local queue = self:GetAll()
  local index = self:GetIndex(petGUID)

  if not index or index >= #queue then
    return false
  end

  return self:Move(petGUID, index + 1)
end

--------------------------------------------------
-- Sort
--------------------------------------------------
function LevellingQueueService:Sort(sortMode)
  local queue = self:GetAll()

  if #queue < 2 then
    return false
  end

  sortMode = sortMode or "levelHigh"

  --------------------------------------------------
  -- Cache pet information before sorting.
  --
  -- table.sort can call the comparator many times,
  -- so don't repeatedly query the Pet Journal.
  --------------------------------------------------
  local pets = {}
  local originalIndex = {}

  for index, petGUID in ipairs(queue) do
    pets[petGUID] = GetPetInfo(petGUID)
    originalIndex[petGUID] = index
  end

  local function GetValue(petGUID, field)
    local pet = pets[petGUID]

    if not pet then
      return 0
    end

    return tonumber(pet[field]) or 0
  end

  table.sort(
    queue,
    function(leftGUID, rightGUID)
      local leftValue
      local rightValue

      ------------------------------------------------
      -- Level
      ------------------------------------------------
      if sortMode == "levelHigh" then
        leftValue = GetValue(leftGUID, "level")
        rightValue = GetValue(rightGUID, "level")

        if leftValue ~= rightValue then
          return leftValue > rightValue
        end
      elseif sortMode == "levelLow" then
        leftValue = GetValue(leftGUID, "level")
        rightValue = GetValue(rightGUID, "level")

        if leftValue ~= rightValue then
          return leftValue < rightValue
        end

        ------------------------------------------------
        -- Rarity
        ------------------------------------------------
      elseif sortMode == "rarityHigh" then
        leftValue = GetValue(leftGUID, "quality")
        rightValue = GetValue(rightGUID, "quality")

        if leftValue ~= rightValue then
          return leftValue > rightValue
        end
      elseif sortMode == "rarityLow" then
        leftValue = GetValue(leftGUID, "quality")
        rightValue = GetValue(rightGUID, "quality")

        if leftValue ~= rightValue then
          return leftValue < rightValue
        end

        ------------------------------------------------
        -- Pet type
        ------------------------------------------------
      elseif sortMode == "petType" then
        leftValue = GetValue(leftGUID, "petType")
        rightValue = GetValue(rightGUID, "petType")

        if leftValue ~= rightValue then
          return leftValue < rightValue
        end
      end

      ------------------------------------------------
      -- Keep the existing relative order whenever
      -- the selected sort value is equal.
      ------------------------------------------------
      return (originalIndex[leftGUID] or 0) < (originalIndex[rightGUID] or 0)
    end
  )

  FireChanged()

  return true
end

--------------------------------------------------
-- Fill
--------------------------------------------------
local function GetLevellingProgress(pet)
  local level = tonumber(pet.level) or 0
  local xp = tonumber(pet.xp) or 0
  local maxXP = tonumber(pet.maxXP) or 0

  local fraction = 0

  if maxXP > 0 then
    fraction = math.max(0, math.min(1, xp / maxXP))
  end

  return level + fraction
end

function LevellingQueueService:GetFillCandidates(filters)
  local petService = addon.Services.PetJournal

  if not petService then
    return {}
  end

  petService:EnsureIndex()

  local cache = petService:GetAll()

  if type(cache) ~= "table" then
    return {}
  end

  --------------------------------------------------
  -- Look the queue up once instead of scanning it
  -- again for every owned pet.
  --------------------------------------------------
  local queued = {}

  for _, queuedGUID in ipairs(self:GetAll()) do
    queued[queuedGUID] = true
  end

  local candidates = {}

  for petGUID, cachedPet in pairs(cache) do
    if type(cachedPet) == "table" and queued[petGUID] ~= true
        and CanBeLevelled(cachedPet) and not IsWrapped(petGUID) then
      --------------------------------------------------
      -- The cache has no experience, so read the
      -- full pet for the pets that qualify.
      --------------------------------------------------
      local pet = GetPetInfo(petGUID)

      if pet and CanBeLevelled(pet) then
        candidates[#candidates + 1] = {
          petGUID = petGUID,
          pet = pet,
          progress = GetLevellingProgress(pet),
          quality = tonumber(cachedPet.quality) or 0,
          name = pet.name or "",
        }
      end
    end
  end

  table.sort(
    candidates,

    function(left, right)
      if left.progress ~= right.progress then
        return left.progress > right.progress
      end

      if left.quality ~= right.quality then
        return left.quality > right.quality
      end

      if left.name ~= right.name then
        return left.name < right.name
      end

      --------------------------------------------------
      -- Keeps the order stable for identical pets.
      --------------------------------------------------
      return left.petGUID < right.petGUID
    end
  )

  return self:FilterFillCandidates(candidates, filters)
end

--------------------------------------------------
-- Filter fill candidates
--------------------------------------------------
function LevellingQueueService:FilterFillCandidates(candidates, filters)
  -- Preserve the original fill behaviour when no filters are supplied.
  if type(filters) ~= "table" then
    return candidates
  end

  local includeUnique = filters.unique == true
  local includeDuplicates = filters.duplicates == true
  local result = {}

  if not includeUnique and not includeDuplicates then
    return result
  end

  local function MatchesLevel(level)
    return (level == 1 and filters.level1 == true)
        or (level >= 2 and level <= 14 and filters.level2To14 == true)
        or (level >= 15 and level < MAX_PET_LEVEL and filters.level15To24 == true)
  end

  local represented = {}

  -- A max-level or already queued pet represents its species.
  if not (includeUnique and includeDuplicates) then
    local petService = addon.Services.PetJournal
    local cache = petService and petService:GetAll() or {}

    for _, pet in pairs(cache) do
      if type(pet) == "table" and pet.speciesID
          and (tonumber(pet.level) or 0) >= MAX_PET_LEVEL then
        represented[pet.speciesID] = true
      end
    end

    for _, petGUID in ipairs(self:GetAll()) do
      local pet = cache[petGUID]
      if pet and pet.speciesID then
        represented[pet.speciesID] = true
      end
    end
  end

  -- Candidates are already sorted by levelling progress and quality.
  -- Classify only pets within the selected level ranges.
  for _, candidate in ipairs(candidates) do
    local pet = candidate.pet
    local level = tonumber(pet.level) or 0

    if MatchesLevel(level) then
      local speciesID = pet.speciesID

      if includeUnique and includeDuplicates then
        result[#result + 1] = candidate
      elseif speciesID then
        local isUnique = not represented[speciesID]
        represented[speciesID] = true

        if (isUnique and includeUnique)
            or (not isUnique and includeDuplicates) then
          result[#result + 1] = candidate
        end
      end
    end
  end

  return result
end

function LevellingQueueService:HasFillCandidates()
  local petService = addon.Services.PetJournal

  if not petService then
    return false
  end

  local cache = petService:GetAll()

  if type(cache) ~= "table" then
    return false
  end

  local queued = {}

  for _, queuedGUID in ipairs(self:GetAll()) do
    queued[queuedGUID] = true
  end

  for petGUID, cachedPet in pairs(cache) do
    if type(cachedPet) == "table" and queued[petGUID] ~= true
        and CanBeLevelled(cachedPet) and not IsWrapped(petGUID) then
      return true
    end
  end

  return false
end

function LevellingQueueService:Fill(candidates)
  local data = EnsureData()

  if not data then
    return 0
  end

  candidates = type(candidates) == "table"
      and candidates or self:GetFillCandidates()

  if #candidates == 0 then
    return 0
  end

  local queue = data.pets
  local added = 0

  --------------------------------------------------
  -- The candidates may be a few seconds old, so
  -- check them against the queue and the cache
  -- one more time.
  --------------------------------------------------
  local queued = {}

  for _, queuedGUID in ipairs(queue) do
    queued[queuedGUID] = true
  end

  local cache = addon.Services.PetJournal
      and addon.Services.PetJournal:GetAll()

  local function IsStillEligible(candidate)
    local petGUID = candidate.petGUID

    if not petGUID or queued[petGUID] == true or IsWrapped(petGUID) then
      return false
    end

    if type(cache) == "table" then
      return CanBeLevelled(cache[petGUID])
    end

    return CanBeLevelled(candidate.pet)
  end

  for _, candidate in ipairs(candidates) do
    local petGUID = candidate.petGUID

    if IsStillEligible(candidate) then
      queued[petGUID] = true

      queue[#queue + 1] = petGUID
      added = added + 1

      addon.EventBus:Fire(
        addon.Events.LEVELLING_QUEUE_PET_ADDED,
        petGUID,
        #queue
      )
    end
  end

  if added > 0 then
    FireChanged()
  end

  return added
end

--------------------------------------------------
-- Next pet
--------------------------------------------------
function LevellingQueueService:GetNext()
  local queue = self:GetAll()
  return queue[1]
end

--------------------------------------------------
-- Get queue pets
--------------------------------------------------
function LevellingQueueService:GetPets()
  local result = {}

  for index, petGUID in ipairs(self:GetAll()) do
    local pet = GetPetInfo(petGUID)

    if pet then
      result[#result + 1] = {
        index = index,
        petGUID = petGUID,
        pet = pet,
      }
    end
  end

  return result
end

--------------------------------------------------
-- Pet Journal updated
--------------------------------------------------
-- A gift can already be in knownPets from an earlier scan or addon version.
-- Recheck this specific pet after Blizzard has finished updating the journal.
function LevellingQueueService:HandleUnwrap(petGUID)
  if not petGUID then
    return
  end

  local data = EnsureData()

  if data then
    data.knownPets[petGUID] = "wrapped"
  end
end

function LevellingQueueService:HandlePetJournalUpdated(cache)
  local data = EnsureData()

  if not data then
    return
  end

  cache = type(cache) == "table" and cache or addon.Services.PetJournal:GetAll()

  if type(cache) ~= "table" then
    return
  end

  local firstScan = data.initialized ~= true
  local autoAdd = addon.Settings:Get("levellingQueueAutoAddMode") == "enabled"

  for petGUID, pet in pairs(cache) do
    local state = data.knownPets[petGUID]

    if state ~= true then
      if IsWrapped(petGUID) then
        data.knownPets[petGUID] = "wrapped"
      else
        -- Existing pets are the baseline. Unwrapping is a new acquisition
        -- even when the gift was already present on the first scan.
        local acquired = not firstScan or state == "wrapped"
        data.knownPets[petGUID] = true

        if acquired and autoAdd and CanBeLevelled(pet) and not self:Contains(petGUID) then
          if not self:Add(petGUID) and state == "wrapped" then
            -- The live pet data may still be unavailable during the update.
            data.knownPets[petGUID] = "wrapped"
          end
        end
      end
    end
  end
  data.initialized = true
end

--------------------------------------------------
-- Initialize
--------------------------------------------------
function LevellingQueueService:Initialize()
  if self.Initialized then
    return
  end

  self.Initialized = true

  local function CancelPendingReplacement()
    local battleSlot = addon.Services.BattleSlot

    if battleSlot then
      battleSlot.PendingLevellingSlots = nil
    end
  end

  addon.EventBus:Register(addon.Events.PROFILE_CHANGED, function()
    CancelPendingReplacement()
    self.PendingOwnershipCheck = nil
    self:CheckMissingPets(addon.Services.PetJournal:GetAll())
  end)

  addon.EventBus:Register(addon.Events.SETTINGS_CHANGED, function(key, value)
    if key == "levellingQueueAutoLoadNext" and value ~= true then
      CancelPendingReplacement()
    end
  end)

  addon.EventBus:Register(
    addon.Events.PET_JOURNAL_UPDATED,
    function(cache)
      self:RemoveCompletedPets(cache)
      self:CheckMissingPets(cache)
      self:HandlePetJournalUpdated(cache)
    end
  )
end

--------------------------------------------------
-- Register
--------------------------------------------------
addon.Services.LevellingQueue = LevellingQueueService
