local _, addon = ...

local L = addon.L

local FillLevellingQueueDialog = {}

local DIALOG_WIDTH = 384
local CONTENT_PADDING = 14

local CONTENT_MARGIN = {
  left = -12,
  right = 12,
  top = 4,
  bottom = 8,
}

local dialogInstance

local FILTERS = {
  { key = "unique",      text = "Unique pets",    x = 0,   y = -24 },
  { key = "duplicates",  text = "Duplicate pets", x = 0,   y = -52 },
  { key = "level1",      text = "Level 1",        x = 174, y = -24 },
  { key = "level2To14",  text = "Level 2-14",     x = 174, y = -52 },
  { key = "level15To24", text = "Level 15-24",    x = 174, y = -80 },
}

--------------------------------------------------
-- Fill
--------------------------------------------------
function FillLevellingQueueDialog:Fill()
  local candidates = self.Candidates
  if not candidates or #candidates == 0 then
    return false
  end

  self:ClearState()

  local added =
      addon.Services.LevellingQueue:Fill(candidates)

  if added == 0 then
    addon.Logger:Warn(L["NOT_ADDED_QUEUE"])
    return true
  end

  if added == 1 then
    addon.Logger:Info(L["ONE_PET_ADDED_QUEUE"])
  else
    addon.Logger:Info(
      L["ADDED_QUEUE1"]
      .. added
      .. L["ADDED_QUEUE2"]
    )
  end

  return true
end

--------------------------------------------------
-- Clear state
--------------------------------------------------
function FillLevellingQueueDialog:ClearState()
  self.Candidates = nil
  self.AllCandidates = nil
end

--------------------------------------------------
-- Create content
--------------------------------------------------
function FillLevellingQueueDialog:UpdateSelection()
  if not self.AllCandidates then return end

  local filters = {}
  for key, checkbox in pairs(self.Checkboxes) do
    filters[key] = checkbox:GetChecked() and true or false
  end

  self.Candidates = addon.Services.LevellingQueue:FilterFillCandidates(
    self.AllCandidates, filters
  )

  local count = #self.Candidates
  local message
  if count == 0 then
    message = L["QUEUE_FILTER_NO_MATCH"]
  elseif count == 1 then
    message = L["ADD_ONE_PET_QUEUE"]
  else
    message = L["ADD_MULTI_PETS_QUEUE1"] .. count .. L["ADD_MULTI_PETS_QUEUE2"]
  end

  self.Message:SetText(message)
  self.Dialog:SetAcceptEnabled(count > 0)
  self.Dialog:RefreshLayout()
end

function FillLevellingQueueDialog:CreateContent(dialog)
  local content = dialog:GetContentFrame()
  self.Checkboxes = {}

  local function CreateLabel(text, x, y)
    local label = addon.UI.Base.Label:Create(content, {
      text = text,
      justify = "LEFT",
      color = addon.UI.Theme.Colors.Text,
    })
    label:SetPoint("TOPLEFT", content, "TOPLEFT", x, y)
    return label
  end

  CreateLabel("Pet selection", 0, 0)
  CreateLabel("Pet level", 174, 0)

  for _, filter in ipairs(FILTERS) do
    local checkbox = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
    checkbox:SetSize(24, 24)
    checkbox:SetPoint("TOPLEFT", content, "TOPLEFT", filter.x, filter.y)
    checkbox:SetChecked(true)

    local label = CreateLabel(filter.text, filter.x + 28, filter.y - 5)
    checkbox:SetHitRectInsets(0, -math.ceil(label:GetStringWidth()) - 4, 0, 0)
    checkbox:SetScript("OnClick", function() self:UpdateSelection() end)
    self.Checkboxes[filter.key] = checkbox
  end

  self.Message = CreateLabel("", 0, -120)
  self.Message:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -120)
  self.Message:SetJustifyH("CENTER")
  self.Message:SetJustifyV("TOP")
  self.Message:SetWordWrap(true)
end

--------------------------------------------------
-- Create dialog
--------------------------------------------------
function FillLevellingQueueDialog:Create()
  if dialogInstance then
    return dialogInstance
  end

  local dialog =
      addon.UI.Base.Dialog:Create({
        name = "PetMatchFillLevellingQueueDialog",
        title = L["FILL_QUEUE"],
        width = DIALOG_WIDTH,
        contentMargin = CONTENT_MARGIN,
        padding = CONTENT_PADDING,
        bottomSpacing = 0,
        onAccept = function() return self:Fill() end,
        onCancel = function()
          self:ClearState()
          return true
        end,
        onClose = function() self:ClearState() end,
      })

  self:CreateContent(dialog)

  --------------------------------------------------
  -- Footer
  --------------------------------------------------
  self.CancelButton =
      dialog:AddCancelButton({
        text = L["CANCEL"],
      })

  self.FillButton =
      dialog:AddAcceptButton({
        text = L["ADD_PETS"],
        width = 100,
      })

  --------------------------------------------------
  -- State
  --------------------------------------------------
  self.Dialog = dialog
  self.Frame = dialog:GetFrame()

  dialogInstance = dialog

  dialog:RefreshLayout()

  return dialog
end

--------------------------------------------------
-- Show
--------------------------------------------------
function FillLevellingQueueDialog:Show()
  local service = addon.Services.LevellingQueue

  if not service then
    return
  end

  local candidates = service:GetFillCandidates()

  if #candidates == 0 then
    addon.Logger:Warn(
      L["ALL_ALREADY_IN_QUEUE"]
    )

    return
  end

  local dialog = self:Create()

  self.AllCandidates = candidates

  for _, checkbox in pairs(self.Checkboxes) do
    checkbox:SetChecked(true)
  end

  self:UpdateSelection()
  dialog:Show()
  dialog:RefreshLayout()

  self.Frame:Raise()
end

--------------------------------------------------
-- Hide
--------------------------------------------------
function FillLevellingQueueDialog:Hide()
  if dialogInstance then
    dialogInstance:Hide()
  end
end

--------------------------------------------------
-- Register
--------------------------------------------------
addon.UI.Dialogs.FillLevellingQueueDialog = FillLevellingQueueDialog
