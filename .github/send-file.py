#!/usr/bin/env python3
"""Send one file to a Telegram channel as a bot, up to 2 GB.

The Bot API takes at most 50 MB per upload, so announce.sh comes here for the
bigger files: same bot, over Telegram's own protocol (Telethon, from the
distribution's packages). The session lives in memory only.

Usage: send-file.py <chat> <file> < caption.html
Env: TELEGRAM_BOT_TOKEN, TG_API_ID, TG_API_HASH
"""
import asyncio
import os
import sys

from telethon import TelegramClient
from telethon.sessions import MemorySession


async def main() -> None:
    chat, path = sys.argv[1:3]
    target = int(chat) if chat.lstrip("-").isdigit() else chat
    client = TelegramClient(
        MemorySession(), int(os.environ["TG_API_ID"]), os.environ["TG_API_HASH"])
    await client.start(bot_token=os.environ["TELEGRAM_BOT_TOKEN"])
    try:
        await client.send_file(
            target, path, caption=sys.stdin.read(), parse_mode="html", force_document=True)
    finally:
        await client.disconnect()


asyncio.run(main())
