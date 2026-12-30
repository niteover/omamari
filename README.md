# Omamari

[Русский](README.ru.md)

An assistant for computers running [Omarchy](https://omarchy.org). Say or type what you need in plain words: open an app, find a file, see what's filling the disk. She does it and answers. Her name is Mari.

A fork of [Omaracle](https://github.com/SimonSchubert/omaracle) by Simon Schubert, who made the voice call and the link to Claude. This one adds text chat, a character, memory, morning and night routines, and a new look.

<img src="assets/en/chat.webp" width="760" alt="Chatting with Mari about disk space">

## What she does

### Text chat

Super + Alt + D opens a card. You type, she answers and shows what she's busy with. You can carry on by voice, it's the same conversation.

### Voice

Hold Super + D and speak. She looks up from the bottom of the screen, listens and answers aloud.

<img src="assets/voice.webp" width="760" alt="A voice call: her eyes, the sound wave, the answer">

### Gets out of the way

**×** drops what she's doing and closes her. **–** turns her into a small blinking circle at the bottom of the screen while she keeps working. When the answer is ready she hops, winks and shows its first words: click to read the rest.

### Asks first

When something looks risky she shows exactly what she's about to do and waits for your yes. In settings you can have her ask before every change.

<img src="assets/en/ask.webp" width="620" alt="Mari asking permission to delete archives">

### Remembers

"Remember that I take my tea without sugar." "What do you remember?" "Forget the tea." It's all in a plain file, `~/.config/omamari/memory.md`, which you can open and edit.

### Morning and night

Say good night and she warms the screen, silences notifications and pauses the music. Say good morning and she brings back the screen and notifications, then tells you the weather and your reminders.

### Speaks up on her own

She warns you when the battery is low, the disk is filling up, or a Claude chat has been waiting a long time. No more than three times a day and not at night, except for the battery, which she mentions at any hour. She knows about chats if you have [Omapult](https://github.com/niteover/omapult) with its hooks set up.

### Settings

Voice, speed, when to read aloud, and whether she speaks up on her own.

<img src="assets/en/settings.webp" width="620" alt="Omamari's settings">

## What you need

- Omarchy 4, tested on 4.6
- Claude Code, signed in and chosen as the default agent: it does her thinking. To choose it, run `omarchy default agent claude`. Other agents answer too, but without her character and memory
- a dictation app chosen in Omarchy, such as Superwhisper or Voxtype: it turns speech into text. Text chat works without it

## Install

```sh
omarchy plugin add https://github.com/niteover/omamari.git --enable
```

Add the keys to `~/.config/hypr/bindings.lua`:

```lua
hl.unbind("SUPER + D")
o.bind_hold("SUPER + D", "Omamari voice", "omarchy-shell omamari press", nil, "omarchy-shell omamari release")
o.bind("SUPER + ALT + D", "Omamari text", "omarchy-shell omamari write")
```

You can also pick the voice key without editing files: click her icon on the bar, open the settings and press "choose keys". They write a line like one of these, for Right Super or for ordinary keys:

```lua
o.bind_hold("SUPER + Super_R", "Omamari", "omarchy-shell omamari hold", nil, "omarchy-shell omamari release", { ignore_mods = true, non_consuming = true })
o.bind_hold("SUPER + ALT + A", "Omamari", "omarchy-shell omamari press", nil, "omarchy-shell omamari release")
```

To check: press Super + Alt + D and type "hi".

She has her own name, settings and folders, so she can sit next to Omaracle without touching it. Give them different keys.

## Languages

She answers in the language you use. Her windows are translated into English, Russian, German, Spanish, French, Portuguese, Chinese and Japanese. Any other language gets English.

## Answering aloud

Install the voice, 190 MB, it takes `uv`. It doesn't speak Chinese yet, but knows the other languages listed above.

```sh
~/.config/omarchy/plugins/niteover.omamari/setup-speech.sh
```

Russian has six more invented voices, about 1.5 GB. They're used when Omarchy is set to Russian, and installing them takes `uv` and `ffmpeg`. You can listen to them first in the `golosa` folder. They were made by a program and belong to no real person.

```sh
~/.config/omarchy/plugins/niteover.omamari/voices.sh
omarchy restart shell
```

Once downloaded, speech works offline. Mari herself doesn't: Claude does her thinking.

## Character

It's described in `persona.md` inside the plugin. To change it, copy it to `~/.config/omamari/persona.md`: yours comes first. Updates leave your file alone.

## What leaves your computer

Your default agent, normally Claude, receives your words, her memory notes and whatever she reads to answer, as in Claude Code. Dictation works the way your app is set up. For the weather, the city name goes to wttr.in; if no place is set in Omarchy, `geo.omarchy.org` works out a rough one. Speech is made on your computer.

## If something is wrong

- **Super + D does nothing.** Check the keys in `bindings.lua` and run `omarchy restart shell`.
- **She can't hear you.** A dictation app has to be chosen in Omarchy: Setup, Defaults, Dictation.
- **She only answers in text.** No voice is installed, see above, or reading aloud is off in settings.
- **Anything else.** Open an [issue](https://github.com/niteover/omamari/issues) with your Omarchy version and a screenshot.

## Update

```sh
omarchy plugin update niteover.omamari
omarchy restart shell
```

## Uninstall

```sh
omarchy plugin remove niteover.omamari
```

Her memory and character stay in `~/.config/omamari`, the voices in `~/.local/share/omamari` and `~/.local/share/omamari-shtorm` and her notes to herself in `~/.local/state/omamari`. Remove those and the keys in `bindings.lua` yourself.

## Goes well with

- [Omapult theme](https://github.com/niteover/omarchy-omapult-theme): the same colors across the system
- [Omapult](https://github.com/niteover/omapult): clock, apps and limits on one key
- [Omabrow](https://github.com/niteover/omabrow): a live camera notch for MacBooks

## Licenses

MIT, same as Omaracle, whose code by Simon Schubert is the base of this one (version 1.2.2, commit `62d70ca`). Russian voices: the [Shtorm-PocketTTS-RU](https://huggingface.co/ArtShtorm/Shtorm-PocketTTS-RU) model, CC BY 4.0, downloaded separately. [Dela Gothic One](https://fonts.google.com/specimen/Dela+Gothic+One): SIL OFL 1.1. Mari's portrait was generated with ChatGPT.
