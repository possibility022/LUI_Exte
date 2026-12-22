-- Copies the saved settings of the original LUI for LUI Exte.
--
-- An addon only sees the saved variables of addons that are loaded, and the original LUI cannot run next to
-- LUI Exte. So LUI Exte switches to the original for one session (Import:Request), this addon copies LUIDB
-- into its own saved variables and switches back, and LUI Exte takes the copy over (api/settingsimport.lua).
-- LUI Exte is not loaded in that session, so this addon has to work alone: own dialog, English text only.

local ORIGINAL, FORK = "LUI", "LUI_Exte"
local PREFIX = "|cff0090ffLUI Exte:|r "

local Import = {}
LUI_Exte_Import = Import

local IsAddOnLoaded = C_AddOns.IsAddOnLoaded
local copyOnLogout, dialog

local function GetDB()
	LUI_ExteImportDB = LUI_ExteImportDB or {}
	return LUI_ExteImportDB
end

-- ####################################################################################################################
-- ##### Switching Addons #############################################################################################
-- ####################################################################################################################

--- Enable one addon, disable the other and reload. Must be called from a click, because ReloadUI needs one.
--- Only the current character is changed. The options and diagnostics addons depend on LUI_Exte and follow it.
---@param requestedBy string? GUID of the character that is waiting for the copy, nil when nobody is
---@return boolean? switched
local function Switch(enable, disable, requestedBy)
	if InCombatLockdown() then
		print(PREFIX .. ERR_NOT_IN_COMBAT)
		return
	end
	local player = UnitGUID("player")
	C_AddOns.EnableAddOn(enable, player)
	if C_AddOns.GetAddOnEnableState(enable, player) == 0 then
		print(PREFIX .. enable .. " could not be enabled. Is it installed?")
		return
	end
	C_AddOns.DisableAddOn(disable, player)
	GetDB().requestedBy = requestedBy
	ReloadUI()
	return true
end

--- Start the import. Called by LUI Exte after the user has agreed.
function Import:Request()
	return Switch(ORIGINAL, FORK, UnitGUID("player"))
end

-- ####################################################################################################################
-- ##### Copying ######################################################################################################
-- ####################################################################################################################

local function Copy(value)
	if type(value) ~= "table" then return value end
	local copy = {}
	for key, item in pairs(value) do copy[key] = Copy(item) end
	return copy
end

-- AceDB removes default values from the saved variables at logout, but its handler may run after ours.
-- Doing the same through its public API first is harmless: the second pass finds nothing left to remove.
local function StripDefaults(db)
	if db.defaults then db:RegisterDefaults(nil) end
	for _, child in pairs(db.children or {}) do StripDefaults(child) end
end

local function CopyOriginalSettings()
	local AceAddon = LibStub and LibStub("AceAddon-3.0", true)
	local original = AceAddon and AceAddon:GetAddon(ORIGINAL, true)
	if original and original.db then StripDefaults(original.db) end
	GetDB().settings = Copy(LUIDB)
end

local function GetProfileNames()
	local names = {}
	for name in pairs(LUIDB.profiles or {}) do names[#names + 1] = name end
	table.sort(names)
	return table.concat(names, ", ")
end

-- ####################################################################################################################
-- ##### Dialog #######################################################################################################
-- ####################################################################################################################

local function CreateDialog()
	local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetPoint("TOP", 0, -135)
	frame:EnableMouse(true)
	frame:SetBackdrop({bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 32,
		insets = {left = 11, right = 12, top = 12, bottom = 11}})
	frame.Text = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	frame.Text:SetPoint("TOP", 0, -24)
	frame.Text:SetWidth(432)
	frame.buttons = {}
	for index = 1, 2 do
		local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
		button:SetSize(210, 24)
		button:SetPoint("BOTTOM", index == 1 and -111 or 111, 24)
		frame.buttons[index] = button
	end
	return frame
end

-- There is no other way to close the dialog, so the user cannot lose the way back to LUI Exte.
local function ShowDialog(text, label1, onClick1, label2, onClick2)
	dialog = dialog or CreateDialog()
	dialog.Text:SetText(text)
	dialog.buttons[1]:SetText(label1)
	dialog.buttons[1]:SetScript("OnClick", onClick1)
	dialog.buttons[2]:SetText(label2 or "")
	dialog.buttons[2]:SetScript("OnClick", onClick2)
	dialog.buttons[2]:SetShown(label2 ~= nil)
	dialog:SetSize(480, dialog.Text:GetStringHeight() + 88)
	dialog:Show()
end

local function UseFork() Switch(FORK, ORIGINAL) end
local function UseOriginal() Switch(ORIGINAL, FORK) end
local function CopyAndUseFork() copyOnLogout = Switch(FORK, ORIGINAL) end

local function OnLogin()
	local _, original = IsAddOnLoaded(ORIGINAL)
	local _, fork = IsAddOnLoaded(FORK)
	if GetDB().requestedBy == UnitGUID("player") then
		if original and type(LUIDB) == "table" then
			ShowDialog("The original LUI is running so that its settings can be copied to LUI Exte.\n\nProfiles found: "
				.. GetProfileNames() .. "\n\nBoth buttons reload the UI and return to LUI Exte. The original LUI keeps its own settings.",
				"Copy settings", CopyAndUseFork, "Return without copying", UseFork)
		elseif fork then
			GetDB().requestedBy = nil -- The user returned through the AddOns list.
		else
			ShowDialog("The original LUI could not be loaded, so its settings cannot be copied.", "Return to LUI Exte", UseFork)
		end
	elseif original and fork then
		ShowDialog("The original LUI and LUI Exte are both enabled, but only one of them can run at a time. LUI Exte has not started.\n\nWhich one do you want to use?",
			"LUI Exte", UseFork, "Original LUI", UseOriginal)
	end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LOGOUT") -- Also fires for a UI reload, right before saved variables are written.
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		OnLogin()
	elseif copyOnLogout then
		CopyOriginalSettings()
	end
end)
