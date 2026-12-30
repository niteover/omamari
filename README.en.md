# Omari

An assistant who lives on the edge of your [Omarchy](https://omarchy.org) screen. Talk to her or type, and she answers and gets it done. She speaks Russian only.

![Chatting with Mari](assets/chat.webp)

![A voice call](assets/voice.webp)

She is a set of changes on top of [Omaracle](https://github.com/SimonSchubert/omaracle) and needs Claude Code and a dictation app such as Superwhisper.

```sh
omarchy plugin add https://github.com/SimonSchubert/omaracle.git --enable
git clone https://github.com/niteover/omarchy-omari
cd omarchy-omari
./ustanovit.sh
omarchy restart shell
```

Keys, for `~/.config/hypr/bindings.lua`:

```lua
hl.unbind("SUPER + D")
o.bind_hold("SUPER + D", "Omari voice", "omarchy-shell omaracle press", nil, "omarchy-shell omaracle release")
o.bind("SUPER + ALT + D", "Omari text", "omarchy-shell omaracle write")
```

What this adds: a chat card with a living portrait, a new look for voice calls, a character you can rewrite, memory, good morning and good night routines, rare remarks of her own, and six invented Russian voices (`./golos-ustanovit.sh`, about 1.5 GB, offline).

What you say, her memory notes and what she reads to answer go to Claude, as in Claude Code. The city name goes to wttr.in for the weather. Speech is made on your computer.

Based on Omaracle by Simon Schubert, MIT; these changes are MIT too. Voice model: [Shtorm-PocketTTS-RU](https://huggingface.co/ArtShtorm/Shtorm-PocketTTS-RU), CC BY 4.0. Dela Gothic One: SIL OFL 1.1.

Mari's portrait was generated with ChatGPT.

[Русский](README.md)
