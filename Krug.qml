import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// Свёрнутая Мари: живой кружок внизу экрана. Щелчок открывает разговор, крестик при наведении закрывает.
// Ответ готов: подпрыгивает, подмигивает и показывает в облачке его начало, потом изредка напоминает.
PanelWindow {
  id: root

  required property var voice
  readonly property bool shown: voice.tucked && !voice.opened && !voice.locked
    && !(Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.hasFullscreen)
  readonly property bool busy: voice.phase === "working" || voice.phase === "transcribing"
  readonly property real rim: Style.space(8)
  readonly property bool calling: shown && voice.ready
  readonly property string news: String(voice.notice || voice.reply).slice(0, 300).replace(/\s+/g, " ").trim()
  property bool telling: false
  property int reminders: 0

  function greet() {
    if (Style.duration(100) <= 0) return
    hop.restart()
    face.winkOnce()
  }
  Connections {
    target: root.voice
    function onReadyChanged() { root.reminders = 0 }
  }
  onCallingChanged: {
    telling = calling
    if (calling) { greet(); hush.restart() }
    else { hop.stop(); ball.lift = 0; ball.rotation = 0; wave.opacity = 0 }
  }
  // Мышь успевает дойти от лица до облачка.
  readonly property bool over: touch.containsMouse || cloudTouch.containsMouse
  property bool near: false
  onOverChanged: if (over) { near = true; away.stop() } else away.restart()
  Timer { id: away; interval: 450; onTriggered: root.near = false }
  Timer { id: hush; interval: 9000; onTriggered: root.telling = false }
  // Напоминает ещё шесть раз, дальше просто горит точка.
  Timer {
    running: root.calling && root.reminders < 6
    repeat: true
    interval: 20000
    onTriggered: { root.reminders++; root.greet() }
  }

  visible: shown || ball.opacity > 0
  anchors.bottom: true
  implicitWidth: Style.space(320)
  implicitHeight: Style.space(180)
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "omamari-krug"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  mask: Region { item: root.shown ? ball : null; Region { item: root.shown && cross.visible ? cross : null } Region { item: root.shown && cloud.up ? cloud : null } }

  Item {
    id: ball
    property real lift: 0
    x: Math.round((parent.width - width) / 2)
    y: parent.height - height - root.rim - lift
    width: Style.space(52)
    height: width
    opacity: root.shown ? 1 : 0
    scale: !root.shown ? 0.6 : touch.pressed ? 0.94 : touch.containsMouse ? 1.06 : 1
    Behavior on opacity { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }

    // Круг, расходящийся от неё, когда зовёт.
    Rectangle {
      id: wave
      anchors.centerIn: parent
      width: parent.width
      height: width
      radius: width / 2
      color: "transparent"
      border.width: Style.space(2)
      border.color: Commons.Color.accent
      opacity: 0
    }
    SequentialAnimation {
      id: hop
      ParallelAnimation {
        SequentialAnimation {
          NumberAnimation { target: ball; property: "lift"; to: Style.space(18); duration: 170; easing.type: Easing.OutQuad }
          NumberAnimation { target: ball; property: "lift"; to: 0; duration: 170; easing.type: Easing.InQuad }
          NumberAnimation { target: ball; property: "lift"; to: Style.space(9); duration: 130; easing.type: Easing.OutQuad }
          NumberAnimation { target: ball; property: "lift"; to: 0; duration: 130; easing.type: Easing.InQuad }
        }
        SequentialAnimation {
          NumberAnimation { target: ball; property: "rotation"; to: -12; duration: 150; easing.type: Easing.InOutSine }
          NumberAnimation { target: ball; property: "rotation"; to: 12; duration: 230; easing.type: Easing.InOutSine }
          NumberAnimation { target: ball; property: "rotation"; to: 0; duration: 220; easing.type: Easing.InOutSine }
        }
        NumberAnimation { target: wave; property: "scale"; from: 1; to: 1.7; duration: 700; easing.type: Easing.OutCubic }
        NumberAnimation { target: wave; property: "opacity"; from: 0.8; to: 0; duration: 700; easing.type: Easing.OutCubic }
      }
    }

    Lico {
      id: face
      anchors.fill: parent
      anchors.margins: Style.space(2)
      ring: 1
      zoom: width / 370
      origin: Qt.vector2d(312, 366)
      awake: root.shown
      talking: root.voice.speaking
    }
    // Ободок: работает, мягко мигает светлым; оранжевый только у готового ответа.
    Rectangle {
      id: hoop
      anchors.fill: parent
      radius: width / 2
      color: "transparent"
      border.width: Style.space(2)
      border.color: root.voice.ready ? Commons.Color.accent : root.busy ? Qt.alpha(Commons.Color.popups.text, 0.7) : Commons.Color.popups.border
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
  // Облачко с началом ответа. Под мышкой показывается снова.
  Rectangle {
    id: cloud
    readonly property bool up: root.calling && root.news !== "" && (root.telling || root.near)
    anchors.horizontalCenter: parent.horizontalCenter
    y: parent.height - root.rim - ball.height - Style.space(26) - height + (up ? 0 : Style.space(8))
    width: Math.min(Style.space(300), Math.ceil(whole.implicitWidth) + 2 * Style.space(14) + 1)
    height: words.implicitHeight + 2 * Style.space(9)
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    border.width: 1
    border.color: Commons.Color.accent
    opacity: up ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
    Behavior on y { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }
    Text { id: whole; visible: false; textFormat: Text.PlainText; text: root.news; font: words.font }
    Text {
      id: words
      x: Style.space(14)
      y: Style.space(9)
      width: parent.width - 2 * x
      textFormat: Text.PlainText
      text: root.news
      wrapMode: Text.Wrap
      maximumLineCount: 2
      elide: Text.ElideRight
      color: root.voice.notice !== "" ? Commons.Color.warning : Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    MouseArea {
      id: cloudTouch
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.voice.write()
    }
  }
  Rectangle {
    id: cross
    x: ball.x + ball.width - width + Style.space(5)
    y: parent.height - root.rim - ball.height - Style.space(5)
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
