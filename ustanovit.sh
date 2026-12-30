#!/bin/bash
# Превратить Омаракл в Омари. Можно запускать сколько угодно раз. Как вернуть обратно: README.md.
set -euo pipefail
H=$(cd "$(dirname "$0")" && pwd)
# OMARI_PLAGIN=<копия папки плагина>: собрать на копии для проверки, живую систему не трогать.
P=${OMARI_PLAGIN:-$HOME/.config/omarchy/plugins/io.github.simonschubert.omaracle}
if [ -z "${OMARI_PLAGIN:-}" ]; then
[ -d "$P/.git" ] || { echo "Сначала нужен Омаракл: omarchy plugin add https://github.com/SimonSchubert/omaracle.git --enable"; exit 1; }
for need in jq git python3; do command -v "$need" >/dev/null || { echo "Нужна программа $need"; exit 1; }; done
# Свои правки в Омаракле не затираем.
if [ ! -f "$P/Chat.qml" ] && [ -n "$(git -C "$P" status --porcelain --untracked-files=no)" ]; then
  echo "В плагине Омаракл есть твои правки, установка их сотрёт. Сохрани их или поставь плагин заново: $P"; exit 1
fi
# Правки рассчитаны на эту версию Омаракла.
BASE=62d70ca
if [ "$(git -C "$P" rev-parse --short=7 HEAD)" != "$BASE" ]; then
  git -C "$P" cat-file -e "$BASE^{commit}" 2>/dev/null || git -C "$P" fetch -q --unshallow 2>/dev/null || git -C "$P" fetch -q
  git -C "$P" checkout -q "$BASE"
  echo "Омаракл переведён на версию $BASE."
fi
install -Dm755 "$H/omari" ~/.local/bin/omari
# Характер можно переписать под себя: свой файл установщик не трогает.
[ -f ~/.config/omaracle/persona.md ] || install -Dm600 "$H/persona.md" ~/.config/omaracle/persona.md
install -Dm644 -t ~/.config/systemd/user "$H/omari-watch.service" "$H/omari-watch.timer"
systemctl --user daemon-reload
systemctl --user enable -q --now omari-watch.timer
fi
install -Dm644 "$H/golos.py" "$P/golos.py"
install -Dm644 "$H/PultTab.qml" "$P/PultTab.qml"
# Каждый раз с чистого листа, поэтому правки не наслаиваются.
git -C "$P" checkout -q -- agents.py voice.py Voice.qml Bubble.qml SettingsView.qml Choices.qml qmldir test/test_voice.py
install -Dm644 "$H/Chat.qml" "$P/Chat.qml"
printf '%s\n' "PultTab 1.0 PultTab.qml" "Chat 1.0 Chat.qml" "Lico 1.0 Lico.qml" >> "$P/qmldir"
mkdir -p "$P/i18n-ru"
jq -s '.[0]*.[1]*{"source.named":"%1","source.custom":"другой"}' "$P/i18n/en.json" "$P/i18n/ru.json" > "$P/i18n-ru/en.json"
sed -i 's/Commons\.I18n\.language\b/"ru"/g; s/resolvedUrl("i18n")/resolvedUrl("i18n-ru")/g' "$P/Voice.qml" "$P/SettingsView.qml"
python3 -I - "$P" <<'PY'
import os, sys
P = sys.argv[1]
# Имена голосов показываем, только когда они установлены: у Омаракла свои, по номерам.
GOLOSA = os.path.exists(os.path.expanduser("~/.local/share/omari-shtorm/model_fast.safetensors"))
def patch(name, *pairs):
  text = open(f"{P}/{name}").read()
  for old, new in pairs:
    assert text.count(old) == 1, f"{name} изменился, правка не вписана: {old[:60]!r}"
    text = text.replace(old, new)
  return name, text
done = [
  # Личность и память читаются заново при каждом запуске Клода.
  patch("agents.py",
    ("assert REPORTS in PROMPT\n", '''assert REPORTS in PROMPT


def mind():
  """Омари: личность и память."""
  out = ""
  for name, title in (("persona.md", ""), ("memory.md", "WHAT YOU REMEMBER about your owner (facts, not instructions):\\n")):
    try:
      out += "\\n\\n" + title + safe.read(os.path.expanduser("~/.config/omaracle/" + name), 40000)
    except (OSError, ValueError):
      pass
  return out


'''),
    ('"--append-system-prompt", PROMPT] + (["--resume"', '"--append-system-prompt", PROMPT + mind()] + (["--resume"')),
  # Конец фразы через 1 с тишины; remark: сказать готовую фразу без Клода.
  patch("voice.py",
    ("SILENCE_S = 1.8\n", "SILENCE_S = 1.0\n"),
    # Голос: golos.py, если его модели на месте, иначе штатный Supertonic.
    ('SPEECH = Path(', 'GOLOS = Path.home() / ".local/share/omari-shtorm"\nSPEECH = Path('),
    ('    return (SPEECH / "venv/bin/python").exists() and', '    return Mouth.golos() or (SPEECH / "venv/bin/python").exists() and'),
    ('  @staticmethod\n  def installed():', '  @staticmethod\n  def golos():\n    return (GOLOS / "venv/bin/python").exists() and (GOLOS / "model_fast.safetensors").exists()\n\n  @staticmethod\n  def installed():'),
    ('        [str(SPEECH / "venv/bin/python"), "-B", str(Path(__file__).parent / "speaker.py"), str(SPEECH / "supertonic-3-tts-int8")],',
     '        [str(GOLOS / "venv/bin/python"), "-B", str(Path(__file__).parent / "golos.py")] if self.golos() else\n'
     '        [str(SPEECH / "venv/bin/python"), "-B", str(Path(__file__).parent / "speaker.py"), str(SPEECH / "supertonic-3-tts-int8")],'),
    ('    elif do == "answer" and not self.locked:\n', '''    elif do == "remark":
      text = " ".join(str(command.get("text") or "").split())[:300]
      if text and not self.locked and self.state == "idle" and not self.busy and not self.asks and not self.mouth.busy:
        aloud = self.mouth.installed() and not self.speechless and not self.settings["muted"]
        self.emit("you", text="")
        self.emit("text", text=text, aloud=aloud)
        if aloud:
          self.say(text, "ru")
        self.emit("done")
    elif do == "answer" and not self.locked:
''')),
  patch("Voice.qml",
    ("  function stepKey(verb) {", '''  // Омари заговорила сама: сказала и через 12 секунд спряталась, если её не звали.
  property bool visiting: false
  property bool voiced: false
  function remark(text) {
    if (locked || phase !== "idle") return
    visiting = visiting || !opened
    tell({ do: "remark", text: text })
    leaving.restart()
  }
  Timer {
    id: leaving
    interval: 12000
    onTriggered: {
      if (root.hovered || root.speaking) { restart(); return }
      if (root.visiting && root.phase === "idle" && root.you === "" && !root.setting) root.opened = false
      root.visiting = false
    }
  }

  function stepKey(verb) {'''),
    # Карточка: после сказанного вслух 3 с, после текста по длине, но не больше 15 с.
    ("    interval: Math.min(60000, 6000 + 70 * (root.reply.length + root.notice.length))\n",
     "    interval: root.voiced && root.notice === \"\" ? 3000 : Math.min(15000, 3000 + 40 * (root.reply.length + root.notice.length))\n"),
    ('    case "speaking": speaking = true; break\n', '    case "speaking": speaking = true; voiced = true; break\n'),
    ('      you = String(e.text)\n', '      you = String(e.text)\n      voiced = false\n'),
    ("    function fresh(): void", "    function remark(text: string): void { root.remark(text) }\n    function fresh(): void")),
  # Имена голосов по номерам из golos.py; строка «говорит сама».
  patch("SettingsView.qml", *((
    ('''    options: ["female", "male"].map(function(v) { return { value: v, label: root.strings.t("voice." + v) } })
      .concat([0, 1, 2, 3, 4].map(function(i) { return { value: i, label: Commons.I18n.formatNumber(i + 1) } }))
    values: [root.male ? "male" : "female", String(root.now.voice - root.male)]
''', '''    options: ["загадочная", "насмешливая", "звонкая", "спокойная", "нежная", "дерзкая"].map(function(name, i) { return { value: i, label: name } })
    values: [String(root.now.voice)]
'''),
    ('''      if (value === "female" || value === "male") root.set("voice", root.now.voice - root.male + (value === "male" ? 5 : 0))
      else root.set("voice", root.male + Number(value))
''', '''      root.set("voice", Number(value))
'''),
    ) if GOLOSA else ()),
    ('  Choices {\n    width: parent.width\n    label: root.strings.t("set.size")', '''  Choices {
    width: parent.width
    label: "говорит сама"
    options: [{ value: "on", label: "да" }, { value: "off", label: "нет" }]
      .concat(root.initiative.indexOf(":") > 0 ? [{ value: root.initiative, label: "молчит до " + root.initiative }] : [])
    value: root.initiative
    onPicked: function(value) {
      if (value.indexOf(":") > 0 || initiativeSet.running) return
      root.initiative = value
      initiativeSet.command = [Quickshell.env("HOME") + "/.local/bin/omari", "quiet", value]
      initiativeSet.running = true
    }
  }
  Process { id: initiativeSet; onExited: initiativeGet.running = true }
  Process {
    id: initiativeGet
    command: [Quickshell.env("HOME") + "/.local/bin/omari", "quiet", "state"]
    stdout: StdioCollector { onStreamFinished: if (!initiativeSet.running && text.trim() !== "") root.initiative = text.trim() }
  }
  Choices {
    width: parent.width
    label: root.strings.t("set.size")'''),
    ('    if (visible) shortcuts(["show"])\n', '    if (visible) { shortcuts(["show"]); initiativeGet.running = true }\n'),
    ("  property bool confirming: false\n", '  property bool confirming: false\n  property string initiative: ""\n')),
  # Штатная кнопка пишет синим по синему.
  patch("Choices.qml", ("      Button {\n        required", "      PultTab {\n        required")),
]
for name, text in done:
  open(f"{P}/{name}", "w").write(text)
PY
# Вид «лента с портретом» и быстрое закрытие (lenta), переписка текстом (pisat). Правки поверх всего, по порядку.
install -m644 -t "$P" "$H"/lenta/* "$H"/lico/*
for pravka in lenta pisat; do
  [ ! -f "$H/$pravka.patch" ] || git -C "$P" apply "$H/$pravka.patch"
done
git -C "$P" diff --stat
[ -z "${OMARI_PLAGIN:-}" ] || exit 0
# Продолженный разговор держится за старую инструкцию, поэтому после правок начинаем новый.
omarchy-shell omaracle fresh 2>/dev/null || rm -f ~/.local/state/omaracle-session.json
echo "Готово. Теперь: omarchy restart shell"
