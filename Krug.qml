import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// Свёрнутая Мари: живой кружок внизу экрана. Щелчок открывает разговор, крестик при наведении закрывает.
PanelWindow {
  id: root

  required property var voice
  readonly property bool shown: voice.tucked && !voice.opened && !voice.locked
    && !(Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.hasFullscreen)
  readonly property bool busy: voice.phase === "working" || voice.phase === "transcribing"
  readonly property real rim: Style.space(8)

  visible: shown || ball.opacity > 0
  anchors.bottom: true
  implicitWidth: ball.width + 2 * rim
  implicitHeight: ball.height + 2 * rim
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "omamari-krug"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  mask: Region { item: root.shown ? ball : null; Region { item: root.shown && cross.visible ? cross : null } }

  Item {
    id: ball
    x: root.rim
    y: root.rim
    width: Style.space(52)
    height: width
    opacity: root.shown ? 1 : 0
    scale: !root.shown ? 0.6 : touch.pressed ? 0.94 : touch.containsMouse ? 1.06 : 1
    Behavior on opacity { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }

    Lico {
      anchors.fill: parent
      anchors.margins: Style.space(2)
      ring: 1
      zoom: width / 370
      origin: Qt.vector2d(312, 366)
      awake: root.shown
      talking: root.voice.speaking
    }
    // Ободок: работает, мягко мигает.
    Rectangle {
      id: hoop
      anchors.fill: parent
      radius: width / 2
      color: "transparent"
      border.width: Style.space(2)
      border.color: root.busy || root.voice.ready ? Commons.Color.accent : Commons.Color.popups.border
      SequentialAnimation on opacity {
        running: root.shown && root.busy && Style.duration(100) > 0
        loops: Animation.Infinite
        NumberAnimation { to: 0.25; duration: 700; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
        onRunningChanged: if (!running) hoop.opacity = 1
      }
    }
    // Есть непрочитанный ответ.
    Rectangle {
      anchors { right: parent.right; bottom: parent.bottom }
      width: Style.space(14)
      height: width
      radius: width / 2
      color: Commons.Color.accent
      border.width: Style.space(2)
      border.color: Commons.Color.popups.background
      scale: root.voice.ready ? 1 : 0
      Behavior on scale { NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic } }
    }
    MouseArea {
      id: touch
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.voice.write()
    }
  }
  Rectangle {
    id: cross
    anchors { right: parent.right; top: parent.top; margins: Style.space(3) }
    width: Style.space(20)
    height: width
    radius: width / 2
    visible: root.shown && (touch.containsMouse || out.containsMouse)
    color: Commons.Color.popups.background
    border.width: 1
    border.color: out.containsMouse ? Commons.Color.accent : Commons.Color.popups.border
    Text {
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: "\u{F0156}"
      color: Commons.Color.popups.text
      font.family: "JetBrainsMono Nerd Font"
      font.pixelSize: Math.round(parent.width * 0.6)
    }
    MouseArea {
      id: out
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.voice.end()
    }
  }
}
