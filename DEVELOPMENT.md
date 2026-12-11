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
  contents/ui/EventDetailsPopup.qml   the details popup shown when an agenda event is clicked
  contents/ui/CalendarSyncHelper.qml  runs the sync script for the Sync button
  contents/scripts/sync-calendars.sh  asks Akonadi to sync every calendar source
  contents/ui/configAppearance.qml, configCalendar.qml   settings pages
build.sh                     makes dist/just-date-<version>.plasmoid
install.sh                   installs or upgrades from this checkout
tools/make_screenshots.py    regenerates the images in screenshots/
screenshots/                 the README and KDE Store images
```

## Testing changes

Plasma caches widget code. After `./install.sh`, restart Plasma to see your
changes:

```bash
systemctl --user restart plasma-plasmashell
```

To try the popup without restarting Plasma, run the installed widget in its own
window with `plasmawindowed io.github.makrisjr.justdate`. It opens the panel
view, so to see the popup use a throwaway copy of `package/` with another `Id`
(and a folder of the same name) and `preferredRepresentation: fullRepresentation`
in `main.qml`, then point `XDG_DATA_DIRS` at its `plasma/plasmoids/` parent.

## Screenshots

The images in `screenshots/` are generated, so they can be redone whenever the
look changes:

```bash
python3 tools/make_screenshots.py            # light and dark
python3 tools/make_screenshots.py --themes light
```

It needs `plasmawindowed`, Python with Pillow, and the Breeze colour schemes
and Plasma themes. The script copies `package/` to a temporary folder and
patches the copy into a demo: made-up events, a fixed date (Thursday, 3
December 2026), only the Holidays calendar source (the PIM source is off, so
none of your real events can appear), and the stock Breeze Light and Dark
colours through a temporary `XDG_CONFIG_HOME`. The agenda is filled directly
with the made-up events. Plasma's calendar plugins can't be fed events from QML,
so the dots the month grid shows over days with events are added by the script:
one per event, up to five a day, in the event's calendar colour, laid out like
the grid's own (4 px dots, 4 px apart, centred; the size and the place are read
from a dot the grid drew for a holiday). It runs the copy headless
(`QT_QPA_PLATFORM=offscreen`), where the widget saves renders of its own
scene (`grabToImage`, at 2x). Pillow then adds the rounded corners and the
shadow, and puts the details popup and the Sync tooltip over their popups. It
never touches the installed widget or your Plasma config. If the widget's code
changes in a way that breaks one of the script's patches, it stops and says
which one.

Light images have the plain name (`popup.png`), dark ones end in `-dark`.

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
- The **Sync** button runs `contents/scripts/sync-calendars.sh` through
  Plasma5Support's `executable` data engine (`CalendarSyncHelper.qml`, also
  behind a `Loader`, so the button hides if that module goes away). The script
  lists Akonadi's agents over D-Bus, keeps the resources that handle
  `application/x-vnd.akonadi.calendar.event`, calls `agentInstanceSynchronize`
  on each and waits (up to 60 s) until none is running. Exit codes: 1 no
  calendar sources, 2 Akonadi or `qdbus` missing, 3 a source reported an error;
  the script's stderr becomes the button's tooltip. The script is started as
  `sh <path>`, so it needs no exec bit.
- Clicking an agenda event opens `EventDetailsPopup.qml`, a plain `Popup` inside
  the agenda column. Plasma's event data (`EventDataDecorator`) has only title,
  start, end, all-day flag, description, colour and type: no id, so there is no
  way to open the event in Merkuro (its D-Bus method `showIncidenceByUid` needs
  the UID). The popup copies the event when it opens, so rebuilding the agenda
  list doesn't break it. Descriptions are escaped, and only `http(s)` addresses
  become links; each link carries an index into a list of addresses, never the
  address itself. An all-day event's end date is taken as its last day (what
  KDE's calendar library reports), except a midnight-to-midnight 24 hours, which
  counts as one day.
- The tooltip's "Last synced" time is the widget's own record: when
  the script exits with 0, `CalendarView.qml` stores the time in the
  `lastSyncTime` config entry (ISO 8601, so it survives restarts). Akonadi keeps
  no last-sync time, and the syncs it schedules by itself can't be seen from the
  widget, so syncs started elsewhere don't update it.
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
> Click an event to see its full details, with clickable links in the
> description, and press Sync to fetch your calendars right away instead of
> waiting for the next scheduled sync.
>
> Five panel styles: one-line text, two-line text, a tear-off calendar page,
> page + text, and icon + text. Custom date formats, font, size and colours,
> and an optional dot when today has events.

**Screenshots to upload**, in this order (the first one is the main picture):
`screenshots/popup.png`, `screenshots/event-details.png`,
`screenshots/sync.png`, `screenshots/panel-styles.png`,
`screenshots/settings.png`. The README only uses `popup`, `panel-styles` and
`settings` (each in light and dark, switched with a `<picture>` tag);
`event-details` and `sync` are just for the store, and the `-dark` versions can
be added there too if it allows more images. Regenerate them with
`tools/make_screenshots.py` (see Screenshots above).
