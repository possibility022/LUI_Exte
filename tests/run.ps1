# Windows counterpart of tests/run.sh (offline checks, LuaJIT instead of lua5.1).
#   tests\run.ps1                 run every tests\*.lua, then luacheck
#   tests\run.ps1 bags colors     run only the named tests, then luacheck
# Ace3 files for setup_profiles.lua and snippets.lua come from $env:ACE3_DIR, or else from the
# installed LUI_Exte\libs (or the original LUI\libs) folder of the Forever client (Foundry is
# skipped). They are copied flat into a temp folder that is passed as arg 1 and deleted at the end.
# Exit code: 0 = everything passed, 1 = a test or luacheck failed.
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Tests)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

function Find-Tool([string]$name) {
	$local = Join-Path $env:LOCALAPPDATA "Programs\LuaJIT\bin\$name.exe"
	if (Test-Path $local) { return $local }
	$cmd = Get-Command $name -ErrorAction SilentlyContinue
	if ($cmd) { return $cmd.Source }
	return $null
}

$luajit = Find-Tool 'luajit'
if (-not $luajit) { Write-Host 'luajit not found (expected in %LOCALAPPDATA%\Programs\LuaJIT\bin or on PATH)'; exit 1 }
$luacheck = Find-Tool 'luacheck'

$aceSource = $env:ACE3_DIR
if (-not $aceSource) {
	$addOns = 'D:\Battlenet\World of Warcraft\_forever_\Interface\AddOns'
	$aceSource = Join-Path $addOns 'LUI_Exte\libs'
	if (-not (Test-Path $aceSource)) { $aceSource = Join-Path $addOns 'LUI\libs' }
}

$failures = 0
$aceFlat = Join-Path ([IO.Path]::GetTempPath()) ('lui-ace3-' + [guid]::NewGuid().ToString('N'))

try {
	New-Item -ItemType Directory -Path $aceFlat | Out-Null
	if (Test-Path $aceSource) {
		Get-ChildItem -Path $aceSource -Recurse -Filter '*.lua' -File |
			Where-Object { $_.FullName -notmatch '[\\/]Foundry[^\\/]*[\\/]' } |
			ForEach-Object { Copy-Item $_.FullName (Join-Path $aceFlat $_.Name) -Force }
	} else {
		Write-Host "WARNING: Ace3 source not found: $aceSource (setup_profiles/snippets will fail)"
	}

	if ($Tests -and $Tests.Count -gt 0) {
		$files = @($Tests | ForEach-Object { "tests\" + ($_ -replace '\.lua$', '') + '.lua' })
	} else {
		$files = @(Get-ChildItem -Path 'tests' -Filter '*.lua' -File | Sort-Object Name | ForEach-Object { "tests\$($_.Name)" })
	}

	foreach ($file in $files) {
		if (-not (Test-Path $file)) { Write-Host ("FAIL  {0}: no such test" -f $file); $failures++; continue }
		$name = Split-Path $file -Leaf
		$prev = $ErrorActionPreference
		$ErrorActionPreference = 'Continue'
		$out = & $luajit $file $aceFlat 2>&1 | ForEach-Object { "$_" }
		$code = $LASTEXITCODE
		$ErrorActionPreference = $prev
		$last = if ($out) { @($out)[-1] } else { '' }
		if ($code -eq 0) {
			Write-Host ("ok    {0,-28} {1}" -f $name, $last)
		} else {
			Write-Host ("FAIL  {0}" -f $name)
			@($out) | ForEach-Object { Write-Host "      $_" }
			$failures++
		}
	}

	if ($luacheck) {
		$prev = $ErrorActionPreference
		$ErrorActionPreference = 'Continue'
		$lint = & $luacheck . -q --codes --no-color 2>&1 | ForEach-Object { "$_" }
		$code = $LASTEXITCODE
		$ErrorActionPreference = $prev
		if ($code -eq 0) {
			Write-Host ("ok    luacheck                     {0}" -f (@($lint)[-1]))
		} else {
			Write-Host 'FAIL  luacheck'
			@($lint) | ForEach-Object { Write-Host "      $_" }
			$failures++
		}
	} else {
		Write-Host 'WARNING: luacheck.exe not found, lint skipped'
	}
} finally {
	if (Test-Path $aceFlat) { Remove-Item $aceFlat -Recurse -Force }
}

Write-Host ''
if ($failures -gt 0) { Write-Host "$failures check(s) failed"; exit 1 }
Write-Host 'All checks passed'
exit 0
