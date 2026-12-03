/*
    SPDX-FileCopyrightText: 2026 MakrisJr
    SPDX-License-Identifier: GPL-3.0-only
*/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils
import org.kde.iconthemes as KIconThemes
import org.kde.kquickcontrols as KQuickControls

KCMUtils.SimpleKCM {
    id: page

    property int cfg_displayStyle
    property string cfg_dateFormat
    property alias cfg_customDateFormat: customFormatField.text
    property alias cfg_topLineFormat: topLineField.text
    property alias cfg_bottomLineFormat: bottomLineField.text
    property string cfg_iconName
    property alias cfg_textScale: scaleSlider.value
    property alias cfg_useCustomFont: customFontCheck.checked
    property string cfg_fontFamily
    property alias cfg_boldText: boldCheck.checked
    property alias cfg_italicText: italicCheck.checked
    property alias cfg_useCustomTextColor: customTextColorCheck.checked
    property alias cfg_textColor: textColorButton.color
    property alias cfg_useCustomAccentColor: customAccentCheck.checked
    property alias cfg_accentColor: accentColorButton.color
    property alias cfg_showEventIndicator: eventDotCheck.checked

    readonly property date sampleDate: new Date()
    readonly property bool usesOneLine: cfg_displayStyle !== 1 && cfg_displayStyle !== 2

    function sample(format: string): string {
        return format === "" ? "" : Qt.locale().toString(sampleDate, format);
    }

    Kirigami.FormLayout {

        QQC2.ComboBox {
            id: styleCombo
            Kirigami.FormData.label: i18nc("@label:listbox", "Panel style:")
            Layout.fillWidth: true
            textRole: "text"
            valueRole: "value"
            model: [
                { value: 0, text: i18nc("@item:inlistbox panel style", "Text, one line") },
                { value: 1, text: i18nc("@item:inlistbox panel style", "Text, two lines") },
                { value: 2, text: i18nc("@item:inlistbox panel style", "Calendar page") },
                { value: 3, text: i18nc("@item:inlistbox panel style", "Calendar page with text") },
                { value: 4, text: i18nc("@item:inlistbox panel style", "Icon with text") },
            ]
            currentIndex: model.findIndex(item => item.value === page.cfg_displayStyle)
            onActivated: index => page.cfg_displayStyle = model[index].value
        }

        Item { Kirigami.FormData.isSection: true }

        // ---- One-line text -------------------------------------------------
        QQC2.ComboBox {
            id: formatCombo
            Kirigami.FormData.label: i18nc("@label:listbox", "Date format:")
            Layout.fillWidth: true
            enabled: page.usesOneLine
            textRole: "text"
            valueRole: "value"
            model: [
                { value: "longDate", text: i18nc("@item:inlistbox %1 is an example", "Long date (%1)", page.sampleDate.toLocaleDateString(Qt.locale(), Locale.LongFormat)) },
                { value: "shortDate", text: i18nc("@item:inlistbox %1 is an example", "Short date (%1)", page.sampleDate.toLocaleDateString(Qt.locale(), Locale.ShortFormat)) },
                { value: "isoDate", text: i18nc("@item:inlistbox %1 is an example", "ISO date (%1)", Qt.formatDate(page.sampleDate, Qt.ISODate)) },
                { value: "custom", text: i18nc("@item:inlistbox", "Custom") },
            ]
            currentIndex: Math.max(0, model.findIndex(item => item.value === page.cfg_dateFormat))
            onActivated: index => page.cfg_dateFormat = model[index].value
        }

        RowLayout {
            visible: page.cfg_dateFormat === "custom"
            enabled: page.usesOneLine
            QQC2.TextField {
                id: customFormatField
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
            }
            QQC2.Label {
                text: page.sample(customFormatField.text)
                opacity: 0.7
                textFormat: Text.PlainText
            }
        }

        // ---- Two-line text -------------------------------------------------
        RowLayout {
            Kirigami.FormData.label: i18nc("@label:textbox", "Top line:")
            enabled: page.cfg_displayStyle === 1
            QQC2.TextField {
                id: topLineField
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
            }
            QQC2.Label {
                text: page.sample(topLineField.text)
                opacity: 0.7
                textFormat: Text.PlainText
            }
        }
        RowLayout {
            Kirigami.FormData.label: i18nc("@label:textbox", "Bottom line:")
            enabled: page.cfg_displayStyle === 1
            QQC2.TextField {
                id: bottomLineField
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
            }
            QQC2.Label {
                text: page.sample(bottomLineField.text)
                opacity: 0.7
                textFormat: Text.PlainText
            }
        }

        QQC2.Label {
            visible: page.cfg_dateFormat === "custom" || page.cfg_displayStyle === 1
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            text: i18n("Codes: d / dd day, ddd / dddd weekday, M / MM / MMM / MMMM month, yy / yyyy year. <a href=\"https://doc.qt.io/qt-6/qml-qtqml-qt.html#formatDateTime-method\">All codes</a>")
            onLinkActivated: link => Qt.openUrlExternally(link)
            HoverHandler { cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor }
        }

        // ---- Icon -----------------------------------------------------------
        QQC2.Button {
            Kirigami.FormData.label: i18nc("@label", "Icon:")
            enabled: page.cfg_displayStyle === 4
            icon.name: page.cfg_iconName || "office-calendar"
            text: i18nc("@action:button", "Choose…")
            onClicked: iconDialog.open()

            KIconThemes.IconDialog {
                id: iconDialog
                onIconNameChanged: iconName => page.cfg_iconName = iconName || "office-calendar"
            }
        }

        Item { Kirigami.FormData.isSection: true }

        // ---- Text look -------------------------------------------------------
        RowLayout {
            Kirigami.FormData.label: i18nc("@label:slider", "Size:")
            QQC2.Slider {
                id: scaleSlider
                Layout.preferredWidth: Kirigami.Units.gridUnit * 10
                from: 50
                to: 160
                stepSize: 5
            }
            QQC2.Label {
                text: i18nc("@label percentage", "%1%", scaleSlider.value)
                Layout.minimumWidth: Kirigami.Units.gridUnit * 2.5
            }
        }

        QQC2.CheckBox {
            id: customFontCheck
            Kirigami.FormData.label: i18nc("@label", "Font:")
            text: i18nc("@option:check", "Use a custom font")
        }
        QQC2.ComboBox {
            id: fontCombo
            enabled: customFontCheck.checked
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 16
            model: Qt.fontFamilies()
            currentIndex: Math.max(0, model.indexOf(page.cfg_fontFamily || Kirigami.Theme.defaultFont.family))
            onActivated: page.cfg_fontFamily = currentText
            delegate: QQC2.ItemDelegate {
                required property string modelData
                required property int index
                width: ListView.view.width
                text: modelData
                font.family: modelData
                highlighted: fontCombo.highlightedIndex === index
            }
        }
        QQC2.CheckBox {
            id: boldCheck
            text: i18nc("@option:check", "Bold")
        }
        QQC2.CheckBox {
            id: italicCheck
            text: i18nc("@option:check", "Italic")
        }

        Item { Kirigami.FormData.isSection: true }

        // ---- Colours ---------------------------------------------------------
        RowLayout {
            Kirigami.FormData.label: i18nc("@label", "Text color:")
            QQC2.CheckBox {
                id: customTextColorCheck
                text: i18nc("@option:check", "Custom")
                // Start from the current theme colour rather than the stored default
                onToggled: if (checked) textColorButton.color = Kirigami.Theme.textColor
            }
            KQuickControls.ColorButton {
                id: textColorButton
                enabled: customTextColorCheck.checked
            }
        }
        RowLayout {
            Kirigami.FormData.label: i18nc("@label", "Accent color:")
            QQC2.CheckBox {
                id: customAccentCheck
                text: i18nc("@option:check", "Custom")
                onToggled: if (checked) accentColorButton.color = Kirigami.Theme.highlightColor
            }
            KQuickControls.ColorButton {
                id: accentColorButton
                enabled: customAccentCheck.checked
            }
        }
        QQC2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 20
            wrapMode: Text.Wrap
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            text: i18n("The accent color is used for the calendar page and the event dot. Without a custom one, the system accent color is used.")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: eventDotCheck
            Kirigami.FormData.label: i18nc("@label", "Events:")
            text: i18nc("@option:check", "Show a dot when today has events")
        }
    }
}
