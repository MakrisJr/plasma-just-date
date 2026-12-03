/*
    SPDX-FileCopyrightText: 2026 MakrisJr
    SPDX-License-Identifier: GPL-3.0-only
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.workspace.calendar as PlasmaCalendar
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // Midnight of the current day; everything date-related binds to this.
    property date today: root.startOfDay(new Date())

    // Today's events, for the panel dot and the tooltip.
    property var todaysEvents: []

    readonly property color accentColor: Plasmoid.configuration.useCustomAccentColor
        ? Plasmoid.configuration.accentColor
        : Kirigami.Theme.highlightColor

    function startOfDay(d: date): date {
        return new Date(d.getFullYear(), d.getMonth(), d.getDate());
    }

    function formatDate(d: date, format: string): string {
        switch (format) {
        case "shortDate":
            return d.toLocaleDateString(Qt.locale(), Locale.ShortFormat);
        case "longDate":
            return d.toLocaleDateString(Qt.locale(), Locale.LongFormat);
        case "isoDate":
            return Qt.formatDate(d, Qt.ISODate);
        default:
            return Qt.locale().toString(d, format);
        }
    }

    readonly property string oneLineText: formatDate(today,
        Plasmoid.configuration.dateFormat === "custom"
            ? Plasmoid.configuration.customDateFormat
            : Plasmoid.configuration.dateFormat)

    function isoWeekNumber(d: date): int {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const dayNum = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - dayNum);
        const yearStart = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - yearStart) / 86400000 + 1) / 7);
    }

    // Check the date every 30 s: catches midnight, resume from suspend and
    // system clock or time zone changes without depending on private modules.
    Timer {
        interval: 30000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            const now = root.startOfDay(new Date());
            if (now.getTime() !== root.today.getTime()) {
                root.today = now;
            }
        }
    }

    // Shared source of calendar events (holidays, PIM calendars, ...).
    PlasmaCalendar.EventPluginsManager {
        id: pluginsManager
        enabledPlugins: Plasmoid.configuration.enabledCalendarPlugins
    }

    // A backend calendar just for knowing about today's events on the panel.
    PlasmaCalendar.Calendar {
        id: todayBackend
        days: 7
        weeks: 6
        today: root.today
        Component.onCompleted: {
            daysModel.setPluginsManager(pluginsManager);
            root.refreshTodaysEvents();
        }
    }

    function refreshTodaysEvents() {
        root.todaysEvents = todayBackend.daysModel.eventsForDate(root.today);
    }

    Connections {
        target: todayBackend.daysModel
        function onAgendaUpdated(updatedDate: date) {
            if (root.startOfDay(updatedDate).getTime() === root.today.getTime()) {
                root.refreshTodaysEvents();
            }
        }
    }

    onTodayChanged: {
        todayBackend.resetToToday();
        refreshTodaysEvents();
    }

    Plasmoid.icon: "office-calendar"
    Plasmoid.backgroundHints: PlasmaCore.Types.ShadowBackground | PlasmaCore.Types.ConfigurableBackground

    toolTipMainText: today.toLocaleDateString(Qt.locale(), Locale.LongFormat)
    toolTipSubText: {
        const lines = [i18n("Week %1", isoWeekNumber(today))];
        const events = todaysEvents;
        if (pluginsManager.enabledPlugins.length > 0) {
            if (events.length === 0) {
                lines.push(i18n("No events today"));
            } else {
                const shown = Math.min(events.length, 5);
                for (let i = 0; i < shown; ++i) {
                    const ev = events[i];
                    const time = ev.isAllDay ? "" : ev.startDateTime.toLocaleTimeString(Qt.locale(), Locale.ShortFormat) + "  ";
                    lines.push("• " + time + ev.title);
                }
                if (events.length > shown) {
                    lines.push(i18np("and %1 more", "and %1 more", events.length - shown));
                }
            }
        }
        return lines.join("\n");
    }

    preferredRepresentation: compactRepresentation
    compactRepresentation: CompactDate {}
    fullRepresentation: CalendarView {}

    hideOnWindowDeactivate: !Plasmoid.configuration.pin

    // Exposed to the popup and the compact view
    readonly property alias eventPluginsManager: pluginsManager
}
