/*
    SPDX-FileCopyrightText: 2026 MakrisJr
    SPDX-License-Identifier: GPL-3.0-only
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami

// What sits on the panel. Five styles:
//   0 one line of text      1 two lines of text      2 calendar page
//   3 calendar page + text  4 icon + text
MouseArea {
    id: compact

    enum Style { OneLine, TwoLines, Page, PageAndText, IconAndText }

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool horizontal: Plasmoid.formFactor === PlasmaCore.Types.Horizontal

    readonly property int style: Plasmoid.configuration.displayStyle
    readonly property real textScale: Plasmoid.configuration.textScale / 100
    readonly property real pad: Kirigami.Units.smallSpacing

    // Panel thickness (or a sensible equivalent on the desktop)
    readonly property real thickness: horizontal ? height
        : vertical ? width
        : Math.min(height, width / 3)

    readonly property bool showPage: style === CompactDate.Style.Page || style === CompactDate.Style.PageAndText
    readonly property bool showIcon: style === CompactDate.Style.IconAndText
    readonly property bool showText: style !== CompactDate.Style.Page
    readonly property bool twoLines: style === CompactDate.Style.TwoLines

    readonly property color textColor: Plasmoid.configuration.useCustomTextColor
        ? Plasmoid.configuration.textColor
        : Kirigami.Theme.textColor
    readonly property string fontFamily: Plasmoid.configuration.useCustomFont && Plasmoid.configuration.fontFamily !== ""
        ? Plasmoid.configuration.fontFamily
        : Kirigami.Theme.defaultFont.family

    // Text size that fits the panel thickness
    readonly property real oneLinePixelSize: vertical
        ? Kirigami.Theme.defaultFont.pixelSize * textScale
        : Math.max(8, thickness * 0.70 * textScale)
    readonly property real twoLinePixelSize: vertical
        ? Kirigami.Theme.defaultFont.pixelSize * 0.9 * textScale
        : Math.max(7, thickness * 0.46 * textScale)

    readonly property real pageSize: Math.round(Math.max(12, Math.min(thickness, thickness * textScale)))

    property bool wasExpanded: false

    hoverEnabled: true
    activeFocusOnTab: true
    acceptedButtons: Qt.LeftButton

    onPressed: wasExpanded = root.expanded
    onClicked: root.expanded = !wasExpanded

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Space:
        case Qt.Key_Enter:
        case Qt.Key_Return:
        case Qt.Key_Select:
            root.expanded = !root.expanded;
            event.accepted = true;
            break;
        }
    }

    Accessible.name: root.toolTipMainText
    Accessible.description: i18n("Show the calendar")
    Accessible.role: Accessible.Button

    Layout.minimumWidth: vertical ? -1 : content.implicitWidth + 2 * pad
    Layout.preferredWidth: vertical ? -1 : content.implicitWidth + 2 * pad
    Layout.maximumWidth: horizontal ? content.implicitWidth + 2 * pad : -1
    Layout.minimumHeight: vertical ? content.implicitHeight + 2 * pad : -1
    Layout.preferredHeight: vertical ? content.implicitHeight + 2 * pad : -1
    Layout.maximumHeight: vertical ? content.implicitHeight + 2 * pad : -1

    GridLayout {
        id: content

        anchors.centerIn: parent
        flow: compact.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: compact.vertical ? 3 : 1
        columns: compact.vertical ? 1 : 3
        rowSpacing: Kirigami.Units.smallSpacing
        columnSpacing: Kirigami.Units.smallSpacing * 1.5

        CalendarPage {
            visible: compact.showPage
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: compact.pageSize
            Layout.preferredHeight: compact.pageSize
            date: root.today
            accentColor: root.accentColor
            fontFamily: compact.fontFamily
        }

        Kirigami.Icon {
            visible: compact.showIcon
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: compact.vertical
                ? Math.min(compact.width - 2 * compact.pad, Kirigami.Units.iconSizes.medium)
                : Math.round(compact.thickness * 0.9)
            Layout.preferredHeight: Layout.preferredWidth
            source: Plasmoid.configuration.iconName || "office-calendar"
            active: compact.containsMouse
        }

        ColumnLayout {
            visible: compact.showText
            Layout.alignment: Qt.AlignCenter
            spacing: 0

            DateLabel {
                visible: !compact.twoLines
                text: root.oneLineText
                font.pixelSize: compact.oneLinePixelSize
            }
            DateLabel {
                visible: compact.twoLines
                text: root.formatDate(root.today, Plasmoid.configuration.topLineFormat)
                font.pixelSize: compact.twoLinePixelSize
                font.weight: Plasmoid.configuration.boldText ? Font.Bold : Font.Normal
                opacity: 0.8
            }
            DateLabel {
                visible: compact.twoLines
                text: root.formatDate(root.today, Plasmoid.configuration.bottomLineFormat)
                font.pixelSize: compact.twoLinePixelSize
                font.weight: Font.Bold
            }
        }
    }

    // Small dot telling that today has events
    Rectangle {
        visible: Plasmoid.configuration.showEventIndicator
            && Plasmoid.configuration.enabledCalendarPlugins.length > 0
            && root.todaysEvents.length > 0
        readonly property real size: Math.max(5, Math.round(compact.thickness * 0.28))
        width: size
        height: size
        radius: size / 2
        color: root.accentColor
        border.width: 1
        border.color: Kirigami.Theme.backgroundColor
        x: Math.min(compact.width - width, content.x + content.width - width / 2)
        y: Math.max(0, content.y - height / 3)
    }

    component DateLabel: PlasmaComponents.Label {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: compact.vertical ? compact.width - 2 * compact.pad : implicitWidth
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        wrapMode: compact.vertical ? Text.Wrap : Text.NoWrap
        fontSizeMode: compact.vertical ? Text.HorizontalFit : Text.FixedSize
        minimumPixelSize: 6
        textFormat: Text.PlainText
        color: compact.textColor
        font.family: compact.fontFamily
        font.weight: Plasmoid.configuration.boldText ? Font.Bold : Font.Normal
        font.italic: Plasmoid.configuration.italicText
    }
}
