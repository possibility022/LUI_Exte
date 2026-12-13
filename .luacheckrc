-- luacheck config for LUI. Run it through tests/run.sh, or `luacheck .` from the repo root.
-- The WoW API has thousands of globals, so reading undefined globals (113) is
-- allowed. Writing globals (111/112) is still reported: a stray global leaks into
-- the shared UI environment and can cause taint or clash with other addons.
std = "lua51"
max_line_length = false
exclude_files = {
	"libs/",
	"api/oUF13/",   -- embedded upstream oUF, kept unmodified
	"api/emmy/",    -- LuaLS annotation stubs, never loaded by the client
	"tests/",       -- fixtures define WoW globals on purpose
	".luacheckrc",
}
ignore = {
	"113",          -- accessing an undefined (WoW API) global
	"212",          -- unused argument (callbacks have fixed signatures)
	"213",          -- unused loop variable
	"542",          -- empty if branch
	"61.",          -- whitespace
	"42.", "43.",   -- shadowing
}

-- Globals LUI owns: the addon object, saved variables and named frames.
globals = {
	"LUI",
	"LUIDB",
	"LUIDiagnosticsDB",
	"ChatAlphaAnchor",
}

-- WoW's extensions to the standard library.
read_globals = {
	string = { fields = { "split", "trim", "join" } },
	table = { fields = { "wipe", "unpack" } }, -- unpack: used only as a fallback for the global
}

-- Optional raid-frame setup writes VuhDo's own profile globals by design
-- (it creates a separate LUI profile copy; see AGENTS.md).
files["LUIOptions/RaidFrames.lua"] = {
	globals = { "VUHDO_CONFIG", "VUHDO_CURRENT_PROFILE", "VUHDO_IS_DEFAULT_PROFILE" },
}
