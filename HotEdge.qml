import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons

Item {
  id: root
  required property var service

  Variants {
    model: Quickshell.screens

    Scope {
      id: screenScope
      required property var modelData

      // Only the painted stripe zones respond. The pastel group belongs to QNote;
      // the gray segment belongs to Qnowledge.
      function triggerRightEdgeAction(target) {
        if (!target) return
        Quickshell.execDetached(["omarchy-shell", "columncontrol", "closeForExternalAction"])
        if (target === "toggle")
          root.service.toggleOpenOverlayVisibility()
        else if (target === "hide-visible")
          root.service.hideVisibleOverlaysFromHotEdge()
        else
          target === "qnote" ? root.service.showQNoteFromHotEdge() : root.service.showQnowledgeFromHotEdge()
      }

      PanelWindow {
        id: rightEdgeSensor
        screen: screenScope.modelData
        visible: root.service.qNoteOpened || root.service.qnowledgeOpened
        property string target: ""
        function targetForY(y) {
          var qNoteHidden = root.service.qNoteOpened && root.service.qNoteHidden
          var qnowledgeHidden = root.service.qnowledgeOpened && root.service.qnowledgeHidden
          // If any open module is hidden, only its painted stripe area responds.
          if (!qNoteHidden && !qnowledgeHidden) {
            return (root.service.qNoteOpened || root.service.qnowledgeOpened) ? "toggle" : ""
          }
          var count = (qNoteHidden ? 1 : 0) + (qnowledgeHidden ? 1 : 0)
          var startY = (height - count * 120) / 2
          var cursor = startY
          if (qNoteHidden) {
            if (y >= cursor && y < cursor + 120) return "qnote"
            cursor += 120
          }
          if (qnowledgeHidden && y >= cursor && y < cursor + 120) return "qnowledge"
          return (root.service.qNoteOpened && !root.service.qNoteHidden)
              || (root.service.qnowledgeOpened && !root.service.qnowledgeHidden) ? "hide-visible" : ""
        }
        onVisibleChanged: target = ""
        color: "transparent"
        implicitWidth: 2
        width: 2
        implicitHeight: screenScope.modelData.height
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.aboveWindows: true
        WlrLayershell.namespace: "omarchy-hot-right-edge"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        anchors { right: true; top: true; bottom: true }
        // Leave a one-pixel gap so the corner sensors own their boundaries.
        margins { top: root.service.cornerSize + 1; bottom: root.service.cornerSize + 1 }

        Column {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: 0
          Repeater {
            model: {
              var marks = []
              if (root.service.qNoteOpened && root.service.qNoteHidden) {
                marks.push({ color: "#866473", module: "qnote", height: 40 })
                marks.push({ color: "#6F648C", module: "qnote", height: 40 })
                marks.push({ color: "#657D6D", module: "qnote", height: 40 })
              }
              if (root.service.qnowledgeOpened && root.service.qnowledgeHidden)
                marks.push({ color: "#5C5C5C", module: "qnowledge", height: 120 })
              return marks
            }
            delegate: Rectangle {
              required property var modelData
              width: 2
              height: modelData.height
              color: modelData.color
            }
          }
        }

        HoverHandler {
          id: rightEdgeHover
          cursorShape: rightEdgeSensor.target ? Qt.CrossCursor : Qt.ArrowCursor
          onHoveredChanged: {
            if (hovered) {
              rightEdgeSensor.target = rightEdgeSensor.targetForY(point.position.y)
            } else {
              rightEdgeSensor.target = ""
            }
          }
          onPointChanged: {
            if (!hovered) return
            rightEdgeSensor.target = rightEdgeSensor.targetForY(point.position.y)
          }
        }

        TapHandler {
          acceptedButtons: Qt.LeftButton
          onTapped: {
            var target = rightEdgeSensor.targetForY(point.position.y)
            screenScope.triggerRightEdgeAction(target)
          }
        }
      }
    }
  }
}
