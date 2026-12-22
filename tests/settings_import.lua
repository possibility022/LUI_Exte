-- Run with Lua 5.1 from the repository root. The argument points to the
-- unmodified Ace3 dependencies from the packaged test build.
local dependencies = assert(arg and arg[1], "Pass the Ace3 dependency directory")

local ME, OTHER = "Player-1", "Player-2"
local frames, printed, reloads = {}, {}, 0
local player, combat = ME, false
local loaded, enabled, installed = {}, {}, {LUI = true, LUI_Exte = true}

-- One frame fixture for AceDB's event frame and for the import dialog.
local widget = {}
-- Widget methods start with a capital letter; other missing keys are plain fields and stay nil.
widget.__index = function(_, key) return widget[key] or key:find("^%u") and function() end or nil end
function widget:RegisterEvent(event) self.events[event] = true end
function widget:SetScript(event, callback) self.scripts[event] = callback end
function widget:SetText(text) self.text = text end
function widget:Show() self.shown = true end
function widget:SetShown(shown) self.shown = shown end
function widget:GetStringHeight() return 40 end
function widget:CreateFontString() return CreateFrame("FontString") end
function CreateFrame(kind)
	local frame = setmetatable({kind = kind, scripts = {}, events = {}}, widget)
	frames[#frames + 1] = frame
	return frame
end
local function Fire(event, reverse)
	local first, last, step = 1, #frames, 1
	if reverse then first, last, step = last, first, -1 end
	for index = first, last, step do
		local frame = frames[index]
		if frame.events[event] then frame.scripts.OnEvent(frame, event) end
	end
end

strmatch, strlenutf8 = string.match, string.len -- Fixture names are ASCII.
function securecallfunction(method, ...) return method(...) end
function GetLocale() return "enUS" end
function UnitClass() return "Druid", "DRUID" end
function UnitRace() return "Night Elf", "NightElf" end
function UnitFactionGroup() return "Alliance" end
function GetRealmName() return "Realm" end
function UnitNameUnmodified() return "Me" end
function GetCurrentRegion() return 3 end
function GetCurrentRegionName() return "EU" end
function UnitGUID() return player end
function InCombatLockdown() return combat end
function ReloadUI() reloads = reloads + 1 end
function print(...) printed[#printed + 1] = table.concat({...}, " ") end
ERR_NOT_IN_COMBAT = "You can't do that while in combat"
YES, NO = "Yes", "No"
local function Set(name, character, value)
	enabled[name] = enabled[name] or {}
	enabled[name][character] = installed[name] and value
end
C_AddOns = {
	IsAddOnLoaded = function(name) return loaded[name] or false, loaded[name] or false end,
	EnableAddOn = function(name, character) Set(name, assert(character), true) end,
	DisableAddOn = function(name, character) Set(name, assert(character), false) end,
	GetAddOnEnableState = function(name, character) return enabled[name] and enabled[name][character] and 2 or 0 end,
	GetAddOnInfo = function(name) return name, nil, nil, false, installed[name] and "DISABLED" or "MISSING" end,
}
for _, name in ipairs({"LibStub", "CallbackHandler-1.0", "AceDB-3.0"}) do
	dofile(dependencies .. "/" .. name .. ".lua")
end
local aceDB, aceAddon = LibStub("AceDB-3.0"), LibStub:NewLibrary("AceAddon-3.0", 1)
function aceAddon:GetAddon(name) return self[name] end

local passed = 0
local function Check(condition, message)
	assert(condition, message)
	passed = passed + 1
end
local function Equal(first, second)
	if type(first) ~= type(second) then return false end
	if type(first) ~= "table" then return first == second end
	for key, value in pairs(first) do if not Equal(value, second[key]) then return false end end
	for key in pairs(second) do if first[key] == nil then return false end end
	return true
end

-- AceDB also deletes empty sections at logout. A copy made before that may still have some; they mean nothing.
local function Prune(value)
	for key, item in pairs(value) do
		if type(item) == "table" and not next(Prune(item)) then value[key] = nil end
	end
	return value
end

-- ##### The session with the original LUI ############################################################################

local function SavedOriginal()
	return {
		profileKeys = {["Me - Realm"] = "Raiding", ["Alt - Realm"] = "Healer"},
		profiles = {Raiding = {General = {DamageFont = "Kept"}}, Healer = {General = {AutoInvite = true}}},
		global = {luiconfig = {["Me - Realm"] = {IsConfigured = true}}},
		namespaces = {
			Artwork = {profiles = {
				Raiding = {Texture = "Interface\\AddOns\\LUI\\media\\a.tga", Lower = "interface/addons/lui/media/b.tga"},
				Healer = {Texture = "Interface\\AddOns\\LUI_Other\\a.tga", Icon = "Interface\\Icons\\LUI\\a"},
			}},
			Chat = {namespaces = {EditBox = {profiles = {Raiding = {height = 35}}}}},
		},
	}
end
local function StartOriginal()
	LUIDB = SavedOriginal()
	local db = aceDB:New("LUIDB", {profile = {General = {DamageFont = "Removed font", AutoInvite = false}}}, true)
	db:RegisterNamespace("Artwork", {profile = {Font = "Removed font"}})
	local chat = db:RegisterNamespace("Chat", {profile = {Font = "Removed font"}})
	local editBox = db.RegisterNamespace(chat, "EditBox", {profile = {height = 22, Font = "Removed font"}})
	Check(db.profile.General.AutoInvite == false and db:GetNamespace("Artwork").profile.Font == "Removed font"
		and editBox.profile.Font == "Removed font" and chat.profile.Font == "Removed font", "the fixture must fill in defaults")
	aceAddon.LUI = {db = db}
end

assert(loadfile("LUI_Exte_Import/Import.lua"))("LUI_Exte_Import", {})
local dialog
local function Login()
	if dialog then dialog.shown = nil end
	Fire("PLAYER_LOGIN")
	for _, frame in ipairs(frames) do if frame.buttons then dialog = frame end end
	return dialog and dialog.shown
end
local function Click(index) dialog.buttons[index].scripts.OnClick() end

-- Only LUI Exte: nothing to do.
loaded, enabled = {LUI_Exte = true}, {LUI_Exte = {[ME] = true, [OTHER] = true}, LUI = {}}
Check(not Login(), "the import addon must stay silent in a normal session")

combat = true
Check(not LUI_Exte_Import:Request() and reloads == 0 and not enabled.LUI[ME], "the import cannot start in combat")
combat = false
Check(LUI_Exte_Import:Request() and reloads == 1, "the import must reload the UI")
Check(enabled.LUI[ME] and not enabled.LUI_Exte[ME], "the import must switch to the original LUI")
Check(enabled.LUI_Exte[OTHER] and not enabled.LUI[OTHER], "other characters must keep their addons")

loaded = {LUI = true}
StartOriginal()
player = OTHER
Check(not Login(), "another character must not see a pending import")
player = ME
Check(Login(), "the import session must show its dialog")
Check(dialog.Text.text:find("Healer, Raiding", 1, true), "the dialog must list the profiles that were found")

-- Way out without copying.
Click(2)
Check(reloads == 2 and enabled.LUI_Exte[ME] and not enabled.LUI[ME], "the user must be able to return without copying")
Fire("PLAYER_LOGOUT")
Check(LUI_ExteImportDB.settings == nil and LUI_ExteImportDB.requestedBy == nil, "returning must not copy anything")

-- Copy, with the logout handlers in either order.
for _, reverse in ipairs({false, true}) do
	LUI_Exte_Import:Request()
	StartOriginal()
	Check(Login(), "the import session must show its dialog again")
	combat = true
	local before = reloads
	Click(1)
	Check(reloads == before and enabled.LUI[ME], "the copy must wait until combat ends")
	combat = false
	Click(1)
	Check(reloads == before + 1 and enabled.LUI_Exte[ME] and not enabled.LUI[ME], "copying must return to LUI Exte")
	Fire("PLAYER_LOGOUT", reverse)
	Check(Equal(LUIDB, SavedOriginal()), "the original's saved variables must stay as they were")
	Check(Equal(reverse and Prune(LUI_ExteImportDB.settings) or LUI_ExteImportDB.settings, SavedOriginal()),
		"the copy must hold every profile, character and namespace, but no default values")
	Check(LUI_ExteImportDB.settings ~= LUIDB
		and LUI_ExteImportDB.settings.namespaces.Artwork ~= LUIDB.namespaces.Artwork, "the copy must not share tables")
end
local finishedCopy = LUI_ExteImportDB.settings
LUI_ExteImportDB.settings = nil

-- The original could not start.
LUI_Exte_Import:Request()
loaded = {}
Check(Login() and not dialog.buttons[2].shown, "a failed start of the original must offer the way back")
Click(1)
Check(enabled.LUI_Exte[ME] and not enabled.LUI[ME], "the way back must enable LUI Exte")
LUI_Exte_Import:Request()
loaded = {LUI_Exte = true}
Check(not Login() and LUI_ExteImportDB.requestedBy == nil, "returning through the AddOns list must end the import")

-- Both addons enabled by hand.
loaded = {LUI = true, LUI_Exte = true}
Check(Login() and dialog.buttons[2].shown, "enabling both addons must ask which one to use")
Click(2)
Check(enabled.LUI[ME] and not enabled.LUI_Exte[ME], "the user must be able to keep the original LUI")
Login()
Click(1)
Check(enabled.LUI_Exte[ME] and not enabled.LUI[ME], "the user must be able to keep LUI Exte")

installed.LUI = nil
local before = reloads
Check(not LUI_Exte_Import:Request() and reloads == before and enabled.LUI_Exte[ME],
	"LUI Exte must stay enabled when the original is not installed")
installed.LUI = true

-- ##### LUI Exte #####################################################################################################

local popup
local lui = {L = setmetatable({}, {__index = function(_, key) return key end}), PopupDialogs = {},
	db = {global = {}}, Print = function() end,
	ShowPopup = function(_, which, text, _, data) popup = {which = which, text = text, data = data} end}
assert(loadfile("api/settingsimport.lua"))("LUI_Exte", lui)
local question = lui.PopupDialogs.LUI_IMPORT_SETTINGS

Check(not lui:TakeImportedSettings() and LUI_ExteDB == nil, "without a copy the settings must stay untouched")
LUI_ExteImportDB.settings = finishedCopy
Check(lui:TakeImportedSettings() and LUI_ExteImportDB.settings == nil, "a finished copy must be taken exactly once")
local artwork = LUI_ExteDB.namespaces.Artwork.profiles
Check(artwork.Raiding.Texture == "Interface\\AddOns\\LUI_Exte\\media\\a.tga"
	and artwork.Raiding.Lower == "interface/addons/LUI_Exte/media/b.tga", "stored media paths must point to the new folder")
Check(artwork.Healer.Texture == "Interface\\AddOns\\LUI_Other\\a.tga" and artwork.Healer.Icon == "Interface\\Icons\\LUI\\a",
	"other paths must stay as they are")
Check(Equal(LUIDB, SavedOriginal()), "rewriting paths must not reach the original's saved variables")
local db = aceDB:New("LUI_ExteDB", {profile = {General = {DamageFont = "NotoSans-SCB"}}}, true)
Check(db:GetCurrentProfile() == "Raiding" and db.profile.General.DamageFont == "Kept"
	and LUI_ExteDB.profileKeys["Alt - Realm"] == "Healer", "every character must keep its profile")
db:SetProfile("Healer")
Check(db.profile.General.DamageFont == "NotoSans-SCB", "unset values must use the defaults of LUI Exte")

-- First start: ask until answered.
Check(not lui:OfferSettingsImport() and not popup, "the import must only be offered on the first start")
lui.db.global.OfferSettingsImport = true
installed.LUI = nil
Check(not lui:OfferSettingsImport() and not popup, "the import must not be offered without the original LUI")
installed.LUI = true
local declined = 0
Check(lui:OfferSettingsImport(function() declined = declined + 1 end) and popup.text == "Core_Import_Offer",
	"the first start must offer the import")
question.OnCancel(nil, popup.data)
Check(declined == 1 and not lui:OfferSettingsImport(), "declining must continue the first start and be final")

lui.db.global.OfferSettingsImport = true
combat = true
Check(question.OnAccept() and lui.db.global.OfferSettingsImport, "accepting in combat must keep the question open")
combat = false
Check(not question.OnAccept() and not lui.db.global.OfferSettingsImport and enabled.LUI[ME], "accepting must start the import")

popup = nil
lui:ImportSettings()
Check(popup.text == "Core_Import_Overwrite", "/lui import must warn before replacing settings")
popup, LUI_Exte_Import = nil, nil
lui:ImportSettings()
Check(not popup, "/lui import needs the import addon")

io.write("Settings import checks passed: " .. passed .. "\n")
