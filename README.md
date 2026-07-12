# BotTracker

A WoW 3.3.5a (WotLK) addon for Warmane Icecrown that helps you track, document and
report gathering bots (herbalism / mining).

## Screenshots & demo

> **📸 Add your own media here.** Drop image/GIF files into `docs/images/` and the
> links below will render. Delete any line you don't have a shot for. See
> [docs/images/README.md](docs/images/README.md) for recommended capture tools.

<!-- Main window with the Suspicious / Confirmed / Reported tabs and details panel -->
![BotTracker window](docs/images/main-window.png)

<!-- The Bot+ button above the target frame -->
![Bot+ target button](docs/images/bot-button.png)

<!-- The minimized quick bar -->
![Quick bar](docs/images/quick-bar.png)

<!-- Short GIF: targeting a bot, tagging it, and exporting a GM report -->
![Tag & report demo](docs/images/demo.gif)

## Install

1. Copy the whole `BotTracker` folder into your WoW client:
   `<WoW folder>\Interface\AddOns\BotTracker`
   (so that `Interface\AddOns\BotTracker\BotTracker.toc` exists)
2. Restart the client (or log out to character select and back in).
3. Make sure **BotTracker** is ticked in the AddOns list at character select.

## Using it

### Adding a bot
- **Target the player**, then either:
  - click the **`Bot+` button** that appears above your target frame
    (left-click = Suspicious, right-click = Confirmed Bot), or
  - open the window (`/bt` or the minimap spyglass button) and click
    **+ Target: Suspicious** / **+ Target: Confirmed**, or
  - type `/bt sus` or `/bt bot`.
- Can't target them? Use **Add by Name...** or `/bt sus Playername`.

When you add (or later target / mouse over) a tracked player, the addon snapshots
their level, class, race, guild, the zone and your map coordinates, and bumps the
sighting counter — so a repeat offender builds up a history by itself.

### The three lists
Tabs across the top: **Suspicious → Confirmed → Reported** (plus All).
Select a player in the list and use the details panel on the right:

- **Suspicious / Confirmed / Reported** buttons move them between lists.
  Marking someone Reported stamps today's date automatically.
- **Report Date...** lets you set/correct the report date (`YYYY-MM-DD`).
  The panel shows how many days ago the report was made.
- **Activity** cycles what they're gathering (Herbalism / Mining / ...).
- **Action** cycles the outcome of your report (none yet / banned / suspended / ...).
- **Check Online** runs a silent `/who` and records the result (also shown in the
  `On?` column). Warmane throttles /who, so wait a few seconds between checks.
- **Notes** — free text, saved as you type.
- **Evidence links** — paste Imgur / YouTube / etc. URLs and press Add.
  Left-click a link to pop it up for copying (Ctrl+C), right-click to remove.
- **Export Report** builds a ready-to-paste GM ticket text with all details and
  evidence links; **Export All** does the same for your entire database.

### Quick bar & window
- The **`–` button** next to the window's close button minimizes BotTracker into a
  thin draggable bar with `+ Suspicious` / `+ Confirmed` buttons — tag targets
  without opening the full window. `Open` restores the window; `/bt bar` toggles
  the bar directly. The bar (and its position) persists across sessions.
- The window is **resizable** — drag the grip in the bottom-right corner. More
  height shows more rows; more width widens the zone column. Size and position
  are remembered.

### Other bits
- Tracked players get a colored **BotTracker line in their tooltip**.
- Targeting/mousing over a **Confirmed** bot plays a raid-warning sound
  and prints a chat alert with their current location.
- Everything is saved per-account in `WTF\Account\<ACC>\SavedVariables\BotTracker.lua`.

### Slash commands
```
/bt                open/close the window
/bt sus [name]     add target (or name) as suspicious
/bt bot [name]     add target (or name) as confirmed bot
/bt check [name]   /who online check
/bt bar            show/hide the quick bar
/bt alerts         toggle chat/sound sighting alerts
/bt tooltip        toggle the tooltip flag
```
