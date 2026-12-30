# Habit Garden

An iPhone widget for one habit, "Read 10 pages". Tap **Done today** each day and a plant grows from a seed to a flower in 14 days.

Small, medium and large need iOS 17. Extra large needs iOS 27.

![Every size, drawn in a browser](preview/preview.png)

## How it works

- Tapping again on the same day undoes it.
- Missing a day costs no growth. After 2 missed days in a row the plant droops until you tap again.
- On day 14 it blooms and **New plant** starts over. Until midnight, the ✓ beside it still undoes that day.
- A new plant started on the day of the bloom gets its first tap the next day.
- The sky changes at 5 AM (morning), 9 AM (day), 5 PM (evening) and 7 PM (night). In dark mode it is dusk until night falls.
- Extra large dates each milestone: the day it was reached, or the day it will be if you miss none.
- Every Habit Garden widget shows the same plant. The days are kept on the iPhone, and deleting the app deletes them.

## Install from Windows

1. Every push to `main` that changes this folder compiles the app on a GitHub Mac.
2. When the run finishes, download `HabitGarden.ipa` from the `habit-garden-results` branch. The pictures there show every size as iOS draws it.
3. Install it with Sideloadly, as described for [The Morning Page](../MorningPage/README.md). It is a separate app, so both can be installed.
4. Open Habit Garden once, then add the widget from the Home Screen.

To change the habit, the number of days or when it droops, edit the top of `Core/Garden.swift`.
