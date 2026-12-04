import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Io
import qs.Commons
import "."

Item {
  id: root

  property var shell: null
  property bool opened: false
  property bool pointerInside: false
  property bool appGridLoaded: false
  property bool qNoteLoaded: false
  property bool qnowledgeLoaded: false
  property bool qNoteHiddenState: false
  property bool qnowledgeHiddenState: false
  property bool screenDimmed: false
  property bool barGrayActive: false
  property bool panelStateSaved: false
  property bool restoreMenuAfterSuspend: false
  property bool restoreAppGridAfterSuspend: false
  property bool restoreQNoteAfterSuspend: false
  property bool restoreQNoteHiddenAfterSuspend: false
  property bool restoreQnowledgeAfterSuspend: false
  property bool restoreQnowledgeHiddenAfterSuspend: false
  property string focusAddress: ""
  property int cornerSize: 6
  readonly property var appLibrary: shell ? shell.appLibrary : null
  readonly property var qNote: qNoteLoader.item
  readonly property var qnowledge: qnowledgeLoader.item
  readonly property bool qNoteOpened: (!!qNote && qNote.opened) || qNoteHiddenState
  readonly property bool qnowledgeOpened: (!!qnowledge && qnowledge.opened) || qnowledgeHiddenState
  readonly property bool qNoteHidden: qNoteHiddenState || (!!qNote && qNote.opened && qNote.hiddenByHotCorner)
  readonly property bool qnowledgeHidden: qnowledgeHiddenState || (!!qnowledge && qnowledge.opened && qnowledge.hiddenByHotCorner)
  readonly property string cornerConfigPath: Quickshell.env("HOME") + "/.config/omarchy/hot-corners.json"

  function currentTarget() {
    var waylandActive = ToplevelManager.activeToplevel
    var windows = Hyprland.toplevels.values
    if (waylandActive) {
      for (var i = 0; i < windows.length; i++)
        if (windows[i].wayland === waylandActive) return windows[i]
      return null
    }
    return Hyprland.activeToplevel
  }

  function open() {
    if (opened || screenDimmed || barGrayActive) return
    var target = currentTarget()
    focusAddress = target && target.address ? String(target.address) : ""
    pointerInside = false
    autohide.stop()
    opened = true
  }

  function close() {
    opened = false
    focusAddress = ""
    pointerInside = false
    autohide.stop()
  }

  function toggle() {
    if (opened) close()
    else open()
  }

  function openApps() {
    if (screenDimmed || barGrayActive) return
    close()
    if (appGrid) appGrid.open()
    else appGridLoaded = true
  }

  function closeApps() {
    if (appGrid) appGrid.close()
    appGridLoaded = false
  }

  function openQNote() {
    if (screenDimmed || barGrayActive) return
    close()
    qNoteHiddenState = false
    if (qNote) qNote.open()
    else qNoteLoaded = true
  }

  function toggleQNote() {
    if (screenDimmed || barGrayActive) return
    close()
    if (qNote) qNote.toggle()
    else {
      qNoteHiddenState = false
      qNoteLoaded = true
    }
  }

  function openQnowledge() {
    if (screenDimmed || barGrayActive) return
    close()
    qnowledgeHiddenState = false
    if (qnowledge) qnowledge.open()
    else qnowledgeLoaded = true
  }

  function toggleQnowledge() {
    if (screenDimmed || barGrayActive) return
    if (qnowledge && (qnowledge.opened || qnowledge.openPending)) qnowledge.close()
    else {
      close()
      qnowledgeHiddenState = false
      if (qnowledge) qnowledge.open()
      else qnowledgeLoaded = true
    }
  }

  function toggleOpenOverlayVisibility() {
    if (screenDimmed || barGrayActive) return false
    var toggled = false
    if (qNote && qNote.opened && !qNote.closing) {
      if (qNoteHiddenState) { qNoteHiddenState = false; qNoteLoaded = true }
      else toggled = qNote.toggleVisibilityFromHotCorner() || toggled
    } else if (!qNote && qNoteHiddenState) {
      qNoteHiddenState = false; qNoteLoaded = true; toggled = true
    }
    if (qnowledge && qnowledge.opened && !qnowledge.closing) {
      if (qnowledgeHiddenState) { qnowledgeHiddenState = false; qnowledgeLoaded = true }
      else toggled = qnowledge.toggleVisibilityFromHotCorner() || toggled
    } else if (!qnowledge && qnowledgeHiddenState) {
      qnowledgeHiddenState = false; qnowledgeLoaded = true; toggled = true
    }
    return toggled
  }

  function hideVisibleOverlaysFromHotEdge() {
    if (screenDimmed || barGrayActive) return
    if (qNote && qNote.opened && !qNote.closing && !qNote.hiddenByHotCorner)
      qNote.toggleVisibilityFromHotCorner()
    if (qnowledge && qnowledge.opened && !qnowledge.closing && !qnowledge.hiddenByHotCorner)
      qnowledge.toggleVisibilityFromHotCorner()
  }

  function showQNoteFromHotEdge() {
    if (screenDimmed || barGrayActive) return
    if (qNote && qNote.opened && qNote.hiddenByHotCorner) qNote.toggleVisibilityFromHotCorner()
    else if (!qNote && qNoteHiddenState) { qNoteHiddenState = false; qNoteLoaded = true }
  }

  function showQnowledgeFromHotEdge() {
    if (screenDimmed || barGrayActive) return
    if (qnowledge && qnowledge.opened && qnowledge.hiddenByHotCorner) qnowledge.toggleVisibilityFromHotCorner()
    else if (!qnowledge && qnowledgeHiddenState) { qnowledgeHiddenState = false; qnowledgeLoaded = true }
  }

  function scheduleQNoteUnload() {
    Qt.callLater(function() {
      if (!qNote) return
      if (qNote.opened && qNote.hiddenByHotCorner) qNoteHiddenState = true
      if ((!qNote.opened && !qNote.openPending && !qNote.closing)
          || (qNote.opened && qNote.hiddenByHotCorner)) qNoteLoaded = false
    })
  }

  function scheduleQnowledgeUnload() {
    Qt.callLater(function() {
      if (!qnowledge) return
      if (qnowledge.opened && qnowledge.hiddenByHotCorner) qnowledgeHiddenState = true
      if ((!qnowledge.opened && !qnowledge.openPending && !qnowledge.closing)
          || (qnowledge.opened && qnowledge.hiddenByHotCorner)) qnowledgeLoaded = false
    })
  }

  function suspendPanels() {
    closeApps()
    if (qNote) qNote.close()
    if (qnowledge) qnowledge.close()
    qNoteLoaded = false
    qnowledgeLoaded = false
    qNoteHiddenState = false
    qnowledgeHiddenState = false
    close()
  }

  function savePanelStateBeforeSuspend() {
    if (panelStateSaved) return
    restoreMenuAfterSuspend = opened
    restoreAppGridAfterSuspend = appGridLoaded || (!!appGrid && appGrid.opened)
    restoreQNoteAfterSuspend = qNoteLoaded || qNoteHiddenState
      || (!!qNote && (qNote.opened || qNote.openPending))
    restoreQNoteHiddenAfterSuspend = qNoteHiddenState || (!!qNote && qNote.hiddenByHotCorner)
    restoreQnowledgeAfterSuspend = qnowledgeLoaded || qnowledgeHiddenState
      || (!!qnowledge && (qnowledge.opened || qnowledge.openPending))
    restoreQnowledgeHiddenAfterSuspend = qnowledgeHiddenState || (!!qnowledge && qnowledge.hiddenByHotCorner)
    panelStateSaved = true
  }

  function finishPanelRestoreIfDone() {
    if (restoreMenuAfterSuspend || restoreAppGridAfterSuspend
        || restoreQNoteAfterSuspend || restoreQnowledgeAfterSuspend) return
    restoreQNoteHiddenAfterSuspend = false
    restoreQnowledgeHiddenAfterSuspend = false
    panelStateSaved = false
  }

  function restorePanelsAfterSuspend() {
    if (screenDimmed || barGrayActive || !panelStateSaved) return
    qNoteHiddenState = false
    qnowledgeHiddenState = false
    if (restoreMenuAfterSuspend) {
      restoreMenuAfterSuspend = false
      open()
    }
    if (restoreAppGridAfterSuspend) {
      restoreAppGridAfterSuspend = false
      appGridLoaded = true
    }
    qNoteLoaded = restoreQNoteAfterSuspend
    qnowledgeLoaded = restoreQnowledgeAfterSuspend
    finishPanelRestoreIfDone()
  }

  onScreenDimmedChanged: {
    if (screenDimmed) {
      savePanelStateBeforeSuspend()
      suspendPanels()
    } else restorePanelsAfterSuspend()
  }
  onBarGrayActiveChanged: {
    if (barGrayActive) {
      savePanelStateBeforeSuspend()
      suspendPanels()
    } else restorePanelsAfterSuspend()
  }

  function stopAutohide() { autohide.stop() }
  function restartAutohide() { autohide.restart() }

  function closeFocusedApp() {
    var target = currentTarget()
    var workspace = Hyprland.focusedWorkspace
    if (!target || !target.address || !workspace || !target.workspace
        || String(target.workspace.id) !== String(workspace.id) || !target.wayland
        || typeof target.wayland.close !== "function") return
    var ipc = target.lastIpcObject
    var floating = ipc ? ipc.floating : undefined
    if (!(floating === false || floating === 0 || floating === "0" || floating === "false")) return
    target.wayland.close()
  }

  function runAction(action) {
    if (screenDimmed || barGrayActive) return
    if (action === "close") closeFocusedApp()
    else if (action === "apps") openApps()
    else if (action === "more")
      Quickshell.execDetached(["omarchy-shell", "columncontrol", "openMoreOptions"])
    else if (action === "qnote") openQNote()
    else if (action === "qnowledge") openQnowledge()
    else if (action === "omarchy-menu")
      Quickshell.execDetached(["omarchy-shell", "shell", "toggle", "omarchy.menu", "{\"menu\":\"root\"}"])
    else if (action === "power")
      Quickshell.execDetached(["omarchy-shell", "shell", "toggle", "omarchy.menu", "{\"menu\":\"system\"}"])
    close()
  }

  function loadCornerSize(raw) {
    try {
      var data = JSON.parse(String(raw || "{}"))
      if (Number.isFinite(Number(data.size)) && Number(data.size) > 0)
        cornerSize = Math.max(1, Math.min(64, Math.round(Number(data.size))))
    } catch (e) {
      console.warn("QMenu could not read hot-corner size:", e)
    }
  }

  FileView {
    path: root.cornerConfigPath
    watchChanges: true
    printErrors: false
    onLoaded: root.loadCornerSize(text())
    onFileChanged: reload()
    onLoadFailed: root.cornerSize = 6
  }

  Timer {
    id: autohide
    interval: 3000
    onTriggered: if (root.opened && !root.pointerInside) root.close()
  }

  Timer {
    interval: 100
    repeat: true
    running: root.opened && !!root.focusAddress
    onTriggered: {
      if (root.pointerInside) return
      var target = root.currentTarget()
      var address = target && target.address ? String(target.address) : ""
      if (address && address !== root.focusAddress) root.close()
    }
  }

  QtObject {
    id: overlayStackService
    property string raisedModule: ""
  }

  Component { id: qNoteComponent; QNote { stackService: overlayStackService } }
  Loader {
    id: qNoteLoader
    active: root.qNoteLoaded && !root.screenDimmed && !root.barGrayActive
    sourceComponent: qNoteComponent
    onLoaded: item.open()
  }
  Connections {
    target: qNote
    function onOpenedChanged() {
      if (qNote && qNote.opened && root.restoreQNoteAfterSuspend) {
        if (root.restoreQNoteHiddenAfterSuspend) qNote.toggleVisibilityFromHotCorner()
        root.restoreQNoteAfterSuspend = false
        root.restoreQNoteHiddenAfterSuspend = false
        root.finishPanelRestoreIfDone()
      }
      root.scheduleQNoteUnload()
    }
    function onOpenPendingChanged() { root.scheduleQNoteUnload() }
    function onHiddenByHotCornerChanged() { root.scheduleQNoteUnload() }
  }

  Component { id: qnowledgeComponent; Qnowledge { stackService: overlayStackService } }
  Loader {
    id: qnowledgeLoader
    active: root.qnowledgeLoaded && !root.screenDimmed && !root.barGrayActive
    sourceComponent: qnowledgeComponent
    onLoaded: item.open()
  }
  Connections {
    target: qnowledge
    function onOpenedChanged() {
      if (qnowledge && qnowledge.opened && root.restoreQnowledgeAfterSuspend) {
        if (root.restoreQnowledgeHiddenAfterSuspend) qnowledge.toggleVisibilityFromHotCorner()
        root.restoreQnowledgeAfterSuspend = false
        root.restoreQnowledgeHiddenAfterSuspend = false
        root.finishPanelRestoreIfDone()
      }
      root.scheduleQnowledgeUnload()
    }
    function onOpenPendingChanged() { root.scheduleQnowledgeUnload() }
    function onHiddenByHotCornerChanged() { root.scheduleQnowledgeUnload() }
  }

  Component { id: appGridComponent; AppGrid { appLibrary: root.appLibrary } }
  Loader {
    id: appGridLoader
    active: root.appGridLoaded && !root.screenDimmed && !root.barGrayActive
    sourceComponent: appGridComponent
    onLoaded: item.open()
  }
  readonly property var appGrid: appGridLoader.item
  Connections {
    target: appGrid
    function onOpenedChanged() { if (appGrid && !appGrid.opened) root.appGridLoaded = false }
  }

  Component { id: hotEdgeComponent; HotEdge { service: root } }
  Loader {
    active: !root.screenDimmed && !root.barGrayActive
    sourceComponent: hotEdgeComponent
  }
  Component { id: qMenuComponent; QMenu { service: root } }
  Loader {
    active: !root.screenDimmed && !root.barGrayActive
    sourceComponent: qMenuComponent
  }

  IpcHandler {
    target: "omarchy-qmenu"
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.toggle() }
    function openApps(): void { root.openApps() }
    function closeApps(): void { root.closeApps() }
    function openQNote(): void { if (!root.screenDimmed && !root.barGrayActive) root.openQNote() }
    function toggleQNote(): string {
      if (root.screenDimmed || root.barGrayActive) return "disabled"
      root.toggleQNote()
      return qNote && (qNote.opened || qNote.openPending) ? "open" : "closed"
    }
    function openQnowledge(): void { if (!root.screenDimmed && !root.barGrayActive) root.openQnowledge() }
    function toggleQnowledge(): string {
      if (root.screenDimmed || root.barGrayActive) return "disabled"
      root.toggleQnowledge()
      return qnowledge && (qnowledge.opened || qnowledge.openPending) ? "open" : "closed"
    }
    function toggleOpenOverlayVisibility(): string {
      if (root.screenDimmed || root.barGrayActive) return "disabled"
      return root.toggleOpenOverlayVisibility() ? "toggled" : "none-open"
    }
    function hideVisibleOverlaysFromHotEdge(): void { if (!root.screenDimmed && !root.barGrayActive) root.hideVisibleOverlaysFromHotEdge() }
    function showQNoteFromHotEdge(): void { if (!root.screenDimmed && !root.barGrayActive) root.showQNoteFromHotEdge() }
    function showQnowledgeFromHotEdge(): void { if (!root.screenDimmed && !root.barGrayActive) root.showQnowledgeFromHotEdge() }
    function setScreenDimmed(value: string): void { root.screenDimmed = value === "true" }
    function setBarGrayActive(value: string): void { root.barGrayActive = value === "true" }
  }
}
