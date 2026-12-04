# Handoff: frame generation on AMD / Intel GPUs on Windows (Dec 4, 2026)

This note is for the next Claude Code session on the Windows laptop. Delete it before merging this branch.

## Where things stand
- Framelace (github.com/SalihKocaturk/framelace) is a chiaki-ng fork. It does PS5 Remote Play with frame generation (FG): 30 fps in, 60 fps (2x) or 120 fps (4x) out.
- **v1.5.0 is released** (Latest): https://github.com/SalihKocaturk/framelace/releases/tag/v1.5.0
  - Windows: `framelace-setup.exe`. CI build from `framegen` at `d8ce9f3c`. Verified on this laptop: Vulkan, RTX optical flow, 4x at ~120 fps.
  - Mac: `framelace-macos-arm64.dmg` is the **unchanged 1.4.1 DMG**. The new code was not tried on a Mac yet.
- PRs #13 and #14 are merged into `framegen`.
- Full write-up of the day (causes, measurements, decisions), in Turkish: https://claude.ai/artifact/G8KxYwi9QSupfLTJMT6hen

## Machine and settings
- Lenovo 82Y4 with an RTX 4060 Laptop GPU and a Radeon 780M (integrated).
  - Panel: 2560x1600, offers only 60 Hz and 240 Hz.
  - Network: MediaTek RZ616 Wi-Fi. The PS5 is wired (its LAN address goes in `FRAMELACE_PS5_IP` for the test scripts).
- Settings live in the registry under `HKCU\Software\Chiaki\Chiaki-saadsad\settings`. Never print the PSN token values.
- Current values: `framegen_multiplier=4`, `framegen_quality=0` (High), `vsync=true`, `bitrate_local_ps5=70000`, `fps_local_ps5=30`, `render_backend=vulkan`.
- Logs are in `%APPDATA%\Chiaki\Chiaki\log\`.
  - `[fgmeasure]` (every 10 s): fg on/off, renderer, gpu, hitches, lost, latency.
  - `[framegen]`: generated/real fps, `stream_lost`, lead, timings for acquire/render/swap/cycle and wake-up lateness.
- Installed app: `%LOCALAPPDATA%\Programs\chiaki-ng-60fps\chiaki.exe`. Close it before you start a test build; two instances clash.

## Building locally (no Qt download needed)
- The old toolchain is in `%USERPROFILE%\Documents\chakai_60fps` (override with `FRAMELACE_OLD_ROOT`):
  - Qt 6.12.1 in `tools\Qt`, deps with a `shaderc.pc` in `chiaki-ng\deps`, plus vcpkg and a venv.
  - VS 2026 Insiders with clang-cl, and `C:\VulkanSDK`.
- `scripts/windows-framegen/build-with-old-env.ps1 configure|build|deploy` builds this checkout with that toolchain.
  - `deploy` copies the old deployed folder and puts the new exe into `chiaki-ng-Win\`.
  - After `build`, copying `build\gui\chiaki.exe` into `chiaki-ng-Win\` is enough.
  - The first configure needs `git submodule update --init` and the gf-complete patch (`scripts/windows-vc/gf-complete.patch`).
- `scripts/windows-framegen/test/streamtest.ps1` starts the build and pings the PS5 for 150 s, then summarizes the session log. The app auto-connects to the PS5.
- `scripts/windows-framegen/test/gaptest.ps1` does the same with 10 ms pings into `%TEMP%\pings.csv`. Use it with temporary `[takion] rx_gap` logging to tell network gaps from app stalls.

## First 780M result (Dec 4, ~45 s, FG High, 2x)
- Started with `CHIAKI_VULKAN_DEVICE=AMD CHIAKI_FRAMEGEN_COMPUTE=1 CHIAKI_FG_X=2`. Result: `renderer=vulkan gpu="AMD Radeon(TM) 780M" fg=on`, decoder `vulkan`.
  - **AMD Vulkan video decode works here, so step 2 (decoder) is not needed on this GPU.**
- Compute flow at quality 0, 4 pyramid levels:
  - GPU 11.7 ms; about 28.8 generated + 29.5 real fps.
  - About 10 hitches per 10 s, latency 53 ms; the lead sat at its 26 ms cap.
  - High is too heavy for an iGPU. Next: measure Fast and Balanced, then tune.
  - **Caveat:** the owner said many other programs were running during this test. Measure again on an idle machine before tuning.

## Second 780M run (Dec 4, ~3.5 min, same settings, less background load)
- GPU was steady at **11.9 ms** with FG High on the 780M, which fits a 33 ms frame. Latency averaged 49 ms.
- First ~100 s: 0-8 hitches per 10 s, about 29.8 generated fps, lead 14-16 ms, 0-3 late PS5 frames per 10 s. Close to the RTX.
- After that: late PS5 frames rose to 8-21 per 10 s, hitches to 9-25, and the lead to 26 ms.
  - The GPU did not change, so the cause is the network or the machine. Check with `gaptest.ps1` and `[takion] rx_gap` logging.
- So High looks usable on an iGPU. Tuning matters less than first thought. Focus on GPU choice, wording, and the late-frame handling.

## Decision (owner, Dec 4): default FG quality by GPU
- RTX (optical flow engine): **High**.
- Integrated AMD/Intel (compute flow, `VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU`): **Fast**. Lower latency and more headroom when other apps load the iGPU.
- Discrete AMD/Intel (compute flow): **Balanced**. The auto step-down can still go to Fast.
- Apply this only while the user has not picked a quality. It needs a "not set" state; today `framegen_quality` defaults to 0 = High.
- Fast does not fix hitches from late PS5 frames. It only cuts GPU time and latency.

## Late frames on the 780M (Dec 4, three short runs, same network)
| 780M | hitches / 10 s | late frames / 10 s | latency |
|---|---|---|---|
| FG off (30 fps) | ~5.7 | ~6 | 45 ms |
| FG Fast (GPU 8.9 ms) | ~11 | 0-51 | 46 ms |
| FG High (GPU 11.9 ms) | ~10 | 0-21 | 49 ms |

- The RTX had 0-2 late frames per 10 s and ~22 ms latency with FG off, on the same network. So the 780M's Vulkan video decode path is slower and jittery by itself, and FG adds to it: decode, FG compute and render all share one small GPU.
- Fast does not fix the stutter.
- The FG-off run was only about 40 s; repeat it longer.
- Plan, in order:
  1. Decode with d3d11va on AMD/Intel and import the frames into Vulkan for FG (FFmpeg d3d11 -> Vulkan mapping or a copy). This is likely the biggest win, for both latency and jitter.
  2. Give the video decode queue a higher Vulkan queue priority than FG compute.
  3. Measure with gaptest.ps1 plus a decode-latency stat (packet in -> frame out). Decode-latency instrumentation now exists (uncommitted at first, see below).

## Root cause of the 780M late frames (Dec 4, measured, supersedes the plan above)
- Added `[decoder]` stats: packet in -> frame out, plus the time between packets arriving. Committed on this branch.
- 780M, FG High, 7 min run (17:33):
  - Decode p50 0.34 ms, p99 1-3 ms. **The decoder is not the cause; the d3d11va import is not needed.**
  - Late frames match exactly the windows where packets reached the decoder with 90-140 ms holes (about 1.2 per 10 s). Pings to the PS5 were clean the whole time.
  - Hitches averaged 3.3 per 10 s, close to the RTX. FG High works fine on the 780M.
- Tried: receive thread in MMCSS "Games" at time-critical priority.
  - The holes did not shrink (1.7 per 10 s).
  - Render wake-ups got late after about 70 s, with 60-119 hitches per 10 s.
  - Reverted. The holes are not caused by thread scheduling.
- Conclusion: the holes come from upstream (the PS5's sending or the network path; the Mac sees them too, more rarely). The client cannot prevent them.
- **Next real improvement:** smooth playback through a 90-140 ms input hole instead of a hard jump. Options:
  - Hold the last generated frame.
  - Extrapolate with the flow.
  - Show the burst's frames at a slightly faster rate to catch up.
  - This helps RTX and AMD alike.

## Hole catch-up (commit 556572c1, Windows only, not yet proven)
- After an input hole, frames arrive in a burst. The catch-up drops the queued older frames and shows the newest at once, instead of playing ~100 ms behind and skipping later.
- Misses within 300 ms of a hole no longer raise the lead.
- `[framegen]` logs `catch_up=` per 10 s.
- **780M run (18:24): invalid.** The machine was busy (Chrome, Discord and others), swap p99 was 18-25 ms against ~4 normally, and the lead was stuck at 26 from the first window. It says nothing about catch-up. The MMCSS priority run probably suffered from the same load.
- **RTX run (18:32, ~1 min, 4x High): no regression.** 5.8 hitches per 10 s, lead ~10 ms, 89.6 + 30 fps. But there were almost no holes (0.4 per 10 s), so catch-up never triggered.
- **New observation:** input holes are much rarer when the RTX renders (~0-0.4 per 10 s) than with the 780M (1.2-2.6 per 10 s).
  - So the holes are probably not purely the PS5's. A loaded iGPU shares die, power and memory with the CPU, which may delay the Wi-Fi driver or packet handling.
  - Test: long 780M runs with FG on and FG off on a quiet machine, with `gaptest.ps1`.
- **To prove catch-up:** a long 780M run on a quiet machine. Expect fewer lead raises and drains around holes than the 17:33 baseline (2.5 raises, 1.3 drains, 41 resyncs).

## IMPORTANT: this laptop is not a valid AMD test bed as configured (Dec 4, 18:50)
- The panel is driven by the RTX: the laptop is in dGPU / MUX mode, and Win32_VideoController reports 240 Hz on NVIDIA, none on AMD. Every frame the 780M renders goes to the screen through a Windows cross-adapter copy.
- That path varies a lot with system state:
  - Good run (17:33): swap p99 ~4-9 ms, wake-up lateness <1 ms, 3.3 hitches per 10 s.
  - Bad runs (17:41, 18:24, 18:50): swap p99 18-25 ms, wake-up p99 ~15 ms, lead stuck at 26 ms, 60-120 hitches per 10 s.
  - Catch-up never triggered in the 18:50 run (`catch_up=0`), so the bad runs are not the catch-up code.
- The more frequent input holes with the 780M are probably a side effect of this two-GPU setup too.
- **Before any more AMD measurements:** switch the laptop to Hybrid GPU mode in Lenovo Legion Toolkit or Vantage, then reboot, so the panel is on the 780M. Or use a real AMD/Intel PC. Check the refresh rates the panel offers in Hybrid mode.

## Hybrid mode (Dec 4, 19:03): first valid AMD run, ~90 s, 780M, FG High, 2x, catch-up on
- The laptop is now in Hybrid GPU mode: the panel is on the 780M at 240 Hz, and the panel still offers only 60/240 Hz.
- System was stable: wake-up p99 0.5-1 ms, swap p99 10-12 ms (the cross-adapter copy is gone).
- Results:
  - 5.0 hitches per 10 s, latency 42.9 ms, lead 15 ms, GPU 12 ms.
  - **0 resyncs** (the 17:33 baseline had about 1 per 10 s). Catch-up triggered 0.8 times per 10 s.
- Input holes are still 1.44 per 10 s in Hybrid mode. They are not caused by the cross-adapter copy.
- Next: a longer run (5+ minutes) to compare hitches against the baseline's 3.3, and a long FG-off run for the holes.

## Hybrid mode, 6 min run (Dec 4, 19:11): catch-up confirmed, owner says it felt good
- 780M, FG High, 2x: 3.9 hitches per 10 s, latency 42.3 ms, lead 14.7 ms.
- **4 resyncs in 6 minutes**, against 41 in 7 minutes for the 17:33 baseline. Catch-up triggered 0.5 times per 10 s.
- Input holes: 1.27 per 10 s, the same as before. Catch-up handles them without the second hitch.
- Remaining before an AMD/Intel release:
  1. Default FG quality by GPU type (see the owner's decision above).
  2. When no GPU has optical flow, pick the strongest GPU.
  3. Wording: installer text and release notes ("NVIDIA RTX 20 series or newer").
  4. If possible, a test on an Intel GPU.

## Next task: AMD / Intel
FG already has a compute-shader optical flow path for GPUs without `VK_NV_optical_flow`; macOS uses it. On Windows it was never measured. Steps:
1. **Run on the 780M.**
   - Set `CHIAKI_VULKAN_DEVICE=AMD` (picks the device by name) and `CHIAKI_FRAMEGEN_COMPUTE=1`.
   - There is a 2x/4x setting; start with 2x (`framegen_multiplier=2`) and quality Fast (2).
   - Check the log: `renderer=vulkan gpu="AMD Radeon(TM) 780M" fg=on`, the compute flow line, `gpu_avg_ms`, hitches.
   - Old reference script: `chakai_60fps\tools\run_780m.cmd`.
2. **Decoder.** FG needs Vulkan frames (Direct Mapping).
   - If the AMD/Intel driver has no Vulkan video decode, the app takes d3d11va and FG is off.
   - Then either add a d3d11 -> Vulkan import, or document the requirement.
3. **Performance.** The compute flow is heavier than the RTX engine.
   - Tune the quality levels for the iGPU.
   - Probably hide or disable 4x when compute flow is in use.
   - The auto step-down (`gpu_bound` in `qmlmainwindow.cpp`) should pick this up.
4. **GPU choice.** When no GPU has optical flow, pick the strongest discrete GPU, not the first one listed.
5. **Wording.** Update the installer and release text, which says "NVIDIA RTX 20 series or newer".

## Other open items
- Automatic 120 Hz switching for 144/165 Hz monitors (`displayRatePick.h`, `winDisplayRate.cpp`) is not tested on a real 144 Hz monitor.
- Test the current code's Mac DMG on a Mac, then ship it in the next release.
- Ideas:
  - Soften hitches when a PS5 frame comes 50-60 ms late; this shows most at 4x.
  - An 80 fps rate-conversion mode, which fits 240 Hz.
  - VRR (G-Sync/FreeSync) support.

## Lessons
- Stutter with clean pings = check for VPN or security software with network filter drivers first. Kaspersky VPN's `kltun` held UDP video for 60-390 ms. It is uninstalled now; Kaspersky Password Manager stays.
- CI and local builds can differ (the libplacebo shaderc problem). Verify the CI installer itself before a release.
- Merging into `framegen` is blocked for Claude by the permission system. The owner runs `! gh pr merge <n> --merge`.

## Rules from the owner
- Never push to `framegen` directly; use branches and PRs. Merge or release only with the owner's explicit OK.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. PR bodies end with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.
- Don't print PSN tokens or other secrets.
- Keep macOS behavior unchanged unless asked: guard Windows-only changes with `Q_OS_WIN` / `_WIN32`.
- The owner writes Turkish and casual; keep replies short.
