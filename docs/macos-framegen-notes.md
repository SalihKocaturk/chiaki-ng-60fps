# macOS frame generation: work log and handoff notes

Branch `display-refresh-match`, PR #4 ("macOS: per-monitor refresh switch and
vblank-locked frame generation pacing"). CI is green on all 4 platforms. The PR
is **not merged yet**: it waits for the owner's explicit approval.

Test machine:

- M4 Mac mini with two monitors:
  - Odyssey G5: 2560×1440, 144 Hz (120 Hz mode available).
  - JDP15: 1920×1080, 60 Hz.
- PS5 streaming over Wi-Fi 5 GHz (−49 dBm).
- Stream settings: HEVC, 40 Mbps.
- Frame gen: 30 → 60 fps, quality "fast" (the fastest level), buffer 0 ms, VSync on.

## What the branch does

### Per-monitor refresh switch

Files: `gui/src/macDisplayRate.cpp`, `gui/include/macDisplayRate.h`.

- When the stream starts, chiaki picks the monitor mode closest to 2× the stream
  fps (120 Hz for 60 fps output). The mode must have the same resolution and be
  a multiple of the fps.
- The switch is app-only (`kCGConfigureForAppOnly`), so the monitor returns to
  its own mode when chiaki quits.
- On a 60 Hz monitor it logs `[display] 60.00 Hz suits 60 fps, unchanged`.
- Environment variables:
  - `CHIAKI_FG_HZ=<hz>` forces a target rate.
  - `CHIAKI_NO_REFRESH_SWITCH=1` disables switching.

### Vblank-locked pacing

Files: `gui/src/qmlmainwindow.cpp`, functions `fgPushFrame`, `fgProcessDue` and `measPresented`.

- CVDisplayLink provides the vblank timestamps (`macVsync.*`).
- Each real frame gets two consecutive 60 fps slots: the mid frame, then the real frame.
  - At 60 Hz a slot is every refresh. At 120 Hz it is every second refresh.
- Interpolation starts `fg_lead_us` before the slot. The present is held until
  `slot − present_lead_us`, where `present_lead_us = min(lead, vblank − 2 ms)`.
  Without the hold, FIFO would show the image on an earlier vblank at 120 Hz,
  because interpolation (~9–10 ms) is longer than one 120 Hz refresh (8.3 ms).
- The lead adapts:
  - +1 ms per missed vblank, capped at 26 ms.
  - −0.25 ms after each 3 s without a miss.
  - Floor = average GPU time + 1 ms, at least 5 ms.

### Freeze fixes (commits a04b8a1b and 94d109d0)

Symptom: after a Wi-Fi hiccup, the picture froze for 4–55 s while the PS5 kept
sending ~30 frames/s. Restarting the stream (a swapchain rebuild calls `fgReset`)
fixed it.

Cause:

- A burst of frames after a stall pushed the slot timeline ahead of real time.
- A backlog rule written for non-VSync mode also ran under VSync pacing. It
  cleared the previous, not-yet-due frame on every push.
- Result: frames arrived, but almost none were shown.

Fixes:

1. The non-VSync backlog rule is skipped while VSync pacing is active.
2. When the next slot is more than 2 slots ahead of the ideal one, frame gen
   drops the queue and restarts the timeline. It logs
   `[framegen] resync: slots were X ms ahead`.
3. Safety net: if more than 4 frames arrive without one reaching the screen,
   frame gen restarts the timeline. It logs
   `[framegen] resync: N frames arrived without one shown`.

### Picture corruption that never recovers

Cause: after an FEC failure, HEVC reference frames are lost and the decoder keeps
smearing until the next keyframe.

Fix: enable the existing setting `settings/idr_on_fec_failure`. On macOS:

```
defaults write com.chiaki.Chiaki settings.idr_on_fec_failure -bool true
```

With it, chiaki asks the PS5 for an IDR frame on an FEC failure, and the picture
recovers in 0.1–0.25 s. Its default in code is still `false`
(`gui/include/settings.h`). Making it default-on is a possible follow-up.

## Measured results

Latency is measured from decoded frame to screen.

| Run | Duration | Lost frames | Latency p50 | Freezes > 1.5 s |
|---|---|---|---|---|
| G5, 60 Hz vblank pacing | 57 min | 1.5% | 37 ms | – |
| G5, 120 Hz (hold present) | 2 h 10 min | 0.6% | 42 ms | several (Wi-Fi) |
| JDP15 60 Hz, before freeze fix | 15 min | 1.7% | 35.8 ms | 3 (worst 10.2 s) |
| JDP15 60 Hz, after both fixes | 16 min | 1.3% | 35.8 ms | **0** (worst 0.35 s) |

The hitches that remain come from Wi-Fi packet-loss bursts: FEC fails, then the
picture waits ~0.2–0.35 s for the IDR frame. Software can't shorten this much further. Remedies:

- Use Ethernet. Ideally both the Mac and the PS5 are wired.
- Otherwise run `sudo ifconfig awdl0 down` before playing. This turns off the
  AirDrop/Handoff background Wi-Fi scanning, and it resets on reboot.

Tried and reverted (3ec18948 / 1d785a7e): a more aggressive lead (smaller steps,
faster decay). It settled at about one miss every 2 s and got worse when the GPU
slowed down.

## Logs

- chiaki's own session logs, written on every run:
  `~/Library/Application Support/Chiaki/Chiaki/log/chiaki_session_*.log`.
  - Every 10 s there is a `[fgmeasure]` line (latency, image gaps, hitches,
    stalls, GPU time) and a `[framegen]` line (lead, skipped, drained, stream_lost).
- `~/Desktop/chiaki-benchmark.sh` launches chiaki and, after it quits, writes a
  log and a summary report to `~/Desktop/chiaki-bench/`.

Useful greps: `resync`, `FEC failed`, `Received IDR`,
`AVCodec internal buffer is full`, `swapchain_create`, `img_gap_max_ms`.

## Open items

- Merge PR #4 after approval. A `v1.2.0-fg` release could follow.
- Optionally make `idr_on_fec_failure` default to `true` in code.
- After mid-session swapchain rebuilds, GPU p99 rises from 12 to 17 ms and the
  lead grows with it. Not investigated yet.
- Planned auto-recommendation:
  - Suggest fps and frame gen settings from GPU measurements.
  - Warn when the stream runs over Wi-Fi.
  - Optionally add a UI setting for 60 vs 120 Hz (today only `CHIAKI_FG_HZ`).
- PR #3 (README) is still open.
