param([ValidateSet('configure','build','deploy')][string]$Step)
# Old local toolchain root (Qt, deps, vcpkg, venv); override with FRAMELACE_OLD_ROOT.
$old = if ($env:FRAMELACE_OLD_ROOT) { $env:FRAMELACE_OLD_ROOT } else { "$env:USERPROFILE\Documents\chakai_60fps" }
. "$old\tools\devenv.ps1"
Remove-Item Env:VCPKG_ROOT -ErrorAction SilentlyContinue
$src = (Resolve-Path "$PSScriptRoot\..\..").Path
$vi  = "$env:VCPKG_INSTALLED_DIR\x64-windows"
$py  = "$old\tools\venv\Scripts\python.exe"
$logdir = $env:TEMP
Set-Location $src
function Invoke-Logged([string]$name, [string]$cmdline) {
    $log = "$logdir\new_$name.txt"
    cmd /c "$cmdline > `"$log`" 2>&1"
    if ($LASTEXITCODE -ne 0) { Write-Host "[$name] FAILED (exit $LASTEXITCODE), log: $log"; Get-Content $log -Tail 30; exit $LASTEXITCODE }
    Write-Host "[$name] OK"
}
switch ($Step) {
 'configure' {
    Invoke-Logged 'configure' ("cmake -S . -B build -G Ninja " +
        "-DCMAKE_TOOLCHAIN_FILE:STRING=$old\chiaki-ng\vcpkg\scripts\buildsystems\vcpkg.cmake " +
        "-DVCPKG_INSTALLED_DIR=`"$env:VCPKG_INSTALLED_DIR`" -DVCPKG_MANIFEST_INSTALL=OFF " +
        "-DCMAKE_BUILD_TYPE=Release " +
        "-DCHIAKI_ENABLE_CLI=OFF -DCHIAKI_GUI_ENABLE_SDL_GAMECONTROLLER=ON -DCHIAKI_ENABLE_STEAMDECK_NATIVE=OFF " +
        "-DPYTHON_EXECUTABLE=`"$py`" " +
        "`"-DCMAKE_PREFIX_PATH=$env:DEPS;C:\VulkanSDK;$env:QT_PREFIX`"")
 }
 'build' { Invoke-Logged 'build' 'cmake --build build --config Release --target chiaki' }
 'deploy' {
    # Start from the old deployed folder (same Qt/deps), then drop in the new exe.
    $out = "$src\chiaki-ng-Win"
    if (Test-Path $out) { Remove-Item -Recurse -Force $out }
    Copy-Item -Recurse "$old\chiaki-ng\chiaki-ng-Win" $out
    Copy-Item -Force build\gui\chiaki.exe, build\third-party\cpp-steam-tools\cpp-steam-tools.dll $out
    Write-Host "[deploy] OK"
 }
}
