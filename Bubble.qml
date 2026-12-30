import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Place.js" as Place

OverlayWindow {
  id: root

  required property var voice

  property string edge: "bottom"
  property real along: 0.5
  property int orbSize: Place.SIZE
  readonly property int orbSizes: Place.SIZES.length
  property bool resizing: false
  property bool dragging: false
  property bool overBin: false
  property bool near: false
  readonly property alias orbArea: touch
  readonly property alias orbItem: orb
  readonly property bool setting: voice.setting && voice.ask === null
  // В переписке лента с портретом и свечение не нужны: лицо уже в карточке.
  readonly property bool ribbon: !voice.chatting
  // Переписка и настройки живут в карточке Мари (Chat.qml), голосовые ответы в маленькой.
  readonly property bool chatting: voice.chatting || setting
  readonly property bool typing: chat.typing
  readonly property bool cardShown: !dragging && !chatting && (voice.ask !== null || voice.reading || near)
  readonly property var room: ({left: 6, right: Math.max(6,width-orb.width-6), top: Style.bar.sizeHorizontal+4, bottom: Math.max(40,height-orb.height-14)})

  shown: (voice.opened || previewing) && !voice.locked
  // The agent and the user work in the windows below.
  shownKeyboardFocus: voice.recording || voice.grabbing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  Connections {
    target: root.voice
    function onGrabbingChanged() { if (root.voice.grabbing) chat.take() }
  }
  WlrLayershell.namespace: "omamari"
  mask: Region {
    item: root.dragging || root.voice.grabbing ? everything : root.ribbon ? orb : null
    Region { item: root.cardShown ? card : null }
    Region { item: chat.shown ? chat : null }
    Region { item: keys.shown ? keys : null }
  }

  function settle() {
    var spot = Place.spot(room, edge, along)
    orb.x = spot.x
    orb.y = spot.y
  }

  function resize(size) {
    size = Place.within(size, 0, orbSizes - 1)
    if (dragging || size === orbSize) return
    resizing = true
    orbSize = size
    settle()
    resizing = false
    save()
  }

  function save() { place.setText(JSON.stringify({ edge: edge, along: along, size: orbSize }) + "\n") }

  function drop() {
    var closes = overBin
    dragging = false
    overBin = false
    if (closes) voice.end()
    else {
      edge = Place.nearest(room, orb.x, orb.y)
      along = Place.along(room, edge, orb.x, orb.y)
      save()
    }
    settle()
  }

  onRoomChanged: if (!dragging) settle()

  // Only written: the shell would read a file of any size.
  FileView {
    id: place
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omamari-ribbon-place.json"
    preload: false
    printErrors: false
  }
  Process {
    running: true
    command: ["head", "-c", "1000", place.path]
    stderr: StdioCollector {}
    stdout: StdioCollector {
      onStreamFinished: {
        if (!text.trim()) return
        var saved = Place.parse(text)
        root.edge = saved.edge
        root.along = saved.along
        root.orbSize = saved.size
        root.settle()
      }
    }
  }

  // Long enough to cross from the bubble to its card.
  Timer {
    interval: root.near ? 400 : 500
    running: root.shown && !root.previewing && root.near !== (touch.containsMouse || cardHover.hovered || chatHover.hovered) && !root.dragging
    onTriggered: root.near = !root.near
  }
  onNearChanged: voice.hovered = near

  Item { id: everything; anchors.fill: parent }
  MouseArea {
    anchors.fill: parent
    enabled: root.voice.grabbing
    acceptedButtons: Qt.AllButtons
    onPressed: root.voice.letGo()
  }
  function spotX(w) {
    var beside = ribbon ? -w - Style.space(4) : orb.width - w
    return Place.within(edge === "right" ? orb.x + beside : edge === "left" ? orb.x + (ribbon ? orb.width + Style.space(4) : 0)
      : orb.x + (orb.width - w) / 2, Style.gapsOut, width - w - Style.gapsOut)
  }
  function spotY(h) {
    // On a small screen it rather covers the orb than leaves the screen.
    return Place.within(edge === "bottom" ? orb.y + (ribbon ? -h - Style.space(4) : orb.height - h)
      : edge === "top" ? orb.y + (ribbon ? orb.height + Style.space(4) : 0)
      : orb.y + (orb.height - h) / 2, room.top + Style.gapsOut, height - h - Style.gapsOut)
  }

  PixelBin {
    id: bin
    over: root.overBin
    x: (parent.width - width) / 2
    // Clear of an orb docked below it.
    y: root.room.bottom - height - Style.space(24)
    opacity: root.dragging ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(150); easing.type: Easing.OutCubic } }
  }

  // Preview drives only the graphics. A real session always takes priority.
  property bool previewing: false
  property real elapsed: 0
  property real cycle: 0
  property real drift: 0
  property real kick: 0
  property real envelope: 0
  readonly property string stage: previewing ? (elapsed < 3.3 ? "listening" : elapsed < 4.65 ? "working" : "speaking") : voice.orbMode
  readonly property bool activeVoice: stage !== "idle" && !setting
  property real listenMix: stage === "listening" ? 1 : 0
  property real speakMix: stage === "speaking" ? 1 : 0
  property real reveal: stage === "idle" || stage === "asking" || glance.running ? 1 : 0
  Behavior on listenMix { NumberAnimation { duration: 280; easing.type: Easing.InOutSine } }
  Behavior on speakMix { NumberAnimation { duration: 300; easing.type: Easing.InOutSine } }
  Behavior on reveal { NumberAnimation { duration: 350; easing.type: Easing.InOutSine } }
  function preview() {
    if (voice.opened || voice.locked || voice.phase !== "idle") return
    elapsed = 0
    previewing = true
    glance.restart()
  }
  onStageChanged: {
    if (stage === "listening" || stage === "speaking") glance.restart()
    else glance.stop()
  }
  onShownChanged: {
    if (shown) { settle(); if (activeVoice) glance.restart() }
    else { kick = 0; envelope = 0; near = false }
  }
  Timer { id: glance; interval: root.stage === "speaking" ? 520 : 980 }
  FrameAnimation {
    running: root.shown && (root.activeVoice || halo.opacity > 0)
    onTriggered: {
      var dt = Math.min(.06, frameTime)
      root.cycle += dt
      root.drift = (root.drift + dt*(root.stage === "working" ? .54 : .17)) % 1
      if (root.previewing) {
        root.elapsed += dt
        if (root.elapsed > 7.65 || root.voice.opened || root.voice.locked) root.previewing = false
      }
      root.kick *= Math.exp(-dt*5.2)
      var t = root.cycle
      var level = root.previewing ? .47+.24*Math.sin(9*t)+.18*Math.sin(16*t) : root.voice.level
      var target = root.stage === "listening" ? level : root.stage === "speaking" ?
        (root.previewing ? level : .18+.1*Math.sin(t*7)+.72*root.kick) : .55+.17*Math.sin(5.5*t)
      root.envelope += (Math.max(0,Math.min(1,target))-root.envelope)*(1-Math.exp(-dt*14))
    }
  }
  ShaderEffect {
    id: halo
    anchors.fill: parent
    opacity: root.activeVoice && root.shown && root.ribbon ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 390; easing.type: Easing.InOutSine } }
    property real shift: root.drift
    property real clockTime: root.cycle
    property real energy: root.envelope
    property real listening: root.listenMix
    property real speaking: root.speakMix
    property vector2d extent: Qt.vector2d(width,height)
    fragmentShader: Qt.resolvedUrl("halo.frag.qsb")
  }
  Item {
    id: orb
    visible: root.ribbon
    width: Math.round(224 * (0.76 + root.orbSize*.12))
    height: Math.round(44 * (0.76 + root.orbSize*.12))
    Image {
      id: artwork
      visible: false
      source: Qt.resolvedUrl("OmariRadio.png")
      mipmap: true
    }
    ShaderEffect {
      anchors.fill: parent
      property var portrait: artwork
      property real clockTime: root.cycle
      property real eye: root.reveal
      property real listening: root.listenMix
      property real speaking: root.speakMix
      property real energy: root.envelope
      property real spread: Math.max(eye,listening,speaking)
      fragmentShader: Qt.resolvedUrl("ribbon.frag.qsb")
    }
    Behavior on x { enabled: !root.dragging && !root.resizing && root.contentRevealed; NumberAnimation { duration: Style.duration(250); easing.type: Easing.OutCubic } }
    Behavior on y { enabled: !root.dragging && !root.resizing && root.contentRevealed; NumberAnimation { duration: Style.duration(250); easing.type: Easing.OutCubic } }

    Connections {
      target: root.voice
      function onWord() { root.kick = 1 }
    }

    MouseArea {
      id: touch
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
      property point grabbed: Qt.point(0, 0)
      property real scrolled: 0

      onPressed: function(mouse) { grabbed = Qt.point(mouse.x, mouse.y) }
      onPositionChanged: function(mouse) {
        if (root.previewing || !(pressedButtons & Qt.LeftButton)) return
        var dx = mouse.x - grabbed.x, dy = mouse.y - grabbed.y
        if (!root.dragging && Math.hypot(dx, dy) < 6) return
        root.dragging = true
        orb.x = Place.within(orb.x + dx, root.room.left, root.room.right)
        orb.y = Place.within(orb.y + dy, root.room.top, root.room.bottom)
        root.overBin = Math.hypot(orb.x+orb.width/2-bin.x-bin.width/2, orb.y+orb.height/2-bin.y-bin.height/2) < 42
      }
      onReleased: function(mouse) {
        if (root.previewing) { root.previewing = false; root.dragging = false; root.settle() }
        else if (root.dragging) root.drop()
        else if (mouse.button === Qt.RightButton) root.voice.tell({ do: "cancel" })
        else root.voice.talk()
      }
      // A trackpad sends many small steps for one notch of a wheel.
      onWheel: function(wheel) {
        var turn = wheel.angleDelta.y
        scrolled = scrolled * turn < 0 ? turn : scrolled + turn
        if (Math.abs(scrolled) < 120) return
        root.resize(root.orbSize + (scrolled > 0 ? 1 : -1))
        scrolled = 0
      }
      onExited: scrolled = 0
      onCanceled: if (root.dragging) { root.overBin = false; root.drop() }
    }
  }

  // Свернуть и закрыть: всегда рядом с лентой, на саму ленту не заходят.
  BorderSurface {
    id: keys
    readonly property bool shown: root.shown && root.contentRevealed && root.ribbon && !root.dragging && !root.previewing
    readonly property bool upright: root.edge === "left" || root.edge === "right"
    readonly property bool fits: orb.x + orb.width + Style.space(6) + width <= root.width - Style.gapsOut
    width: buttons.width + 2 * Style.space(3)
    height: buttons.height + 2 * Style.space(3)
    x: Math.round(upright ? (root.edge === "left" ? orb.x : orb.x + orb.width - width)
      : fits ? orb.x + orb.width + Style.space(6) : orb.x - width - Style.space(6))
    y: Math.round(!upright ? orb.y + (orb.height - height) / 2
      : orb.y - height - Style.space(6) >= root.room.top ? orb.y - height - Style.space(6) : orb.y + orb.height + Style.space(6))
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, 1)
    opacity: shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(150); easing.type: Easing.OutCubic } }
    Row {
      id: buttons
      anchors.centerIn: parent
      spacing: Style.space(2)
      PanelActionButton {
        enabled: root.voice.canTuck
        foreground: Commons.Color.popups.text
        fontFamily: "JetBrainsMono Nerd Font"
        size: Style.space(28) | 1
        iconText: "\u{F0374}"
        tooltipText: root.voice.strings.t("mari.tuck")
        onClicked: root.voice.tuck()
      }
      PanelActionButton {
        foreground: Commons.Color.popups.text
        fontFamily: "JetBrainsMono Nerd Font"
        size: Style.space(28) | 1
        iconText: "\u{F0156}"
        tooltipText: root.voice.strings.t("mari.close")
        onClicked: root.voice.end()
      }
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.Wrap
  }

  BorderSurface {
    id: card
    width: Style.space(320)
    height: column.implicitHeight + contentTopInset + contentBottomInset
    x: root.spotX(width)
    y: root.spotY(height)
    radius: Style.cornerRadius
    padding: Style.spacing.popupPadding
    color: Commons.Color.popups.background
    borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Math.max(1, Style.space(2)))
    opacity: root.cardShown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(root.cardShown ? 180 : 120); easing.type: Easing.OutCubic } }

    HoverHandler { id: cardHover; enabled: root.cardShown }

    Column {
      id: column
      x: card.contentLeftInset
      y: card.contentTopInset
      width: card.width - card.contentLeftInset - card.contentRightInset
      spacing: Style.space(8)

      Label {
        width: parent.width
        visible: (root.near || root.voice.ask !== null)
        elide: Text.ElideRight
        wrapMode: Text.NoWrap
        color: Commons.Color.muted
        text: root.voice.phase === "working" && root.voice.step !== "" ? root.voice.step : root.voice.strings.t("phase." + root.voice.phase)
      }

      Label {
        width: parent.width
        visible: root.near && root.voice.you !== ""
        maximumLineCount: 3
        elide: Text.ElideRight
        color: Commons.Color.muted
        text: "“" + root.voice.you + "”"
      }

      Flickable {
        width: parent.width
        height: Math.min(answer.implicitHeight, Style.space(260))
        visible: root.voice.reply !== ""
        clip: true
        contentHeight: answer.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        onContentHeightChanged: if (root.voice.phase !== "idle") contentY = Math.max(0, contentHeight - height)

        Label { id: answer; width: parent.width; text: root.voice.reply }
      }

      Label {
        width: parent.width
        visible: root.voice.notice !== ""
        maximumLineCount: 6
        elide: Text.ElideRight
        color: Commons.Color.warning
        text: root.voice.notice
      }

      Label {
        width: parent.width
        visible: root.voice.ask !== null
        font.bold: true
        text: root.voice.ask ? root.voice.strings.t("ask").arg(root.voice.stepText(root.voice.ask.verb, root.voice.ask.what)) : ""
      }

      Flickable {
        width: parent.width
        height: Math.min(detail.implicitHeight, Style.space(120))
        visible: root.voice.ask !== null
        clip: true
        contentHeight: detail.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        Label {
          id: detail
          width: parent.width
          wrapMode: Text.WrapAnywhere
          color: Commons.Color.muted
          text: root.voice.ask ? String(root.voice.ask.detail || "") : ""
        }
      }

      Flow {
        width: parent.width
        visible: root.near || root.voice.ask !== null
        spacing: Style.space(8)

        Button {
          visible: root.voice.ask !== null
          bordered: true
          text: root.voice.strings.t("allow")
          onClicked: root.voice.tell({ do: "answer", id: root.voice.ask.id, allow: true })
        }
        Button {
          visible: root.voice.ask !== null
          bordered: true
          text: root.voice.strings.t("deny")
          onClicked: root.voice.tell({ do: "answer", id: root.voice.ask.id, allow: false })
        }
        Button {
          visible: (root.voice.phase !== "idle" || root.voice.speaking) && root.voice.ask === null
          text: root.voice.strings.t(root.voice.phase === "working" || root.voice.phase === "idle" ? "stop" : "cancel")
          onClicked: root.voice.tell({ do: "cancel" })
        }
        Button {
          visible: root.voice.phase === "idle" && root.voice.you !== ""
          text: root.voice.strings.t("new")
          onClicked: root.voice.tell({ do: "new" })
        }
        Button {
          visible: root.voice.ask === null && root.voice.phase !== "listening"
          text: root.voice.strings.t("mari.write")
          onClicked: root.voice.write()
        }
        Button {
          visible: root.voice.canSpeak
          text: root.voice.strings.t(root.voice.muted ? "unmute" : "mute")
          onClicked: root.voice.tell({ do: "mute" })
        }
        Button {
          visible: root.voice.ask === null
          text: root.voice.strings.t("settings")
          onClicked: root.voice.showSettings()
        }
      }
    }
  }

  Chat {
    id: chat
    voice: root.voice
    shown: root.shown && root.contentRevealed && root.chatting && !root.dragging
    tallest: root.height * 0.62
    x: root.spotX(width)
    y: root.spotY(height)
    HoverHandler { id: chatHover; enabled: chat.shown }
  }
}
