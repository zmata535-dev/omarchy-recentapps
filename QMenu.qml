import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui

Item {
  id: root
  required property var service

  Variants {
    model: Quickshell.screens

    Scope {
      id: screenScope
      required property var modelData

      Loader {
        id: cornerMenuLoader
        active: root.service.opened
        sourceComponent: cornerMenuComponent
      }

      Component {
        id: cornerMenuComponent
        Item {
          HyprlandFocusGrab {
            active: root.service.opened
              && Hyprland.monitorFor(screenScope.modelData) === Hyprland.focusedMonitor
            windows: [cornerMenuWindow]
            onCleared: root.service.close()
          }

          PanelWindow {
            id: cornerMenuWindow
        screen: screenScope.modelData
        visible: root.service.opened
          && Hyprland.monitorFor(screenScope.modelData) === Hyprland.focusedMonitor
        color: "transparent"
        implicitWidth: Style.space(72)
        implicitHeight: Style.space(320)
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.aboveWindows: true
        WlrLayershell.namespace: "column-control-corner-menu"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        anchors { top: true; right: true }
        margins { top: root.service.cornerSize + Style.space(10); right: Style.space(10) }

        Ui.BorderSurface {
          id: cornerMenuCard
          anchors.fill: parent
          radius: Style.cornerRadius
          color: Commons.Color.popups.background
          borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Style.normalBorderWidth)

          Column {
            anchors.fill: parent
            anchors.margins: Style.space(8)
            spacing: Style.space(6)

            HoverHandler {
              onHoveredChanged: {
                root.service.pointerInside = hovered
                if (hovered) root.service.stopAutohide()
                else if (root.service.opened)
                  root.service.restartAutohide()
              }
            }

            Ui.Button {
              id: appsButton
              width: parent.width
              height: Style.space(44)
              scale: 0.7
              iconText: "󰀻"
              iconSize: Style.space(26)
              foreground: Commons.Color.popups.text
              bordered: true
              onClicked: root.service.runAction("apps")

              HoverHandler { id: appsHover }
            }
            Ui.Button {
              id: omarchyMenuButton
              width: parent.width
              height: Style.space(44)
              scale: 0.7
              iconText: "\ue900"
              fontFamily: "omarchy"
              iconSize: Style.space(26)
              foreground: Commons.Color.popups.text
              bordered: true
              onClicked: root.service.runAction("omarchy-menu")

              HoverHandler { id: omarchyMenuHover }
            }
            Ui.Button {
              id: moreButton
              width: parent.width
              height: Style.space(44)
              scale: 0.7
              iconText: "󰒓"
              iconSize: Style.space(26)
              foreground: Commons.Color.popups.text
              bordered: true
              onClicked: root.service.runAction("more")

              HoverHandler { id: moreHover }
            }
            Ui.Button {
              id: qnoteButton
              width: parent.width
              height: Style.space(44)
              scale: 0.7
              iconText: "󰈙"
              iconSize: Style.space(26)
              foreground: Commons.Color.popups.text
              bordered: true
              onClicked: root.service.runAction("qnote")

              HoverHandler { id: qnoteHover }
            }
            Ui.Button {
              id: qnowledgeButton
              width: parent.width
              height: Style.space(44)
              scale: 0.7
              foreground: Commons.Color.popups.text
              bordered: true
              onClicked: root.service.runAction("qnowledge")

              Image {
                anchors.centerIn: parent
                width: Style.space(26)
                height: Style.space(26)
                source: Qt.resolvedUrl("assets/knowledge_line.svg")
                fillMode: Image.PreserveAspectFit
                smooth: true
              }

              HoverHandler { id: qnowledgeHover }
            }
            Ui.Button {
              id: powerButton
              width: parent.width
              height: Style.space(44)
              scale: 0.7
              iconText: ""
              iconSize: Style.space(26)
              foreground: Commons.Color.popups.text
              bordered: true
              onClicked: root.service.runAction("power")

              HoverHandler { id: powerHover }
            }
          }
        }

        PopupWindow {
          id: appsTooltipWindow
          visible: cornerMenuWindow.visible && appsHover.hovered
          color: "transparent"
          implicitWidth: appsTooltipBubble.implicitWidth
          implicitHeight: appsTooltipBubble.implicitHeight
          anchor {
            id: appsTooltipAnchor
            window: cornerMenuWindow
            adjustment: PopupAdjustment.Slide
            edges: Edges.Top | Edges.Left
            gravity: Edges.Bottom | Edges.Right
            rect.width: 1
            rect.height: 1
            onAnchoring: {
              var point = cornerMenuWindow.contentItem.mapFromItem(appsButton, 0, 0)
              appsTooltipAnchor.rect.x = Math.round(point.x - appsTooltipWindow.implicitWidth - Style.space(12))
              appsTooltipAnchor.rect.y = Math.round(point.y + (appsButton.height - appsTooltipWindow.implicitHeight) / 2)
            }
          }
          Ui.BorderSurface {
            id: appsTooltipBubble
            anchors.fill: parent
            implicitWidth: appsTooltipLabel.implicitWidth + Style.space(16)
            implicitHeight: appsTooltipLabel.implicitHeight + Style.space(10)
            color: Commons.Color.tooltip.background
            borderSpec: Border.localOrSurfaceSpec("tooltip", "border", Commons.Color.tooltip.border,
              Commons.Color.tooltip.border, Style.normalBorderWidth)
            radius: Style.cornerRadius
            Text {
              id: appsTooltipLabel
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "App menu"
              color: Commons.Color.tooltip.text
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
          }
        }

        PopupWindow {
          id: moreTooltipWindow
          visible: cornerMenuWindow.visible && moreHover.hovered
          color: "transparent"
          implicitWidth: moreTooltipBubble.implicitWidth
          implicitHeight: moreTooltipBubble.implicitHeight
          anchor {
            id: moreTooltipAnchor
            window: cornerMenuWindow
            adjustment: PopupAdjustment.Slide
            edges: Edges.Top | Edges.Left
            gravity: Edges.Bottom | Edges.Right
            rect.width: 1
            rect.height: 1
            onAnchoring: {
              var point = cornerMenuWindow.contentItem.mapFromItem(moreButton, 0, 0)
              moreTooltipAnchor.rect.x = Math.round(point.x - moreTooltipWindow.implicitWidth - Style.space(12))
              moreTooltipAnchor.rect.y = Math.round(point.y + (moreButton.height - moreTooltipWindow.implicitHeight) / 2)
            }
          }
          Ui.BorderSurface {
            id: moreTooltipBubble
            anchors.fill: parent
            implicitWidth: moreTooltipLabel.implicitWidth + Style.space(16)
            implicitHeight: moreTooltipLabel.implicitHeight + Style.space(10)
            color: Commons.Color.tooltip.background
            borderSpec: Border.localOrSurfaceSpec("tooltip", "border", Commons.Color.tooltip.border,
              Commons.Color.tooltip.border, Style.normalBorderWidth)
            radius: Style.cornerRadius
            Text {
              id: moreTooltipLabel
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "More options"
              color: Commons.Color.tooltip.text
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
          }
        }

        PopupWindow {
          id: qnoteTooltipWindow
          visible: cornerMenuWindow.visible && qnoteHover.hovered
          color: "transparent"
          implicitWidth: qnoteTooltipBubble.implicitWidth
          implicitHeight: qnoteTooltipBubble.implicitHeight
          anchor {
            id: qnoteTooltipAnchor
            window: cornerMenuWindow
            adjustment: PopupAdjustment.Slide
            edges: Edges.Top | Edges.Left
            gravity: Edges.Bottom | Edges.Right
            rect.width: 1
            rect.height: 1
            onAnchoring: {
              var point = cornerMenuWindow.contentItem.mapFromItem(qnoteButton, 0, 0)
              qnoteTooltipAnchor.rect.x = Math.round(point.x - qnoteTooltipWindow.implicitWidth - Style.space(12))
              qnoteTooltipAnchor.rect.y = Math.round(point.y + (qnoteButton.height - qnoteTooltipWindow.implicitHeight) / 2)
            }
          }
          Ui.BorderSurface {
            id: qnoteTooltipBubble
            anchors.fill: parent
            implicitWidth: qnoteTooltipLabel.implicitWidth + Style.space(16)
            implicitHeight: qnoteTooltipLabel.implicitHeight + Style.space(10)
            color: Commons.Color.tooltip.background
            borderSpec: Border.localOrSurfaceSpec("tooltip", "border", Commons.Color.tooltip.border,
              Commons.Color.tooltip.border, Style.normalBorderWidth)
            radius: Style.cornerRadius
            Text {
              id: qnoteTooltipLabel
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "QNote"
              color: Commons.Color.tooltip.text
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
          }
        }

        PopupWindow {
          id: qnowledgeTooltipWindow
          visible: cornerMenuWindow.visible && qnowledgeHover.hovered
          color: "transparent"
          implicitWidth: qnowledgeTooltipBubble.implicitWidth
          implicitHeight: qnowledgeTooltipBubble.implicitHeight
          anchor {
            id: qnowledgeTooltipAnchor
            window: cornerMenuWindow
            adjustment: PopupAdjustment.Slide
            edges: Edges.Top | Edges.Left
            gravity: Edges.Bottom | Edges.Right
            rect.width: 1
            rect.height: 1
            onAnchoring: {
              var point = cornerMenuWindow.contentItem.mapFromItem(qnowledgeButton, 0, 0)
              qnowledgeTooltipAnchor.rect.x = Math.round(point.x - qnowledgeTooltipWindow.implicitWidth - Style.space(12))
              qnowledgeTooltipAnchor.rect.y = Math.round(point.y + (qnowledgeButton.height - qnowledgeTooltipWindow.implicitHeight) / 2)
            }
          }
          Ui.BorderSurface {
            id: qnowledgeTooltipBubble
            anchors.fill: parent
            implicitWidth: qnowledgeTooltipLabel.implicitWidth + Style.space(16)
            implicitHeight: qnowledgeTooltipLabel.implicitHeight + Style.space(10)
            color: Commons.Color.tooltip.background
            borderSpec: Border.localOrSurfaceSpec("tooltip", "border", Commons.Color.tooltip.border,
              Commons.Color.tooltip.border, Style.normalBorderWidth)
            radius: Style.cornerRadius
            Text {
              id: qnowledgeTooltipLabel
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "To Know"
              color: Commons.Color.tooltip.text
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
          }
        }

        PopupWindow {
          id: omarchyMenuTooltipWindow
          visible: cornerMenuWindow.visible && omarchyMenuHover.hovered
          color: "transparent"
          implicitWidth: omarchyMenuTooltipBubble.implicitWidth
          implicitHeight: omarchyMenuTooltipBubble.implicitHeight
          anchor {
            id: omarchyMenuTooltipAnchor
            window: cornerMenuWindow
            adjustment: PopupAdjustment.Slide
            edges: Edges.Top | Edges.Left
            gravity: Edges.Bottom | Edges.Right
            rect.width: 1
            rect.height: 1
            onAnchoring: {
              var point = cornerMenuWindow.contentItem.mapFromItem(omarchyMenuButton, 0, 0)
              omarchyMenuTooltipAnchor.rect.x = Math.round(point.x - omarchyMenuTooltipWindow.implicitWidth - Style.space(12))
              omarchyMenuTooltipAnchor.rect.y = Math.round(point.y + (omarchyMenuButton.height - omarchyMenuTooltipWindow.implicitHeight) / 2)
            }
          }
          Ui.BorderSurface {
            id: omarchyMenuTooltipBubble
            anchors.fill: parent
            implicitWidth: omarchyMenuTooltipLabel.implicitWidth + Style.space(16)
            implicitHeight: omarchyMenuTooltipLabel.implicitHeight + Style.space(10)
            color: Commons.Color.tooltip.background
            borderSpec: Border.localOrSurfaceSpec("tooltip", "border", Commons.Color.tooltip.border,
              Commons.Color.tooltip.border, Style.normalBorderWidth)
            radius: Style.cornerRadius
            Text {
              id: omarchyMenuTooltipLabel
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "Omarchy menu"
              color: Commons.Color.tooltip.text
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
          }
        }

        PopupWindow {
          id: powerTooltipWindow
          visible: cornerMenuWindow.visible && powerHover.hovered
          color: "transparent"
          implicitWidth: powerTooltipBubble.implicitWidth
          implicitHeight: powerTooltipBubble.implicitHeight
          anchor {
            id: powerTooltipAnchor
            window: cornerMenuWindow
            adjustment: PopupAdjustment.Slide
            edges: Edges.Top | Edges.Left
            gravity: Edges.Bottom | Edges.Right
            rect.width: 1
            rect.height: 1
            onAnchoring: {
              var point = cornerMenuWindow.contentItem.mapFromItem(powerButton, 0, 0)
              powerTooltipAnchor.rect.x = Math.round(point.x - powerTooltipWindow.implicitWidth - Style.space(12))
              powerTooltipAnchor.rect.y = Math.round(point.y + (powerButton.height - powerTooltipWindow.implicitHeight) / 2)
            }
          }
          Ui.BorderSurface {
            id: powerTooltipBubble
            anchors.fill: parent
            implicitWidth: powerTooltipLabel.implicitWidth + Style.space(16)
            implicitHeight: powerTooltipLabel.implicitHeight + Style.space(10)
            color: Commons.Color.tooltip.background
            borderSpec: Border.localOrSurfaceSpec("tooltip", "border", Commons.Color.tooltip.border,
              Commons.Color.tooltip.border, Style.normalBorderWidth)
            radius: Style.cornerRadius
            Text {
              id: powerTooltipLabel
              anchors.centerIn: parent
              textFormat: Text.PlainText
              text: "Power / session"
              color: Commons.Color.tooltip.text
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
          }
        }
      }
        }
      }

    }
  }
}
