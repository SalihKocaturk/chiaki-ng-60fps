<img src="gui/chiaking.png" width="96" alt="">

# Framelace

**Play Grand Theft Auto VI at 60 fps on your PC or Mac.** GTA VI runs at 30 fps on PS5; Framelace, a fork of [chiaki-ng](https://github.com/streetpea/chiaki-ng) streams it to your computer and doubles it to **60 fps** with GPU optical-flow frame generation.

That is the main goal of the project. It works the same way with any other 30 fps PS5 game.

<p align="center"><img src="docs/images/30-vs-60.webp" width="640" alt="Same motion at 30 fps and at 60 fps with frame generation"></p>
<p align="center"><sub>Illustration: the same motion at a true 30 vs 60 fps (animated WebP). In-game footage will follow.</sub></p>

## What it does

- Every second frame on screen is **generated**: the GPU's optical flow engine estimates motion between two decoded frames and a compute shader warps and blends them into the in-between frame.
- Everything stays on the GPU (zero-copy Vulkan video decode → optical flow → shader → present).
- Latency: measured on an RTX 4060 Laptop at 1080p30, a real frame reaches the screen ~21 ms after it is decoded with frame generation on (default buffer 0 ms), versus ~34–43 ms with it off (the stock path paces presents to the stream interval). The optional jitter buffer adds its value on top.
- When frame generation is off, the code path is the same as upstream chiaki-ng.

## Download

Both are on [Releases](https://github.com/SalihKocaturk/framelace/releases); pick the one for your computer.

| | File | Frame generation |
|---|---|---|
| **Windows** (NVIDIA RTX) | `framelace-setup.exe` | GPU optical flow engine |
| **macOS** (Apple Silicon) | `Framelace-macos-arm64.dmg` | compute shader optical flow |

### Windows

The installer puts the app next to an upstream chiaki-ng without replacing it and shares its settings and registered consoles. It is not code-signed yet, so Windows SmartScreen may warn on first run (*More info → Run anyway*).

### macOS

Open the DMG and drag `chiaki-ng.app` to Applications. The app is not signed or notarized, so macOS blocks the first launch: right-click it → *Open*, or run:

```bash
xattr -cr /Applications/chiaki-ng.app
```

Recommended settings on a Mac (*Settings → Video*): turn **VSync on** and set the frame generation **Quality** to **Fast**. Without VSync, macOS shows the 60 fps output with uneven frame spacing (judder). Measured on an M4 Mac mini at 1080p30 over Wi-Fi, on a 60 Hz display (16- and 33-minute sessions): about 59 fps output, 1.3–1.5% of 60 fps display slots without a new frame (mostly Wi-Fi packet loss), and a median of about 36–41 ms from decoded frame to screen. On a 120 Hz display fewer slots are missed (about 0.6%) for a few ms more latency (about 39–42 ms); *Display Refresh Rate* in *Settings → Video* picks between them.

## Requirements

- Vulkan renderer, *Direct Mapping* frame delivery (the default).
- **Windows:** NVIDIA RTX 20 series or newer uses the GPU's optical flow engine (`VK_NV_optical_flow`). Other GPUs use a compute shader optical flow instead.
- **macOS:** Apple Silicon (M1 or newer). Frames are decoded with VideoToolbox and the compute shader optical flow runs through MoltenVK. Expect more artifacts on fast motion than with the NVIDIA engine.
- No fps setting needed: with frame generation on, the app asks the PS5 for **30 fps** whatever the fps setting says, and the fps box shows *30 fps (Frame Generation → 60)*. Your saved setting comes back when frame generation is off.

Tested on an RTX 4060 Laptop GPU, 1080p30, 240 Hz display, playing Grand Theft Auto VI.

## Using it

- Frame generation is on by default. The options are in *Settings → Video*, under Frame Mixer: **Frame Generation** on/off, **Quality** (High / Balanced / Fast) and **Buffer** (0 ms by default; more = smoother on a jittery network, more latency). Changing one restarts the app.
- Needs the Vulkan renderer with Direct Mapping (the defaults).
- With *Show stream stats* on, the overlay shows the output fps and how many frames were generated.

## Building (Windows)

Built with clang-cl + vcpkg following `.github/workflows/build-windows-x86.yml`, plus Qt 6, the Vulkan SDK and libplacebo. The helper scripts are in `scripts/windows-framegen/` (`build.ps1 placebo|configure|build|deploy`; they expect to sit in a `tools/` folder next to the `chiaki-ng` checkout). The installer is built from `scripts/framelace.iss` with Inno Setup 6.

## License and credits

- AGPL-3.0, like chiaki-ng. Source for every build is in this repository. Bundled third-party libraries are listed in `scripts/windows-framegen/THIRD-PARTY.txt`.
- Title font: [Anton](https://github.com/googlefonts/AntonFont) — SIL Open Font License 1.1 (`gui/res/fonts/OFL.txt`).
- Not affiliated with or endorsed by Sony Interactive Entertainment or Rockstar Games.

---

*The upstream chiaki-ng README follows. Its download links point to upstream builds, which do not include frame generation.*

![chiaki-ng Logo](gui/res/chiaking-logo.svg)

# [chiaki-ng](https://chiaki-ng.github.io/chiaki-ng/)

An open source PlayStation remote play project serving as the next-generation of Chiaki with improvements and ongoing support now that the original Chiaki project is in maintenance mode only. [Click here to see the accompanying site for documentation, updates and more](https://chiaki-ng.github.io/chiaki-ng/).

## Discord
[chiaki-ng community Discord](https://discord.gg/tAMbRuwXDH)

## Official downloads
Only download chiaki-ng from these sources:

- [GitHub Releases](https://github.com/chiaki-ng/chiaki-ng/releases)
- [Flathub](https://flathub.org/apps/io.github.streetpea.Chiaki4deck)
- winget: `winget install --id=StreetPea.chiaki-ng -e`
- Homebrew: `brew install --cask streetpea/streetpea/chiaki-ng`

Other websites offering chiaki-ng downloads, such as chiaki-ng.com, are not run by this project, and we can't vouch for the files they serve.

## Disclaimer
This project is not endorsed or certified by Sony Interactive Entertainment LLC.

Chiaki is a Free and Open Source Software Client for PlayStation 4 and PlayStation 5 Remote Play
for Linux, FreeBSD, OpenBSD, Android, macOS, Windows, Nintendo Switch and potentially even more platforms.


## Updates

Framelace checks GitHub for a new release when it starts. If there is one, a banner asks before anything happens; click **Update** and it downloads the file for your platform, checks it against the SHA-256 that GitHub publishes for it, installs it and reopens. It never checks or installs during a stream.
