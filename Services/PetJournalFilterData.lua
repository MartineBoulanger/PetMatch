local _, addon = ...

local Data = {}

addon.Services.PetJournalFilterData = Data

local busy = false
local sourceIndex
local rows
local revision = 0

function Data:InvalidateRows()
  rows = nil
  revision = revision + 1
end

function Data:IsBusy()
  return busy
end

-- One snapshot for the list and collection statistics. Native indices are
-- valid only until the next journal update. Keep only fields consumers use.
function Data:GetRows()
  if busy then
    return nil
  end

  if rows then
    return rows
  end

  if not self:EnsureOpen(false) then
    return nil
  end

  local result = {}
  local startRevision = revision

  for i = 1, C_PetJournal.GetNumPets() do
    local guid, species, owned, custom, level, favorite, _, name, icon, family,
    _, source, description, _, battle, tradable, _, obtainable = C_PetJournal.GetPetInfoByIndex(i)

    if not species then
      return nil
    end

    result[i] = { guid, species, owned, custom, level, favorite, name, icon, family, source, description, battle,
    tradable, obtainable, guid and C_PetJournal.PetNeedsFanfare and C_PetJournal.PetNeedsFanfare(guid) == true or false }
  end
  if revision ~= startRevision then
    return nil
  end

  -- Do not retain an empty snapshot while the journal is still loading.
  if #result > 0 then
    rows = result
  end

  return result
end

-- Native filters are only used to acquire data, never to represent UI selections.
local function OpenJournal(force)
  local api = C_PetJournal

  if force or not api.IsUsingDefaultFilters() then
    api.SetDefaultFilters()
  end

  -- Explicitly enable collection flags; default state can differ by client.
  for _, name in ipairs({ "LE_PET_JOURNAL_FILTER_COLLECTED", "LE_PET_JOURNAL_FILTER_NOT_COLLECTED" }) do
    local flag = _G[name]

    if flag ~= nil and (force or not api.IsFilterChecked(flag)) then
      api.SetFilterChecked(flag, true)
    end
  end

  for i = 1, api.GetNumPetTypes() do
    if force or not api.IsPetTypeChecked(i) then
      api.SetPetTypeFilter(i, true)
    end
  end

  for i = 1, api.GetNumPetSources() do
    if force or not api.IsPetSourceChecked(i) then
      api.SetPetSourceChecked(i, true)
    end
  end

  if force or (api.GetSearchFilter() or "") ~= "" then
    api.ClearSearchFilter()
  end
end

function Data:EnsureOpen(force)
  if busy then
    return false
  end

  if force then
    self:InvalidateRows()
  end

  busy = true

  local ok, err = pcall(OpenJournal, force)

  busy = false

  if not ok then
    addon.Logger:Warn(tostring(err))
  end

  return ok
end

function Data:InvalidateSources()
  self:InvalidateRows()
  sourceIndex = nil
end

function Data:GetSources()
  if sourceIndex then
    return sourceIndex
  end

  if busy then
    return nil
  end

  busy = true

  local result = {}

  local ok, err = pcall(function()
    OpenJournal(false)

    for source = 1, C_PetJournal.GetNumPetSources() do
      C_PetJournal.SetAllPetSourcesChecked(false)
      C_PetJournal.SetPetSourceChecked(source, true)

      local species = {}
      result[source] = species

      for i = 1, C_PetJournal.GetNumPets() do
        local _, id = C_PetJournal.GetPetInfoByIndex(i)

        if id then
          species[id] = true
        end
      end
    end
  end)

  local restored, restoreErr = pcall(OpenJournal, true)

  busy = false

  if not ok or not restored then
    addon.Logger:Warn(tostring(err or restoreErr))
    return nil
  end

  self:InvalidateRows() -- native indices may have changed during source scans

  sourceIndex = result

  return sourceIndex
end
