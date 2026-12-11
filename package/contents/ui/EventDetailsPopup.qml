/*
    SPDX-FileCopyrightText: 2026 MakrisJr
    SPDX-License-Identifier: GPL-3.0-only
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// Details of one agenda event: title, when, and the whole description with
// clickable web links. Opened by clicking an event in the agenda.
//
// Plasma hands the widget only the title, times, description, colour and type
// of an event (no id), so there is nothing here to open the event in the
// calendar app with.
QQC2.Popup {
    id: popup

    // A copy of the event, so the popup survives the agenda list being rebuilt.
    property string title
    property date startDateTime
    property date endDateTime
    property bool isAllDay: false
    property string description
    property string eventColor

    readonly property string whenText: formatWhen(startDateTime, endDateTime, isAllDay)

    // The description as markup plus the web addresses found in it. The links
    // in the markup only carry an index into that list, so an address is never
    // parsed as markup.
    readonly property var parsedDescription: linkify(description)

    // Room left for the description once the header and padding are in.
    readonly property real maxDescriptionHeight: parent ? parent.height * 0.55 : Kirigami.Units.gridUnit * 10

    // Set from the agenda that shows this popup.
    function show(event) {
        title = event.title;
        startDateTime = event.startDateTime;
        endDateTime = event.endDateTime;
        isAllDay = event.isAllDay;
        description = event.description ? String(event.description).trim() : "";
        eventColor = event.eventColor ? String(event.eventColor) : "";
        open();
    }

    function formatWhen(start: date, end: date, allDay: bool): string {
        const locale = Qt.locale();
        const dateOf = d => d.toLocaleDateString(locale, Locale.LongFormat);
        const timeOf = d => d.toLocaleTimeString(locale, Locale.ShortFormat);
        const sameDay = (a, b) => a.toDateString() === b.toDateString();

        if (allDay) {
            // KDE's calendar library gives an all-day event's last day as its
            // end date. Treat a midnight-to-midnight 24 hours as one day, in case
            // a source reports the end as the start of the next day instead.
            const exclusiveOneDay = end - start === 86400000
                && end.getHours() === 0 && end.getMinutes() === 0;
            if (end <= start || sameDay(start, end) || exclusiveOneDay) {
                return i18nc("@info %1 is a date", "%1, all day", dateOf(start));
            }
            return i18nc("@info %1 and %2 are dates", "%1 – %2, all day", dateOf(start), dateOf(end));
        }
        if (end <= start) {
            return i18nc("@info %1 is a date, %2 a time", "%1, %2", dateOf(start), timeOf(start));
        }
        if (sameDay(start, end)) {
            return i18nc("@info %1 is a date, %2 and %3 are times", "%1, %2 – %3", dateOf(start), timeOf(start), timeOf(end));
        }
        return i18nc("@info %1 and %2 are dates and times", "%1 – %2",
                     i18nc("@info date and time", "%1, %2", dateOf(start), timeOf(start)),
                     i18nc("@info date and time", "%1, %2", dateOf(end), timeOf(end)));
    }

    // Plain text to the subset of HTML that StyledText understands, with web
    // addresses turned into links. Everything else is escaped. Returns
    // { html, urls }.
    function linkify(text: string): var {
        const escape = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        const urls = [];
        const pattern = /https?:\/\/[^\s<>"']+/g;
        let html = "";
        let last = 0;
        let match;
        while ((match = pattern.exec(text)) !== null) {
            // Punctuation right after an address belongs to the sentence.
            const url = match[0].replace(/[.,;:!?)\]}]+$/, "");
            html += escape(text.slice(last, match.index))
                + '<a href="' + urls.length + '">' + escape(url) + "</a>";
            urls.push(url);
            last = match.index + url.length;
            pattern.lastIndex = last;
        }
        html += escape(text.slice(last));
        return { html: html.replace(/\r?\n/g, "<br>"), urls: urls };
    }

    function urlForLink(link: string): string {
        const urls = parsedDescription.urls;
        const index = parseInt(link, 10);
        return index >= 0 && index < urls.length ? urls[index] : "";
    }

    function openLink(link: string) {
        const url = urlForLink(link);
        if (url.length > 0) {
            Qt.openUrlExternally(url);
        }
    }

    // Not modal: pressing anywhere outside closes it and still reaches whatever
    // was pressed, so clicking another event swaps the popup over.
    modal: false
    focus: true
    closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside

    padding: Kirigami.Units.largeSpacing
    width: parent ? Math.min(parent.width - 2 * Kirigami.Units.largeSpacing, Kirigami.Units.gridUnit * 24) : implicitWidth
    x: parent ? Math.round((parent.width - width) / 2) : 0
    y: parent ? Math.max(0, Math.round((parent.height - height) / 2)) : 0

    contentItem: ColumnLayout {
        spacing: Kirigami.Units.largeSpacing

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing

            Rectangle {
                Layout.fillHeight: true
                implicitWidth: 5
                color: popup.eventColor
                visible: popup.eventColor !== ""
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Kirigami.Heading {
                    Layout.fillWidth: true
                    level: 3
                    text: popup.title
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                }

                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    text: popup.whenText
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    opacity: 0.75
                }
            }

            PlasmaComponents.ToolButton {
                Layout.alignment: Qt.AlignTop
                icon.name: "window-close"
                display: QQC2.AbstractButton.IconOnly
                text: i18nc("@action:button", "Close")
                onClicked: popup.close()

                PlasmaComponents.ToolTip {
                    text: parent.text
                    visible: parent.hovered
                }
            }
        }

        PlasmaComponents.ScrollView {
            id: descriptionView

            visible: popup.description.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(descriptionLabel.implicitHeight, popup.maxDescriptionHeight)

            // The text wraps, so it never needs a horizontal bar
            QQC2.ScrollBar.horizontal.policy: QQC2.ScrollBar.AlwaysOff

            PlasmaComponents.Label {
                id: descriptionLabel

                // Always leave room for the scroll bar. Following availableWidth
                // would make the text reflow, and the bar come and go, in a loop.
                width: descriptionView.width - descriptionView.QQC2.ScrollBar.vertical.implicitWidth
                text: popup.parsedDescription.html
                textFormat: Text.StyledText
                wrapMode: Text.Wrap
                linkColor: Kirigami.Theme.linkColor

                onLinkActivated: link => popup.openLink(link)

                HoverHandler {
                    cursorShape: descriptionLabel.hoveredLink !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
                }
            }
        }
    }
}
