# Needs FRAMELACE_PS5_IP (the console's LAN address) for the ping log.
if (-not $env:FRAMELACE_PS5_IP) { throw 'Set FRAMELACE_PS5_IP to the PS5 address' }
# Starts the local build and pings the PS5 every ~10 ms while it streams.
# Ping times are in QueryPerformanceCounter microseconds, the same clock as
# chiaki_time_now_monotonic_us(), so they line up with "[takion] rx_gap ... ending at <us>".
$env:QT_FORCE_STDERR_LOGGING = '1'
$out = "$env:TEMP\pings.csv"
$proc = Start-Process "$PSScriptRoot\..\..\..\chiaki-ng-Win\chiaki.exe" -RedirectStandardError "$env:TEMP\fl-gap.log" -PassThru
$freq = [System.Diagnostics.Stopwatch]::Frequency
$ping = New-Object System.Net.NetworkInformation.Ping
$rows = New-Object System.Collections.Generic.List[string]
$end = (Get-Date).AddSeconds(150)
while ((Get-Date) -lt $end -and -not $proc.HasExited) {
    $t0 = [System.Diagnostics.Stopwatch]::GetTimestamp()
    $r = $ping.Send($env:FRAMELACE_PS5_IP, 300)
    $t1 = [System.Diagnostics.Stopwatch]::GetTimestamp()
    $us0 = [math]::Floor($t0 * 1000000.0 / $freq)
    $rtt = ($t1 - $t0) * 1000.0 / $freq
    $rows.Add("$us0,$([math]::Round($rtt,2)),$($r.Status -eq 'Success')")
    $left = 10 - $rtt
    if ($left -gt 1) { Start-Sleep -Milliseconds ([int]$left) }
}
$rows | Set-Content $out
"pings=$($rows.Count) app_exited_early=$($proc.HasExited)"
