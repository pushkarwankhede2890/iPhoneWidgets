# The Morning Page

A one-person newspaper widget for iPhone. At 6:00 AM it picks an AI story (Hacker News), a business story (Business Standard through Google News, or Mint) and a markets story (Economic Times, or Mint). An AI (Gemini, OpenAI or Claude) writes why each one matters.

Small, medium and large need iOS 17. Extra large needs iOS 27.

## Install

It is part of the My Widgets app: see [Install from Windows](../README.md#install-from-windows).

## API key

Without a key the headlines still appear, without reasons. Hold the widget, tap **Edit Widget** and paste a key. One widget is enough; the others share it. The widget recognises which company it is from:

- Gemini: https://aistudio.google.com/apikey (has a free tier)
- OpenAI: https://platform.openai.com/api-keys (paid, separate from a ChatGPT subscription)
- Claude: https://platform.claude.com (paid, separate from a Claude subscription)

Then tap the refresh arrow, or wait for 6:00 AM.

## Good to know

- iOS decides exactly when a widget wakes, so the 6:00 AM edition can land some minutes late.
- The phone must be online, and unlocked at least once since it was last restarted.
- The key is kept in the iPhone's keychain and in the widget's settings, and is sent only to the company that issued it. Never commit it here.
- Each new edition is one AI request. The models are set at the top of `Widgets/MorningPage/Core/Editor.swift`, and the feeds at the top of `Widgets/MorningPage/Core/Feeds.swift`.
