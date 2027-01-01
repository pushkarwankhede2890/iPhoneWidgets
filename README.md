# My Widgets

Three iPhone widgets in one app. A free Apple ID allows only three sideloaded apps at a time; this uses one.

| Widget | What it does |
| --- | --- |
| [Habit Garden](docs/habit-garden.md) | A plant that grows every day you keep a habit |
| [The Morning Page](docs/morning-page.md) | A one-person newspaper at 6:00 AM |
| [Flip Card Tutor](docs/flip-card-tutor.md) | Five new English words a day, with Hindi meanings |

Needs iOS 17. The extra large sizes need iOS 27.

## Install from Windows

1. Download `MyWidgets.ipa` from the [`my-widgets-results`](../../tree/my-widgets-results) branch.
2. Connect the iPhone by USB, open Sideloadly, drop in the file, enter your Apple ID and press Start. Keep app extensions: the widgets are extensions.
3. On the iPhone, trust your Apple ID under Settings > General > VPN & Device Management, and turn on Developer Mode under Settings > Privacy & Security if asked.
4. Open My Widgets once. Then hold an empty spot on the Home Screen, tap Edit > Add Widget > My Widgets, and swipe sideways to see all three.
5. For The Morning Page and Flip Card Tutor, hold the widget, tap **Edit Widget** and paste an API key. Each keeps its own.

With a free Apple ID the app stops working after 7 days unless it is re-signed. Sideloadly can do that automatically.

### Moving from the separate apps

- **Habit Garden:** don't delete it first. My Widgets has the same app id, so with the same Apple ID it installs as an update, and the plant should stay. Don't install the old `HabitGarden.ipa` afterwards: it would replace this app.
- **The Morning Page and Flip Card Tutor:** delete the old apps, add the widgets again and paste the keys again.

## Project layout

```
App/                  The app itself: setup steps, and the reader for tapped news stories
Widgets/<Name>/       One widget extension each
  Core/               Rules and data, without any interface
  Widget/             Views, buttons, storage and timeline
  Shared/             Code the app needs too (The Morning Page only)
Tests/<Name>Tests/    Rules, and a picture of every size
Tests/UITests/        Adds the real widgets to a Home Screen and taps them
docs/                 A page for each widget, and browser previews
project.yml           The Xcode project, made by XcodeGen
.github/workflows/    Build and tests
```

## Development

On a Mac: `brew install xcodegen && xcodegen generate && open MyWidgets.xcodeproj`.

Without one, GitHub Actions does everything. Each push to `main` that changes code builds the app, runs the tests and replaces the `my-widgets-results` branch with the app file, logs and pictures. `status.txt` there says what passed.

- `[taps]` in the commit message also adds the small size of each widget to a Home Screen and uses it.
- To tap every size, start the CI workflow by hand and tick the box. This is slow, and the free plan has about 190 Mac minutes a month.

To add a widget, create `Widgets/<Name>/` and `Tests/<Name>Tests/`, then copy another widget's two targets in `project.yml` and add the new ones to the app's dependencies, the scheme and the loops in `ci.yml`.

Never commit API keys. They belong only in the widget's settings on the iPhone.
