#include "winDisplayRate.h"

#include <QtGlobal>

#include <windows.h>

#include <cmath>
#include <mutex>

static std::mutex rate_mutex;
static wchar_t changed_device[CCHDEVICENAME] = {};
static DWORD original_hz = 0;

QString winDisplayRateMatch(void *hwnd, double fps, double want_hz, double *out_hz)
{
    std::lock_guard<std::mutex> lock(rate_mutex);
    if (out_hz)
        *out_hz = 0.0;
    if (fps <= 0.0)
        return QString();

    HMONITOR mon = MonitorFromWindow(static_cast<HWND>(hwnd), MONITOR_DEFAULTTONEAREST);
    MONITORINFOEXW mi = {};
    mi.cbSize = sizeof(mi);
    if (!mon || !GetMonitorInfoW(mon, &mi))
        return QStringLiteral("[display] rate match: no monitor");

    DEVMODEW cur = {};
    cur.dmSize = sizeof(cur);
    if (!EnumDisplaySettingsW(mi.szDevice, ENUM_CURRENT_SETTINGS, &cur))
        return QStringLiteral("[display] rate match: can't read the current mode");
    if (out_hz)
        *out_hz = cur.dmDisplayFrequency;

    const int env_hz = qEnvironmentVariableIntValue("CHIAKI_FG_HZ");
    // Opt-in only: on the test laptop 60 Hz paced worse than 240 Hz.
    if (env_hz <= 0 && want_hz <= 0.0)
        return QString();
    const double want = env_hz > 0 ? env_hz : want_hz;

    // Same size and depth, refresh a multiple of fps (59/60 Hz style rounding
    // allowed), closest to the target.
    auto multiple = [&](DWORD hz) {
        const double r = hz / fps;
        return hz > 0 && std::fabs(r - std::round(r)) * fps <= 1.0 && std::round(r) >= 1.0;
    };
    DEVMODEW best = {};
    bool found = false;
    DEVMODEW dm = {};
    dm.dmSize = sizeof(dm);
    for (DWORD i = 0; EnumDisplaySettingsW(mi.szDevice, i, &dm); i++) {
        if (dm.dmPelsWidth != cur.dmPelsWidth || dm.dmPelsHeight != cur.dmPelsHeight
                || dm.dmBitsPerPel != cur.dmBitsPerPel || !multiple(dm.dmDisplayFrequency))
            continue;
        if (!found || std::fabs(dm.dmDisplayFrequency - want) < std::fabs(best.dmDisplayFrequency - want)) {
            best = dm;
            found = true;
        }
        dm = {};
        dm.dmSize = sizeof(dm);
    }
    if (!found)
        return QStringLiteral("[display] rate match: no %1 Hz multiple at %2x%3, staying at %4 Hz")
            .arg(fps, 0, 'f', 0).arg(cur.dmPelsWidth).arg(cur.dmPelsHeight).arg(cur.dmDisplayFrequency);
    if (best.dmDisplayFrequency == cur.dmDisplayFrequency)
        return QString();

    best.dmFields = DM_PELSWIDTH | DM_PELSHEIGHT | DM_BITSPERPEL | DM_DISPLAYFREQUENCY;
    const LONG r = ChangeDisplaySettingsExW(mi.szDevice, &best, nullptr, CDS_FULLSCREEN, nullptr);
    if (r != DISP_CHANGE_SUCCESSFUL)
        return QStringLiteral("[display] rate match: switching to %1 Hz failed (%2), staying at %3 Hz")
            .arg(best.dmDisplayFrequency).arg(r).arg(cur.dmDisplayFrequency);
    if (changed_device[0] == 0) {
        wcsncpy_s(changed_device, mi.szDevice, _TRUNCATE);
        original_hz = cur.dmDisplayFrequency;
    }
    if (out_hz)
        *out_hz = best.dmDisplayFrequency;
    return QStringLiteral("[display] switched %1 Hz -> %2 Hz for frame generation")
        .arg(cur.dmDisplayFrequency).arg(best.dmDisplayFrequency);
}

QString winDisplayRateRestore()
{
    std::lock_guard<std::mutex> lock(rate_mutex);
    if (changed_device[0] == 0)
        return QString();
    // Null mode: go back to the mode saved in the registry (the user's own).
    const LONG r = ChangeDisplaySettingsExW(changed_device, nullptr, nullptr, 0, nullptr);
    const QString m = r == DISP_CHANGE_SUCCESSFUL
        ? QStringLiteral("[display] restored %1 Hz").arg(original_hz)
        : QStringLiteral("[display] restoring %1 Hz failed (%2)").arg(original_hz).arg(r);
    changed_device[0] = 0;
    original_hz = 0;
    return m;
}
