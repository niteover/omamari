import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Карточка Мари: живой портрет слева, справа переписка или настройки.
BorderSurface {
  id: root
  FontLoader { source: Qt.resolvedUrl("DelaGothicOne-Regular.ttf") }

  required property var voice
  property bool shown: false
  property real tallest: Style.space(480)

  readonly property bool settings: voice.setting && voice.ask === null
  readonly property bool busy: voice.phase === "working" || voice.phase === "asking"
  readonly property bool typing: field.activeFocus
  // Вопрос, который был открыт, когда начали печатать: только на него и может ответить этот текст.
  property var about: null
  property string sent: ""
  readonly property real edge: Math.max(1, Style.space(2))
  readonly property real gap: Style.space(18)

  readonly property color bone: Commons.Color.popups.text
  readonly property color quiet: Qt.alpha(bone, 0.6)

  width: Style.space(620)
  height: Math.round(Math.max(Style.space(212), Math.min(tallest, Style.space(480), bodyHeight + 2 * gap)))
  readonly property real bodyHeight: head.height + Style.space(12) + (settings ? options.implicitHeight : talkHeight)
  readonly property real talkHeight: (log.contentHeight > 0 ? log.contentHeight + Style.space(14) : 0)
    + foot.implicitHeight
  Behavior on height { enabled: root.shown && opacity === 1; NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic } }

  radius: Style.cornerRadius
  color: Commons.Color.popups.background
  borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, edge)
  opacity: shown ? 1 : 0
  visible: shown || opacity > 0
  transform: Translate {
    y: root.shown ? 0 : Style.space(14)
    Behavior on y { NumberAnimation { duration: Style.duration(root.shown ? 220 : 120); easing.type: Easing.OutCubic } }
  }
  Behavior on opacity { NumberAnimation { duration: Style.duration(root.shown ? 160 : 110); easing.type: Easing.OutCubic } }

  focus: true
  Keys.onEscapePressed: voice.close()
  function take() {
    if (settings) root.forceActiveFocus()
    else field.forceActiveFocus()
  }
  onSettingsChanged: if (shown) Qt.callLater(take)
  function send() {
    var text = field.text.trim()
    if (text === "") return
    if (!voice.type(text, about)) return
    sent = text
    field.clear()
    log.stick = true
  }
  onShownChanged: if (shown) { take(); log.stick = true; log.toEnd() }

  Connections {
    target: root.voice
    // Не принято: текст возвращается в строку, следующая отправка уже про нынешний вопрос.
    function onUntyped(text) {
      if (field.text === "") { field.text = text; field.cursorPosition = text.length; root.about = root.voice.ask ? root.voice.ask.id : null }
    }
  }

  // Щелчок по карточке возвращает ей клавиатуру.
  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: { root.voice.grab(); root.take() } }

  component Say: Text {
    textFormat: Text.PlainText
    color: root.bone
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.Wrap
  }
  component Line: TextEdit {
    readOnly: true
    selectByMouse: true
    activeFocusOnPress: true
    textFormat: TextEdit.PlainText
    wrapMode: TextEdit.Wrap
    color: root.bone
    selectionColor: Style.selectionFillFor(root.bone, Commons.Color.accent)
    selectedTextColor: root.bone
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    // Буквы после выделения мышью всё равно идут в строку ввода.
    Keys.onPressed: function(event) {
      if (event.text.length === 1 && event.text >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.MetaModifier | Qt.AltModifier))) {
        field.forceActiveFocus()
        field.insert(field.cursorPosition, event.text)
        event.accepted = true
      }
    }
  }
  component Exchange: Column {
    id: exchange
    property string you: ""
    property string reply: ""
    width: log.width
    spacing: Style.space(8)
    // Новая реплика въезжает снизу.
    property real rise: 1
    NumberAnimation on rise { from: 0; to: 1; duration: Style.duration(200); easing.type: Easing.OutCubic }
    onYouChanged: if (you !== "") arrive.restart()
    NumberAnimation { id: arrive; target: exchange; property: "rise"; from: 0; to: 1; duration: Style.duration(200); easing.type: Easing.OutCubic }

    Rectangle {
      visible: exchange.you !== ""
      anchors.right: parent.right
      width: Math.min(exchange.width * 0.86, Math.ceil(measure.implicitWidth) + 2 * Style.space(12) + 1)
      height: mine.implicitHeight + 2 * Style.space(7)
      radius: Style.cornerRadius
      color: Qt.alpha(root.bone, 0.09)
      opacity: exchange.rise
      transform: Translate { y: (1 - exchange.rise) * Style.space(12) }
      Text { id: measure; visible: false; textFormat: Text.PlainText; text: exchange.you; font: mine.font }
      Line { id: mine; x: Style.space(12); y: Style.space(7); width: parent.width - 2 * x; text: exchange.you }
    }
    Line { visible: exchange.reply !== ""; width: exchange.width * 0.96; text: exchange.reply }
  }

  Lico {
    id: face
    x: root.edge
    y: root.edge
    width: Style.space(176)
    height: root.height - 2 * root.edge
    awake: root.shown
    thinking: root.voice.phase === "working" || root.voice.phase === "transcribing"
    listening: root.voice.phase === "listening"
    level: root.voice.level
    talking: root.voice.streaming || root.voice.speaking
  }

  Item {
    id: pane
    anchors { left: face.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: root.gap }

    Item {
      id: head
      width: parent.width
      height: Style.space(30)

      Text {
        id: name
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.settings ? root.voice.strings.t("mari.settings") : root.voice.strings.t("mari.name")
        color: root.bone
        font.family: "Dela Gothic One"
        font.pixelSize: Math.round(Style.font.body * 1.45)
      }
      Say {
        anchors { left: name.right; leftMargin: Style.space(12); right: keys.left; rightMargin: Style.space(8); baseline: name.baseline }
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
        color: root.quiet
        text: root.settings || root.voice.phase === "idle" || root.voice.ask !== null ? ""
          : root.voice.phase === "working" && root.voice.step !== "" ? root.voice.step : root.voice.strings.t("phase." + root.voice.phase)
      }
      Row {
        id: keys
        anchors { right: parent.right; rightMargin: -Style.space(6); verticalCenter: parent.verticalCenter }
        spacing: Style.space(2)
        PanelActionButton {
          visible: !root.settings && root.voice.phase === "idle" && root.voice.you !== ""
          fontFamily: "JetBrainsMono Nerd Font"
          size: Style.space(30) | 1
          iconText: "\u{F090C}"
          tooltipText: root.voice.strings.t("mari.new")
          onClicked: root.voice.tell({ do: "new" })
        }
        PanelActionButton {
          visible: !root.settings && root.voice.ask === null
          fontFamily: "JetBrainsMono Nerd Font"
          size: Style.space(30) | 1
          iconText: root.voice.phase === "listening" ? "\u{F04DB}" : "\u{F036C}"
          tooltipText: root.voice.phase === "listening" ? root.voice.strings.t("mari.finish") : root.voice.strings.t("mari.speak")
          onClicked: root.voice.talk()
        }
        PanelActionButton {
          visible: root.voice.ask === null
          fontFamily: "JetBrainsMono Nerd Font"
          size: Style.space(30) | 1
          iconText: root.settings ? "\u{F004D}" : "\u{F0493}"
          tooltipText: root.settings ? root.voice.strings.t("mari.back") : root.voice.strings.t("mari.toSettings")
          onClicked: {
            if (!root.settings) root.voice.showSettings()
            else if (root.voice.chatting) root.voice.setting = false
            else root.voice.write()
          }
        }
        PanelActionButton {
          visible: !root.settings
          enabled: root.voice.canTuck
          fontFamily: "JetBrainsMono Nerd Font"
          size: Style.space(30) | 1
          iconText: "\u{F0374}"
          tooltipText: root.voice.strings.t("mari.tuck")
          onClicked: root.voice.tuck()
        }
        PanelActionButton {
          fontFamily: "JetBrainsMono Nerd Font"
          size: Style.space(30) | 1
          iconText: "\u{F0156}"
          tooltipText: root.voice.strings.t("mari.close")
          // Из настроек уходят, не бросая начатого дела.
          onClicked: root.settings ? root.voice.close() : root.voice.end()
        }
      }
    }

    // Настройки
    Flickable {
      visible: root.settings
      anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; topMargin: Style.space(12) }
      contentHeight: options.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      SettingsView { id: options; width: parent.width; visible: root.settings; voice: root.voice }
    }

    // Переписка
    Flickable {
      id: log
      // Держится за конец, пока сам не отмотал выше.
      property bool stick: true
      visible: !root.settings
      anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: foot.top; topMargin: Style.space(12); bottomMargin: Style.space(14) }
      contentHeight: talk.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      function toEnd() { if (stick) contentY = Math.max(0, contentHeight - height) }
      onContentHeightChanged: toEnd()
      onHeightChanged: toEnd()
      onMovementEnded: stick = contentY >= contentHeight - height - 4

      Column {
        id: talk
        width: parent.width
        spacing: Style.space(16)
        Repeater {
          model: root.voice.past
          Exchange { required property var modelData; you: modelData.you; reply: modelData.reply }
        }
        Exchange {
          visible: you !== "" || reply !== ""
          you: root.voice.you
          reply: root.voice.reply
        }
      }
    }

    Column {
      id: foot
      visible: !root.settings
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
      spacing: Style.space(10)

      Say {
        width: parent.width
        visible: root.voice.notice !== ""
        maximumLineCount: 6
        elide: Text.ElideRight
        color: Commons.Color.warning
        text: root.voice.notice
      }
      Say {
        width: parent.width
        visible: root.voice.ask !== null
        font.bold: true
        text: root.voice.ask ? root.voice.strings.t("ask").arg(root.voice.stepText(root.voice.ask.verb, root.voice.ask.what)) : ""
      }
      Flickable {
        width: parent.width
        height: Math.min(detail.implicitHeight, Style.space(110))
        visible: root.voice.ask !== null && detail.text !== ""
        clip: true
        contentHeight: detail.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        Say {
          id: detail
          width: parent.width
          wrapMode: Text.WrapAnywhere
          color: root.quiet
          text: root.voice.ask ? String(root.voice.ask.detail || "") : ""
        }
      }
      Row {
        visible: root.voice.ask !== null
        spacing: Style.space(8)
        PultTab {
          selected: true
          text: root.voice.strings.t("allow")
          onClicked: root.voice.tell({ do: "answer", id: root.voice.ask.id, allow: true })
        }
        PultTab {
          background: Qt.alpha(root.bone, 0.12)
          text: root.voice.strings.t("deny")
          onClicked: root.voice.tell({ do: "answer", id: root.voice.ask.id, allow: false })
        }
      }

      BorderSurface {
        id: box
        width: parent.width
        height: Math.max(Style.space(42), frame.height)
        radius: Style.cornerRadius
        color: Qt.alpha(root.bone, 0.07)
        borderSpec: Border.controlSpec("normal", "transparent", "transparent")

        Flickable {
          id: frame
          anchors { left: parent.left; right: go.left; verticalCenter: parent.verticalCenter }
          height: Math.min(field.implicitHeight, Style.space(120))
          contentHeight: field.implicitHeight
          clip: true
          boundsBehavior: Flickable.StopAtBounds

          Controls.TextArea.flickable: Controls.TextArea {
            id: field
            focus: true
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.Wrap
            selectByMouse: true
            placeholderText: root.voice.ask ? root.voice.strings.t("mari.askHint") : root.voice.strings.t("mari.message")
            placeholderTextColor: Qt.alpha(root.bone, 0.45)
            color: root.bone
            selectionColor: Style.selectionFillFor(root.bone, Commons.Color.accent)
            selectedTextColor: root.bone
            font.family: Style.font.family
            font.pixelSize: Style.font.body
            leftPadding: Style.space(14)
            rightPadding: Style.space(6)
            topPadding: Style.space(11)
            bottomPadding: Style.space(11)
            background: null

            property bool started: false
            onTextChanged: {
              if (!started && text !== "") root.about = root.voice.ask ? root.voice.ask.id : null
              started = text !== ""
            }
            Keys.onPressed: function(event) {
              if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier)) {
                root.send()
                event.accepted = true
              } else if (event.key === Qt.Key_Up && text === "" && root.sent !== "") {
                text = root.sent
                cursorPosition = text.length
                event.accepted = true
              }
            }
          }
        }

        // Отправить, а пока Мари работает и строка пуста, остановить.
        Rectangle {
          id: go
          readonly property bool stops: field.text.trim() === "" && (root.voice.phase === "working" || root.voice.speaking)
          readonly property bool ready: field.text.trim() !== "" || stops
          anchors { right: parent.right; bottom: parent.bottom; margins: Style.space(6) }
          width: Style.space(30)
          height: width
          radius: Style.space(10)
          color: !ready ? "transparent" : stops ? Qt.alpha(root.bone, 0.14) : Commons.Color.accent
          scale: press.pressed ? 0.92 : 1
          Behavior on color { ColorAnimation { duration: Style.duration(120) } }
          Behavior on scale { NumberAnimation { duration: Style.duration(90); easing.type: Easing.OutCubic } }
          Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: go.stops ? "\u{F04DB}" : "\u{F005D}"
            color: go.ready ? (go.stops ? root.bone : "white") : Qt.alpha(root.bone, 0.3)
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: Style.font.icon
          }
          MouseArea {
            id: press
            anchors.fill: parent
            enabled: go.ready
            cursorShape: go.ready ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: { if (go.stops) root.voice.tell({ do: "cancel" }); else root.send(); root.take() }
          }
        }
      }
    }
  }
}
