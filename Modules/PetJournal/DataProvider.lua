local _, addon = ...

addon.PetJournalModules = addon.PetJournalModules or {}

local ItemPool = {}

local function AcquireItem()
  local item = table.remove(ItemPool)

  if not item then
    item = {}
  end

  return item
end

local function ReleaseItemList(list)
  for index = 1, #list do
    local item = list[index]

    wipe(item)

    ItemPool[#ItemPool + 1] = item

    list[index] = nil
  end
end

local function HaveSameItems(previous, current)
  if #previous ~= #current then
    return false
  end

  for index = 1, #current do
    local oldItem = previous[index]
    local newItem = current[index]

    if oldItem.petID ~= newItem.petID
        or oldItem.speciesID ~= newItem.speciesID
        or oldItem.index ~= newItem.index
        or oldItem.name ~= newItem.name
        or oldItem.customName ~= newItem.customName
        or oldItem.icon ~= newItem.icon
        or oldItem.level ~= newItem.level
        or oldItem.canBattle ~= newItem.canBattle
        or oldItem.rarity ~= newItem.rarity
        or oldItem.petType ~= newItem.petType
        or oldItem.isOwned ~= newItem.isOwned
        or oldItem.isFavorite ~= newItem.isFavorite
        or oldItem.needsFanfare ~= newItem.needsFanfare
        or oldItem.health ~= newItem.health
        or oldItem.power ~= newItem.power
        or oldItem.speed ~= newItem.speed
        or oldItem.isInTeam ~= newItem.isInTeam then
      return false
    end
  end

  return true
end


addon.PetJournalModules.DataProvider = {
  AcquireItem = AcquireItem,
  ReleaseItemList = ReleaseItemList,
  HaveSameItems = HaveSameItems
}
