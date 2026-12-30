# Омари

Помощница, которая живёт на краю экрана [Omarchy](https://omarchy.org). Ей можно сказать голосом или написать, а она ответит и сделает: откроет программу, найдёт файл, проверит систему. Коротко Мари.

![Переписка с Мари: она думает, отвечает, моргает](assets/chat.webp)

Когда говоришь голосом, она выглядывает снизу, слушает и отвечает вслух:

![Голосовой вызов: взгляд, волна голоса, ответ](assets/voice.webp)

## Что нужно

- Omarchy и плагин [Omaracle](https://github.com/SimonSchubert/omaracle), на нём всё держится
- Claude Code с входом в аккаунт: это её голова
- программа диктовки, выбранная в Omarchy, например Superwhisper: это её слух

Омари говорит и понимает по-русски.

## Установка

```sh
omarchy plugin add https://github.com/SimonSchubert/omaracle.git --enable
git clone https://github.com/niteover/omarchy-omari
cd omarchy-omari
./ustanovit.sh
omarchy restart shell
```

Клавиши добавь в `~/.config/hypr/bindings.lua`:

```lua
hl.unbind("SUPER + D")
o.bind_hold("SUPER + D", "Омари голосом", "omarchy-shell omaracle press", nil, "omarchy-shell omaracle release")
o.bind("SUPER + ALT + D", "Омари текстом", "omarchy-shell omaracle write")
```

Правки рассчитаны на одну версию Omaracle, `62d70ca`. Установщик сам на неё переключит, а после обновления плагина его надо запустить ещё раз.

## Голос

Чтобы Омари отвечала вслух, поставь одно из двух:

| | Команда | Размер |
|---|---|---|
| Голос Omaracle | `~/.config/omarchy/plugins/io.github.simonschubert.omaracle/setup-speech.sh` | 190 МБ |
| Шесть придуманных голосов | `./golos-ustanovit.sh`, потом снова `./ustanovit.sh` | около 1,5 ГБ |

Оба работают без интернета. Образцы придуманных голосов лежат в папке `golosa`, их можно послушать до установки. Они созданы программой и никому не принадлежат.

## Что умеет

- **Помнит**. «Запомни, что я пью чай без сахара». «Что ты помнишь?» «Забудь». Память лежит в `~/.config/omaracle/memory.md`, пароли и номера карт она туда не записывает.
- **Провожает и встречает**. На «спокойной ночи» убавит свет, заглушит уведомления и музыку. На «доброе утро» вернёт свет и уведомления, расскажет погоду и напоминания.
- **Иногда заговаривает сама**: садится батарея, кончается место, чат Клода давно ждёт ответа (про чаты знает, если стоит [Пульт](https://github.com/niteover/omarchy-pult) с настроенными хуками). Не чаще трёх раз в день, о батарее напомнит и сверх того. Ночью молчит, выключается в настройках.
- **Спрашивает разрешения**, прежде чем что-то менять. Как часто, выбирается в настройках.

Характер описан в `~/.config/omaracle/persona.md`. Перепиши под себя, установщик твой файл не тронет.

## Что уходит в интернет

Твои слова, записи из памяти и всё, что Омари читает для ответа, получает Claude, как в обычном Claude Code. Диктовка работает так, как настроена твоя программа. Для погоды название города отправляется на wttr.in. Озвучка работает прямо на компьютере.

## Удаление

```sh
systemctl --user disable --now omari-watch.timer
omarchy plugin remove io.github.simonschubert.omaracle
rm ~/.local/bin/omari ~/.config/systemd/user/omari-watch.service ~/.config/systemd/user/omari-watch.timer
```

Останутся память и характер в `~/.config/omaracle`, а если ставились, то и голоса в `~/.local/share/omari-shtorm`. Их и клавиши из `bindings.lua` убери сам. Если нужен обычный Omaracle, поставь его заново первой командой из установки.

## Подходит к ней

- [Тема «Пульт»](https://github.com/niteover/omarchy-pult-theme): те же цвета во всей системе
- [Пульт](https://github.com/niteover/omarchy-pult): панель по клавише
- [Бровь](https://github.com/niteover/omarchy-brow): живой вырез камеры на MacBook

[English](README.en.md)

## Авторы и лицензии

Основа: [Omaracle](https://github.com/SimonSchubert/omaracle), автор Simon Schubert, MIT. Эти правки тоже MIT.

Модель голоса: [Shtorm-PocketTTS-RU](https://huggingface.co/ArtShtorm/Shtorm-PocketTTS-RU), CC BY 4.0, скачивается отдельно. Шрифт [Dela Gothic One](https://fonts.google.com/specimen/Dela+Gothic+One): SIL OFL 1.1.

Портрет Мари нарисован нейросетью (ChatGPT).
