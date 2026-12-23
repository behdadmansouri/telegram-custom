# CI smoke test of the installer and the portable zip: install silently, run,
# and prove the app keeps to its own folder, links and registry keys while
# decoys stand in for the official Telegram. Then uninstall.
# Only for a throwaway machine: it writes to the current user's profile.
# Usage: pwsh smoke.ps1 -Setup <setup.exe> -Portable <zip>
param([Parameter(Mandatory)] [string] $Setup, [Parameter(Mandatory)] [string] $Portable)
$ErrorActionPreference = 'Stop'

$ours = Join-Path $env:APPDATA 'Telegram Custom'
$official = Join-Path $env:APPDATA 'Telegram Desktop'
$programs = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
$uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{ABFC8282-C77C-4258-ACA7-E0F184637739}_is1'
$failed = 0

function Check([string] $what, [bool] $ok) {
    if ($ok) { Write-Host "ok    $what" } else { Write-Host "::error::smoke test: $what"; $script:failed++ }
}
function LinkCommand([string] $protocol) {
    (Get-ItemProperty -LiteralPath "HKCU:\Software\Classes\$protocol\shell\open\command" -ErrorAction SilentlyContinue).'(default)'
}
function RunSetup([string[]] $more) {
    $all = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') + $more
    (Start-Process -FilePath $Setup -ArgumentList $all -Wait -PassThru).ExitCode
}
# Starts the app, expects it alive after 20 s with its data in $folder, kills it.
function RunApp([string] $exe, [string] $folder) {
    $app = Start-Process -FilePath $exe -PassThru
    Start-Sleep -Seconds 20
    Check "alive after 20 s ($exe)" (-not $app.HasExited)
    if ($app.HasExited) { Write-Host "exit code $($app.ExitCode)" }
    Check "data folder is $folder\tdata" (Test-Path -LiteralPath (Join-Path $folder 'tdata'))
    $script:log = Get-ChildItem -LiteralPath $folder -Filter 'log*.txt' -ErrorAction SilentlyContinue |
        Get-Content -Raw -ErrorAction SilentlyContinue | Out-String
    Write-Host "--- log`n$log---"
    Get-Process -Name TelegramCustom, TelegramWidgetHelper -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 2
}

# Stand-ins for the official app: its tg:// handler, its Start Menu link and a
# folder it is installed in.
Check 'clean start: no official data folder' (-not (Test-Path -LiteralPath $official))
$decoyCommand = "`"$env:SystemRoot\System32\notepad.exe`"  -- `"%1`""
$null = New-Item -Path 'HKCU:\Software\Classes\tg\shell\open\command' -Force -Value $decoyCommand
$decoyLink = Join-Path $programs 'Telegram.lnk'
Set-Content -LiteralPath $decoyLink -Value 'decoy'
$decoyFolder = Join-Path $env:RUNNER_TEMP 'official'
$null = New-Item -ItemType Directory -Path $decoyFolder -Force
Set-Content -LiteralPath (Join-Path $decoyFolder 'Telegram.exe') -Value 'decoy'

Check 'refuses to install over the official app' ((RunSetup @("/DIR=`"$decoyFolder`"")) -ne 0)
Check 'nothing was put there' (-not (Test-Path -LiteralPath (Join-Path $decoyFolder 'TelegramCustom.exe')))

$setupLog = Join-Path $env:RUNNER_TEMP 'setup.log'
$code = RunSetup @("/LOG=`"$setupLog`"")
Check "silent install (exit code $code)" ($code -eq 0)
if ($code -ne 0) { Get-Content -LiteralPath $setupLog -Tail 40 -ErrorAction SilentlyContinue }
$exe = Join-Path $ours 'TelegramCustom.exe'
Check 'installed for this user' (Test-Path -LiteralPath $exe)
Check 'own uninstall entry' (Test-Path -LiteralPath $uninstallKey)
Check 'no updater shipped' (-not (Test-Path -LiteralPath (Join-Path $ours 'Updater.exe')))
if ($failed) { exit 1 }

RunApp $exe $ours
Check 'own AppUserModelID, Start Menu link accepted' ($log -match 'AppUserModelID: TelegramCustom\.TelegramCustom\s')
Check 'tg:// still opens the other app' ((LinkCommand 'tg') -eq $decoyCommand)
Check 'ton:// was free, so it is ours' ((LinkCommand 'ton') -like '*TelegramCustom.exe*')
Check 'own link handler name' ([bool] (LinkCommand 'tgcustom.tg'))
Check 'no official handler name' (-not (LinkCommand 'tdesktop.tg'))

$uninstaller = Join-Path $ours 'unins000.exe'
$code = (Start-Process -FilePath $uninstaller -ArgumentList '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -Wait -PassThru).ExitCode
Check "silent uninstall (exit code $code)" ($code -eq 0)
foreach ($i in 1..20) { if (Test-Path -LiteralPath $ours) { Start-Sleep -Seconds 1 } }
Check 'folder removed' (-not (Test-Path -LiteralPath $ours))
Check 'uninstall entry removed' (-not (Test-Path -LiteralPath $uninstallKey))
Check 'our ton:// removed' (-not (LinkCommand 'ton'))
Check 'own registry key removed' (-not (Test-Path -LiteralPath 'HKCU:\Software\TelegramCustom'))
Check 'tg:// of the other app kept' ((LinkCommand 'tg') -eq $decoyCommand)

$unpacked = Join-Path $env:RUNNER_TEMP 'portable'
Expand-Archive -LiteralPath $Portable -DestinationPath $unpacked -Force
$folder = Join-Path $unpacked 'Telegram Custom'
RunApp (Join-Path $folder 'TelegramCustom.exe') $folder
Check 'portable: nothing in AppData' (-not (Test-Path -LiteralPath $ours))

Check "the official app's Start Menu link is untouched" ((Get-Content -LiteralPath $decoyLink -Raw).Trim() -eq 'decoy')
Check "the official app's data folder was never created" (-not (Test-Path -LiteralPath $official))
if ($failed) { Write-Host "$failed check(s) failed"; exit 1 }
Write-Host 'all checks passed'
