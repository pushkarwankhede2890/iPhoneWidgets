# The Morning Page

A one-person newspaper widget for iPhone. At 6:00 AM it picks an AI story (Hacker News), a business story (Business Standard through Google News, or Mint) and a markets story (Economic Times, or Mint). An AI (Gemini, OpenAI or Claude) writes why each one matters.

Small, medium and large need iOS 17. Extra large needs iOS 27.

## Install from Windows

1. Every push to `main` compiles the app on a GitHub Mac.
2. When the run finishes, download `MorningPage.ipa` from the `build-results` branch. The pictures there show every size as iOS draws it.
3. Connect the iPhone by USB, open Sideloadly, drop in `MorningPage.ipa`, enter your Apple ID and press Start. Keep app extensions: the widget is one.
4. On the iPhone, trust your Apple ID under Settings > General > VPN & Device Management, and turn on Developer Mode under Settings > Privacy & Security if asked.
5. Open Morning Page once, then add the widget from the Home Screen.
6. Hold the widget, tap **Edit Widget** and paste an API key. One widget is enough; the others share it. The widget recognises which company it is from:
   - Gemini: https://aistudio.google.com/apikey (has a free tier)
   - OpenAI: https://platform.openai.com/api-keys (paid, separate from a ChatGPT subscription)
   - Claude: https://platform.claude.com (paid, separate from a Claude subscription)
7. Tap the refresh arrow, or wait for 6:00 AM.

With a free Apple ID the app stops working after 7 days unless it is re-signed. Sideloadly can do that automatically.

## Good to know

- iOS decides exactly when a widget wakes, so the 6:00 AM edition can land some minutes late.
- The phone must be online, and unlocked at least once since it was last restarted.
- The key is kept in the iPhone's keychain and in the widget's settings, and is sent only to the company that issued it. Never commit it here.
- Without a key the headlines still appear, without reasons.
- Each new edition is one AI request. The models are set at the top of `Core/Editor.swift`, and the feeds at the top of `Core/Feeds.swift`.
