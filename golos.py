"""Придуманные голоса Мари: модель Shtorm-PocketTTS-RU говорит голосом образца из golosa/.

Разговор с voice.py тот же, что у speaker.py. Говорит потоком: звук идёт, пока фраза ещё считается.
"""
import array
import json
import os
import queue
import re
import subprocess
import sys
import threading
import warnings

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import speaker

SHTORM = os.path.expanduser("~/.local/share/omamari-shtorm/")
# Номер в настройках. Строка: образец придуманного голоса и во сколько раз его ускорить (модель перенимает темп).
VOICES = [
  ("4-zagadochnaya", 1.25),
  ("2-nasmeshlivaya", 1.1),
  ("3-zvonkaya", 1.2),
  ("1-spokojnaya", 1.25),
  ("5-nezhnaya", 1.2),
  ("6-derzkaya", 1.2),
]
# Слова, которые голос говорит неверно даже с правильным ударением: пишем, как слышится. Слева слово с «плюсом» перед ударной.
HEARD = {"связ+и": "свиз+и"}
VOWELS = "аеёиоуыэюяАЕЁИОУЫЭЮЯ"

WORDS = {
  "omarchy": "омарчи", "omamari": "омари", "claude": "клод", "codex": "кодекс", "folio": "фолио", "helium": "хелиум", "telegram": "телеграм",
  "wi-fi": "вай-фай", "wifi": "вай-фай", "bluetooth": "блютус", "github": "гитхаб", "youtube": "ютуб", "threads": "тредс", "buffer": "баффер",
  "airdrop": "эйрдроп", "apple": "эпл", "iphone": "айфон", "macbook": "макбук", "macos": "мак ос", "linux": "линукс", "windows": "виндоус",
  "hyprland": "хайперлэнд", "radio": "радио", "atlas": "атлас", "discord": "дискорд", "google": "гугл", "chatgpt": "чат джипити", "obsidian": "обсидиан",
  "bitwarden": "битварден", "superwhisper": "супервиспер", "opus": "опус", "sonnet": "соннет", "haiku": "хайку", "steam": "стим", "spotify": "спотифай",
  "update": "апдейт", "ok": "окей", "service": "сервис", "server": "сервер", "x": "икс",
  "gb": "гигабайт", "mb": "мегабайт", "kb": "килобайт", "usb": "ю эс би", "vpn": "ви пи эн", "ssh": "эс эс эйч", "cpu": "си пи ю", "ip": "ай пи",
}
SOUNDS = [("sch", "ш"), ("tch", "ч"), ("igh", "ай"), ("sh", "ш"), ("ch", "ч"), ("th", "т"), ("ph", "ф"), ("ck", "к"), ("oo", "у"), ("ee", "и"), ("ea", "и"),
          ("ou", "ау"), ("ow", "оу"), ("ay", "эй"), ("ai", "эй"), ("qu", "кв")]
LETTERS = dict(zip("abcdefghijklmnopqrstuvwxyz", "а б к д е ф г х и дж к л м н о п к р с т у в в кс и з".split()))
ONES = "ноль один два три четыре пять шесть семь восемь девять десять одиннадцать двенадцать тринадцать четырнадцать пятнадцать шестнадцать семнадцать восемнадцать девятнадцать".split()
TENS = "_ _ двадцать тридцать сорок пятьдесят шестьдесят семьдесят восемьдесят девяносто".split()
HUNDREDS = "_ сто двести триста четыреста пятьсот шестьсот семьсот восемьсот девятьсот".split()


def form(n, one, few, many):
  return many if n % 100 in range(11, 15) else one if n % 10 == 1 else few if n % 10 in (2, 3, 4) else many


def number(n):
  if n == 0:
    return ONES[0]
  out = []
  for size, names in ((10 ** 9, ("миллиард", "миллиарда", "миллиардов")), (10 ** 6, ("миллион", "миллиона", "миллионов")), (1000, ("тысяча", "тысячи", "тысяч"))):
    if n >= size:
      count, n = divmod(n, size)
      said = number(count)
      if size == 1000:
        said = re.sub(r"\bодин$", "одна", re.sub(r"\bдва$", "две", said))
      out += [said, form(count, *names)]
  if n >= 100:
    out.append(HUNDREDS[n // 100])
    n %= 100
  if n >= 20:
    out.append(TENS[n // 10])
    n %= 10
  if n:
    out.append(ONES[n])
  return " ".join(out)


def digits(match):
  text = match.group()
  return " ".join(ONES[int(c)] for c in text) if len(text) > 12 or len(text) > 1 and text[0] == "0" else number(int(text))


def latin(match):
  word = match.group().lower()
  if word in WORDS:
    return WORDS[word]
  if len(word) <= 3 and match.group().isupper():
    return " ".join({"a": "эй", "b": "би", "c": "си", "d": "ди", "e": "и", "f": "эф", "g": "джи", "h": "эйч", "i": "ай", "j": "джей", "k": "кей", "l": "эл", "m": "эм", "n": "эн", "o": "о", "p": "пи", "q": "кью", "r": "ар", "s": "эс", "t": "ти", "u": "ю", "v": "ви", "w": "дабл ю", "x": "икс", "y": "уай", "z": "зет"}[c] for c in word)
  for old, new in SOUNDS:
    word = word.replace(old, new)
  return "".join(LETTERS.get(c, c) for c in word)


def russian(text):
  """Всё, чего модель не произносит, русскими словами: цифры, знаки, латиница."""
  text = re.sub(r"(?<=\d)[ \u00a0\u202f](?=\d{3}(?!\d))", "", text)
  text = re.sub(r"(\d+)\s*%", lambda m: f"{m[1]} {form(int(m[1]), 'процент', 'процента', 'процентов')}", text)
  text = re.sub(r"(\d{1,2}):(\d{2})\b", r"\1 \2", text)
  text = re.sub(r"(\d)[.,](\d)", r"\1 и \2", text)
  text = re.sub(r"(?<=\d)(?=[A-Za-zА-Яа-я])", " ", text)
  text = re.sub(r"(?<![\w])[-−](?=\d)", "минус ", text)
  text = re.sub(r"(?<=\s)\+(?=\d)|^\+(?=\d)", "плюс ", text).replace("+", " плюс ").replace("%", " процентов ")
  text = re.sub(r"\d+", digits, text)
  text = re.sub(r"wi-fi", "вай-фай", text, flags=re.I)
  text = re.sub(r"[A-Za-z]+", latin, text)
  text = re.sub(r"[_/\\@#&*=<>|~^]", " ", text)
  return " ".join(text.split())


def stressed(text):
  """Ударения из «плюс перед гласной» в знак над гласной; в односложных они не нужны."""
  def word(match):
    said = match.group()
    heard = HEARD.get(said.lower())
    if heard:
      said = heard.capitalize() if said[0].isupper() else heard
    if sum(c in VOWELS for c in said) < 2:
      return said.replace("+", "")
    return re.sub(r"\+(.)", "\\1\u0301", said).replace("ё\u0301", "ё").replace("Ё\u0301", "Ё")
  return re.sub(r"[\w+]+", word, text)


class Golos(speaker.Speaker):
  def __init__(self):
    super().__init__(SHTORM)
    self.name = self.engine = self.accented = None
    self.states = {}
    # Куски мелкие: с короткой очередью запас меньше секунды, и речь рябит.
    self.pieces = queue.Queue()

  def load(self):
    import torch
    warnings.filterwarnings("ignore")
    torch.set_num_threads(3)
    self.torch = torch
    def stresses():
      from silero_stress import load_accentor
      self.accented = load_accentor()
    self.stresses = threading.Thread(target=stresses, daemon=True)
    self.stresses.start()
    # Всё грузится сразу, пока ещё слушаем, а не когда уже пора отвечать.
    voice, speed = 0, 1
    try:
      with open(os.path.expanduser("~/.config/omamari/settings.json")) as file:
        saved = json.load(file)
      voice, speed = int(saved.get("voice", 0)), float(saved.get("speed", 1))
    except (OSError, ValueError, TypeError):
      pass
    chosen = self.chosen(voice)
    # Первая фраза у модели медленнее остальных, пусть она пройдёт вхолостую.
    for _ in self.engine_for("shtorm").generate_audio_stream(self.state(chosen, speed), "Да."):
      pass

  def accent(self, text):
    self.stresses.join()
    return self.accented(text) if self.accented else text

  @staticmethod
  def chosen(voice):
    return VOICES[voice if 0 <= voice < len(VOICES) else 0]

  def engine_for(self, name):
    """Одна модель за раз: память дороже."""
    if self.name != name:
      self.engine, self.states = None, {}
      from pocket_tts import TTSModel
      self.engine = TTSModel.load_model(config=SHTORM + "local.yaml", quantize=True)
      self.name = name
    return self.engine

  def state(self, chosen, speed):
    """Слепок голоса с образца, ускоренного до нужного темпа."""
    engine = self.engine_for("shtorm")
    key = chosen[0], round(min(max(chosen[1] * speed, 0.7), 1.6), 2)
    if key not in self.states:
      sample = os.path.join(SHTORM, "golosa", key[0] + ".wav")
      kept = os.path.join(SHTORM, "slepki", f"{key[0]}-{key[1]}-{int(os.path.getsize(sample))}.pt")
      try:
        self.states[key] = self.torch.load(kept, weights_only=True)
        return self.states[key]
      except Exception:
        pass
      ready = f"/run/user/{os.getuid()}/omamari-{os.getpid()}.wav"
      try:
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", sample, "-af", f"rubberband=tempo={key[1]}:pitchq=quality", ready], check=True, timeout=30)
        self.states[key] = engine.get_state_for_audio_prompt(ready)
      except (OSError, subprocess.SubprocessError):
        self.states[key] = engine.get_state_for_audio_prompt(sample)
      finally:
        if os.path.exists(ready):
          os.unlink(ready)
      try:
        os.makedirs(os.path.dirname(kept), exist_ok=True)
        self.torch.save(self.states[key], kept + ".new")
        os.replace(kept + ".new", kept)
      except OSError:
        pass
    return self.states[key]

  def stream(self, text, voice, speed):
    """Куски звука по мере готовности."""
    chosen, said = self.chosen(voice), russian(text)
    if not any(c.isalnum() for c in said):
      return
    engine, state, begun = self.engine_for("shtorm"), self.state(chosen, speed), False
    for chunk in engine.generate_audio_stream(state, stressed(self.accent(said))):
      chunk = chunk.flatten().clamp(-1, 1)
      if not begun:
        # Тишину в начале не ждём.
        loud = (chunk.abs() > speaker.QUIET).nonzero()
        if not len(loud):
          continue
        chunk, begun = chunk[max(0, int(loud[0]) - engine.sample_rate // 25):], True
      yield array.array("f", chunk.contiguous().numpy().tobytes()), engine.sample_rate

  def generate(self):
    self.load()
    while True:
      text, _, voice, speed, generation = self.texts.get()
      if generation != self.generation:
        continue
      try:
        # Куски по полсекунды: первый и есть разбег.
        held, rate = array.array("f"), 0
        for samples, rate in self.stream(text, voice, speed):
          if generation != self.generation:
            break
          held += samples
          if len(held) >= rate * 0.4:
            self.pieces.put((held, rate, generation, False))
            held = array.array("f")
        if held:
          self.pieces.put((held, rate, generation, False))
      except (ValueError, KeyError, IndexError, RuntimeError, OSError, subprocess.SubprocessError) as e:
        # Лучше пропустить кусок, чем замолчать совсем.
        print(f"golos: {type(e).__name__}", file=sys.stderr, flush=True)
      self.pieces.put((array.array("f"), 0, generation, True))

  def play(self):
    """Как у speaker.py, только фраза приходит кусками и кончается пустым."""
    playing = 0
    while True:
      samples, rate, generation, last = self.pieces.get()
      try:
        with self.lock:
          if generation != self.generation:
            continue
          fresh = len(samples) and (not self.player or self.player.poll() is not None or playing != rate)
          old = self.player if fresh else None
          player = self.player
        if old and old.poll() is None:
          # При смене частоты ждём остаток фразы без блокировки stop().
          old.stdin.close()
          old.wait()
        if fresh:
          with self.lock:
            if generation != self.generation:
              continue
            self.player = player = self.start(rate)
            playing = rate
        if fresh:
          player.stdin.write(bytes(4 * (rate * 200 // 1000)))
        for at in range(0, len(samples), max(1, rate // 4)):
          if generation != self.generation:
            break
          player.stdin.write(samples[at:at + rate // 4].tobytes())
          player.stdin.flush()
          self.emit(word=True)
      except OSError:
        pass
      finally:
        if last:
          self.finish(generation)


if __name__ == "__main__":
  Golos().run()
