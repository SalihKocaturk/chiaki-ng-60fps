#ifndef DISPLAYRATEPICK_H
#define DISPLAYRATEPICK_H

#include <cmath>
#include <vector>

// Which display refresh frame generation should run at, given the current
// refresh, the refreshes the display offers at the current size, and the frame
// gen output rate (60 for 2x, 120 for 4x). Images are only evenly spaced when
// the refresh is a multiple of that rate: at 144 Hz, 60 fps images are held
// 2 and 3 refreshes in turn (judder) whatever the pacing does.
//
// want_hz 0 (automatic): keep the current refresh if it fits; otherwise the
// fitting refresh closest to it, higher on a tie (144 -> 120, 165 -> 180 or 120).
// want_hz > 0 (user's choice): that refresh, if the display offers it and it
// fits; otherwise automatic.
// Returns the refresh to switch to, or 0 to stay (it fits, or nothing fits).
inline bool displayRateFits(int hz, double fps)
{
    if (hz <= 0 || fps <= 0.0)
        return false;
    const double r = hz / fps;
    // 59/119 Hz style rates count as 60/120
    return std::round(r) >= 1.0 && std::fabs(r - std::round(r)) * fps <= 1.0;
}

inline int displayRatePick(int cur_hz, const std::vector<int> &modes, double fps, double want_hz)
{
    // A chosen refresh the display does not offer (or that does not fit) counts as automatic.
    bool want_ok = false;
    for (int hz : modes)
        want_ok = want_ok || (want_hz > 0.0 && std::fabs(hz - want_hz) <= 1.0 && displayRateFits(hz, fps));
    if (!want_ok)
        want_hz = 0.0;
    if (want_hz <= 0.0 && displayRateFits(cur_hz, fps))
        return 0;
    const double target = want_hz > 0.0 ? want_hz : cur_hz;
    int best = 0;
    for (int hz : modes) {
        if (!displayRateFits(hz, fps))
            continue;
        const double d = std::fabs(hz - target), bd = std::fabs(best - target);
        if (best == 0 || d < bd || (d == bd && hz > best))
            best = hz;
    }
    return best == cur_hz ? 0 : best;
}

#endif // DISPLAYRATEPICK_H
