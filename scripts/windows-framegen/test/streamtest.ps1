# Needs FRAMELACE_PS5_IP (the console's LAN address) for the ping log.
if (-not $env:FRAMELACE_PS5_IP) { throw 'Set FRAMELACE_PS5_IP to the PS5 address' }
# Starts the local build, pings the PS5 every 100 ms while it streams, then summarizes.
$env:QT_FORCE_STDERR_LOGGING = '1'
$logdir = "$env:APPDATA\Chiaki\Chiaki\log"
$before = (Get-ChildItem "$logdir\chiaki_session_*.log" | Sort-Object LastWriteTime -Descending | Select-Object -First 1).Name
$proc = Start-Process "$PSScriptRoot\..\..\..\chiaki-ng-Win\chiaki.exe" -RedirectStandardError "$env:TEMP\fl-new3.log" -PassThru
$ping = New-Object System.Net.NetworkInformation.Ping
$ok = 0; $to = 0; $slow = 0; $tl = @()
$end = (Get-Date).AddSeconds(150)
while ((Get-Date) -lt $end -and -not $proc.HasExited) {
    $t0 = Get-Date
    $r = $ping.Send($env:FRAMELACE_PS5_IP, 200)
    if ($r.Status -eq 'Success') { $ok++; if ($r.RoundtripTime -gt 30) { $slow++ } } else { $to++; $tl += (Get-Date -Format 'HH:mm:ss.f') }
    $d = 100 - ((Get-Date) - $t0).TotalMilliseconds
    if ($d -gt 0) { Start-Sleep -Milliseconds $d }
}
"app_exited_early=$($proc.HasExited)"
"ping ok=$ok timeout=$to slow(>30ms)=$slow timeouts@: $(($tl | Select-Object -First 40) -join ' ')"
$f = Get-ChildItem "$logdir\chiaki_session_*.log" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($f.Name -eq $before) { 'no new session log'; return }
$c = { param($p) (Select-String -Path $f.FullName -Pattern $p | Measure-Object).Count }
"log=$($f.Name) fgmeasure=$(& $c 'fgmeasure') missing=$(& $c 'Missing unit') fecfail=$(& $c 'FEC failed$') idr=$(& $c 'requesting IDR') dropping_av=$(& $c 'dropping AV packet')"
"loss%: " + ((Select-String -Path $f.FullName -Pattern 'measured=([\d.]+)%' | ForEach-Object { $_.Matches[0].Groups[1].Value }) -join ',')
"missing@: " + ((Select-String -Path $f.FullName -Pattern 'FEC failed$' | ForEach-Object { $_.Line.Substring(12, 10) }) -join ' ')
Select-String -Path $f.FullName -Pattern 'fgmeasure' | ForEach-Object { ($_.Line -replace ' lat_avg.*img_gap_p50', ' gap_p50' -replace ' presents=.*gpu=', ' gpu=' -replace ' gpu_avg.*', '') }
