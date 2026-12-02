# GNOME extensions: what each does and how to use it

Keywords: extensions, Clipboard Indicator, clipboard history, Vitals, system
monitor, CPU, memory, temperature, Caffeine, keep awake, sleep, Desktop
Widgets, azclock, clock, weather, widget, Executor, script in top bar,
custom widget, Just Perfection, hide top bar, animations, Blur my Shell,
blur, transparency.

Extensions are add-ons that run inside GNOME Shell. dev-machines installs
them from extensions.gnome.org (list: packages/gnome-extensions.txt).
**Every extension has a settings window:** open the Extension Manager app →
Installed → the gear icon next to it. A newly installed extension appears
only after logging out and back in (Wayland).

Window tiling (PaperWM) has its own file: [paperwm.md](paperwm.md).

## Top bar layout

| Area | Shows |
|---|---|
| Left | Workspace dots (one per workspace, current one long; click for the overview), then app tray icons (Slack, Discord, …), then Executor's left commands |
| Center | Clock and calendar (plus Executor's center commands, if any) |
| Right (fixed order) | Vitals, Clipboard Indicator, then the system menu: Caffeine cup, network, sound, power |

App tray icons sit on the left (`org.gnome.shell.extensions.appindicator
tray-pos left`), so apps opening and closing don't shift the right side. The workspace dots
replace PaperWM's "Workspace N" label (PaperWM setting `show-workspace-indicator
false`; turn it back on in PaperWM settings → "Enable Gnome Workspace Indicator
Pill" off).

## Clipboard Indicator: clipboard history

Remembers the last 50 things you copied (text and images), so you can paste
older ones.

| Task | How |
|---|---|
| Open history | Super+Shift+V, or the clipboard icon in the top bar |
| Paste an older item | Open history, click the item (copies it), then Ctrl+V |
| Search history | Open history and type |
| Keep an item permanently | Star (pin) icon next to it |
| Stop recording, e.g. for passwords | Ctrl+F8 (private mode), again to resume |
| Cycle previous / next item | Ctrl+F11 / Ctrl+F12 |
| Clear history | Ctrl+F10 |

History is saved to disk (~/.cache/clipboard-indicator@tudmotu.com) and
survives reboots. To never record a password manager, add it under
settings → Exclusions.

## Vitals: system stats in the top bar

Shows live readings (CPU, memory, temperatures, fans, network, disk, GPU)
in the top bar, updated every 5 s.

| Task | How |
|---|---|
| See every sensor | Click the Vitals readings in the top bar |
| Add / remove a reading in the top bar | Click a sensor in that menu (toggles it) |
| Change units, refresh rate, position | Settings window |

## Caffeine: keep the screen awake

Stops the screen from dimming, locking or the machine suspending, for
builds, long downloads, talks or watching something.

| Task | How |
|---|---|
| Turn on / off | Super+Alt+C, or Super+S (quick settings) → Caffeine tile |
| See whether it's on | Cup icon in the top bar: always shown, filled when on |
| Turn on for 15 / 30 / 60 min | Arrow on the Caffeine tile → pick a duration |
| Automatic | Already on whenever an app is fullscreen (video, games, slides) |
| Always on for certain apps | Settings → Apps → add the app |

## Desktop Widgets: clocks, weather, calendar on the desktop

Places widgets on the desktop background (behind windows). A widget holds
one or more elements: digital or analog clock, date, weather, text, image,
or the output of a **command** (a way to build your own widget).

| Task | How |
|---|---|
| Add a widget | Settings → Add widget → add elements to it |
| Move a widget | Drag it on the desktop (unlock it first if locked) |
| Style it (font, colour, background) | Settings → the widget → element |
| Show a command's output | Add element → Command; set the command and refresh interval |
| Weather | Add element → Weather; set the location in the element |

Widgets sit on the desktop, so they're only visible where no window covers
them (with PaperWM: scroll or switch to an empty workspace).

## Executor: script output in the top bar

Runs a command every N seconds and shows its output (first line) in the top
bar: the quickest way to make your own top-bar widget.

| Task | How |
|---|---|
| Add a command | Settings → Left / Center / Right → add; set command and interval (s) |
| Remove the sample "Executor works!" | Settings → Left → delete or deactivate that command |
| Multi-line output / menus | First line shows in the bar; keep it one line |
| Example | `echo "CPU $(cut -d' ' -f1 /proc/loadavg)"` every 5 s |

Commands run as you, via the shell. Keep them fast; slow ones block the
refresh. Put the scripts in the repo so every machine has them.

## Just Perfection: switch parts of GNOME on/off

Over 70 switches for GNOME's own interface. Nothing changes until you
change a setting.

| Task | Settings tab |
|---|---|
| Speed up or turn off animations | Behavior → Animation |
| Start at the desktop, not the overview, after login | Behavior → Startup status → Desktop |
| Hide top-bar items (Activities, clock, indicators) | Visibility |
| Hide quick-settings tiles (Night Light, airplane mode, …) | Visibility |
| Turn off the workspace-switch popup (PaperWM shows the name already) | Visibility → Workspace popup |
| Top-bar size, position (top/bottom), icon size | Customize |
| Where notifications and volume/brightness popups appear | Customize |
| Super twice opens the app grid | Behavior |

Each switch has a short description in the settings window. To undo
everything: Settings → ⋮ → Reset.

## Blur my Shell: frosted-glass blur

Blurs what's behind parts of GNOME. **On by default** for the top bar, the
overview (Super), the app grid, the dock and the lock screen; off for app
windows.

| Task | How |
|---|---|
| Change strength / darkness | Settings → the component (Panel, Overview, …) → Sigma (blur), Brightness |
| Turn blur off for one component | Settings → that component → Blur switch |
| Top bar: blur the wallpaper vs. live blur | Panel → Static blur (on: cheaper, wallpaper only; off: blurs windows behind too) |
| Blur behind app windows (e.g. a see-through terminal) | Applications → Blur on → add the app to the Whitelist; the app becomes slightly transparent with blur behind |
| Turn it all off | Disable the extension in Extension Manager |
