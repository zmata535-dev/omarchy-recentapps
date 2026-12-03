import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import "."

Item {
  id: root

  property var shell: null
  property bool opened: false
  property bool pointerInside: false
  property string focusAddress: ""
  property int cornerSize: 6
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
    if (opened) return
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
    if (action === "close") closeFocusedApp()
    else if (action === "apps")
      Quickshell.execDetached(["omarchy-shell", "columncontrol", "openApps"])
    else if (action === "more")
      Quickshell.execDetached(["omarchy-shell", "columncontrol", "openMoreOptions"])
    else if (action === "qnote")
      Quickshell.execDetached(["omarchy-shell", "columncontrol", "openQNote"])
    else if (action === "qnowledge")
      Quickshell.execDetached(["omarchy-shell", "columncontrol", "openQnowledge"])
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

  QMenu { service: root }

  IpcHandler {
    target: "omarchy-qmenu"
    function open(): void { root.open() }
    function close(): void { root.close() }
    function toggle(): void { root.toggle() }
  }
}
