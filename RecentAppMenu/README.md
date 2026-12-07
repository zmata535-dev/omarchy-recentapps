# RecentAppMenu

RecentAppMenu is a standalone Omarchy shell service cloned from the QMenu app
grid. It provides recent apps, app search, workspace controls, launch, uninstall,
and a command runner without loading QMenu's action card, QNote, or To Know panels.

## Dependencies and app-library fallback

The service runs inside the Omarchy Quickshell process and needs Omarchy's
`qs.Commons` and `qs.Ui` modules, Quickshell's QtQuick, Controls, Io, Wayland,
and Hyprland modules, and Hyprland workspace data.

When Omarchy exposes `shell.appLibrary`, RecentAppMenu uses it to list apps,
resolve icons, launch entries, and remove launcher entries. When that API is not
available, the grid uses Quickshell's `DesktopEntries.applications` model and
Quickshell's themed icon lookup. The fallback launches a desktop entry with
`uwsm-app -- gtk-launch <desktop-id>.desktop` and removes it with
`$OMARCHY_PATH/bin/omarchy-remove-launcher-entry`. Recent launch IDs are saved
to `~/.config/omarchy/qmenu-recent-apps.json`, shared with Omarchy-QMenu.

## Install and open

Copy this directory to `~/.config/omarchy/plugins/zm.recent-app-menu/`, then
enable it with:

```sh
omarchy plugin enable zm.recent-app-menu
```

With the Omarchy shell running, open the grid using:

```sh
omarchy-shell zm.recent-app-menu open
```

The service also accepts `openApps`, `toggle`, and `close`, for example
`omarchy-shell zm.recent-app-menu toggle`.

## Controls

- **Workspace buttons:** They reflect regular workspaces on the focused monitor.
  With at most three workspaces, each gets a numbered button and `+` creates a
  workspace. With more than three, the active workspace is shown with previous
  and next controls. The right control becomes `+` when no later workspace is
  present. `+` chooses the next unused global numeric workspace ID and focuses
  it; selecting a number focuses that workspace.
- **Show All / Recent:** The initial empty-search view lists launch history (up
  to 28 apps). `Show All` switches to every installed app, and the button then
  reads `Recent` to switch back. Any non-empty search searches all installed
  apps regardless of this toggle.
- **Run:** When the search field contains text, `Run` executes that exact text
  as a command with `bash -lc`, then closes the grid. This is useful for
  commands without a desktop-entry launcher. App selection and `Enter` launch
  the selected desktop entry instead.

The native [Omarchy Dock plugin](https://github.com/omacom/omarchy/tree/quattro/shell/plugins/dock)
also provides an app grid. Its `omarchy-shell omarchy.dock apps` command toggles
that grid.
