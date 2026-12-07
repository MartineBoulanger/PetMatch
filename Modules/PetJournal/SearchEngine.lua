local _, addon = ...

addon.PetJournalModules = addon.PetJournalModules or {}

local PET_TYPE_SEARCH_ALIASES = {
  dragon = "dragonkin",
  magical = "magic",
  water = "aquatic",
  mech = "mechanical",
}

local ADVANCED_SEARCH_FIELDS = {
  level = "number",
  health = "number",
  power = "number",
  speed = "number",

  rarity = "text",
  breed = "text",
  type = "text",
  expansion = "text",

  favorite = "boolean",
  canbattle = "boolean",
  tradable = "boolean",
  owned = "boolean",
}

local function TokenizeSearch(text)
  local tokens = {}

  text = tostring(text or "")

  local index = 1
  local length = #text

  while index <= length do
    ------------------------------------------------
    -- Skip whitespace
    ------------------------------------------------
    while index <= length and text:sub(index, index):match("%s") do
      index = index + 1
    end

    if index > length then
      break
    end

    local startIndex = index
    local inQuotes = false

    while index <= length do
      local char = text:sub(index, index)

      if char == '"' then
        inQuotes = not inQuotes
      elseif char:match("%s") and not inQuotes then
        break
      end

      index = index + 1
    end

    local token = text:sub(startIndex, index - 1)

    if token ~= "" then
      tokens[#tokens + 1] = token
    end
  end

  return tokens
end

local function NormalizeExpansionSearch(value)
  value = string.lower(tostring(value or ""))

  --------------------------------------------------
  -- Remove spaces, apostrophes and dashes
  --------------------------------------------------
  value = value:gsub("[%s'%-]", "")

  return value
end

local function Unquote(value)
  value = tostring(value or "")

  if #value >= 2 and value:sub(1, 1) == '"'
      and value:sub(-1) == '"' then
    value = value:sub(2, -2)
  end

  return value
end

local function NormalizePetTypeSearch(value)
  value = string.lower(tostring(value or ""))
  return PET_TYPE_SEARCH_ALIASES[value] or value
end

local function GetSearchRarityName(rarity)
  local name = addon.Constants.PET_RARITY_NAMES[tonumber(rarity)]

  if not name then
    return nil
  end

  return string.lower(name)
end

local function ParseBoolean(value)
  value = string.lower(tostring(value or ""))

  if value == "true" or value == "yes" or value == "1" then
    return true
  end

  if value == "false" or value == "no" or value == "0" then
    return false
  end

  return nil
end

local function ParseAdvancedToken(token)
  local field
  local value
  local operator

  field, value = token:match("^([%a_]+)>=(.+)$")
  if field then
    operator = ">="
  end

  if not field then
    field, value = token:match("^([%a_]+)<=(.+)$")
    if field then
      operator = "<="
    end
  end

  if not field then
    field, value = token:match("^([%a_]+)>(.+)$")
    if field then
      operator = ">"
    end
  end

  if not field then
    field, value = token:match("^([%a_]+)<(.+)$")
    if field then
      operator = "<"
    end
  end

  if not field then
    field, value = token:match("^([%a_]+)=(.+)$")
    if field then
      operator = "="
    end
  end

  if not field then
    return nil
  end

  field = string.lower(field)
  value = Unquote(value)

  local fieldType = ADVANCED_SEARCH_FIELDS[field]

  if not fieldType then
    return nil
  end

  --------------------------------------------------
  -- Numeric
  --------------------------------------------------
  if fieldType == "number" then
    local number = tonumber(value)

    if number == nil then
      return nil
    end

    return {
      field = field,
      type = fieldType,
      operator = operator,
      value = number,
    }
  end

  --------------------------------------------------
  -- Boolean
  --------------------------------------------------
  if fieldType == "boolean" then
    if operator ~= "=" then
      return nil
    end

    local boolean = ParseBoolean(value)

    if boolean == nil then
      return nil
    end

    return {
      field = field,
      type = fieldType,
      operator = operator,
      value = boolean,
    }
  end

  --------------------------------------------------
  -- Text
  --------------------------------------------------
  if fieldType == "text" then
    if operator ~= "=" then
      return nil
    end

    value = string.lower(tostring(value or ""))

    if value == "" then
      return nil
    end

    return {
      field = field,
      type = fieldType,
      operator = operator,
      value = value,
    }
  end

  return nil
end

local function ParseAdvancedSearch(text)
  text = tostring(text or "")

  local nativeTerms = {}
  local filters = {}

  local tokens = TokenizeSearch(text)

  for _, token in ipairs(tokens) do
    local filter = ParseAdvancedToken(token)

    if filter then
      filters[#filters + 1] = filter
    else
      nativeTerms[#nativeTerms + 1] = token
    end
  end

  return {
    rawText = text,
    nativeText = table.concat(nativeTerms, " "),
    filters = filters,
  }
end


addon.PetJournalModules.SearchEngine = {
  ParseAdvancedSearch = ParseAdvancedSearch,
  NormalizeExpansionSearch = NormalizeExpansionSearch,
  NormalizePetTypeSearch = NormalizePetTypeSearch,
  GetSearchRarityName = GetSearchRarityName,
}
