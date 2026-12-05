#include "winDisplayRate.h"

#include <QtGlobal>

#include <windows.h>

#include "displayRatePick.h"

#include <cmath>
#include <mutex>
#include <vector>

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
    const double want = env_hz > 0 ? env_hz : want_hz;

    // Refreshes offered at the current size and depth.
    std::vector<int> modes;
    std::vector<DEVMODEW> mode_list;
    DEVMODEW dm = {};
    dm.dmSize = sizeof(dm);
    for (DWORD i = 0; EnumDisplaySettingsW(mi.szDevice, i, &dm); i++) {
        if (dm.dmPelsWidth == cur.dmPelsWidth && dm.dmPelsHeight == cur.dmPelsHeight
                && dm.dmBitsPerPel == cur.dmBitsPerPel) {
            modes.push_back(static_cast<int>(dm.dmDisplayFrequency));
            mode_list.push_back(dm);
        }
        dm = {};
        dm.dmSize = sizeof(dm);
    }
    const int cur_hz = static_cast<int>(cur.dmDisplayFrequency);
    const int pick = displayRatePick(cur_hz, modes, fps, want);
    if (pick == 0) {
        if (displayRateFits(cur_hz, fps))
            return QStringLiteral("[display] %1 Hz fits %2 fps, no switch").arg(cur_hz).arg(fps, 0, 'f', 0);
        return QStringLiteral("[display] %1 Hz does not fit %2 fps and no refresh at %3x%4 does: pacing will be uneven")
            .arg(cur_hz).arg(fps, 0, 'f', 0).arg(cur.dmPelsWidth).arg(cur.dmPelsHeight);
    }
    DEVMODEW best = {};
    for (const DEVMODEW &m : mode_list)
        if (static_cast<int>(m.dmDisplayFrequency) == pick) {
            best = m;
            break;
        }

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
    return QStringLiteral("[display] switched %1 Hz -> %2 Hz for %3 fps frame generation")
        .arg(cur.dmDisplayFrequency).arg(best.dmDisplayFrequency).arg(fps, 0, 'f', 0);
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
