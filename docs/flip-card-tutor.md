# Flip Card Tutor

An iPhone widget that teaches five new English words a day, with Hindi meanings. Think of the meaning, tap **Flip**, then **Got it** or **Again**.

Small, medium and large need iOS 17.

![Every size, drawn in a browser](previews/flip-card-tutor/preview.png)

## How it works

- **Again** sends the card to the back of the queue. **Got it** marks the word as learned, and it is never dealt again.
- Finishing all five adds a day to your streak and moves you up one level, from 1 to 10. Words start at medium (B2) and reach very difficult (C2) at level 8. Skipping a whole day resets the streak, not the level.
- New words come after midnight. Words you did not finish come back first, and new ones make it up to five.
- **Review** goes through five learned words, starting with those you have not seen for longest. It does not change your level or streak.
- Every Flip Card Tutor widget shows the same cards. Small has one **Flip** button, which becomes ↻ (Again) and **Got it** once the card is turned.
- Progress is kept on the iPhone, and deleting the app deletes it.

## Where the words come from

Hold the widget, tap **Edit Widget** and paste an API key. One widget is enough; the others share it. The widget recognises which company it is from:

- Claude: https://platform.claude.com (paid, separate from a Claude subscription)
- Gemini: https://aistudio.google.com/apikey (has a free tier)
- OpenAI: https://platform.openai.com/api-keys (paid, separate from a ChatGPT subscription)

It does not share its key with The Morning Page, so paste it here too. New words take one AI request a day, or more if a request fails. The words you have already had are sent along so they are not repeated. The Claude model used needs an account with 30-day data retention.

Without a key, or when the AI cannot be reached, you get words from 50 built-in ones, five for each level. They are marked "Starter word" in medium and large. When the AI does answer, its words replace the starters you have not touched yet.

The key is kept in the iPhone's keychain and in the widget's settings, and is sent only to the company that issued it. Never commit it here.

## Install

It is part of the My Widgets app: see [Install from Windows](../README.md#install-from-windows).

The models and the instructions for the AI are in `Widgets/FlipCardTutor/Core/Teacher.swift`, the built-in words in `Widgets/FlipCardTutor/Core/Starters.swift`, and the learning rules in `Widgets/FlipCardTutor/Core/Tutor.swift`.
