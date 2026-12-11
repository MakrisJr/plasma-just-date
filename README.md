# Just Date

A KDE Plasma 6 widget that shows **today's date on the panel, without a clock**.
Clicking it opens the same calendar and events popup as Plasma's Digital Clock.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="screenshots/popup-dark.png">
    <img src="screenshots/popup.png" width="800"
         alt="The Just Date popup: the day's events on the left with Sync and Add buttons, the month calendar on the right">
  </picture>
</p>

## Features

- **The Digital Clock's popup**: the month, year and decade calendar, plus the
  list of the selected day's events. It uses the same event sources as the
  clock: Holidays, your PIM calendars (KOrganizer / Merkuro, Google, CalDAV,
  …), Astronomical events and alternate calendars. Each source has its own
  settings page.
- **Click an event** to see its details: the full title, the date and time, and
  the whole description, with web links (meeting invites, for example) that you
  can click. It can't open the event in KOrganizer or Merkuro, because Plasma
  doesn't tell widgets which event is which.
- **Add…** opens KOrganizer or Merkuro, if you have one installed.
- **Sync** asks Akonadi (the service behind KOrganizer, Merkuro and the PIM
  calendar source) to fetch all your calendars now, so new events show up
  without waiting for the next scheduled sync. A spinner shows while it runs,
  and a warning icon if it failed. Hover over it to see **Last synced**: the
  time of the last sync started with this button. Syncs that Akonadi runs by
  itself on its schedule aren't counted, because the widget can't see them.
  It needs `qdbus6` (or `qdbus-qt6` / `qdbus`) and only appears when the PIM
  calendar source is enabled. How often Akonadi syncs on its own is set per
  account, not by this widget.
- **Five panel styles**
  - Text, one line: long, short, ISO or a custom date format
  - Text, two lines: separate formats for the top and bottom lines
  - Calendar page: a small tear-off page with the day number
  - Calendar page with text
  - Icon with text: pick any icon

  <p align="center">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="screenshots/panel-styles-dark.png">
      <img src="screenshots/panel-styles.png" width="640"
           alt="The five panel styles: one-line text, two-line text, calendar page, calendar page with text, icon with text">
    </picture>
  </p>

- Text size, custom font, bold and italic, custom text colour, and a custom
  accent colour for the calendar page.
- An optional **dot when today has events**. The tooltip shows the week number
  and today's events.
- Pin the popup open, show week numbers, and choose the first day of the week.
- The date updates at midnight, after resume from suspend, and when the time
  zone changes.
- Works with panel-theming widgets such as Panel Colorizer.

## Install

**From the KDE Store**: right-click the panel → *Add or Manage Widgets…* →
*Get New Widgets…* → *Download New Plasma Widgets*, then search for "Just Date".

**From a `.plasmoid` file**: *Get New Widgets…* → *Install Widget From Local
File…*, or run:

```bash
kpackagetool6 -t Plasma/Applet -i just-date-1.0.0.plasmoid
```

**From this repository**:

```bash
git clone https://github.com/MakrisJr/plasma-just-date.git
cd plasma-just-date
./install.sh
```

Then right-click the panel → *Add or Manage Widgets…*, and drag **Just Date**
onto the panel.

## Settings

| Page | What it has |
|---|---|
| Appearance | Panel style, date formats, icon, size, font, colours, event dot |
| Calendar | Week numbers, first day of week, which event sources to use |
| Holidays, Calendar Events, … | One page per enabled event source (holiday regions, which PIM calendars) |

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="screenshots/settings-dark.png">
    <img src="screenshots/settings.png" width="480"
         alt="The Appearance settings page: panel style, date format, size, font, colours and the event dot">
  </picture>
</p>

Custom formats use Qt date codes: `d`/`dd` day, `ddd`/`dddd` weekday,
`M`/`MM`/`MMM`/`MMMM` month, `yy`/`yyyy` year. For example, `ddd d MMM` gives
"Thu 3 Dec". See the full list in the
[Qt documentation](https://doc.qt.io/qt-6/qml-qtqml-qt.html#formatDateTime-method).

## Development

See [DEVELOPMENT.md](DEVELOPMENT.md) for the code layout, testing changes and releasing.

Tested on Plasma 6.6.

## License

GPL-3.0. `CalendarView.qml`, `configCalendar.qml` and `config.qml` are adapted
from the Digital Clock widget in KDE's
[plasma-workspace](https://invent.kde.org/plasma/plasma-workspace) and keep
their original copyright and SPDX headers.
