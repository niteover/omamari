# Omari

[Русский](README.ru.md)

An assistant for computers running [Omarchy](https://omarchy.org). Say or type what you need in plain words: open an app, find a file, see what's filling the disk. She does it and answers. Mari for short.

Built on [Omaracle](https://github.com/SimonSchubert/omaracle) by Simon Schubert, which provides the voice call and the link to Claude. This adds text chat, a character, memory, morning and night routines, and a new look.

<img src="assets/en/chat.webp" width="760" alt="Chatting with Mari about disk space">

## What she does

### Text chat

Super + Alt + D opens a card. You type, she answers and shows what she's busy with. You can carry on by voice, it's the same conversation.

### Voice

Hold Super + D and speak. She looks up from the bottom of the screen, listens and answers aloud.

<img src="assets/voice.webp" width="760" alt="A voice call: her eyes, the sound wave, the answer">

### Asks first

When something looks risky she shows exactly what she's about to do and waits for your yes. In settings you can have her ask before every change.

<img src="assets/en/ask.webp" width="620" alt="Mari asking permission to delete archives">

### Remembers

"Remember that I take my tea without sugar." "What do you remember?" "Forget the tea." It's all in a plain file, `~/.config/omaracle/memory.md`, which you can open and edit.

### Morning and night

Say good night and she warms the screen, silences notifications and pauses the music. Say good morning and she brings back the screen and notifications, then tells you the weather and your reminders.

### Speaks up on her own

She warns you when the battery is low, the disk is filling up, or a Claude chat has been waiting a long time. No more than three times a day and not at night, except for the battery, which she mentions at any hour. She knows about chats if you have [Omapult](https://github.com/niteover/omapult) with its hooks set up.

### Settings

Voice, speed, when to read aloud, and whether she speaks up on her own.

<img src="assets/en/settings.webp" width="620" alt="Omari's settings">

## What you need

- Omarchy 4, tested on 4.6
- Claude Code, signed in: it does her thinking
- a dictation app chosen in Omarchy, such as Superwhisper or Voxtype: it turns speech into text. Text chat works without it

## Install

```sh
omarchy plugin add https://github.com/SimonSchubert/omaracle.git --enable
git clone https://github.com/niteover/omarchy-omari
cd omarchy-omari
./install.sh
omarchy restart shell
```

Add the keys to `~/.config/hypr/bindings.lua`:

```lua
hl.unbind("SUPER + D")
o.bind_hold("SUPER + D", "Omari voice", "omarchy-shell omaracle press", nil, "omarchy-shell omaracle release")
o.bind("SUPER + ALT + D", "Omari text", "omarchy-shell omaracle write")
```

To check: press Super + Alt + D and type "hi".

The installer changes Omaracle's files and adds the `omari` command and the timer that lets her speak up on her own. The conversation starts over after it.

Omari works with one version of Omaracle, `62d70ca`, and the installer switches to it. Anything newer in Omaracle is lost while Omari is installed.

## Languages

She answers in the language you use. Her windows are translated into English, Russian, German, Spanish, French, Portuguese, Chinese and Japanese. Any other language gets English.

## Answering aloud

Install Omaracle's voice, 190 MB. It doesn't speak Chinese yet, but knows the other languages listed above.

```sh
~/.config/omarchy/plugins/io.github.simonschubert.omaracle/setup-speech.sh
```

Russian has six more invented voices, about 1.5 GB. They're used when Omarchy is set to Russian, and installing them takes `uv` and `ffmpeg`. You can listen to them first in the `golosa` folder. They were made by a program and belong to no real person.

```sh
./voices.sh
./install.sh
```

Once downloaded, speech works offline. Omari herself doesn't: Claude does her thinking.

## Character

It's described in `~/.config/omaracle/persona.md`. Rewrite it as you like, the installer leaves your file alone.

## What leaves your computer

Claude receives your words, her memory notes and whatever she reads to answer, as in Claude Code. Dictation works the way your app is set up. For the weather, the city name goes to wttr.in. Speech is made on your computer.

## If something is wrong

- **Super + D does nothing.** Check the keys in `bindings.lua` and run `omarchy restart shell`.
- **She can't hear you.** A dictation app has to be chosen in Omarchy: Setup, Defaults, Dictation.
- **She only answers in text.** No voice is installed, see above, or reading aloud is off in settings.
- **The old look came back after updating Omaracle.** Run `./install.sh` again.
- **Anything else.** Open an [issue](https://github.com/niteover/omarchy-omari/issues) with your Omarchy version and a screenshot.

## Update

```sh
cd omarchy-omari
git pull && ./install.sh
omarchy restart shell
```

## Uninstall

```sh
systemctl --user disable --now omari-watch.timer
omarchy plugin remove io.github.simonschubert.omaracle
rm ~/.local/bin/omari ~/.config/systemd/user/omari-watch.service ~/.config/systemd/user/omari-watch.timer
```

Her memory and character stay in `~/.config/omaracle`, the voices in `~/.local/share/omari-shtorm` and her notes to herself in `~/.local/state/omari`. Remove those and the keys in `bindings.lua` yourself. For plain Omaracle, install it again with the first command above.

## Goes well with

- [Omapult theme](https://github.com/niteover/omarchy-omapult-theme): the same colors across the system
- [Omapult](https://github.com/niteover/omapult): clock, apps and limits on one key
- [Omabrow](https://github.com/niteover/omabrow): a live camera notch for MacBooks

## Licenses

MIT, same as Omaracle. Russian voices: the [Shtorm-PocketTTS-RU](https://huggingface.co/ArtShtorm/Shtorm-PocketTTS-RU) model, CC BY 4.0, downloaded separately. [Dela Gothic One](https://fonts.google.com/specimen/Dela+Gothic+One): SIL OFL 1.1. Mari's portrait was generated with ChatGPT.
