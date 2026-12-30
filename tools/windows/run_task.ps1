# From SSH: runs run_windows.ps1 as a one-time scheduled task in the logged-in desktop session (a game started straight from SSH
# runs in session 0 and can't open a window) and prints what it said.
param([string]$Work = "$env:TEMP\gmwater", [string]$TaskName = 'gmwater_test', [int]$Seconds = 300, [string]$Project = '', [switch]$Shots, [switch]$NoBuild)
$script = Join-Path $PSScriptRoot 'run_windows.ps1'
New-Item -ItemType Directory -Force $Work | Out-Null
$log = "$Work\task.log"; $done = "$Work\task.done"; $wrap = "$Work\task_wrap.ps1"
Remove-Item $log, $done -ErrorAction SilentlyContinue
$more = "$(if ($Shots) { ' -Shots' })$(if ($NoBuild) { ' -NoBuild' })"
Set-Content -Path $wrap -Encoding ascii -Value "Start-Transcript -Path `"$log`" -Force | Out-Null`r`n& '$script' -Work '$Work' -Seconds $Seconds -Project '$Project'$more`r`nStop-Transcript | Out-Null`r`nSet-Content -Path `"$done`" -Value done"
schtasks /Create /TN $TaskName /TR "powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File $wrap" /SC ONCE /ST 00:00 /RU $env:USERNAME /IT /F | Out-Null
schtasks /Run /TN $TaskName | Out-Null
$t0 = Get-Date
while (-not (Test-Path $done) -and ((Get-Date) - $t0).TotalSeconds -lt ($Seconds + 400)) { Start-Sleep -Seconds 1 }
schtasks /Delete /TN $TaskName /F | Out-Null
if (Test-Path $log) { Get-Content $log } else { 'no output: is anyone logged on?' }
