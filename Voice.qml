pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

Item {
  id: root

  readonly property string directory: decodeURIComponent(String(Qt.resolvedUrl(".")).replace(/^file:\/\//, ""))

  property bool opened: false
  property bool reading: false
  property bool hovered: false
  property color listenColor: Commons.Color.accent
  signal word()
  property string phase: "idle"
  property real level: 0
  property string you: ""
  property string reply: ""
  property string step: ""
  property string notice: ""
  property var asks: []
  property bool streaming: false
  property bool holding: false
  property bool speaking: false
  property bool canSpeak: false
  property bool muted: false
  property var settings: ({})
  property bool setting: false
  property bool recording: false
  property var waiting: []
  property bool locked: false
  // One on each screen's bar.
  property int widgets: 0

  readonly property var ask: asks.length > 0 ? asks[0] : null
  readonly property string orbMode: (phase === "working" || phase === "idle") && (streaming || speaking) ? "speaking" : phase === "transcribing" ? "working" : phase

  function open() { opened = true }
  function end() {
    tell({ do: "end" })
    opened = false
  }
  function close() {
    if (phase === "listening") tell({ do: "cancel" })
    if (speaking) tell({ do: "hush" })
    opened = false
  }
  onOpenedChanged: if (!opened) { reading = false; setting = false; chatting = false; grabbing = false }
  onNoticeChanged: if (notice !== "") reading = true

  function showSettings() {
    if (phase === "listening" || phase === "transcribing") tell({ do: "unlisten" })
    tell({ do: "settings" })
    open()
    setting = true
    grabbing = true
  }

  function talk() { press(); release() }
  function toggle() { opened ? close() : talk() }

  // Behind a locked screen nothing is recorded or read aloud.
  onLockedChanged: {
    if (locked) { holding = false; heldLong.stop() }
    if (backend.ready) tell({ do: "lock", locked: locked })
  }

  // Turned off, the plugin must not go on listening or working. Without a screen there is no bar either, and work goes on.
  readonly property bool off: widgets === 0 && Quickshell.screens.some(function(s) { return s.name !== "" && s.name !== "FALLBACK" })
  Timer {
    interval: 5000
    running: root.off
    onTriggered: {
      root.opened = false
      root.holding = false
      root.waiting = []
      // What is said from now on waits for a new one instead of going to this one as it ends.
      backend.ready = false
      backend.running = false
    }
  }

  function tell(command) {
    if (backend.ready) {
      backend.write(JSON.stringify(command) + "\n")
      return
    }
    if (waiting.length < 50) waiting = waiting.concat([command])
    backend.running = true
  }

  function press() {
    if (locked) return
    notice = ""
    open()
    tell({ do: "press" })
  }
  function hold() {
    if (locked) return
    notice = ""
    holding = true
    tell({ do: "press", modifier: true })
    if (!opened) heldLong.restart()
  }
  function release() {
    holding = false
    heldLong.stop()
    tell({ do: "release" })
  }
  function say(text) {
    open()
    tell({ do: "say", text: text })
  }

  // Переписка текстом: карточка со строкой ввода. past: прежние реплики этого разговора.
  property bool chatting: false
  property bool grabbing: false
  readonly property bool writing: chatting && grabbing
  property var past: []
  function write() {
    if (locked) return
    if (writing && !setting) { close(); return }
    if (phase === "listening" || phase === "transcribing") tell({ do: "unlisten" })
    notice = ""
    setting = false
    chatting = true
    grabbing = true
    open()
  }
  // Печатал сам хозяин, поэтому текст может ответить и на открытый вопрос.
  // Клавиатура у карточки, пока не щёлкнут мимо: фокус ходит за мышью, и буквы улетали бы в чужое окно.
  function grab() { if (chatting || setting) grabbing = true }
  function letGo() { if (setting) close(); else grabbing = false }
  signal untyped(string text)
  function type(text, about) {
    if (locked) return false
    if (text.length > 20000) { notice = strings.t("mari.long"); return false }
    notice = ""
    tell({ do: "type", text: text, about: about })
    return true
  }

  property bool voiced: false
  function remark(text) {
    if (locked || phase !== "idle") return
    tell({ do: "remark", text: text })
  }

  function stepKey(verb) {
    var known = ["run", "read", "write", "edit", "delete", "search", "web", "subtask"]
    return "step." + (known.indexOf(verb) >= 0 ? verb : "tool")
  }
  function stepText(verb, what) { return strings.t(stepKey(verb)).arg(what) }
  // Read aloud in the languages the voice doesn't speak.
  function english(key) { return String(strings.englishStrings[key] || "") }

  function take(line) {
    var e
    try { e = JSON.parse(line) } catch (error) { return }
    switch (e.event) {
    case "state":
      phase = String(e.state)
      if (phase === "listening" && !holding) open()
      if (phase !== "listening") level = 0
      break
    case "level": level = Number(e.level) || 0; break
    case "you":
      reading = false
      if (you !== "") past = past.concat([{ you: you, reply: reply }]).slice(-30)
      you = String(e.text)
      voiced = false
      reply = ""
      step = ""
      notice = ""
      break
    case "paragraph": if (reply !== "") reply += "\n\n"; break
    case "text":
      if (reply.length < 100000) reply += String(e.text)
      if (settings.text !== "unspoken" || e.aloud !== true) reading = true
      streaming = true
      quiet.restart()
      if (!speaking) word()
      break
    case "step":
      step = stepText(String(e.verb), String(e.what))
      streaming = false
      break
    case "ask":
      asks = asks.concat([e])
      tell({ do: "speak", text: strings.t("ask").arg(stepText(String(e.verb), String(e.what))),
             english: english("ask").arg(english(stepKey(String(e.verb))).arg(String(e.what))), lang: Commons.I18n.language })
      open()
      break
    case "unask": asks = asks.filter(function(a) { return a.id !== e.id }); break
    case "done":
      asks = []
      step = ""
      if (e.error) notice = strings.t("error.agent").arg(String(e.error))
      open()
      break
    case "speaking": speaking = true; voiced = true; break
    case "word": word(); break
    case "quiet": speaking = false; streaming = false; break
    case "settings":
      settings = e
      canSpeak = e.installed === true
      muted = e.muted === true
      break
    case "untyped":
      untyped(String(e.text))
      notice = e.why === "gone" ? strings.t("mari.gone")
        : e.why === "late" ? strings.t("mari.late")
        : strings.t("mari.unclear")
      break
    case "unheard": notice = strings.t("unheard"); break
    case "terminal": notice = strings.t("terminal").arg(String(e.agent)); break
    case "forgotten":
      asks = []
      step = ""
      if (e.idle === true) { if (!grabbing && !setting) opened = false }
      else { you = ""; reply = ""; past = [] }
      break
    case "error":
      notice = strings.t("error." + String(e.what)).arg(String(e.detail))
      open()
      break
    }
  }

  readonly property alias strings: strings
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  // Removed and added again, or updated, the plugin has new files that the old watchers don't see.
  onWidgetsChanged: if (widgets === 1) {
    strings.directory = ""
    strings.directory = Qt.resolvedUrl("i18n")
  }

  // A modifier is also pressed for shortcuts, which shouldn't flash the bubble.
  Timer { id: heldLong; interval: 250; onTriggered: root.open() }

  Timer { id: quiet; interval: 900; onTriggered: root.streaming = false }

  // Hide only the overlay. Keep the conversation available for a follow-up.
  Timer {
    id: dismiss
    interval: root.chatting ? Math.min(60000, 8000 + 50 * root.reply.length) : root.notice !== "" ? 4000 :
      root.reading && !root.voiced ? Math.min(4000, 1600 + 24 * root.reply.length) : 700
    running: root.opened && root.phase === "idle" && !root.speaking &&
      !root.writing && !root.grabbing && !root.holding && !root.recording && !root.hovered && !root.setting &&
      root.ask === null && !bubble.dragging && !bubble.orbArea.containsMouse
    onTriggered: root.opened = false
  }

  Process {
    id: backend
    property bool ready: false
    command: ["python3", "-B", root.directory + "voice.py"]
    stdinEnabled: true
    stdout: SplitParser { onRead: function(line) { root.take(line) } }
    stderr: SplitParser { onRead: function(line) { console.warn("voice:", line) } }
    onStarted: {
      ready = true
      if (root.locked) root.tell({ do: "lock", locked: true })
      root.tell({ do: "language", lang: Commons.I18n.language })
      var commands = root.waiting
      root.waiting = []
      for (var i = 0; i < commands.length; i++) root.tell(commands[i])
    }
    onExited: function(code) {
      ready = false
      root.speaking = false
      root.asks = []
      root.phase = "idle"
      if (code !== 0) root.notice = strings.t("error.backend")
      if (root.waiting.length > 0) Qt.callLater(function() { backend.running = true })
    }
  }

  FileView {
    id: palette
    path: Commons.Color.currentThemePath + "/colors.toml"
    onLoaded: {
      var found = /^\s*green\s*=\s*["']?(#[0-9a-fA-F]{6})\b/m.exec(text())
      root.listenColor = found ? found[1] : Commons.Color.accent
    }
  }
  Connections {
    target: Commons.Color
    function onAccentChanged() { palette.reload() }
    function onBackgroundChanged() { palette.reload() }
  }

  Connections {
    target: Commons.I18n
    function onLanguageChanged() { if (backend.ready) root.tell({ do: "language", lang: Commons.I18n.language }) }
  }

  Bubble { id: bubble; voice: root }
  readonly property alias bubble: bubble

  // Every three minutes: is there anything worth saying.
  Process { id: watch; command: ["timeout", "60", root.directory + "bin/omamari", "watch"] }
  Timer { interval: 180000; repeat: true; running: root.widgets > 0; onTriggered: if (!watch.running) watch.running = true }

  IpcHandler {
    target: "omamari"
    enabled: root.widgets > 0
    function press(): void { root.press() }
    function hold(): void { root.hold() }
    function release(): void { root.release() }
    function toggle(): void { root.toggle() }
    function show(): void { root.opened ? root.close() : root.open() }
    function end(): void { root.end() }
    function cancel(): void { root.tell({ do: "cancel" }) }
    function write(): void { root.write() }
    function typing(): bool { return bubble.typing }
    function say(text: string): void { root.say(text) }
    function remark(text: string): void { root.remark(text) }
    function fresh(): void { root.tell({ do: "new" }) }
    function settings(): void { root.showSettings() }
    function mute(): void { root.tell({ do: "mute" }) }
    function preview(): void { bubble.preview() }
    function status(): string { return root.phase }
  }
}
