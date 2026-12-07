import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Recent apps open first. Search covers every installed app, while Run executes
// the exact command entered in the search field.
Item {
  id: root

  property var appLibrary: null
  readonly property var library: root.appLibrary || localAppLibrary

  property bool opened: false
  // The app waiting on the user to confirm uninstalling it.
  property var uninstallEntry: null
  // The app whose menu is open, and where it opened.
  property var menuEntry: null
  property point menuPoint
  property string filterText: ""
  property bool showAllApps: false
  property int selectedIndex: 0
  property var apps: []
  property var recentEntryIds: []
  readonly property int recentLimit: 28
  readonly property string recentAppsPath: Quickshell.env("HOME") + "/.config/omarchy/recent-app-menu-recent-apps.json"

  readonly property int iconSize: Math.round(56 * Style.fontScale)
  readonly property int labelHeight: Math.ceil(labelMetrics.height) * 2
  readonly property int cellGutter: Style.spacing.sm
  readonly property int cellPadding: Style.spacing.lg
  readonly property int cellWidth: Math.round(iconSize * 2.2)
  readonly property int cellHeight: cellPadding * 2 + iconSize + Style.spacing.md + labelHeight
  readonly property int maxColumns: 7
  readonly property int visibleRows: 4
  readonly property int borderWidth: Math.max(1, Style.space(2))
  readonly property int contentMargin: Style.spacing.panelPadding
  readonly property int inset: contentMargin + borderWidth
  readonly property int searchHeight: Math.max(Style.space(36), Style.font.heading + Style.spacing.controlPaddingY * 2)
  readonly property int headerHeight: searchHeight
  readonly property int headerSpacing: Style.spacing.xl
  readonly property int screenMargin: Style.space(40)
  readonly property var workspaceState: {
    var monitor = Hyprland.focusedMonitor
    var active = monitor ? monitor.activeWorkspace : null
    var ids = []
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      var workspace = values[i]
      if (workspace && workspace.monitor && monitor
          && workspace.monitor.name === monitor.name && Number(workspace.id) > 0)
        if (ids.indexOf(Number(workspace.id)) < 0) ids.push(Number(workspace.id))
    }
    var activeId = active ? Number(active.id) : 1
    // A just-created workspace can become active before it appears in the
    // workspace model. Keep it visible during that brief transition.
    if (activeId > 0 && ids.indexOf(activeId) < 0) ids.push(activeId)
    ids.sort(function(a, b) { return a - b })
    return { monitor: monitor, activeId: activeId, ids: ids }
  }
  readonly property bool compactWorkspaceList: workspaceState.ids.length <= 3
  readonly property bool hasPreviousWorkspace: workspaceState.ids.some(function(id) {
    return id < workspaceState.activeId
  })
  readonly property bool hasNextWorkspace: workspaceState.ids.some(function(id) {
    return id > workspaceState.activeId
  })
  // With three or fewer workspaces, show all of them and always end in +.
  // Beyond that, the active workspace stays between the two navigation slots.
  readonly property var visibleWorkspaceIds: compactWorkspaceList
    ? workspaceState.ids : [workspaceState.activeId]
  readonly property bool rightWorkspaceControlCreates: compactWorkspaceList || !hasNextWorkspace

  // The card fits whole columns, and the grid sits centered in it so any
  // leftover width splits evenly on both sides.
  readonly property int cardWidth: Math.min(panel.width - screenMargin * 2, maxColumns * cellWidth + inset * 2)
  readonly property int columns: Math.max(1, Math.floor((cardWidth - inset * 2) / cellWidth))
  readonly property int gridWidth: columns * cellWidth
  readonly property int cardHeight: Math.min(panel.height - screenMargin * 2, inset * 2 + headerHeight + headerSpacing + visibleRows * cellHeight)

  function entryName(entry) {
    if (root.library && typeof root.library.entryName === "function")
      return String(root.library.entryName(entry) || "")
    return localAppLibrary.entryName(entry)
  }

  function launchEntry(entry) {
    if (!entry) return
    var name = root.entryName(entry)
    root.recordRecent(entry)
    if (root.library && typeof root.library.launch === "function")
      root.library.launch(entry.id, name)
    else
      localAppLibrary.launch(entry.id, name)
  }

  function removeEntry(entry) {
    if (!entry) return
    var name = root.entryName(entry)
    if (root.library && typeof root.library.remove === "function")
      root.library.remove(entry.id, name)
    else
      localAppLibrary.remove(entry.id, name)
  }

  function open() {
    root.selectedIndex = 0
    if (root.library && typeof root.library.refreshIcons === "function") root.library.refreshIcons()
    // The cells from last time are reused when nothing changed, so the grid
    // opens with its icons already drawn.
    if (root.appsStale || root.filterText !== "" || root.apps.length === 0) {
      root.filterText = ""
      root.rebuild()
    } else {
      grid.positionViewAtBeginning()
    }
    root.opened = true
    Qt.callLater(function() { searchField.forceActiveFocus() })
  }

  function close() {
    root.opened = false
    root.uninstallEntry = null
    root.menuEntry = null
  }

  function requestUninstall(entry) {
    if (!entry) return
    root.menuEntry = null
    uninstallConfirm.selectedIndex = 1
    root.uninstallEntry = entry
  }

  function cancelUninstall() {
    root.uninstallEntry = null
    Qt.callLater(function() { searchField.forceActiveFocus() })
  }

  function confirmUninstall() {
    var entry = root.uninstallEntry
    root.uninstallEntry = null
    root.removeEntry(entry)
    root.close()
  }

  function openMenu(entry, point) {
    root.menuEntry = entry
    root.menuPoint = point
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open()
  }

  function rebuild() {
    root.appsStale = false
    var rows = root.library ? root.library.sortedEntries(root.filterText) : []
    // A query is always a full app search. With an empty query, the initial
    // view intentionally contains only launch history until Show All is used.
    if (!root.filterText && !root.showAllApps) {
      var byId = ({})
      for (var i = 0; i < rows.length; i++) byId[String(rows[i].entry.id)] = rows[i]
      var recentRows = []
      for (var j = 0; j < root.recentEntryIds.length; j++) {
        var row = byId[String(root.recentEntryIds[j])]
        if (row) recentRows.push(row)
      }
      rows = recentRows
    }
    root.apps = rows.map(function(row) { return row.entry })
    root.selectedIndex = Math.max(0, Math.min(root.selectedIndex, root.apps.length - 1))
    grid.positionViewAtBeginning()
  }

  function setFilter(text) {
    root.filterText = text
    root.selectedIndex = 0
    root.rebuild()
  }

  function toggleShowAll() {
    root.showAllApps = !root.showAllApps
    root.selectedIndex = 0
    root.rebuild()
  }

  function stepWorkspace(direction) {
    var monitor = root.workspaceState.monitor
    if (!monitor || !monitor.activeWorkspace) return
    var active = monitor.activeWorkspace
    var ids = root.workspaceState.ids
    var targetId = null
    if (direction > 0) {
      for (var i = 0; i < ids.length; i++) {
        if (ids[i] > Number(active.id)) { targetId = ids[i]; break }
      }
    } else {
      for (var j = ids.length - 1; j >= 0; j--) {
        if (ids[j] < Number(active.id)) { targetId = ids[j]; break }
      }
    }
    if (targetId === null) return
    root.focusWorkspace(targetId)
  }

  function focusWorkspace(id) {
    // Omarchy's Hyprland IPC takes one Lua dispatcher expression. Focusing a
    // numeric workspace also creates it when it does not exist.
    var workspaceId = Math.round(Number(id))
    if (!(workspaceId > 0)) return
    Hyprland.dispatch('hl.dsp.focus({ workspace = "' + workspaceId + '" })')
  }

  function addWorkspace() {
    var state = root.workspaceState
    if (!state.monitor || !state.monitor.activeWorkspace) return
    var maxId = 0
    // Workspace IDs are global in Hyprland. Use every regular workspace, not
    // just the focused monitor's list, so + cannot switch to another monitor.
    var allWorkspaces = Hyprland.workspaces.values || []
    for (var i = 0; i < allWorkspaces.length; i++) {
      var id = Number(allWorkspaces[i] && allWorkspaces[i].id)
      if (Number.isFinite(id) && id > 0) maxId = Math.max(maxId, id)
    }
    root.focusWorkspace(maxId + 1)
  }

  function recordRecent(entry) {
    var id = String((entry && entry.id) || "").trim()
    if (!id) return
    var next = [id]
    for (var i = 0; i < root.recentEntryIds.length && next.length < root.recentLimit; i++) {
      var existing = String(root.recentEntryIds[i] || "").trim()
      if (existing && existing !== id && next.indexOf(existing) < 0) next.push(existing)
    }
    root.recentEntryIds = next
    recentAppsFile.setText(JSON.stringify({ ids: next }) + "\n")
  }

  function loadRecent(raw) {
    var next = []
    try {
      var data = JSON.parse(String(raw || "{}"))
      var ids = data && Array.isArray(data.ids) ? data.ids : []
      for (var i = 0; i < ids.length && next.length < root.recentLimit; i++) {
        var id = String(ids[i] || "").trim()
        if (id && id.length <= 256 && next.indexOf(id) < 0) next.push(id)
      }
    } catch (e) {
      console.warn("RecentAppMenu history could not be read:", e)
    }
    root.recentEntryIds = next
    if (root.opened && !root.filterText && !root.showAllApps) root.rebuild()
  }

  function runCommand() {
    var command = root.filterText.trim()
    if (!command || runProcess.running) return
    // This is deliberately a shell command: the user explicitly typed it and
    // confirmed execution with Run, so arguments, pipes, and shell expansion work.
    runProcess.errorOutput = ""
    runProcess.command = ["bash", "-lc", command]
    runProcess.running = true
    root.close()
  }

  function select(delta) {
    if (root.apps.length === 0) return
    root.selectedIndex = Math.max(0, Math.min(root.apps.length - 1, root.selectedIndex + delta))
    grid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
  }

  function launch(index) {
    var entry = root.apps[index]
    if (!entry) return
    root.launchEntry(entry)
    root.close()
  }

  Process {
    id: runProcess
    property string errorOutput: ""
    command: []
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: runProcess.errorOutput = String(text || "")
    }
    onExited: function(exitCode) {
      if (exitCode === 0) return
      var detail = runProcess.errorOutput.trim()
      if (!detail) detail = "No error output was returned."
      if (detail.length > 1200) detail = detail.slice(0, 1200) + "…"
      Quickshell.execDetached(["omarchy-notification-send", "Command failed (exit " + exitCode + ")", detail])
    }
  }

  FileView {
    id: recentAppsFile
    path: root.recentAppsPath
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: root.loadRecent(text())
    onFileChanged: reload()
    onLoadFailed: root.loadRecent("")
  }

  FontMetrics {
    id: labelMetrics
    font.family: Style.font.menuFamily
    font.pixelSize: Style.font.body
  }

  // Apps installed or removed while the grid is closed are picked up when it
  // next opens.
  property bool appsStale: false

  QtObject {
    id: localAppLibrary
    signal appsChanged()

    function entryName(entry) {
      return String((entry && entry.name) || (entry && entry.id) || "")
    }
    function sortedEntries(query) {
      var values = DesktopEntries.applications.values || []
      var terms = String(query || "").toLowerCase().trim().split(/\s+/).filter(function(term) { return term.length > 0 })
      var rows = []
      for (var i = 0; i < values.length; i++) {
        var entry = values[i]
        if (!entry || entry.noDisplay === true) continue
        var haystack = [entry.name, entry.genericName, entry.comment, entry.id,
          entry.keywords && entry.keywords.join ? entry.keywords.join(" ") : ""].join(" ").toLowerCase()
        var matches = true
        for (var j = 0; j < terms.length; j++) {
          if (haystack.indexOf(terms[j]) < 0) { matches = false; break }
        }
        if (matches) rows.push({ entry: entry })
      }
      rows.sort(function(a, b) {
        return localAppLibrary.entryName(a.entry).localeCompare(localAppLibrary.entryName(b.entry))
      })
      return rows
    }
    function iconSource(icon) {
      var value = String(icon || "")
      if (!value) return Quickshell.iconPath("application-x-executable", true)
      if (value.indexOf("file://") === 0 || value.indexOf("image://") === 0) return value
      if (value.charAt(0) === "/") return Util.fileUrl(value)
      var themed = Quickshell.iconPath(value, true)
      return themed && themed.length > 0 ? themed : Quickshell.iconPath("application-x-executable", true)
    }
    function refreshIcons() {}
    function launch(desktopId, name) {
      var id = String(desktopId || "")
      if (id) Util.execDetached("uwsm-app -- gtk-launch " + Util.shellQuote(id + ".desktop"))
    }
    function remove(desktopId, name) {
      var id = String(desktopId || "")
      if (id) Util.execDetached(Util.shellQuote(Quickshell.env("OMARCHY_PATH") + "/bin/omarchy-remove-launcher-entry")
        + " " + Util.shellQuote(id) + " " + Util.shellQuote(String(name || id)))
    }
  }

  Connections {
    target: DesktopEntries.applications
    function onValuesChanged() { localAppLibrary.appsChanged() }
  }

  Connections {
    target: root.library
    function onAppsChanged() {
      if (root.opened) root.rebuild()
      else root.appsStale = true
    }
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    WlrLayershell.namespace: "recent-app-menu-app-grid"
    Rectangle {
      anchors.fill: parent
      color: Commons.Color.menu.scrim
      opacity: 1
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: {
        if (root.menuEntry) root.menuEntry = null
        else root.close()
      }
    }

    BorderSurface {
      id: card
      width: root.cardWidth
      height: root.cardHeight
      anchors.centerIn: parent
      radius: Style.cornerRadius
      color: Commons.Color.menu.background
      borderSpec: Border.surfaceSpec("menu", "border", Commons.Color.menu.border, root.borderWidth)
      padding: root.contentMargin
      opacity: 1

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: root.menuEntry = null
      }

      ConfirmDialog {
        id: uninstallConfirm

        anchors.fill: parent
        opened: !!root.uninstallEntry
        z: 10
        message: Commons.I18n.t("common.uninstallConfirm").arg(root.uninstallEntry ? root.entryName(root.uninstallEntry) : "")
        confirmText: Commons.I18n.t("common.uninstall")
        background: Commons.Color.menu.background
        foreground: Commons.Color.menu.text
        scrim: Commons.Color.menu.scrim
        selectedBackground: Commons.Color.menu.selectedBackground
        selectedText: Commons.Color.menu.selectedText
        fontFamily: Style.font.menuFamily
        cornerRadius: Style.cornerRadius
        onCanceled: root.cancelUninstall()
        onConfirmed: root.confirmUninstall()
      }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: false

        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          if (root.uninstallEntry) {
            if (uninstallConfirm.handleKey(event)) event.accepted = true
            return
          }
          if (event.key === Qt.Key_Delete) {
            root.requestUninstall(root.apps[root.selectedIndex])
          } else if (event.key === Qt.Key_Escape) {
            if (root.menuEntry) root.menuEntry = null
            else if (root.filterText) root.setFilter("")
            else root.close()
          } else if (Util.readingKey(event) === Qt.Key_Left) {
            root.select(-1)
          } else if (Util.readingKey(event) === Qt.Key_Right) {
            root.select(1)
          } else if (event.key === Qt.Key_Up) {
            root.select(-root.columns)
          } else if (event.key === Qt.Key_Down) {
            root.select(root.columns)
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.launch(root.selectedIndex)
          } else {
            return
          }
          event.accepted = true
        }
      }

      Column {
        width: root.gridWidth
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: card.contentTopInset
        anchors.bottomMargin: card.contentBottomInset
        spacing: root.headerSpacing

        Row {
          x: root.cellGutter
          width: parent.width - root.cellGutter * 2
          height: root.headerHeight
          spacing: Style.spacing.sm

          TextField {
            id: searchField
            width: parent.width - workspaceControls.width - showAllButton.width - runButton.width - parent.spacing * 3
            height: root.searchHeight
            text: root.filterText
            placeholderText: Commons.I18n.t("dock.searchApps")
            placeholderTextColor: Util.alpha(Commons.Color.menu.text, 0.58)
            color: Commons.Color.menu.text
            font.family: Style.font.menuFamily
            font.pixelSize: Style.font.heading
            selectByMouse: true
            background: Rectangle {
              radius: Style.cornerRadius
              color: Util.alpha(Commons.Color.menu.text, 0.06)
            }
            onTextEdited: root.setFilter(text)
            Keys.onPressed: function(event) {
              if (event.key === Qt.Key_Escape) {
                if (root.filterText) root.setFilter("")
                else root.close()
              } else if (event.key === Qt.Key_Up) {
                root.select(-root.columns)
              } else if (event.key === Qt.Key_Down) {
                root.select(root.columns)
              } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (root.apps.length > 0) root.launch(root.selectedIndex)
                else root.runCommand()
              } else {
                return
              }
              event.accepted = true
            }
          }

          Row {
            id: workspaceControls
            height: parent.height
            spacing: Style.spacing.xs

            Button {
              id: previousWorkspaceButton
              width: Style.space(32)
              height: parent.height
              text: "‹"
              enabled: !root.compactWorkspaceList && root.hasPreviousWorkspace
              // qs.Ui.Button inherits enabled by its internal hover/click
              // handlers; opacity keeps the unavailable direction visibly gray.
              opacity: enabled ? 1 : 0.35
              onClicked: root.stepWorkspace(-1)
            }

            Repeater {
              model: root.visibleWorkspaceIds

              delegate: Button {
                required property var modelData
                width: Style.space(36)
                height: workspaceControls.height
                text: String(modelData)
                // qs.Ui.Button uses `selected` for the active visual state;
                // `highlighted` is not a property of that component and
                // prevents the service from loading.
                selected: Number(modelData) === root.workspaceState.activeId
                onClicked: root.focusWorkspace(modelData)
              }
            }

            Button {
              width: Style.space(32)
              height: parent.height
              text: root.rightWorkspaceControlCreates ? "+" : "›"
              onClicked: {
                if (root.rightWorkspaceControlCreates) root.addWorkspace()
                else root.stepWorkspace(1)
              }
            }
          }

          Button {
            id: showAllButton
            width: Style.space(88)
            height: parent.height
            text: root.showAllApps ? "Recent" : "Show All"
            onClicked: root.toggleShowAll()
          }

          Button {
            id: runButton
            width: Style.space(56)
            height: parent.height
            text: "Run"
            enabled: root.filterText.trim().length > 0
            onClicked: root.runCommand()
          }
        }

        Item {
          width: parent.width
          height: parent.height - root.headerHeight - parent.spacing

          GridView {
            id: grid
            anchors.fill: parent
            model: root.apps
            clip: true
            cellWidth: root.cellWidth
            cellHeight: root.cellHeight
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
              id: cell

              required property int index
              required property var modelData
              readonly property bool selected: index === root.selectedIndex
              width: root.cellWidth
              height: root.cellHeight

              Image {
                id: icon
                anchors.horizontalCenter: parent.horizontalCenter
                y: root.cellPadding
                width: root.iconSize
                height: root.iconSize
                sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
                source: root.library && typeof root.library.iconSource === "function"
                  ? root.library.iconSource(cell.modelData.icon) : localAppLibrary.iconSource(cell.modelData.icon)
                fillMode: Image.PreserveAspectFit
                // Loaded with the cell, from Qt's image cache after the first
                // open, so icons do not pop in after the grid has appeared.
                asynchronous: false
                smooth: true
                mipmap: true
              }

              // The selection marks the app's name, not the whole cell.
              Rectangle {
                anchors.centerIn: label
                width: Math.min(cell.width - root.cellGutter * 2, label.contentWidth + Style.spacing.md * 2)
                height: label.contentHeight + Style.spacing.xs * 2
                radius: Style.cornerRadius
                color: cell.selected ? Commons.Color.menu.selectedBackground : "transparent"
              }

              Text {
                id: label
                anchors.top: icon.bottom
                anchors.topMargin: Style.spacing.md
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - (root.cellGutter + Style.spacing.md) * 2
                textFormat: Text.PlainText
                text: root.entryName(cell.modelData)
                color: cell.selected ? Commons.Color.menu.selectedText : Commons.Color.menu.text
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.body
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignTop
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
              }

              MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                // Keep app selection clicks from being intercepted as a grid scroll.
                preventStealing: true
                onContainsMouseChanged: if (containsMouse) root.selectedIndex = cell.index
                onClicked: function(event) {
                  if (event.button === Qt.RightButton) {
                    root.openMenu(cell.modelData, cell.mapToItem(panel.contentItem, event.x, event.y))
                    return
                  }
                  root.menuEntry = null
                  root.launch(cell.index)
                }
              }
            }
          }

          Text {
            anchors.centerIn: parent
            visible: root.apps.length === 0
            textFormat: Text.PlainText
            text: root.filterText
              ? Commons.I18n.t("dock.noAppsMatch").arg(root.filterText)
              : "No apps available"
            color: Commons.Color.menu.text
            opacity: 0.7
            font.family: Style.font.menuFamily
            font.pixelSize: Style.font.title
          }
        }
      }
    }
    // Right-click on an app to open or uninstall it.
    BorderSurface {
      id: menu

      readonly property var entry: root.menuEntry
      visible: !!entry
      width: Math.max(Style.space(160), menuColumn.implicitWidth) + padding * 2
      height: menuColumn.implicitHeight + padding * 2
      // Opens along the reading direction from the pointer.
      x: LayoutMirroring.enabled
        ? Math.max(Style.gapsOut, root.menuPoint.x - width)
        : Math.min(root.menuPoint.x, panel.width - width - Style.gapsOut)
      y: Math.min(root.menuPoint.y, panel.height - height - Style.gapsOut)
      radius: Style.cornerRadius
      color: Commons.Color.popups.background
      borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Style.normalBorderWidth)
      padding: Style.spacing.sm

      Column {
        id: menuColumn
        x: menu.contentLeftInset
        y: menu.contentTopInset
        width: menu.width - menu.contentLeftInset - menu.contentRightInset

        MenuRow {
          text: Commons.I18n.t("dock.open")
          onTriggered: {
            var entry = menu.entry
            root.launchEntry(entry)
            root.close()
          }
        }

        MenuRow {
          text: Commons.I18n.t("dock.uninstall")
          onTriggered: root.requestUninstall(menu.entry)
        }
      }
    }
  }

  component MenuRow: Rectangle {
    id: row

    property string text: ""
    signal triggered()

    width: parent ? parent.width : 0
    height: visible ? Style.spacing.popupRowHeight : 0
    radius: Style.cornerRadius
    color: rowMouse.containsMouse ? Style.hoverFill : "transparent"

    Text {
      anchors.verticalCenter: parent.verticalCenter
      anchors.left: parent.left
      anchors.leftMargin: Style.spacing.controlPaddingX
      textFormat: Text.PlainText
      text: row.text
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }

    MouseArea {
      id: rowMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: row.triggered()
    }
  }
}
