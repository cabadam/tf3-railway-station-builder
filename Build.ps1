param([string]$GamePath = 'D:\SteamLibrary\steamapps\common\Transport Fever 3', [string]$Destination = (Join-Path $PSScriptRoot 'build\cabad_mixed_station'))
$ErrorActionPreference = 'Stop'
$archivePath = Join-Path $GamePath 'base\content\stations\rail.zip'
if (!(Test-Path -LiteralPath $archivePath)) { throw "Unable to locate TF3 rail resources at $archivePath" }
Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [IO.Compression.ZipFile]::OpenRead($archivePath)
try {
    $entry = $archive.GetEntry('rail/modular_station/modular_station.script.lua')
    if (!$entry) { throw 'The installed game has a different station script layout.' }
    $reader = [IO.StreamReader]::new($entry.Open())
    try { $native = $reader.ReadToEnd() } finally { $reader.Dispose() }
} finally { $archive.Dispose() }
$width = 'local forwardDist = 15'
$hook = 'modulesutil.addAutoSnap(params, result)'
$terminate = 'result.terminateConstructionHook = function()'
$legacy = 'legacytransportnetworks.addLaneLists(result, true)'
if (!$native.Contains($width) -or !$native.Contains($hook) -or !$native.Contains($terminate) -or !$native.Contains($legacy)) { throw 'The game station script has changed. The mod adapter needs updating.' }
# Make the base resource references absolute to the game namespace and widen the independent station grid.
$native = $native.Replace('"/', '"::/').Replace($width, 'local forwardDist = 65').Replace('local jMin = trainstationutil.stationYMin','local jMin = -24').Replace('local jMax = trainstationutil.stationYMax','local jMax = 24').Replace('offset = 200000 ', 'offset = i >= 30 and 600000 or 200000 ')
$native = 'local mixedApproaches = require "cabad_mixed_station::/mixed_station/approaches.lua"' + "`n" + 'local mixedResources = require "cabad_mixed_station::/mixed_station/resources.lua"' + "`n" + $native
$native = $native.Replace($hook, $hook + "`n`t`t`tif not params.ms_separate_approaches then mixedApproaches.add(result, params) end")
$native = $native.Replace($terminate, $terminate + "`n`t`t`tmixedResources.normalize(result)")
$native = $native.Replace('result.connector = {}', 'local getConnector,allConnectors; result.connector,getConnector,allConnectors = mixedResources.connectorStore()')
$native = $native.Replace('for i, k in pairs(result.connector) do', 'for i, k in ipairs(allConnectors()) do')
$connectorReads = @{
    '1000 * (coordI+1) + 100 * coordJ + l' = 'coordI+1,coordJ,l'
    '1000 * (coordI-1) + 100 * coordJ + l' = 'coordI-1,coordJ,l'
    '1000 * (coordI) + 100 * coordJ + l - 1' = 'coordI,coordJ,l-1'
    '1000 * (coordI) + 100 * coordJ + l + 1' = 'coordI,coordJ,l+1'
    '1000 * (i) + 100 * (j-1) + 7' = 'i,j-1,7'
    '1000 * (i) + 100 * (startIndexL[1]+1) + 0' = 'i,startIndexL[1]+1,0'
    '1000 * (i) + 100 * (startIndexL[1]-2) + 7' = 'i,startIndexL[1]-2,7'
    '1000 * (i) + 100 * (startIndexL[#startIndexL]+1) + 0' = 'i,startIndexL[#startIndexL]+1,0'
    '1000 * (i) + 100 * (startIndexR[1]+1) + 0' = 'i,startIndexR[1]+1,0'
    '1000 * (i) + 100 * (startIndexR[1]-2) + 7' = 'i,startIndexR[1]-2,7'
    '1000 * (i) + 100 * (startIndexR[#startIndexR]+1) + 0' = 'i,startIndexR[#startIndexR]+1,0'
}
foreach($read in $connectorReads.Keys){$native=$native.Replace('result.connector['+$read+']','getConnector('+$connectorReads[$read]+')')}
$native=$native.Replace('return result.occupied[side][(j-jMin)*4+k]', 'return result.occupied[side][(j-(side >= 3 and trainstationutil.stationYMin or jMin))*4+k]')
$native = $native.Replace($legacy, "mixedResources.normalize(result)`n`t`t`t" + $legacy + "`n`t`t`tmixedResources.normalize(result)")
New-Item -ItemType Directory -Path $Destination -Force | Out-Null
Copy-Item -Path (Join-Path $PSScriptRoot 'source\*') -Destination $Destination -Recurse -Force
Set-Content -LiteralPath (Join-Path $Destination 'content\mixed_station\native_station.script.lua') -Value $native -Encoding utf8NoBOM
$content = Join-Path $Destination 'content'
$files = @(Get-ChildItem -LiteralPath $content -Recurse -File | ForEach-Object { [IO.Path]::GetRelativePath($content,$_.FullName).Replace('\','/') } | Sort-Object)
@{ archives = $null; files = $files } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $Destination '_content.json') -Encoding utf8NoBOM
Write-Host "Built Mixed Station Builder at $Destination"




