#ifndef WINDISPLAYRATE_H
#define WINDISPLAYRATE_H

#include <QString>

// Windows counterpart of macDisplayRate.h.
//
// winDisplayRateMatch checks the refresh of the monitor that holds hwnd against
// the frame gen output rate fps (60 for 2x, 120 for 4x). If it does not fit
// (144 Hz for 60 fps), it switches to the fitting refresh closest to it, keeping
// the resolution, while the stream runs (displayRatePick.h). want_hz (Settings >
// Display Refresh Rate, or CHIAKI_FG_HZ) forces a refresh when the display offers
// it. The change uses CDS_FULLSCREEN, so Windows undoes it when the app quits or
// crashes. winDisplayRateRestore switches back. Both return a line for the log.
// out_hz gets the refresh in effect afterwards (0 when unknown).
QString winDisplayRateMatch(void *hwnd, double fps, double want_hz, double *out_hz);
QString winDisplayRateRestore();

#endif // WINDISPLAYRATE_H
