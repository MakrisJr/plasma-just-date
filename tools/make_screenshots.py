#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 MakrisJr
# SPDX-License-Identifier: GPL-3.0-only
"""Regenerates the images in screenshots/ from the widget itself.

How it works: it copies package/ to a temporary folder and patches the copy
into a demo (fictional events, the PIM calendar plugin switched off so none of
your real events can show up, a fixed date, stock Breeze colours). Then it
runs the copy in `plasmawindowed` with QT_QPA_PLATFORM=offscreen, where the
widget renders its own scene to PNG files (QML grabToImage). Finally Pillow
adds rounded corners and a shadow. Nothing here touches the installed widget
or your Plasma config.

Needs: plasmawindowed, python3 with Pillow, the Breeze colour schemes and
Plasma themes. Run it from anywhere:

    python3 tools/make_screenshots.py            # light and dark
    python3 tools/make_screenshots.py --themes light
    python3 tools/make_screenshots.py --keep     # keep the temp folder, print its path
"""

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

REPO = Path(__file__).resolve().parent.parent
PACKAGE = REPO / "package"
OUT = REPO / "screenshots"

APPLET_ID = "io.github.makrisjr.justdate.demo"
SCALE = 2  # render at 2x so text stays sharp when the README scales it down

THEMES = {
    # colour scheme file, Plasma theme, text colour, background of the panel-styles sheet
    "light": {"scheme": "BreezeLight", "plasma": "breeze-light", "text": (35, 38, 41), "panel": (239, 240, 241)},
    "dark": {"scheme": "BreezeDark", "plasma": "breeze-dark", "text": (252, 252, 252), "panel": (49, 54, 59)},
}

# --------------------------------------------------------------------------
# The demo: injected into CalendarView.qml of the throw-away copy only.
# --------------------------------------------------------------------------

DEMO_QML = r"""
    // ---- DEMO MODE (added by tools/make_screenshots.py, never shipped) ----
    property var demoEvents: [
        { title: "Product launch day", isAllDay: true, eventColor: "#f67400",
          startDateTime: new Date(2026, 11, 3), endDateTime: new Date(2026, 11, 3), description: "" },
        { title: "Team stand-up", isAllDay: false, eventColor: "#3daee9",
          startDateTime: new Date(2026, 11, 3, 9, 30), endDateTime: new Date(2026, 11, 3, 10, 0), description: "" },
        { title: "Design review", isAllDay: false, eventColor: "#9b59b6",
          startDateTime: new Date(2026, 11, 3, 11, 0), endDateTime: new Date(2026, 11, 3, 12, 30),
          description: "Walk through the new calendar popup and agree what ships.\n\nJoin the call: https://meet.example.com/design-review\nNotes and mockups: https://docs.example.com/design-review-notes\n\nPlease read the draft beforehand." },
        { title: "Lunch with Alex", isAllDay: false, eventColor: "#27ae60",
          startDateTime: new Date(2026, 11, 3, 13, 0), endDateTime: new Date(2026, 11, 3, 14, 0), description: "" },
        { title: "Dentist appointment", isAllDay: false, eventColor: "#e5383b",
          startDateTime: new Date(2026, 11, 3, 15, 30), endDateTime: new Date(2026, 11, 3, 16, 30), description: "" },
        { title: "Evening run", isAllDay: false, eventColor: "#1abc9c",
          startDateTime: new Date(2026, 11, 3, 18, 0), endDateTime: new Date(2026, 11, 3, 19, 0), description: "" },
        { title: "Book club", isAllDay: false, eventColor: "#fdbc4b",
          startDateTime: new Date(2026, 11, 3, 19, 30), endDateTime: new Date(2026, 11, 3, 21, 0), description: "" }
    ]

    // Plasma's calendar plugins can't be fed made-up events (the PIM source is off on
    // purpose, and the event type can't be built from QML), so the month grid would
    // have no dots on the demo days. These add them: one dot per event, up to five a
    // day, in the event's calendar colour, laid out like the grid's own dots (a copy of
    // the dot it drew for a holiday gives the size and the place; 4 px apart, centred).
    // Day of December -> colours of its events. The 3rd takes the colours of the
    // agenda's events, so the two agree.
    property var demoDots: ({
        "1": ["#3daee9"],
        "7": ["#f67400"],
        "8": ["#27ae60"],
        "10": ["#e5383b"],
        "14": ["#3daee9", "#9b59b6"],
        "16": ["#1abc9c"],
        "17": ["#3daee9", "#9b59b6", "#27ae60", "#e5383b"],
        "22": ["#fdbc4b"]
    })
    function demoFind(item, matches) {
        if (!item) return null;
        if (matches(item)) return item;
        for (let i = 0; i < item.children.length; ++i) {
            const found = demoFind(item.children[i], matches);
            if (found) return found;
        }
        return null;
    }
    function demoAddDots() {
        const refCell = demoFind(monthView, it => it.objectName === "calendarCell-2026-12-25");
        const ref = refCell ? demoFind(refCell, it => it.radius !== undefined && it.width === it.height
            && it.width >= 3 && it.width <= 14 && it.visible) : null;
        if (!ref) { console.log("DOTS no reference dot found (holiday cell for 25 December)"); return; }
        const origin = ref.mapToItem(refCell, 0, 0);
        console.log("DOTS reference dot " + ref.width + "px at " + Math.round(origin.x) + "," + Math.round(origin.y)
            + " in a " + Math.round(refCell.width) + "x" + Math.round(refCell.height) + " cell");
        const days = Object.assign({}, calendar.demoDots);
        days["3"] = calendar.demoEvents.map(e => e.eventColor);
        for (const day in days) {
            const cell = demoFind(monthView, it => it.objectName === "calendarCell-2026-12-" + day);
            if (!cell) continue;
            const colors = days[day].slice(0, 5);
            for (let i = 0; i < colors.length; ++i) {
                const dot = Qt.createQmlObject("import QtQuick; Rectangle {}", cell);
                dot.width = ref.width;
                dot.height = ref.height;
                dot.radius = ref.radius;
                dot.color = colors[i];
                // the grid's dots sit in a row centred in the cell, 4 px apart
                dot.x = origin.x + (i - (colors.length - 1) / 2) * (ref.width + 4);
                dot.y = origin.y;
            }
        }
    }

    function demoShot(name, item) {
        item.grabToImage(function(r) {
            console.log("SHOT " + name + " saved=" + r.saveToFile("@OUT@/" + name + ".png"));
        }, Qt.size(Math.round(item.width * @SCALE@), Math.round(item.height * @SCALE@)));
    }
    function demoGeom(label, item, target) {
        const p = item.mapToItem(target, 0, 0);
        console.log("GEOM " + label + " " + [p.x, p.y, item.width, item.height].map(Math.round).join(" "));
    }

    // Plasma's popup frame supplies the background in real life; here the scene draws it
    Rectangle { anchors.fill: parent; z: -1000; color: Kirigami.Theme.backgroundColor }

    // The five panel styles, drawn off screen
    Item {
        id: demoStylesHost
        x: -6000
        width: 900
        height: 400
        Repeater {
            id: demoStyleRepeater
            model: 5
            delegate: Item {
                id: demoRow
                required property int index
                x: 0
                y: index * 60
                width: cd.width + 24
                height: 52
                Rectangle { anchors.fill: parent; color: Qt.darker(Kirigami.Theme.backgroundColor, 1.07) }
                CompactDate {
                    id: cd
                    x: 12
                    y: 4
                    width: Math.max(60, Layout.preferredWidth)
                    height: 44
                    styleOverride: demoRow.index
                }
            }
        }
    }

    // The Appearance settings page, drawn off screen
    Item {
        id: demoConfigHost
        x: -8000
        width: 720
        height: 590
        Rectangle { anchors.fill: parent; color: Kirigami.Theme.backgroundColor }
    }

    Timer { interval: 2500; running: true; onTriggered: {
        eventsList.model = calendar.demoEvents;
        calendar.demoGeom("calendar", calendar, calendar);
        calendar.demoGeom("agenda", agenda, calendar);
        calendar.demoGeom("syncButton", syncButton, calendar);
        const comp = Qt.createComponent("configAppearance.qml");
        if (comp.status === Component.Ready) {
            // the widget's real defaults, as the settings dialog would load them
            comp.createObject(demoConfigHost, { y: 14, width: 720, height: 560, cfg_displayStyle: 3, cfg_dateFormat: "longDate",
                cfg_customDateFormat: "ddd d MMM", cfg_topLineFormat: "dddd", cfg_bottomLineFormat: "d MMMM",
                cfg_iconName: "office-calendar", cfg_textScale: 100, cfg_useCustomFont: false, cfg_fontFamily: "",
                cfg_boldText: false, cfg_italicText: false, cfg_useCustomTextColor: false, cfg_textColor: "#ffffff",
                cfg_useCustomAccentColor: false, cfg_accentColor: "#e5383b", cfg_showEventIndicator: true });
        } else {
            console.log("CONFIGERR " + comp.errorString());
        }
    } }
    // 1. the popup
    Timer { interval: 4200; running: true; onTriggered: calendar.demoAddDots() }
    Timer { interval: 4600; running: true; onTriggered: calendar.demoShot("raw_popup", calendar) }
    // 2. an event's details
    Timer { interval: 5500; running: true; onTriggered: eventsList.itemAtIndex(2).clicked() }
    Timer { interval: 6600; running: true; onTriggered: {
        calendar.demoShot("raw_details_popup", detailsPopup.contentItem.parent);
        calendar.demoGeom("details_popup", detailsPopup.contentItem.parent, calendar);
    } }
    Timer { interval: 7000; running: true; onTriggered: detailsPopup.close() }
    // 3. the Sync button: tooltip with the last sync time, then busy
    Timer { interval: 7800; running: true; onTriggered: {
        Plasmoid.configuration.lastSyncTime = new Date(Date.now() - 4 * 60000).toISOString();
        syncButton.now = new Date();
        syncTip.visible = true;
    } }
    Timer { interval: 8800; running: true; onTriggered: {
        calendar.demoShot("raw_sync_tip_base", calendar);
        calendar.demoShot("raw_sync_tip", syncTip.contentItem.parent);
        calendar.demoGeom("sync_tip", syncTip.contentItem.parent, calendar);
    } }
    Timer { interval: 9400; running: true; onTriggered: { syncTip.visible = false; calendarSync.item.syncing = true; } }
    Timer { interval: 10000; running: true; onTriggered: calendar.demoShot("raw_sync_busy", calendar) }
    Timer { interval: 10600; running: true; onTriggered: { calendarSync.item.syncing = false; } }
    // 4. panel styles and the settings page
    Timer { interval: 11000; running: true; onTriggered: {
        // lights the "today has events" dot
        root.todaysEvents = [ { title: "Demo", isAllDay: true, startDateTime: new Date(2026, 11, 3), endDateTime: new Date(2026, 11, 3) } ];
        for (let i = 0; i < 5; ++i) {
            const row = demoStyleRepeater.itemAt(i);
            console.log("GEOM style" + i + " " + [row.width, row.height].join(" "));
            calendar.demoShot("raw_style" + i, row);
        }
        if (demoConfigHost.children.length > 1) {
            calendar.demoShot("raw_settings", demoConfigHost);
        }
    } }
    Timer { interval: 13500; running: true; onTriggered: Qt.quit() }
    // ---- end DEMO MODE ----
"""


def patch(path: Path, old: str, new: str, count: int = 1) -> None:
    text = path.read_text()
    if old not in text:
        sys.exit(f"patch failed: {old[:60]!r} not found in {path.name} (has the widget code changed?)")
    path.write_text(text.replace(old, new, count))


def build_demo(root: Path, raw_out: Path) -> None:
    dest = root / "data" / "plasma" / "plasmoids" / APPLET_ID
    dest.parent.mkdir(parents=True)
    shutil.copytree(PACKAGE, dest)
    ui = dest / "contents" / "ui"

    patch(dest / "metadata.json", '"io.github.makrisjr.justdate"', f'"{APPLET_ID}"')
    # No PIM calendar plugin: only public holidays, so no real events can appear
    patch(dest / "contents/config/main.xml", "<default>holidaysevents,pimevents</default>", "<default>holidaysevents</default>")

    main = ui / "main.qml"
    patch(main, "property date today: root.startOfDay(new Date())", "property date today: new Date(2026, 11, 3)")
    patch(main, "preferredRepresentation: compactRepresentation", "preferredRepresentation: fullRepresentation")
    patch(main, "running: true\n        triggeredOnStart: true", "running: false\n        triggeredOnStart: false")

    patch(ui / "CompactDate.qml",
          "readonly property int style: Plasmoid.configuration.displayStyle",
          "property int styleOverride: -1\n    readonly property int style: styleOverride >= 0 ? styleOverride : Plasmoid.configuration.displayStyle")

    patch(ui / "configAppearance.qml", "readonly property date sampleDate: new Date()",
          "readonly property date sampleDate: new Date(2026, 11, 3)")

    view = ui / "CalendarView.qml"
    patch(view, 'readonly property bool pimEventsEnabled: Plasmoid.configuration.enabledCalendarPlugins.indexOf("pimevents") > -1',
          "readonly property bool pimEventsEnabled: true")
    patch(view, "readonly property bool available: status === Loader.Ready && item !== null && item.calendarInstalled",
          "readonly property bool available: true")
    patch(view, "Layout.maximumHeight: Kirigami.Units.gridUnit * 40",
          "Layout.maximumHeight: Kirigami.Units.gridUnit * 40\n    Layout.preferredWidth: Kirigami.Units.gridUnit * 45\n    Layout.preferredHeight: Kirigami.Units.gridUnit * 27")
    marker = "    // Vertical separator line between columns"
    demo = DEMO_QML.replace("@OUT@", str(raw_out)).replace("@SCALE@", str(SCALE))
    patch(view, marker, demo + "\n" + marker)


def write_theme(cfg: Path, theme: str) -> None:
    t = THEMES[theme]
    colors = Path(f"/usr/share/color-schemes/{t['scheme']}.colors")
    if not colors.exists():
        sys.exit(f"missing colour scheme {colors}")
    cfg.mkdir(parents=True, exist_ok=True)
    (cfg / "kdeglobals").write_text(
        f"[General]\nColorScheme={t['scheme']}\n\n[KDE]\nwidgetStyle=Breeze\n\n" + colors.read_text())
    (cfg / "plasmarc").write_text(f"[Theme]\nname={t['plasma']}\n")
    # one plain holiday region, so the month grid has a few labels and dots
    (cfg / "plasma_calendar_holiday_regions").write_text("[General]\nselectedRegions=gb-eaw_en-gb\n")


def render(root: Path, theme: str) -> tuple[Path, dict]:
    raw = root / f"raw_{theme}"
    raw.mkdir()
    build_demo(root / theme, raw)
    cfg = root / f"config_{theme}"
    write_theme(cfg, theme)

    env = dict(os.environ)
    env.update({
        "QT_QPA_PLATFORM": "offscreen",
        "QT_QUICK_BACKEND": "software",
        "QT_QPA_PLATFORMTHEME": "kde",
        "XDG_CONFIG_HOME": str(cfg),
        "XDG_CONFIG_DIRS": "/etc/xdg",
        "XDG_DATA_DIRS": f"{root / theme / 'data'}:{env.get('XDG_DATA_DIRS', '/usr/local/share:/usr/share')}",
        "XDG_CACHE_HOME": str(root / f"cache_{theme}"),
        "LANG": "en_GB.UTF-8",
        "LANGUAGE": "en_GB",
        "TZ": "Europe/London",
    })
    # plasmawindowed doesn't exit on Qt.quit(), so watch its log for the last
    # image and stop it ourselves.
    log_path = root / f"log_{theme}.txt"
    with open(log_path, "w") as log_file:
        proc = subprocess.Popen(["plasmawindowed", APPLET_ID], env=env, stdout=log_file, stderr=subprocess.STDOUT)
        deadline = time.time() + 60
        while time.time() < deadline and proc.poll() is None:
            time.sleep(0.5)
            if "SHOT raw_style4" in log_path.read_text(errors="replace"):
                time.sleep(3)  # the settings page is grabbed right after the styles
                break
        proc.terminate()
        try:
            proc.wait(10)
        except subprocess.TimeoutExpired:
            proc.kill()
    log = log_path.read_text(errors="replace")

    geom = {}
    for line in log.splitlines():
        m = re.search(r"GEOM (\S+) ([\d.\- ]+)$", line)
        if m:
            geom[m.group(1)] = [int(float(v)) for v in m.group(2).split()]
        if "CONFIGERR" in line:
            print("  settings page could not be created:", line.split("CONFIGERR", 1)[1].strip()[:300])
    shots = sorted(p.name for p in raw.glob("*.png"))
    print(f"  [{theme}] rendered: {', '.join(shots) or 'nothing'}")
    return raw, geom


# --------------------------------------------------------------------------
# Composition
# --------------------------------------------------------------------------

def rounded(img: Image.Image, radius: int) -> Image.Image:
    img = img.convert("RGBA")
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, img.width - 1, img.height - 1], radius, fill=255)
    img.putalpha(mask)
    return img


def border(img: Image.Image, radius: int, color) -> Image.Image:
    ImageDraw.Draw(img).rounded_rectangle([0, 0, img.width - 1, img.height - 1], radius, outline=color, width=2)
    return img


def shadowed(img: Image.Image, pad: int = 64, blur: int = 20, dy: int = 10, opacity: int = 95) -> Image.Image:
    canvas = Image.new("RGBA", (img.width + 2 * pad, img.height + 2 * pad), (0, 0, 0, 0))
    alpha = Image.new("L", canvas.size, 0)
    alpha.paste(img.getchannel("A"), (pad, pad + dy))
    alpha = alpha.filter(ImageFilter.GaussianBlur(blur)).point(lambda v: v * opacity // 255)
    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    shadow.putalpha(alpha)
    canvas = Image.alpha_composite(canvas, shadow)
    canvas.alpha_composite(img, (pad, pad))
    return canvas


def card(img: Image.Image, theme: str, radius: int = 14 * SCALE // 2) -> Image.Image:
    edge = (0, 0, 0, 55) if theme == "light" else (255, 255, 255, 45)
    return shadowed(border(rounded(img, radius), radius, edge))


def place_popup(base: Image.Image, popup: Image.Image, at: tuple[int, int], theme: str) -> Image.Image:
    """Lays a popup (its own render) over the base with a soft shadow."""
    radius = 6 * SCALE
    pop = border(rounded(popup, radius), radius, (0, 0, 0, 60) if theme == "light" else (255, 255, 255, 50))
    pad = 40
    layer = Image.new("RGBA", (pop.width + 2 * pad, pop.height + 2 * pad), (0, 0, 0, 0))
    alpha = Image.new("L", layer.size, 0)
    alpha.paste(pop.getchannel("A"), (pad, pad + 6))
    alpha = alpha.filter(ImageFilter.GaussianBlur(14)).point(lambda v: v * 120 // 255)
    layer.putalpha(alpha)
    layer.alpha_composite(pop, (pad, pad))
    out = base.convert("RGBA")
    out.alpha_composite(layer, (at[0] - pad, at[1] - pad))
    return out


def load(raw: Path, name: str) -> Image.Image:
    return Image.open(raw / f"{name}.png").convert("RGBA")


def compose(theme: str, raw: Path, geom: dict) -> None:
    suffix = "" if theme == "light" else "-dark"
    OUT.mkdir(exist_ok=True)
    font_path = subprocess.run(["fc-match", "-f", "%{file}", "Noto Sans:style=Regular"], capture_output=True, text=True).stdout
    font = ImageFont.truetype(font_path, 15 * SCALE)

    def save(img: Image.Image, name: str) -> None:
        img.save(OUT / f"{name}{suffix}.png", optimize=True)
        print(f"  wrote screenshots/{name}{suffix}.png  {img.width}x{img.height}")

    if (raw / "raw_popup.png").exists():
        save(card(load(raw, "raw_popup"), theme), "popup")

    if (raw / "raw_details_popup.png").exists() and "details_popup" in geom:
        # the popup is drawn in the middle of the agenda; use the geometry the widget reported
        base = load(raw, "raw_popup")
        x, y, w, h = geom["details_popup"]
        pop = load(raw, "raw_details_popup")
        combined = place_popup(base, pop, (x * SCALE, y * SCALE), theme)
        save(card(combined, theme), "event-details")

    if (raw / "raw_sync_tip.png").exists() and "sync_tip" in geom and "agenda" in geom:
        # the left column from the top of the popup (the date and the Events row
        # with the buttons) down to just below the tooltip
        ax, ay, aw, ah = geom["agenda"]
        tx, ty, tw, th = geom["sync_tip"]
        cal_h = geom["calendar"][3]
        box = (0, 0, (ax + aw) * SCALE, min(cal_h, ty + th + 24) * SCALE)
        tipped = place_popup(load(raw, "raw_sync_tip_base"), load(raw, "raw_sync_tip"), (tx * SCALE, ty * SCALE), theme).crop(box)
        panels = [tipped]
        if (raw / "raw_sync_busy.png").exists():
            panels.append(load(raw, "raw_sync_busy").crop(box))
        save(card_stack(panels, theme, 24 * SCALE), "sync")

    styles = [raw / f"raw_style{i}.png" for i in range(5)]
    if all(p.exists() for p in styles):
        labels = ["Text, one line", "Text, two lines", "Calendar page", "Calendar page with text", "Icon with text"]
        # each row was rendered with its own background; keep its own width, left aligned
        imgs = [rounded(Image.open(p).convert("RGBA"), 8 * SCALE) for p in styles]
        t = THEMES[theme]
        pad = 28 * SCALE
        gap = 12 * SCALE
        label_w = max(int(font.getlength(s)) for s in labels) + 32 * SCALE
        row_h = max(i.height for i in imgs)
        W = pad * 2 + label_w + max(i.width for i in imgs)
        H = pad * 2 + len(imgs) * row_h + (len(imgs) - 1) * gap
        sheet = Image.new("RGBA", (W, H), t["panel"] + (255,))
        d = ImageDraw.Draw(sheet)
        for i, (img, label) in enumerate(zip(imgs, labels)):
            y = pad + i * (row_h + gap)
            d.text((pad, y + row_h // 2), label, font=font, fill=t["text"] + (255,), anchor="lm")
            sheet.alpha_composite(img, (pad + label_w, y))
        save(card(sheet, theme), "panel-styles")

    if (raw / "raw_settings.png").exists():
        save(card(load(raw, "raw_settings"), theme), "settings")


def card_stack(panels: list, theme: str, gap: int) -> Image.Image:
    w = max(p.width for p in panels)
    h = sum(p.height for p in panels) + gap * (len(panels) - 1)
    stack = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    y = 0
    for p in panels:
        radius = 10 * SCALE
        edge = (0, 0, 0, 55) if theme == "light" else (255, 255, 255, 45)
        stack.alpha_composite(border(rounded(p, radius), radius, edge), (0, y))
        y += p.height + gap
    return shadowed(stack)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--themes", nargs="+", choices=list(THEMES), default=list(THEMES))
    parser.add_argument("--keep", action="store_true", help="keep the temporary folder and print its path")
    args = parser.parse_args()

    if shutil.which("plasmawindowed") is None:
        sys.exit("plasmawindowed not found (it ships with plasma-workspace)")

    root = Path(tempfile.mkdtemp(prefix="just-date-shots-"))
    try:
        for theme in args.themes:
            print(f"Rendering the {theme} theme ...")
            raw, geom = render(root, theme)
            compose(theme, raw, geom)
    finally:
        if args.keep:
            print("kept:", root)
        else:
            shutil.rmtree(root, ignore_errors=True)


if __name__ == "__main__":
    main()
