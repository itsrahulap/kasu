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
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`. It is signed with the debug key, so it is for personal installs only. Keep a copy of `~/.android/debug.keystore`: an APK signed with a different key cannot update the installed app.

Do not build with `--split-per-abi`. Split APKs get higher version codes, so a later universal build would count as a downgrade. Raise the number after `+` in `pubspec.yaml` for each release.

## More

- [Architecture and money rules](docs/ARCHITECTURE.md)
- [Design notes](DESIGN.md)
- [Build plan](docs/superpowers/plans/2026-12-23-hisab-app.md)
