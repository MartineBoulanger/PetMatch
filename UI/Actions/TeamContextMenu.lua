local _, addon = ...

local L = addon.L

local TeamContextMenu = {}

function TeamContextMenu:FavoriteLabel(team)
  return team.favorite and L["REMOVE_FAVORITE"] or L["ADD_FAVORITE"]
end

function TeamContextMenu:ToggleFavorite(team)
  local updated, message = addon.Services.Team:ToggleFavorite(team.id)

  if not updated then
    addon.Logger:Warn(message or L["UNABLE_FAVORITE_UPDATE"])
  end
end

function TeamContextMenu:NotesLabel(team)
  return addon.Utils:Trim(team.notes or "") ~= "" and L["EDIT_NOTES"] or L["ADD_NOTES"]
end

function TeamContextMenu:ScriptLabel(team)
  return addon.Utils:Trim(team.script or "") ~= "" and L["EDIT_SCRIPT"] or L["ADD_SCRIPT"]
end

function TeamContextMenu:Show(owner, team)
  if not owner or not team then
    return
  end

  MenuUtil.CreateContextMenu(
    owner,
    function(_, rootDescription)
      rootDescription:CreateTitle(
        team.name or L["TEAM"]
      )

      rootDescription:CreateButton(self:FavoriteLabel(team), function()
        self:ToggleFavorite(team)
      end)

      rootDescription:CreateButton(
        self:NotesLabel(team),
        function()
          addon.UI.Dialogs.TeamNotesDialog:Show(
            team
          )
        end
      )

      rootDescription:CreateButton(
        self:ScriptLabel(team),
        function()
          addon.UI.Dialogs.TeamScriptDialog:Show(
            team
          )
        end
      )

      if addon.UI.Actions.TeamStatisticsMenu then
        addon.UI.Actions.TeamStatisticsMenu:
            Show(
              rootDescription,
              team
            )
      end

      rootDescription:CreateDivider()

      local teamService = addon.Services.Team

      for slot = 1, 3 do
        local pet = teamService:GetRepairPet(team, slot)

        if pet then
          rootDescription:CreateButton(
            string.format(L["RESTORE_TEAM_SLOT"], slot, pet.name),
            function()
              local current = teamService:GetRepairPet(team, slot)

              if teamService:Get(team.id) == team
                  and current and current.petGUID == pet.petGUID then
                teamService:SetPet(team.id, slot, pet.petGUID)
              end
            end
          )
        end
      end

      local index = teamService:GetIndex(team.id)
      local teams = teamService:GetTeamsInFolder(team.folderID)

      local moveUp =
          rootDescription:CreateButton(
            L["MOVE_UP"],
            function()
              teamService:MoveUp(team.id)
            end
          )

      moveUp:SetEnabled(
        index ~= nil
        and index > 1
      )

      local moveDown =
          rootDescription:CreateButton(
            L["MOVE_DOWN"],
            function()
              teamService:MoveDown(team.id)
            end
          )

      moveDown:SetEnabled(
        index ~= nil
        and index < #teams
      )

      rootDescription:CreateButton(
        L["MOVE_TO_FOLDER"],
        function()
          addon.UI.Dialogs.MoveTeamDialog:Show(team)
        end
      )

      rootDescription:CreateDivider()

      rootDescription:CreateButton(
        L["EDIT_TEAM"],
        function()
          addon.UI.Dialogs.EditTeamDialog:Show(team)
        end
      )

      rootDescription:CreateButton(
        L["EXPORT_TEAM"],
        function()
          addon.UI.Dialogs.ExportDialog:Show(team)
        end
      )

      rootDescription:CreateButton(
        L["DELETE_TEAM"],
        function()
          addon.UI.Dialogs.DeleteTeamDialog:Show(team)
        end
      )
    end
  )
end

addon.UI.Actions.TeamContextMenu = TeamContextMenu
