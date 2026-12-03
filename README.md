# Omarchy-QMenu

An independent Omarchy shell service for the top-right action card. It provides
shortcuts to the app grid, Omarchy menu, Column Control settings, QNote, To Know,
and power/session actions.

The menu is opened by the `open-column-control-menu` top-right hot-corner action
in Column Control, or directly with `omarchy-shell omarchy-qmenu toggle`.
Column Control must be installed for its app grid, settings, QNote, and To Know
actions.

Install this directory as
`~/.config/omarchy/plugins/omarchy-qmenu` and add
`{"id":"omarchy-qmenu"}` to the `plugins` array in
`~/.config/omarchy/shell.json`.
