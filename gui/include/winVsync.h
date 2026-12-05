#ifndef WINVSYNC_H
#define WINVSYNC_H

#include <cstdint>

// Display refresh timing for frame generation pacing on Windows (the macOS
// counterpart is macVsync.h). Without it frame gen presents each image when its
// timer fires, and whether that present makes the next refresh depends on the
// phase at which stream frames arrive: some minutes lose 1% of display slots,
// others 5-8%.
//
// winVsyncGet returns the time of a recent vblank and the refresh period of the
// desktop compositor (DWM) in chiaki_time_now_monotonic_us() microseconds. A
// windowed Vulkan FIFO swapchain is shown on DWM's refreshes, so these are the
// slots a present can land in.
bool winVsyncGet(int64_t *vblank_us, int64_t *period_us);

#endif // WINVSYNC_H
