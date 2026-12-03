/*
    SPDX-FileCopyrightText: 2026 MakrisJr
    SPDX-License-Identifier: GPL-3.0-only
*/

import QtQuick

// Thin wrapper around the Digital Clock's private helper that finds and starts
// KOrganizer or Merkuro. Loaded through a Loader so the popup keeps working if
// a future Plasma renames or removes this private module.
import org.kde.plasma.private.digitalclock

QtObject {
    readonly property bool calendarInstalled: ApplicationIntegration.calendarInstalled

    function launchCalendar() {
        ApplicationIntegration.launchCalendar();
    }
}
