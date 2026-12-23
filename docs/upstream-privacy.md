# What Telegram's new features send home

Read from the source on 2026-12-23: Android 13.4.6 (`4a0740d`), desktop 7.5.2. Nothing here was checked by watching network traffic.

## 🎙️ dictation
- **2026-12-23** Speech becomes text on the device, on both platforms. The speech code makes two kinds of request: the list of models, and the model download (about 30 MB per language group). Telegram can therefore tell which languages you downloaded. (Android `ui/Dictation/DictationModels.java`, desktop `speech/speech_catalog.cpp`)
- **2026-12-23** Dictate and send as text: Telegram gets the text, never the recording. Send as a voice message: it gets the recording, as always.
- **2026-12-23** "Enhance", the styles and translate under a dictation send the text to Telegram's AI. Only on a tap. Not cut. (Android `ui/Dictation/DictationAi.java`)
- **2026-12-23** Transcribing a voice message someone sent is on-device on Android without Premium. With Premium it uses the cloud unless switched. (`DictationAsr.isLocalTranscription`)

## 📰 News
- **2026-12-23** Stock reports how long each channel post was on your screen, how much of it you saw, and what you tapped. This covers **every channel you read and channel posts forwarded into your chats**, not only News. Ordinary messages are not reported. (`messages.reportReadMetrics`, `messages.reportFeedEvents`; Android `ui/Components/chat/ChatActivityMessageMetricsView.java`, `messenger/FeedReports.java`; desktop `api/api_read_metrics.cpp`, `api/api_feed_events.cpp`)
- **2026-12-23** Cut in our builds: Android patch 0010, desktop patch 0010. Only a like or dislike you press in News still goes out.
- **2026-12-23** Still sent if you use News: that you opened it, the interests you pick, channels you hide, posts you translate.
- **2026-12-23** Who sees News is the server's choice (`news_feed`): without an answer, Android shows it to Premium accounts only, desktop to everyone.
