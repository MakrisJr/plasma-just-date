/*
    SPDX-FileCopyrightText: 2026 MakrisJr
    SPDX-License-Identifier: GPL-3.0-only
*/

import QtQuick

import org.kde.kirigami as Kirigami

// A tear-off calendar page: coloured strip with the month, big day number below.
Item {
    id: page

    property date date: new Date()
    property color accentColor: Kirigami.Theme.highlightColor
    property string fontFamily: Kirigami.Theme.defaultFont.family

    // The page uses the panel's text colour, so it reads as a "page" on both
    // light and dark panels and follows panel-theming widgets. Text on it is
    // picked for contrast rather than taken from the theme, because those
    // widgets may set the theme's background to the same colour as its text.
    readonly property color paperColor: Kirigami.Theme.textColor
    readonly property color inkColor: contrastingColor(paperColor)
    readonly property color stripTextColor: contrastingColor(accentColor)

    function contrastingColor(c: color): color {
        return Kirigami.ColorUtils.brightnessForColor(c) === Kirigami.ColorUtils.Dark
            ? Qt.rgba(1, 1, 1, 0.95) : Qt.rgba(0, 0, 0, 0.85);
    }

    readonly property real radius: Math.max(2, width * 0.16)
    readonly property real stripHeight: Math.round(height * 0.34)

    Rectangle {
        anchors.fill: parent
        radius: page.radius
        color: page.paperColor
    }

    // Strip: rounded top corners only
    Rectangle {
        id: strip
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: page.stripHeight
        radius: page.radius
        color: page.accentColor

        Rectangle {
            anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
            height: Math.min(parent.height, page.radius)
            color: page.accentColor
        }

        PageText {
            // Too small to read on thin panels: the strip alone still reads as a calendar
            visible: parent.height >= 9
            anchors.fill: parent
            label: Qt.locale().monthName(page.date.getMonth(), Locale.ShortFormat).toUpperCase()
            fill: page.stripTextColor
            family: page.fontFamily
            pixelSize: Math.min(parent.height * 0.78, parent.width / Math.max(1, label.length * 0.68))
        }
    }

    PageText {
        anchors {
            top: strip.bottom
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        label: page.date.getDate()
        fill: page.inkColor
        family: page.fontFamily
        // Digits are ~0.72 of the pixel size tall, so this fills the body
        // without clipping; two digits still fit the square's width.
        pixelSize: Math.min(height * 1.05, width * 0.62)
    }

    // Text painted on a Canvas, with deliberately unusual property names:
    // panel-theming widgets such as Panel Colorizer recolour every item that
    // has "text" and "color" properties, which would paint the number in the
    // same colour as the page.
    component PageText: Canvas {
        id: pageText

        property string label
        property color fill
        property real pixelSize: 10
        property string family: Kirigami.Theme.defaultFont.family

        onLabelChanged: requestPaint()
        onFillChanged: requestPaint()
        onPixelSizeChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: requestPaint()
        onFamilyChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (width <= 0 || height <= 0 || label === "") {
                return;
            }
            const size = Math.max(4, Math.round(pixelSize));
            ctx.fillStyle = fill;
            ctx.font = "bold " + size + "px \"" + family + "\"";
            ctx.textAlign = "center";
            ctx.textBaseline = "middle";
            ctx.fillText(label, width / 2, height / 2 + size * 0.04);
        }
    }
}
