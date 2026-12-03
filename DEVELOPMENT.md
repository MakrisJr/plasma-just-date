# Developing Just Date

## Layout

```
package/                     the widget itself (what gets installed)
  metadata.json              id, name, version
  contents/config/main.xml   settings and their defaults
  contents/config/config.qml settings dialog pages
  contents/ui/main.qml       root: today's date, events source, tooltip
  contents/ui/CompactDate.qml   what sits on the panel (the five styles)
  contents/ui/CalendarPage.qml  the tear-off page drawing
  contents/ui/CalendarView.qml  the popup (adapted from the Digital Clock)
  contents/ui/configAppearance.qml, configCalendar.qml   settings pages
build.sh                     makes dist/just-date-<version>.plasmoid
install.sh                   installs or upgrades from this checkout
```

## Testing changes

Plasma caches widget code. After `./install.sh`, restart Plasma to see your
changes:

```bash
systemctl --user restart plasma-plasmashell
```

## Releasing

To release a new version, bump `Version` in `package/metadata.json`, run
`./build.sh`, and upload the file from `dist/` to the store.

## Notes

- The calendar, the events list and the event sources come from Plasma's public
  `org.kde.plasma.workspace.calendar` module, the same one the Digital Clock
  uses.
- The **Add…** button uses the Digital Clock's private helper. It is loaded
  through a `Loader` (`CalendarAppLauncher.qml`), so if a future Plasma removes
  that helper, only the button disappears.
- Panel Colorizer and similar widgets recolour any item that has `text` and
  `color` properties. The calendar page therefore draws its number on a
  `Canvas` with differently named properties.

## KDE Store listing (todo)

**Name:** Just Date
**Category:** Plasma 6 Widgets → Date and Time
**Summary:** Today's date on your panel, with the Digital Clock's calendar and events, without the clock.

**Description:**

> Want the date on your panel but not combined with the time? Just Date shows today's date,
> and clicking it opens the same calendar and agenda as Plasma's Digital Clock:
> holidays, your KOrganizer/Merkuro/Google/CalDAV events, astronomical events,
> week numbers and pinning.
>
> Five panel styles: one-line text, two-line text, a tear-off calendar page,
> page + text, and icon + text. Custom date formats, font, size and colours,
> and an optional dot when today has events.

**Screenshots to upload:** `screenshots/panel-styles.png`, plus a screenshot
of the open popup and one of the Appearance settings page.
