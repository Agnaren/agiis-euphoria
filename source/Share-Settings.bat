<# : Share-Settings.bat - Agii's Euphoria, made by Agnar. Export and import named saves.
@echo off
setlocal
set "DR_SELF=%~f0"
set "DR_ARG=%~1"
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "iex ([IO.File]::ReadAllText($env:DR_SELF))"
exit /b %errorlevel%
#>
# ---------------------------------------------------------------------------------------------
# Agii's Euphoria - Share Settings
# Saves you made in the mod's menu (F1 > Save > Save as...) live in scripts\.data\agiis_euphoria.json.
#   Export: writes one save to a small .ragdoll text file you can send to someone.
#   Import: adds a .ragdoll file someone sent you to your saves (it does not change your settings
#           until you load it in the game).
# Only runs while the game is closed: the game keeps the file open and would write over the import.
# Nothing is downloaded or sent anywhere. A backup of your file is made before every import.
# ---------------------------------------------------------------------------------------------
$ErrorActionPreference = 'Stop'
try { $Host.UI.RawUI.WindowTitle = 'Agii''s Euphoria - Share Settings' } catch {}
$MOD = 'Agii''s Euphoria'
$MAX_SAVES = 12
$here = Split-Path -Parent $env:DR_SELF

function Say([string]$t, [string]$c) { if ($c) { Write-Host $t -ForegroundColor $c } else { Write-Host $t } }
function Quit { Say ''; [void](Read-Host 'Press Enter to close'); exit }

# the game folder: the one with scripts\agiis_euphoria.luau (this folder or the one above)
$game = $null
foreach ($d in @($here, (Split-Path -Parent $here))) {
    if (-not $d) { continue }
    if ((Test-Path -LiteralPath (Join-Path $d 'scripts\agiis_euphoria.luau')) -or
        (Test-Path -LiteralPath (Join-Path $d 'scripts\.data\agiis_euphoria.json'))) { $game = $d; break }
}
Say ''
Say '  AGII''S EUPHORIA - SHARE SETTINGS' Cyan
Say '  ---------------------------------'
if (-not $game) {
    Say '  Can''t find the mod.' Red
    Say '  Put Share-Settings.bat in your game folder: the folder with the "scripts" folder'
    Say '  that has agiis_euphoria.luau in it.'
    Quit
}
$dataDir = Join-Path $game 'scripts\.data'
$store = Join-Path $dataDir 'agiis_euphoria.json'
$shareDir = Join-Path $here 'Euphoria settings'
$version = ''
try {
    $first = Get-Content -LiteralPath (Join-Path $game 'scripts\agiis_euphoria.luau') -TotalCount 1
    if ($first -match 'v(\d+(\.\d+)*)') { $version = $Matches[1] }
} catch {}

# the game must be closed
function Test-GameRunning {
    $names = @()
    $manifest = Join-Path $game '.vise-install-manifest.json'
    if (Test-Path -LiteralPath $manifest) {
        try { $names = @(([IO.File]::ReadAllText($manifest) | ConvertFrom-Json).runner_exes) } catch {}
    }
    foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) {
        if ($names -contains ($p.ProcessName + '.exe')) { return $true }
        try {
            if ($p.Path -and $p.Path.StartsWith($game.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { return $true }
        } catch {}
    }
    return $false
}
if (Test-GameRunning) {
    Say '  The game is running. Close it first, then start this again.' Yellow
    Say '  (The game keeps your settings file open and would write over the changes.)'
    Quit
}

# ---- the settings file (flat JSON) ----
function Read-Store {
    $map = New-Object 'System.Collections.Generic.Dictionary[string,object]'
    if (Test-Path -LiteralPath $store) {
        $text = [IO.File]::ReadAllText($store)
        if ($text.Trim()) {
            $obj = $text | ConvertFrom-Json
            foreach ($p in $obj.PSObject.Properties) { $map[$p.Name] = $p.Value }
        }
    }
    return ,$map
}
function ConvertTo-JsonText($v) {
    if ($null -eq $v) { return 'null' }
    if ($v -is [bool]) { if ($v) { return 'true' } else { return 'false' } }
    if ($v -is [string]) {
        $s = $v.Replace('\', '\\').Replace('"', '\"')
        $s = [regex]::Replace($s, '[\x00-\x1f]', { param($m) '\u{0:x4}' -f [int][char]$m.Value })
        return '"' + $s + '"'
    }
    if ($v -is [int] -or $v -is [long] -or $v -is [double] -or $v -is [decimal] -or $v -is [single]) {
        $d = [double]$v
        if ([double]::IsNaN($d) -or [double]::IsInfinity($d)) { return '0' }
        return $d.ToString('R', [Globalization.CultureInfo]::InvariantCulture)
    }
    return ($v | ConvertTo-Json -Compress -Depth 20)
}
function Write-Store($map) {
    $keys = New-Object 'System.Collections.Generic.List[string]'
    foreach ($k in $map.Keys) { $keys.Add($k) }
    $keys.Sort([StringComparer]::Ordinal)
    $parts = New-Object 'System.Collections.Generic.List[string]'
    foreach ($k in $keys) { $parts.Add((ConvertTo-JsonText $k) + ':' + (ConvertTo-JsonText $map[$k])) }
    $json = '{' + [string]::Join(',', $parts) + '}'
    if (-not (Test-Path -LiteralPath $dataDir)) { [void](New-Item -ItemType Directory -Path $dataDir) }
    $tmp = $store + '.new'
    [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding $false))
    [void]([IO.File]::ReadAllText($tmp) | ConvertFrom-Json)   # reads back fine before it replaces the real one
    Move-Item -LiteralPath $tmp -Destination $store -Force
}
function Get-Names($map) {
    $list = New-Object 'System.Collections.Generic.List[string]'
    if ($map.ContainsKey('save_names') -and $map['save_names'] -is [string]) {
        foreach ($n in $map['save_names'].Split('|')) {
            if ($n -and $list.Count -lt $MAX_SAVES -and -not (@($list) -icontains $n)) { $list.Add($n) }
        }
    }
    return ,$list
}
# a save name as the mod stores it: plain letters, none of | = ; , 20 at most
function Get-CleanName($n) {
    if ($null -eq $n) { return '' }
    $n = [regex]::Replace([string]$n, '[^\x20-\x7e]|[|=;]', '').Trim()
    if ($n.Length -gt 20) { $n = $n.Substring(0, 20).Trim() }
    return $n
}
function Get-FileName($n) { return ([regex]::Replace($n, '[\\/:*?"<>|]', '_')).Trim(' .') }

# ---- export ----
function Do-Export {
    $map = Read-Store
    $names = Get-Names $map
    if ($names.Count -eq 0) {
        Say '  You have no saves yet. In the game: F1 > Save tab > "Save as...".' Yellow
        return
    }
    Say ''
    Say '  Your saves:'
    for ($i = 0; $i -lt $names.Count; $i++) { Say ('   {0,2}) {1}' -f ($i + 1), $names[$i]) }
    $pick = ([string](Read-Host '  Number of the save to export (Enter = back)')).Trim()
    if (-not $pick) { return }
    $n = 0
    if (-not [int]::TryParse($pick, [ref]$n) -or $n -lt 1 -or $n -gt $names.Count) { Say '  No save with that number.' Yellow; return }
    $name = $names[$n - 1]
    $data = $map['save:' + $name]
    if (-not ($data -is [string]) -or -not $data) { Say ('  "' + $name + '" is empty.') Yellow; return }
    if (-not (Test-Path -LiteralPath $shareDir)) { [void](New-Item -ItemType Directory -Path $shareDir) }
    $fname = Get-FileName $name
    if (-not $fname) { $fname = 'settings' }
    $file = Join-Path $shareDir ($fname + '.ragdoll')
    $text = "{`r`n" +
        '  "mod": ' + (ConvertTo-JsonText $MOD) + ",`r`n" +
        '  "format": 1,' + "`r`n" +
        '  "version": ' + (ConvertTo-JsonText $version) + ",`r`n" +
        '  "name": ' + (ConvertTo-JsonText $name) + ",`r`n" +
        '  "settings": ' + (ConvertTo-JsonText $data) + "`r`n}`r`n"
    [IO.File]::WriteAllText($file, $text, (New-Object Text.UTF8Encoding $false))
    Say ''
    Say ('  Exported "' + $name + '" to:') Green
    Say ('  ' + $file)
    Say '  Send that file to a friend. They import it with Share-Settings.bat.'
    if (-not $env:DR_NO_EXPLORER) { try { Start-Process explorer.exe -ArgumentList ('/select,"' + $file + '"') } catch {} }
}

# ---- import ----
function Do-Import([string]$file) {
    if (-not $file) {
        $found = @()
        foreach ($d in @($here, $shareDir, (Join-Path $env:USERPROFILE 'Downloads'), (Join-Path $env:USERPROFILE 'Desktop'))) {
            if ($d -and (Test-Path -LiteralPath $d)) {
                $found += @(Get-ChildItem -LiteralPath $d -Filter '*.ragdoll' -File -ErrorAction SilentlyContinue)
            }
        }
        $found = @($found | Sort-Object FullName -Unique)
        Say ''
        if ($found.Count -gt 0) {
            Say '  .ragdoll files found (here, Euphoria settings, Downloads, Desktop):'
            for ($i = 0; $i -lt $found.Count; $i++) { Say ('   {0,2}) {1}   ({2})' -f ($i + 1), $found[$i].Name, $found[$i].DirectoryName) }
            $pick = ([string](Read-Host '  Number, or drag a .ragdoll file into this window and press Enter (Enter = back)')).Trim()
        } else {
            Say '  No .ragdoll files in this folder, Downloads or Desktop.'
            $pick = ([string](Read-Host '  Drag a .ragdoll file into this window and press Enter (Enter = back)')).Trim()
        }
        if (-not $pick) { return }
        $n = 0
        if ([int]::TryParse($pick, [ref]$n) -and $n -ge 1 -and $n -le $found.Count) { $file = $found[$n - 1].FullName }
        else { $file = $pick.Trim('"', ' ', "'") }
    }
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { Say ('  File not found: ' + $file) Yellow; return }
    if ((Get-Item -LiteralPath $file).Length -gt 100000) { Say '  That file is too big to be a .ragdoll file.' Red; return }
    try { $obj = [IO.File]::ReadAllText($file) | ConvertFrom-Json } catch { Say '  That is not an Agii''s Euphoria settings file.' Red; return }
    $data = $obj.settings
    if ($obj.mod -ne $MOD -or -not ($data -is [string])) { Say '  That is not an Agii''s Euphoria settings file.' Red; return }
    # only key=number / key=true / key=false pairs: nothing else can get in
    if ($data.Length -gt 20000 -or $data -cnotmatch '^[a-z0-9_]+=(-?\d+(\.\d+)?|true|false)(;[a-z0-9_]+=(-?\d+(\.\d+)?|true|false))*;?$') {
        Say '  The file is damaged (its settings don''t read right). Nothing was imported.' Red
        return
    }
    $name = Get-CleanName $obj.name
    if (-not $name) { $name = Get-CleanName ([IO.Path]::GetFileNameWithoutExtension($file)) }
    if (-not $name) { $name = 'Imported' }
    $map = Read-Store
    $names = Get-Names $map
    while ($true) {
        $same = @($names | Where-Object { $_ -ieq $name })
        if ($same.Count -eq 0) { break }
        $ans = ([string](Read-Host ('  You already have a save named "' + $same[0] + '". Replace it? Y = replace, N = give it another name'))).Trim()
        if ($ans -match '^[Yy]') { $name = $same[0]; break }
        $new = Get-CleanName ([string](Read-Host '  New name (20 letters at most, Enter = cancel)'))
        if (-not $new) { Say '  Nothing was imported.'; return }
        $name = $new
    }
    $isNew = -not (@($names) -icontains $name)
    if ($isNew -and $names.Count -ge $MAX_SAVES) {
        Say ('  You have ' + $MAX_SAVES + ' saves, the most the mod keeps. Delete one in the game first') Yellow
        Say '  (F1 > Save tab > pick a save > F), then import again.'
        return
    }
    # a backup of the settings file before it changes
    if (Test-Path -LiteralPath $store) {
        if (-not (Test-Path -LiteralPath $shareDir)) { [void](New-Item -ItemType Directory -Path $shareDir) }
        $backup = Join-Path $shareDir ('backup ' + (Get-Date -Format 'yyyy-MM-dd HHmmss') + ' agiis_euphoria.json')
        Copy-Item -LiteralPath $store -Destination $backup
    }
    $map['save:' + $name] = $data
    if ($isNew) { $names.Add($name) }
    $map['save_names'] = [string]::Join('|', $names)
    Write-Store $map
    Say ''
    Say ('  Imported as "' + $name + '".') Green
    if ($obj.version) { Say ('  (Made with version ' + $obj.version + ' of the mod.)') }
    Say '  In the game: F1 > Save tab > pick it and press Enter to load it.'
    Say '  Settings the file doesn''t have stay as they are. Your menu key never changes.'
}

# ---- start ----
try {
    if ($env:DR_ARG -and $env:DR_ARG.ToLower().EndsWith('.ragdoll')) {
        Do-Import $env:DR_ARG
        Quit
    }
    while ($true) {
        Say ''
        Say '   1) Export a save (make a file to share)'
        Say '   2) Import a .ragdoll file'
        Say '   Q) Quit'
        $c = Read-Host '  Choose'
        if ($null -eq $c) { break }   # no keyboard (input closed)
        $c = $c.Trim()
        if ($c -eq '1') { Do-Export }
        elseif ($c -eq '2') { Do-Import '' }
        elseif ($c -match '^[Qq]?$') { break }
    }
} catch {
    Say ''
    Say ('  Something went wrong: ' + $_.Exception.Message) Red
    Say '  Your settings file was not changed (or a backup is in the "Euphoria settings" folder).'
    Quit
}
