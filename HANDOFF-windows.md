# Handoff: Windows frame generation regression (Dec 4, 2026)

This file is for a Claude Code session on the Windows RTX laptop. Delete it before merging.

## Project
- Framelace (github.com/SalihKocaturk/framelace) is a chiaki-ng fork. It streams a PS5 over Remote Play and turns 30 fps into 60 fps with frame generation (FG).
- Code: `gui/src/frameinterpolator.cpp` (FrameInterpolator) and `gui/src/qmlmainwindow.cpp` (Vulkan device setup, pacing, `[fgmeasure]` log line every 10 s).
- On RTX GPUs, FG uses the optical flow engine (`VK_NV_optical_flow`). Other GPUs use a compute shader. FG runs only with the Vulkan renderer and *Direct Mapping*.
- Default branch is `framegen`. Releases: v1.4.1 (macOS DMG). The Mac build works.

## Machine
- Laptop with a Radeon 780M (integrated) and an RTX 4060 Laptop GPU.
- An older local build of this fork ran FG well on the RTX here. It was built with `scripts/windows-framegen/build.ps1` (`placebo|configure|build|deploy`) and `devenv.ps1`.
  - That setup was VS 2026 Insiders, clang-cl, `C:\VulkanSDK`, Qt 6.12.1 under `<root>\tools\Qt\6.12.1`, deps in `<root>\chiaki-ng\deps`.
  - `<root>` was a folder named like `chakai_60fps`; it may still be on disk.
- Logs: `%APPDATA%\Chiaki\Chiaki\log\`. Settings: QSettings (Chiaki/Chiaki).

## Symptom
- Pre-release `windows-test-1` is `framelace-setup.exe`, built in CI from branch `windows-ci-installer` (PR #13, `.github/workflows/build-pr.yaml`). Installed on this laptop, it gives bad performance.
- Session logs show `fg=off` on every `[fgmeasure]` line. Decoder is `d3d11va`, and the log says "Transferring hardware-decoded frames to software for presentation: d3d11".
- The app showed "Vulkan renderer is unavailable and chiaki-ng switched to OpenGL" (the Reason line is still unknown). From then on it stays on OpenGL, and FG is Vulkan-only.
- The user also reports: even when Vulkan worked, stability was worse than the old local build.

## Already tried (branch `windows-rtx-select`, PR #14, base `windows-ci-installer`)
- `main.cpp`: exports `NvOptimusEnablement = 1`.
- `qmlmainwindow.cpp`, with FG on:
  - Creates the Vulkan device on the GPU that has `VK_NV_optical_flow`.
  - If creating it with the optical flow extras fails, retries without them instead of falling back to OpenGL.
- `[fgmeasure]` now ends with `renderer=` and `gpu="..."`.
- CI publishes it as pre-release `windows-test-2` if the build passes. It is **not verified** on this laptop.

## Steps (do these yourself; the owner does not want to collect logs or reasons by hand)
1. **Find the fallback reason without asking the owner.**
   - The installed app is `C:\Program Files\Framelace\chiaki.exe`.
   - Settings are in the registry under `HKCU\Software\Chiaki\Chiaki` (QSettings native format). Profiles may use their own subkey.
   - Read `settings/render_backend` and the Vulkan startup-pending flag with `reg query` or PowerShell.
   - Check first: the installer also creates a **"Framelace (OpenGL)"** shortcut that runs `chiaki.exe --opengl`, which sets OpenGL **permanently** (`main.cpp`). If that shortcut was used, that alone explains the fallback.
   - Set `settings/render_backend` back to `vulkan`, clear the pending flag, then start the app with stderr captured:
     ```
     Start-Process "C:\Program Files\Framelace\chiaki.exe" -RedirectStandardError $env:TEMP\fl-start.log
     ```
     Set `QT_FORCE_STDERR_LOGGING=1` first. Then read `fl-start.log` for "Vulkan renderer initialization failed, falling back to OpenGL: <reason>" and for the libplacebo device lines.
   - Also note that `VulkanStartupPending` turns a single crash during Vulkan startup into a permanent OpenGL setting (`qmlmainwindow.cpp`, around `GetVulkanStartupPending`).
   - Better fix while you are there: write the fallback reason and the chosen GPU into the session log too, so this never needs manual digging again.
2. **Compare the CI build with the old local build.** Differences:
   - libplacebo tag `v7.387.0`
   - vcpkg baseline `693ddcaf`
   - streetpea FFmpeg n9.0 gpl-shared
   - `shaderc_shared.dll` from the Vulkan SDK
   - the DLL set copied by the deploy step

   Check the DLLs next to the installed exe, including any stray `vulkan-1.dll`; the loader should come from the driver.
3. **Build locally** with `build.ps1` from this branch. Confirm FG runs on the RTX: `gpu="NVIDIA ..."` and `fg=on`. Run a stream of a few minutes for stability (hitches/lost in `[fgmeasure]`). Then make CI match whatever differs.
4. **Report to the owner** in a few lines. Open or update a PR. Do not merge.

## Rules from the owner
- Never push to `framegen` directly; use branches and PRs. Merge or release only with the owner's explicit OK.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. PR bodies end with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.
- Don't print PSN tokens or other secrets from settings or logs.
- The owner writes Turkish and casual; keep replies short.
