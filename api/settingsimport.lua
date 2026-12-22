-- Import of settings from the original LUI. The LUI_Exte_Import addon makes the copy while the original is
-- running (see the comment there); this file offers the import and takes the finished copy over.

---@class LUIAddon
local LUI = select(2, ...)
local L = LUI.L

-- Case and slashes vary in stored paths, e.g. Interface\Addons\LUI\ and Interface/AddOns/LUI/.
local OLD_PATH = "([Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee][\\/]+[Aa][Dd][Dd][Oo][Nn][Ss][\\/]+)[Ll][Uu][Ii]([\\/])"

local function RewritePaths(settings)
	for key, value in pairs(settings) do
		if type(value) == "table" then
			RewritePaths(value)
		elseif type(value) == "string" then
			settings[key] = value:gsub(OLD_PATH, "%1LUI_Exte%2")
		end
	end
end

--- Replace the saved settings with a finished copy. Must run before AceDB opens LUI_ExteDB.
---@return boolean imported
function LUI:TakeImportedSettings()
	local import = _G.LUI_ExteImportDB
	local settings = import and import.settings
	if type(settings) ~= "table" then return false end
	import.settings = nil
	RewritePaths(settings)
	LUI_ExteDB = settings
	return true
end

--- The original LUI is installed (enabled or not) and the import addon is running.
function LUI:CanImportSettings()
	local reason = select(5, C_AddOns.GetAddOnInfo("LUI"))
	return _G.LUI_Exte_Import ~= nil and reason ~= "MISSING"
end

LUI.PopupDialogs.LUI_IMPORT_SETTINGS = {
	text = "%s\n\n" .. L["Core_Import_Steps"],
	button1 = _G.YES,
	button2 = _G.NO,
	OnAccept = function()
		local switched = _G.LUI_Exte_Import:Request()
		if switched then LUI.db.global.OfferSettingsImport = nil end
		return not switched -- Keep the question open when nothing happened, e.g. in combat.
	end,
	OnCancel = function(_, onDecline)
		LUI.db.global.OfferSettingsImport = nil
		if onDecline then onDecline() end
	end,
	hideOnEscape = false, -- Declining is final, so it needs an explicit answer.
}

--- Ask on the first start. The question returns at every login until it is answered, then never again.
---@param onDecline function? Called when the user does not want the import
---@return boolean shown
function LUI:OfferSettingsImport(onDecline)
	if not self.db.global.OfferSettingsImport or not self:CanImportSettings() then return false end
	self:ShowPopup("LUI_IMPORT_SETTINGS", L["Core_Import_Offer"], nil, onDecline)
	return true
end

--- /lui import: run the import at any time, after a warning that it replaces the current settings.
function LUI:ImportSettings()
	if not self:CanImportSettings() then
		self:Print(L["Core_Import_Unavailable"])
		return
	end
	self:ShowPopup("LUI_IMPORT_SETTINGS", L["Core_Import_Overwrite"])
end
