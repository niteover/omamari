import QtQuick
import qs.Commons

// Живой портрет. Рисуется заново только когда что-то движется.
ShaderEffect {
  id: root

  property bool awake: false
  property bool thinking: false
  property bool talking: false
  property bool listening: false
  property real level: 0
  // Кусок рисунка: в низкой карточке лицо, в высокой открываются плечи и куртка.
  property real zoom: width / 560
  readonly property real corner: Math.max(0, Style.cornerRadius - 2)
  // 1: вырезать кругом (свёрнутая).
  property real ring: 0
  readonly property vector2d extent: Qt.vector2d(width, height)
  property real glide: awake ? 0 : 26
  property vector2d origin: Qt.vector2d(228 - glide, Math.max(0, Math.min(1, (1536 - height / zoom) / 900)) * 195)
  property var portrait: art
  property real shut: 1
  // Подмигнуть одним глазом.
  property real wink: 0
  function winkOnce() { blink.stop(); if (!wake.running) shut = 0; winking.restart() }
  property real talk: 0
  property real pulse: 0
  // Думает: огонёк мигает. Слушает: горит и откликается на голос.
  property real lamp: listening ? 0.35 + 0.65 * Math.min(1, level) : pulse
  Behavior on lamp { enabled: root.listening; NumberAnimation { duration: 90 } }

  fragmentShader: Qt.resolvedUrl("lico.frag.qsb")
  Image { id: art; visible: false; source: Qt.resolvedUrl("OmariRadio.png"); mipmap: true }

  Behavior on glide { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
  Behavior on talk { NumberAnimation { duration: 70 } }

  onAwakeChanged: {
    blink.stop()
    if (awake) wake.restart()
    else { wake.stop(); shut = 1 }
  }
  // Открывает глаза, когда позвали.
  SequentialAnimation {
    id: wake
    PauseAnimation { duration: Style.duration(140) }
    NumberAnimation { target: root; property: "shut"; to: 0; duration: Style.duration(170); easing.type: Easing.OutCubic }
  }
  SequentialAnimation {
    id: winking
    NumberAnimation { target: root; property: "wink"; to: 1; duration: 90 }
    PauseAnimation { duration: 260 }
    NumberAnimation { target: root; property: "wink"; to: 0; duration: 150; easing.type: Easing.OutCubic }
  }
  SequentialAnimation {
    id: blink
    NumberAnimation { target: root; property: "shut"; to: 1; duration: 70 }
    PauseAnimation { duration: 45 }
    NumberAnimation { target: root; property: "shut"; to: 0; duration: 110; easing.type: Easing.OutCubic }
  }
  Timer {
    running: root.awake && Style.duration(100) > 0
    repeat: true
    interval: 3200
    onTriggered: { interval = 2200 + Math.random() * 3800; if (!wake.running && !winking.running) blink.restart() }
  }
  Timer {
    running: root.awake && root.talking && Style.duration(100) > 0
    repeat: true
    interval: 105
    onTriggered: root.talk = root.talk > 0.35 ? Math.random() * 0.3 : 0.45 + Math.random() * 0.55
    onRunningChanged: if (!running) root.talk = 0
  }
  SequentialAnimation {
    running: root.awake && root.thinking && Style.duration(100) > 0
    loops: Animation.Infinite
    NumberAnimation { target: root; property: "pulse"; to: 1; duration: 420; easing.type: Easing.OutCubic }
    NumberAnimation { target: root; property: "pulse"; to: 0.1; duration: 620; easing.type: Easing.InOutSine }
    onRunningChanged: if (!running) dim.restart()
  }
  NumberAnimation { id: dim; target: root; property: "pulse"; to: 0; duration: Style.duration(200) }
}
