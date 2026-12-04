# Omarchy-QMenu

An independent Omarchy shell service for the top-right action card, app grid,
QNote, To Know, and their right-edge visibility controls. The menu also provides
shortcuts to Omarchy menu, Column Control settings, and power/session actions.

The menu is opened by the `open-qmenu` top-right hot-corner action
in Column Control, or directly with `omarchy-shell omarchy-qmenu toggle`.
Column Control is needed for its settings action and general hot corners. The
app grid uses the shell app library when available and can fall back to the
installed desktop entries. QNote and To Know state are saved under
`~/.config/omarchy`.

Install this directory as
`~/.config/omarchy/plugins/omarchy-qmenu` and add
`{"id":"omarchy-qmenu"}` to the `plugins` array in
`~/.config/omarchy/shell.json`.
