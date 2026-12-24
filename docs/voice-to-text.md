# How Telegram turns speech into text
Checked 2026-12-24 in the source of desktop 7.5.2 and Android 13.4.6, plus Telegram's own pages. For telling friends: the first section is enough.

## In short
- **Dictation** (speak in the message field, send as text) always runs on your own device. Your voice is uploaded only if you send it as a voice message.
- **The button on a received voice message** runs on your device without Premium. With Premium it defaults to Telegram's cloud, which can be switched to On Device. Telegram says that cloud audio ["may be shared with Google"](https://telegram.org/privacy) (privacy policy 8.5).
- "Enhance" and the styles send the recognized **text** to Telegram.

## Why a 32 MB file does this well
The model is [TinyASR](https://huggingface.co/TelegramMessenger/TinyASR), trained by Telegram, mainly on Creative Commons YouTube audio.
1. It holds about 60 million numbers, more than Whisper tiny's 39 million. Each is stored in about half a byte, and it was trained to survive that.
2. Each download knows one small group of languages (the 32 MB one: English, Russian, Ukrainian; Persian is its own, 36 MB). Whisper knows about 100.
3. A second small model (4 MB) guesses the language and picks the pack.

| Model | Download | Wrong words per 100, clear English |
|---|---|---|
| TinyASR | 34 MB | 7.8 |
| Whisper tiny | 78 MB | 14.2 |
| Whisper small | 488 MB | 6.7 |
| Whisper large v3 | 3.1 GB | 4.1 |

From [Telegram's own benchmark](https://dkaraush.github.io/tinyasr/benchmark.html), not checked independently.

## Where it goes wrong
- Real conversation: the same benchmark gives 27.7 wrong words per 100 on recorded meetings.
- A wrong language guess loads the wrong pack. Picking the language by hand avoids it.
- Likely, from its size: names, slang, technical words. Likely, from the packs: switching language mid-sentence.
- Reported by users: a dropped first word, wrong large numbers, invented words in silence at the end.
- Desktop stops recognizing after 10 minutes of one recording (`kMaxSamples` in `speech_recognizer.cpp`).
- "Send" used to post what was recognized so far, without the last words: fixed here on desktop (patch 0018).
