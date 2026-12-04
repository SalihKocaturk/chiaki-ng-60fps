#ifndef WINDISPLAYRATE_H
#define WINDISPLAYRATE_H

#include <QString>

// Windows counterpart of macDisplayRate.h. Frame generation shows 60 fps and
// paces each image onto its own vblank (winVsync.h). On a 240 Hz panel a
// refresh is 4.2 ms, too short for the final render between "present no more
// than one refresh early" and the vblank, so images miss their refresh.
//
// winDisplayRateMatch switches the monitor that holds hwnd to the refresh that
// is a multiple of fps closest to want_hz, keeping the resolution, while the
// stream runs. Opt-in: with want_hz 0 and no CHIAKI_FG_HZ it does nothing (on a
// 240 Hz laptop panel, 60 Hz paced worse than 240 Hz). CHIAKI_FG_HZ overrides want_hz. The
// change uses CDS_FULLSCREEN, so Windows undoes it when the app quits or
// crashes. winDisplayRateRestore switches back. Both return a line for the log
// (empty when nothing happened). out_hz gets the refresh in effect afterwards
// (0 when unknown).
QString winDisplayRateMatch(void *hwnd, double fps, double want_hz, double *out_hz);
QString winDisplayRateRestore();

#endif // WINDISPLAYRATE_H
