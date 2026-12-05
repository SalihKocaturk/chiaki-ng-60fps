<img src="gui/chiaking.png" width="96" alt="">

# Framelace

**Your 30 fps PS5 games at 60 fps on a Mac or PC.** Framelace streams the PS5 over Remote Play and weaves a generated frame between every two real ones on your GPU. Made for games locked to 30 fps, such as Grand Theft Auto VI; it works the same way with any 30 fps game.

Framelace is a fork of [chiaki-ng](https://github.com/streetpea/chiaki-ng) (AGPL-3.0).

<p align="center"><img src="docs/images/30-vs-60.webp" width="640" alt="Same motion at 30 fps and at 60 fps with frame generation"></p>
<p align="center"><sub>Illustration: the same motion at a true 30 vs 60 fps (animated WebP).</sub></p>

## Download

Get the file for your computer from [Releases](https://github.com/SalihKocaturk/framelace/releases).

| | File | Frame generation runs on |
|---|---|---|
| **macOS** (Apple Silicon, M1 or newer) | `framelace-macos-arm64.dmg` | a compute shader (Metal, through MoltenVK) |
| **Windows** (NVIDIA RTX 20 series or newer, or AMD / Intel with Vulkan video decode) | `framelace-setup.exe` | the optical flow engine on RTX, a compute shader on AMD / Intel |

**macOS:** open the DMG and drag **Framelace** to Applications. The app is not signed or notarized, so the first time right-click it → *Open*, or run `xattr -cr /Applications/Framelace.app`.

**Windows:** run the installer. It is not code-signed yet, so SmartScreen may warn on first run (*More info → Run anyway*).

Consoles and settings from chiaki-ng-60fps carry over.

## Updates

Framelace checks GitHub for a new release when it starts. If there is one, a banner on the home screen and a line under the sidebar stay until you install it; it also looks again every 6 hours while the app is open. Click **Update** and it downloads the file for your platform, checks it against the SHA-256 that GitHub publishes for it, installs it and reopens. It never installs during a stream.

## How it works

- Each real frame from the PS5 is decoded on the GPU. The motion between it and the previous one is estimated (optical flow), and a shader warps and blends the two into the frame halfway between them.
- Real and generated frames alternate on screen, timed to the display's refresh.
- Everything stays on the GPU: video decode → optical flow → shader → screen, with no copies through the CPU.
- With frame generation on, Framelace asks the PS5 for 30 fps by itself; no fps setting needed.
- If your GPU cannot keep up with the quality you picked, Framelace lowers it during the stream (High → Balanced → Fast), shows a short notice and keeps the lighter level.
- With frame generation off, the stream works as in chiaki-ng.

## Recommended settings

*Settings → Video → Frame generation*

| | Quality | Display refresh |
|---|---|---|
| **Apple Silicon** | **Balanced** | Automatic |
| **NVIDIA RTX** | High | Automatic |
| **AMD / Intel, integrated** (e.g. Radeon 780M) | Fast (the default there) | Automatic |
| **AMD / Intel, discrete** | Balanced (the default there) | Automatic |

*Render Preset* **High Quality** (the default) is a good choice on both.

## Measured

**M4 Mac mini**, 1080p30 → 60 fps, 60 Hz display, Wi-Fi, a few minutes per run:

| Quality | Display slots without a new frame | Decoded frame → screen | GPU time per generated frame |
|---|---|---|---|
| Fast | 1.5–2.4% | ~36–40 ms | ~8 ms |
| **Balanced** | **0.6%** | ~42 ms | ~10 ms |
| High | 30–50% (too slow, steps down to Balanced) | 50–68 ms | 17–19 ms |

A frame has 16.7 ms at 60 fps. High needs more than that on this Mac, so frames are dropped.

**RTX 4060 Laptop**, 1080p30, 240 Hz display: a real frame reaches the screen ~21 ms after it is decoded with frame generation on, versus ~34–43 ms with it off (the stock path paces frames to the stream interval).

## Requirements

- Vulkan renderer with *Direct Mapping* frame delivery (both are the defaults).
- **macOS:** Apple Silicon. Frames are decoded with VideoToolbox. Expect more artifacts on fast motion than with the NVIDIA engine.
- **Windows:** NVIDIA RTX 20 series or newer uses the optical flow engine (`VK_NV_optical_flow`). AMD and Intel GPUs use the compute shader; their driver must offer Vulkan video decode (tested on a Radeon 780M: ~12 ms GPU per generated frame at High, ~9 ms at Fast). On laptops with two GPUs, frame generation picks the RTX when there is one.

## Building

- **macOS:** see `.github/workflows/build-macos-arm.yml`. Every pull request builds a DMG in CI.
- **Windows:** clang-cl + vcpkg following `.github/workflows/build-windows-x86.yml`, plus Qt 6, the Vulkan SDK and libplacebo. Helper scripts are in `scripts/windows-framegen/` (`build.ps1 placebo|configure|build|deploy`). The installer is built from `scripts/framelace.iss` with Inno Setup 6.

## License and credits

- AGPL-3.0, like chiaki-ng. Source for every build is in this repository. Bundled third-party libraries are listed in `scripts/windows-framegen/THIRD-PARTY.txt`.
- Remote Play and the rest of the app come from [chiaki-ng](https://github.com/streetpea/chiaki-ng) and the original [Chiaki](https://git.sr.ht/~thestr4ng3r/chiaki).
- Fonts: [Geist and Geist Mono](https://github.com/vercel/geist-font), [Anton](https://github.com/googlefonts/AntonFont), all under the SIL Open Font License 1.1 (`gui/res/fonts/`).
- Not affiliated with or endorsed by Sony Interactive Entertainment or Rockstar Games.
