# Omarchy-QMenu

An independent Omarchy shell service for the top-right action card, app grid,
QNote, To Know, and right-edge visibility controls. It also links to Omarchy's
menu, Column Control settings, and power/session actions.

Open QMenu with the `open-qmenu` top-right hot-corner action in Column Control,
or call `omarchy-shell omarchy-qmenu toggle`. Column Control is needed for
QMenu's settings action and general hot corners. QNote and To Know save their
state under `~/.config/omarchy`.

## App grid

QMenu's app grid is included in this plugin. It uses Omarchy's shell app library
when available for app discovery, icon lookup, launching, and uninstalling. If
that library is unavailable, it falls back to Quickshell's
`DesktopEntries.applications`, themed icon lookup, `uwsm-app -- gtk-launch` for
launching, and Omarchy's `omarchy-remove-launcher-entry` helper for uninstalling.
The grid and its recent history also require Quickshell's `QtQuick`, Controls,
Wayland, Hyprland, and Io modules, plus Omarchy's `qs.Commons` and `qs.Ui` modules.

The grid opens in recent-app mode. Typing in the search field filters all
installed apps. The `Show All` button switches the empty-search view from recent
apps to every installed app; it changes to `Recent` while all apps are shown.
Launching an app moves it to the front of a history of up to 28 desktop-entry
IDs saved in `~/.config/omarchy/qmenu-recent-apps.json`.

The workspace controls follow the focused monitor. With up to three regular
workspaces, the grid shows a button for each workspace and a `+` button. With
more than three, it shows the current workspace between previous and next
controls; the right control becomes `+` when there is no later workspace. A
workspace button focuses that workspace, and `+` creates and focuses the next
global numeric workspace ID.

`Run` is enabled when the search field is non-empty. It executes the exact text
in that field as a command through `bash -lc`, then closes the grid. Use it for
commands that are not installed desktop apps.

## Install

Copy this directory to `~/.config/omarchy/plugins/omarchy-qmenu/`, then enable
`omarchy-qmenu` in the Omarchy shell. The standalone app-grid clone is in
[`RecentAppMenu/`](RecentAppMenu/README.md); it can be enabled independently.

## Native Omarchy Dock Apps

Omarchy's built-in [Dock plugin](https://github.com/omacom/omarchy/tree/quattro/shell/plugins/dock)
includes its own app grid. Open or toggle it with `omarchy-shell omarchy.dock apps`.
