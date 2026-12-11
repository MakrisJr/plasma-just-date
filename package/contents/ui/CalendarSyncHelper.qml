/*
    SPDX-FileCopyrightText: 2026 MakrisJr
    SPDX-License-Identifier: GPL-3.0-only
*/

import QtQuick

// Runs ../scripts/sync-calendars.sh, which asks Akonadi to sync every calendar
// source now. Loaded through a Loader so the popup keeps working if a future
// Plasma drops the Plasma5Support module: the Sync button then just hides.
import org.kde.plasma.plasma5support as Plasma5Support

QtObject {
    id: helper

    // True from the click until the script has exited.
    property bool syncing: false
    // The last run ended with an error (Akonadi not running, a source broken...).
    property bool failed: false
    // What the script printed to stderr on failure, for the tooltip.
    property string errorText: ""

    // Emitted once the script has exited; ok is false if it reported an error.
    signal finished(bool ok)

    readonly property string command: "sh " + shellQuote(
        decodeURIComponent(Qt.resolvedUrl("../scripts/sync-calendars.sh").toString().replace(/^file:\/\//, "")))

    function shellQuote(s: string): string {
        return "'" + s.replace(/'/g, "'\\''") + "'";
    }

    function syncNow() {
        if (syncing) {
            return;
        }
        failed = false;
        errorText = "";
        syncing = true;
        runner.connectSource(command);
    }

    readonly property Plasma5Support.DataSource runner: Plasma5Support.DataSource {
        engine: "executable"

        onNewData: (sourceName, data) => {
            // The engine can report before the command has exited.
            if (data["exit code"] === undefined) {
                return;
            }
            disconnectSource(sourceName);
            helper.failed = data["exit code"] !== 0;
            helper.errorText = helper.failed ? String(data["stderr"] || "").trim() : "";
            helper.syncing = false;
            helper.finished(!helper.failed);
        }
    }
}
