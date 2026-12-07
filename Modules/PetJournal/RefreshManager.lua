local _, addon = ...

addon.PetJournalModules = addon.PetJournalModules or {}

local function PerformRefresh()
  local filter = addon.PetJournalFilterExtension
  if filter then filter:RequestRefresh() end
end

-- One pending native list refresh per frame. Layout callers can flush
-- immediately to preserve the native row initialization sequence.
local pending
local function Flush()
  pending = nil
  PerformRefresh()
end

local function RefreshPetJournal()
  if pending then
    return
  end

  pending = C_Timer.NewTimer(0, Flush)
end

local function RefreshImmediately()
  if pending then
    pending:Cancel()
    pending = nil
  end
  PerformRefresh()
end

addon.PetJournalModules.RefreshManager = {
  RefreshPetJournal = RefreshPetJournal,
  RefreshImmediately = RefreshImmediately,
}
