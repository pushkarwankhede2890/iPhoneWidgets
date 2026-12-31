# Flip Card Tutor

An iPhone widget that teaches five new English words a day, with Hindi meanings. Think of the meaning, tap **Flip**, then **Got it** or **Again**.

Small, medium and large need iOS 17.

![Every size, drawn in a browser](preview/preview.png)

## How it works

- **Again** sends the card to the back of the queue. **Got it** marks the word as learned, and it is never dealt again.
- Finishing all five adds a day to your streak and moves you up one level, from 1 to 10. Skipping a whole day resets the streak, not the level.
- New words come after midnight. Words you did not finish come back first, and new ones make it up to five.
- **Review** goes through five learned words, starting with those you have not seen for longest. It does not change your level or streak.
- Every Flip Card Tutor widget shows the same cards. Small has one **Flip** button, which becomes ↻ (Again) and **Got it** once the card is turned.
- Progress is kept on the iPhone, and deleting the app deletes it.

## Where the words come from

Hold the widget, tap **Edit Widget** and paste an API key. One widget is enough; the others share it. The widget recognises which company it is from:

- Claude: https://platform.claude.com (paid, separate from a Claude subscription)
- Gemini: https://aistudio.google.com/apikey (has a free tier)
- OpenAI: https://platform.openai.com/api-keys (paid, separate from a ChatGPT subscription)

This is a separate app from The Morning Page, so it needs the key pasted again. New words take one AI request a day, or more if a request fails. The words you have already had are sent along so they are not repeated. The Claude model used needs an account with 30-day data retention.

Without a key, or when the AI cannot be reached, you get words from 50 built-in ones, five for each level. They are marked "Starter word" in medium and large. When the AI does answer, its words replace the starters you have not touched yet.

The key is kept in the iPhone's keychain and in the widget's settings, and is sent only to the company that issued it. Never commit it here.

## Install from Windows

1. Every push to `main` that changes this folder compiles the app on a GitHub Mac. Add `[taps]` to the commit message to also test the buttons on a real Home Screen.
2. When the run finishes, download `FlipCardTutor.ipa` from the `flip-card-tutor-results` branch. The pictures there show every size as iOS draws it.
3. Install it with Sideloadly, as described for [The Morning Page](../MorningPage/README.md).
4. Open Flip Card Tutor once, then add the widget from the Home Screen.

The models and the instructions for the AI are in `Core/Teacher.swift`, the built-in words in `Core/Starters.swift`, and the learning rules in `Core/Tutor.swift`.
