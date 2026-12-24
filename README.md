# Kasu

An offline Android app, built with Flutter, to track expenses, cash, salary, credit cards and bills. It works offline, with no account. If Android backup is on, your phone also copies the app's data to your Google account. Amounts are in rupees.

## What works

| Area | What you can do |
|------|-----------------|
| Home | Total balance with chart (week, month, year, all), accounts, shortcuts, salary, cash flow, categories, budgets |
| Transactions | Grouped by day, search, month switching, edit and delete |
| Add | Income, expense or transfer with a calculator keypad |
| Categories and Analytics | Spend by category, income against expenses |
| Accounts | Bank, cash and credit card accounts with opening balances |
| Cash | Add cash from the bank, count cash and record the difference |
| Salary | Add salary, see what is left |
| Cards | Outstanding, limit, billed and unbilled, pay the bill |
| Bills | Upcoming, paid, subscriptions, mark paid |
| Budgets | Named budgets by day, week, month, year or one time, for chosen accounts and categories |
| Edit categories | Add, rename, reorder and delete categories and subcategories |
| Theme | Light, dark or system |
| Import | Settings → Import data, from a backup or CSV file. Importing the same file again adds nothing. Set each account's opening balance afterwards |

## Not built yet

Templates, repeat entries, reminders, app lock, CSV export, other import formats, and reading payments from SMS or notifications.

> Use Settings → Export data before you update or uninstall. Uninstalling deletes the data on the phone.

## Screens at a glance

```mermaid
flowchart LR
    Home --- Categories --- Analytics --- Transactions
    Home --> Settings
    Home --> Accounts
    Home --> Cash
    Home --> Salary
    Home --> Cards
    Home --> Bills
    Home --> Budgets
    Cards --> CardDetail[Card detail]
    Bills --> BillEditor[Add or edit bill]
    Home --> Add[Add transaction sheet]
    Transactions --> Add
```

The approved mockups are in [design/](design/index.html), in light and dark.

## Run it

Needs Flutter 3.50 or newer, JDK 17 and the Android SDK.

```sh
flutter pub get
flutter test
flutter run
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=symbols
```

Install `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` on most phones. It is signed with the debug key, so it is for personal installs only. Keep a copy of `~/.android/debug.keystore`: an APK signed with a different key cannot update the installed app.

Keep the `symbols/` folder of each release. Without it that build's crash reports cannot be read with `flutter symbolize`.

Every kind of build uses the number after `+` in `pubspec.yaml` as its version code. Raise it for each release and never lower it.

## More

- [Architecture and money rules](docs/ARCHITECTURE.md)
- [Design notes](DESIGN.md)
- [Build plan](docs/superpowers/plans/2026-12-23-hisab-app.md)

## Releases

Every push to `main` runs the tests, builds Android and iOS, and publishes a GitHub release `v<major.minor>.<run number>`. Pull requests run the tests and builds without releasing. To start a new major or minor version, change `version:` in `pubspec.yaml`.

Before the first release, store the key that signed the installed app, so that new APKs install over it:

```sh
base64 -i ~/.android/debug.keystore | gh secret set ANDROID_KEYSTORE_BASE64 -R rahul-aot/kasu
```

Keep a copy of that keystore. Without it, updating means uninstalling the app and losing its data unless it is exported first.

The iOS file is unsigned and cannot be installed until it is signed with an Apple developer account.
