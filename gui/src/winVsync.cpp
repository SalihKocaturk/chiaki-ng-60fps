#include "winVsync.h"

#include "chiaki/time.h"

#include <windows.h>
#include <dwmapi.h>

bool winVsyncGet(int64_t *v, int64_t *p)
{
    *v = 0;
    *p = 0;
    DWM_TIMING_INFO info = {};
    info.cbSize = sizeof(info);
    if (FAILED(DwmGetCompositionTimingInfo(nullptr, &info)))
        return false;
    LARGE_INTEGER freq;
    if (!QueryPerformanceFrequency(&freq) || freq.QuadPart <= 0)
        return false;
    // chiaki_time_now_monotonic_us() is the performance counter in microseconds,
    // so DWM's QPC values convert with the same formula.
    const int64_t vb = static_cast<int64_t>(info.qpcVBlank) * 1000000 / freq.QuadPart;
    const int64_t per = static_cast<int64_t>(info.qpcRefreshPeriod) * 1000000 / freq.QuadPart;
    if (vb <= 0 || per <= 2000 || per >= 50000)
        return false;
    // Stale (display asleep, compositor paused): don't pace on it.
    const int64_t now = static_cast<int64_t>(chiaki_time_now_monotonic_us());
    if (now - vb > 200000)
        return false;
    *v = vb;
    *p = per;
    return true;
}
