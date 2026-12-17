local _, addon = ...

local Visual = {}
local DEAD_COLOR = { r = 1, g = .1, b = .1 }

addon.PetJournalModules.SlotVisual = Visual

local function label(parent, anchor, x, y)
  local text = parent:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')

  text:SetPoint('TOPLEFT', anchor, 'BOTTOMLEFT', x, y)
  text:SetJustifyH('LEFT')

  return text
end

local function tooltipEnter(self)
  local slot = self.slot

  if not self.unavailable and self.abilityID
      and slot.petID and PetJournal_ShowAbilityTooltip then
    PetJournal_ShowAbilityTooltip(self, self.abilityID, slot.speciesID, slot.petID)

    local tip = PetJournalPrimaryAbilityTooltip

    if tip then
      tip.anchoredTo = self
      tip:Show()
    end
  end
end

local function tooltipLeave(self)
  local tip = PetJournalPrimaryAbilityTooltip

  if tip and tip.anchoredTo == self then
    tip:Hide()
    tip.anchoredTo = nil
  end
end

local function stat(b, texture, x, y)
  local icon = b:CreateTexture(nil, 'ARTWORK')
  icon:SetSize(14, 14)
  icon:SetPoint('BOTTOMLEFT', b, 'BOTTOMLEFT', x, y)
  icon:SetTexture('Interface\\Icons\\Petbattle_' .. texture)

  local text = b:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
  text:SetPoint('LEFT', icon, 'RIGHT', 3, 0)

  return {
    icon = icon,
    text = text
  }
end

local function abilityButton(parent, slot, size)
  local a = CreateFrame('Button', nil, parent, 'BackdropTemplate')

  a:SetSize(size, size)
  a.slot = slot

  a.icon = a:CreateTexture(nil, 'ARTWORK')
  a.icon:SetAllPoints()
  a.icon:SetTexCoord(.08, .92, .08, .92)

  a.border = a:CreateTexture(nil, 'OVERLAY')
  a.border:SetTexture(651080)
  a.border:SetPoint('TOPLEFT', -3, 3)
  a.border:SetPoint('BOTTOMRIGHT', 3, -3)

  a:SetHighlightTexture('Interface\\Buttons\\ButtonHilight-Square')
  a:SetScript('OnEnter', tooltipEnter)
  a:SetScript('OnLeave', tooltipLeave)
  a:SetScript('OnHide', tooltipLeave)

  return a
end

function Visual:ClosePicker()
  if self.Picker then
    self.Picker:Hide()
  end
end

function Visual:OpenPicker(a)
  local b = a.slot

  if not b.petID or b.locked or InCombatLockdown()
      or C_PetBattles.IsInBattle()
      or C_PetJournal.IsJournalReadOnly() then
    return
  end

  if self.Picker and self.Picker:IsShown()
      and self.Picker.anchor == a then
    self:ClosePicker()
    return
  end

  if not self.Picker then
    local p = CreateFrame('Frame', nil, PetJournal, 'BackdropTemplate')

    self.Picker = p

    p:SetFrameStrata('DIALOG')
    p:SetSize(200, 76)
    p:EnableMouse(true)

    p:SetBackdrop({
      bgFile = 'Interface\\FrameGeneral\\UI-Background-Marble',
      edgeFile = 'Interface\\Tooltips\\UI-Tooltip-Border',
      edgeSize = 10
    })

    p:SetBackdropColor(.12, .12, .12, 1)

    p.rows = {}

    for i = 1, 2 do
      local r = abilityButton(p, b, 32)

      p.rows[i] = r

      r:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight')
      r:GetHighlightTexture():SetBlendMode('ADD')

      r:SetSize(194, 34)
      r:SetPoint('TOPLEFT', 3, -3 - (i - 1) * 35)

      r.icon:ClearAllPoints()
      r.icon:SetSize(30, 30)
      r.icon:SetPoint('LEFT', 3, 0)

      r.border:ClearAllPoints()
      r.border:SetAllPoints(r.icon)

      r.name = r:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
      r.name:SetPoint('LEFT', r.icon, 'RIGHT', 6, 0)
      r.name:SetPoint('RIGHT', -30, 0)
      r.name:SetJustifyH('LEFT')
      r.name:SetWordWrap(false)

      addon.SkinManager:ApplyIndependentJournalVisual("ability", r)

      r.family = r:CreateTexture(nil, 'ARTWORK')
      r.family:SetSize(25, 25)
      r.family:SetPoint('RIGHT', -4, 0)

      r:SetScript('OnClick', function(row)
        local slot = row.slot

        if row.abilityID and row.guid == C_PetJournal.GetPetLoadOutInfo(slot.slotIndex)
            and not InCombatLockdown() and not C_PetBattles.IsInBattle()
            and not C_PetJournal.IsJournalReadOnly() then
          C_PetJournal.SetAbility(slot.slotIndex, row.index, row.abilityID)
        end

        self:ClosePicker()
      end)
    end

    addon.SkinManager:ApplyIndependentJournalVisual("picker", p)

    PetJournal:HookScript('OnHide', function() self:ClosePicker() end)
  end

  local p = self.Picker
  p.anchor = a

  p:ClearAllPoints()
  p:SetPoint('TOPRIGHT', a, 'BOTTOMRIGHT', 0, -3)

  local ids, levels = {}, {}

  C_PetJournal.GetPetAbilityList(b.speciesID, ids, levels)

  for i, r in ipairs(p.rows) do
    local k = a.index + (i - 1) * 3
    local id = ids[k]

    r.slot = b
    r.guid = b.petID
    r.index = a.index
    r.abilityID = id

    local name, icon, family; if id then
      name, icon, family = C_PetJournal.GetPetAbilityInfo(id)
    end

    r.name:SetText(name or '')
    r.icon:SetTexture(icon)
    r.family:SetTexture(family and addon.Constants.PET_FAMILY_ICONS[family] or nil)

    r.unavailable = not id or (levels[k] or 0) > (b.petLevel or 0)

    r:SetEnabled(not r.unavailable)

    r.icon:SetDesaturated(not r:IsEnabled())

    r:SetShown(id ~= nil)
  end

  p:Show()
end

function Visual:Create(b)
  b.icon:ClearAllPoints()
  b.icon:SetSize(40, 40)
  b.icon:SetPoint('TOPLEFT', b, 'TOPLEFT', 7, -7)

  b.dragButton.level:Hide()

  -- Keep the registered highlight transparent, including on mouseover.
  b.PetMatchVisual.Highlight:SetAlpha(0)
  b.PetMatchVisual.Highlight:Hide()

  b.name:ClearAllPoints()
  b.name:SetPoint('TOPLEFT', b.icon, 'TOPRIGHT', 8, -9)
  b.name:SetPoint('TOPRIGHT', b, 'TOPRIGHT', -48, -19)

  b.subName:ClearAllPoints()
  b.subName:SetPoint('TOPLEFT', b.name, 'BOTTOMLEFT')
  b.subName:SetJustifyH('LEFT')
  b.subName:SetWordWrap(false)

  b.level = label(b, b.name, 0, -1)

  b.stats = {
    power = stat(b, 'Attack', 8, 0),
    speed = stat(b, 'Speed', 8, 0)
  }

  b.deadCross = b:CreateTexture(nil, 'OVERLAY', nil, 7)
  b.deadCross:SetTexture('Interface\\PetBattles\\DeadPetIcon')
  b.deadCross:SetAllPoints(b.icon)
  b.deadCross:SetVertexColor(1, .15, .15)
  b.deadCross:Hide()

  b.abilities = {}

  for j = 1, 3 do
    local a = abilityButton(b, b, 34)
    a.index = j
    a:SetPoint('CENTER', b, 'CENTER', 90 + (j - 2) * 40, 0)

    addon.SkinManager:ApplyIndependentJournalVisual("ability", a)

    -- Dropdown marker belongs only to the loadout buttons, not picker rows.
    a.dropdownArrow = a:CreateTexture(nil, 'OVERLAY', nil, 7)
    a.dropdownArrow:SetTexture('Interface\\ChatFrame\\ChatFrameExpandArrow')
    a.dropdownArrow:SetTexCoord(0, 1, 0, 1)
    a.dropdownArrow:SetRotation(-math.pi / 2)
    a.dropdownArrow:SetSize(10, 24)
    a.dropdownArrow:SetPoint('CENTER', a, 'BOTTOM', 0, 0)
    a.dropdownArrow:SetDrawLayer("OVERLAY", 7)
    a.dropdownArrow:Hide()

    a:SetScript('OnClick', function(button) self:OpenPicker(button) end)

    b.abilities[j] = a
  end

  local healthTrack = CreateFrame('Frame', nil, b)
  healthTrack:SetPoint('LEFT', b.icon, 'RIGHT', 40, -50)
  healthTrack:SetPoint('RIGHT', b.abilities[1], 'LEFT', -60, -30)
  healthTrack:SetHeight(7)

  local function healthStrip(layer, inset, vertical, r, g, blue)
    local t = healthTrack:CreateTexture(nil, layer)
    t:SetPoint('TOPLEFT', inset, -vertical)
    t:SetPoint('BOTTOMRIGHT', -inset, vertical)
    t:SetColorTexture(r, g, blue, 1)
  end

  healthStrip('BACKGROUND', 2, 0, .48, .43, .32)
  healthStrip('BACKGROUND', 0, 2, .48, .43, .32)
  healthStrip('BACKGROUND', 1, 1, .48, .43, .32)
  healthStrip('BORDER', 2, 1, .08, .08, .08)

  local health = CreateFrame('StatusBar', nil, healthTrack)
  health:SetPoint('TOPLEFT', 2, -2)
  health:SetPoint('BOTTOMRIGHT', -2, 2)
  health:SetStatusBarTexture('Interface\\TargetingFrame\\UI-TargetingFrame-BarFill')
  health:SetStatusBarColor(.15, .9, .08, 1)
  health:SetMinMaxValues(0, 1)
  health:SetValue(0)

  health.text = healthTrack:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
  health.text:SetPoint('BOTTOM', healthTrack, 'TOP', 6, 2)

  local heart = healthTrack:CreateTexture(nil, 'ARTWORK')
  heart:SetSize(12, 12)
  heart:SetTexture('Interface\\Icons\\Petbattle_Health')
  heart:SetPoint('RIGHT', health.text, 'LEFT', -3, 0)

  healthTrack:Hide()

  b.health = health
  b.healthTrack = healthTrack

  b.stats.power.icon:ClearAllPoints()
  b.stats.power.icon:SetPoint('TOPLEFT', b.icon, 'BOTTOMLEFT', 0, -19)
  b.stats.power.icon:SetSize(11, 11)

  b.stats.speed.icon:SetSize(11, 11)
  b.stats.speed.icon:ClearAllPoints()
  b.stats.speed.icon:SetPoint('TOPLEFT', b.stats.power.icon, 'BOTTOMLEFT', 0, -2)

  -- Pixel-rounded border, built once; no decorative border asset.
  local track = CreateFrame('Frame', nil, b)

  track:SetHeight(10)
  track:SetPoint('BOTTOMLEFT', b, 'BOTTOMLEFT', 4, 2)
  track:SetPoint('BOTTOMRIGHT', b, 'BOTTOMRIGHT', -4, 2)
  track:SetFrameLevel(b:GetFrameLevel() + 5)

  track.PetMatchDefaultXPTextures = {}

  local function strip(layer, inset, top, bottom, r, g, blue)
    local t = track:CreateTexture(nil, layer)

    t:SetPoint('TOPLEFT', track, 'TOPLEFT', inset, -top)
    t:SetPoint('BOTTOMRIGHT', track, 'BOTTOMRIGHT', -inset, bottom)
    t:SetColorTexture(r, g, blue, 1)

    track.PetMatchDefaultXPTextures[#track.PetMatchDefaultXPTextures + 1] = t
  end

  strip('BACKGROUND', 2, 0, 0, .42, .42, .42)
  strip('BACKGROUND', 1, 1, 1, .42, .42, .42)
  strip('BACKGROUND', 0, 2, 2, .42, .42, .42)
  strip('BORDER', 2, 1, 1, .16, .16, .16)
  strip('BORDER', 1, 2, 2, .16, .16, .16)

  b.xpTrack = track

  b.xp = CreateFrame('StatusBar', nil, track)
  b.xp:SetStatusBarTexture('Interface\\TargetingFrame\\UI-TargetingFrame-BarFill')
  b.xp:SetStatusBarColor(0, 0.55, 0.75, 1)
  b.xp:SetPoint('TOPLEFT', track, 'TOPLEFT', 2, -1)
  b.xp:SetPoint('BOTTOMRIGHT', track, 'BOTTOMRIGHT', -2, 1)
  b.xp:SetFrameLevel(track:GetFrameLevel() + 1)
  b.xp:SetMinMaxValues(0, 1)
  b.xp:SetValue(0)

  b.xp.text = b.xp:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
  b.xp.text:SetPoint('CENTER')
  b.xp.text:SetJustifyH('CENTER')

  addon.SkinManager:ApplyIndependentJournalVisual("xp", b.xp)

  track:Hide()

  local family = CreateFrame('Frame', nil, b)
  family:SetSize(36, 36)
  family:SetPoint('BOTTOMRIGHT', b, 'BOTTOMRIGHT', -8, 8)

  family.icon = family:CreateTexture(nil, 'ARTWORK')
  family.icon:SetAllPoints()

  family.slot = b

  family:EnableMouse(true)

  family:SetScript('OnEnter', tooltipEnter)
  family:SetScript('OnLeave', tooltipLeave)
  family:SetScript('OnHide', tooltipLeave)

  family:SetScript('OnReceiveDrag', function()
    local handler = b:GetScript('OnReceiveDrag')
    if handler then handler(b) end
  end)

  family:Hide()

  b.petFamily = family
end

function Visual:Refresh(b, i)
  local guid, a1, a2, a3, locked = C_PetJournal.GetPetLoadOutInfo(i)
  local species, custom, level, xp, maxXP, display, favorite, name, icon, petType

  if guid then
    species, custom, level, xp, maxXP, display, favorite, name, icon, petType =
        C_PetJournal.GetPetInfoByPetID(guid)
  end

  if self.Picker and self.Picker:IsShown() and self.Picker.anchor.slot == b
      and self.Picker.rows[1].guid ~= guid then
    self:ClosePicker()
  end

  local hp, maxhp, power, speed, quality
  if guid and guid ~= '' then
    hp, maxhp, power, speed, quality = C_PetJournal.GetPetStats(guid)
  end

  local c = b.visualState
  if c and c.guid == guid and c.a1 == a1 and c.a2 == a2
      and c.a3 == a3 and c.locked == locked
      and c.species == species and c.custom == custom
      and c.level == level and c.xp == xp and c.maxXP == maxXP
      and c.name == name and c.icon == icon and c.petType == petType and c.hp == hp
      and c.maxhp == maxhp and c.power == power
      and c.speed == speed and c.quality == quality then
    return false
  end

  c = c or {}
  b.visualState = c

  c.guid, c.a1, c.a2, c.a3, c.locked = guid, a1, a2, a3, locked

  c.species, c.custom, c.level, c.xp, c.maxXP, c.name, c.icon =
      species, custom, level, xp, maxXP, name, icon

  c.petType = petType
  c.hp, c.maxhp, c.power, c.speed, c.quality = hp, maxhp, power, speed, quality

  b.petID = guid
  b.speciesID = species
  b.petLevel = level
  b.locked = locked

  local hasCustom = custom and custom ~= '' and custom ~= name

  b.name:SetText(hasCustom and custom or name or (locked and 'Locked' or 'Empty slot'))

  b.subName:SetText(hasCustom and name or '')
  b.subName:SetShown(not not hasCustom)

  b.level:ClearAllPoints()
  b.level:SetPoint('TOPLEFT', hasCustom and b.subName or b.name, 'BOTTOMLEFT', 0, -1)
  b.level:SetText(level and ('Level ' .. level) or '')

  b.icon:SetTexture(icon or 134400)

  local color = quality and addon.Constants.PET_RARITY_COLORS[quality]

  b.name:SetTextColor(color and color.r or 1, color and color.g or .82, color and color.b or 0)

  local occupied = guid ~= nil and guid ~= '' and species ~= nil
  local hasHealth = occupied and type(hp) == 'number' and type(maxhp) == 'number' and maxhp > 0
  local dead = hasHealth and hp == 0

  b.icon:SetDesaturated(not not dead)
  b.deadCross:SetShown(not not dead)

  addon.UI.Components.PetRow:SetRarityColor(b.PetMatchVisual, dead and DEAD_COLOR or color)

  b.health:SetMinMaxValues(0, hasHealth and maxhp or 1)
  b.health:SetValue(hasHealth and math.max(0, math.min(hp, maxhp)) or 0)
  b.health.text:SetText(hasHealth and (hp .. '/' .. maxhp) or '')

  b.healthTrack:SetShown(not not hasHealth)

  b.stats.speed.text:SetText(speed or '')
  b.stats.power.text:SetText(power or '')

  for _, stat in pairs(b.stats) do
    stat.icon:SetShown(occupied)
  end

  -- Reuse the species ability buffers; refresh only when the slot state changes.
  b.abilityIDs = b.abilityIDs or {}
  b.abilityLevels = b.abilityLevels or {}

  if b.abilitySpecies ~= species then
    wipe(b.abilityIDs)
    wipe(b.abilityLevels)

    if occupied then
      C_PetJournal.GetPetAbilityList(species, b.abilityIDs, b.abilityLevels)
    end

    b.abilitySpecies = species
  end

  for j, a in ipairs(b.abilities) do
    local id

    if j == 1 then
      id = a1
    elseif j == 2 then
      id = a2
    else
      id = a3
    end

    if not id or id == 0 then
      id = b.abilityIDs[j]
    end

    local required
    if id and id == b.abilityIDs[j] then
      required = b.abilityLevels[j]
    elseif id and id == b.abilityIDs[j + 3] then
      required = b.abilityLevels[j + 3]
    end

    a.unavailable = not id or (
      type(level) == 'number' and level < 25 and (not required or level < required))

    if a.unavailable or a.abilityID ~= id then
      tooltipLeave(a)
    end

    a.abilityID = id

    a.icon:SetTexture(id and select(2, C_PetJournal.GetPetAbilityInfo(id)) or 134400)
    a.icon:SetDesaturated(a.unavailable)

    -- Keep the picker accessible so an unlocked alternative can be selected.
    a:SetEnabled(occupied and not locked)
    a.dropdownArrow:SetShown(occupied and not locked)
    a:SetShown(occupied)
  end

  level, xp, maxXP = tonumber(level), tonumber(xp) or 0, tonumber(maxXP) or 0

  local showXP = occupied and level and level > 0 and level < 25 and maxXP > 0

  b.stats.power.icon:ClearAllPoints()
  b.stats.power.icon:SetPoint('TOPLEFT', b.icon, 'BOTTOMLEFT', 0, showXP and -19 or -24)

  local family = b.petFamily

  tooltipLeave(family)

  local familyTexture = occupied and petType and addon.Constants.PET_FAMILY_ICONS[petType]

  family.abilityID = occupied and petType and PET_BATTLE_PET_TYPE_PASSIVES
      and PET_BATTLE_PET_TYPE_PASSIVES[petType] or nil
  family.icon:SetTexture(familyTexture or nil)
  family.icon:SetAlpha(0.5)

  family:ClearAllPoints()

  if showXP then
    family:SetPoint('BOTTOMRIGHT', b.xpTrack, 'TOPRIGHT', -2, 2)
  else
    family:SetPoint('BOTTOMRIGHT', b, 'BOTTOMRIGHT', -6, 6)
  end

  family:SetShown(not not familyTexture)

  if showXP then
    xp = math.max(0, math.min(xp, maxXP))
    b.xp:SetMinMaxValues(0, maxXP)
    b.xp:SetValue(xp)

    b.xp.text:SetFormattedText('%d/%d (%d%%)', xp, maxXP, math.floor(xp / maxXP * 100 + .5))
    b.xpTrack:Show()
  else
    b.xp:SetMinMaxValues(0, 1)
    b.xp:SetValue(0)

    b.xp.text:SetText('')

    b.xpTrack:Hide()
  end

  return true
end
