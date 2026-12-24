# Hisab (working name): design for review

Status: **approved, first build done**. Not yet built: templates, repeat entries, calendar view, filters, category editing, reminders, app lock, backup and CSV, automatic capture.

Screens: open [design/index.html](design/index.html), or the SVG files in `design/light/` and `design/dark/`. Figures are made-up sample data.

## Goal

A Flutter app with the `wallet-app` look that works like `wallet-app`, `trackwallet` and `subscription-tracker`, adding cash, salary, card and bill tracking.

## Screens

| # | Screen | What you can do | Comes from |
|---|--------|-----------------|------------|
| 1 | Home | Total balance chart (week/month/year/all), accounts, salary left, due soon | your apps + new |
| 2 | Transactions | By day with totals, search, period, filters | your apps |
| 3 | Add transaction | Expense, income, transfer; calculator keypad; templates; repeat; edit and delete | your apps |
| 4 | Categories | Donut and bars, subcategories, add and edit | your apps |
| 5 | Analytics | Income against expenses, cash flow, categories | your apps |
| 6 | Budgets | Limit per category, progress colours | your apps |
| 7 | Cash | Cash balance, withdrawals, spends, count cash | new |
| 8 | Salary | Add salary, spent against left, history | new |
| 9 | Cards | Outstanding, limit, due date, pay | new |
| 10 | Card detail | Billed and unbilled, spends per statement cycle | new |
| 11 | Bills | Overdue, upcoming, paid | new |
| 12 | Add bill | Amount, due date, repeat, reminder, autopay | new |
| 13 | Subscriptions | Monthly and yearly cost, renewals, detected repeats | `subscription-tracker` |
| 14 | Inbox | Approve, edit or ignore payments read from SMS and notifications | `subscription-tracker` |
| 15 | Accounts | Bank, cash and card accounts with opening balances | your apps |
| 16 | Settings | Theme, app lock, reminders, capture, backup, CSV import and export | your apps |

## Money rules

- A balance is the opening balance plus its transactions. It is never typed over.
- Total balance is bank plus cash minus card outstanding.
- ATM withdrawal and card bill payment are transfers, not spending.
- A card spend counts as spending on the day you swipe.
- Card spends up to the statement day are billed; later ones are unbilled. The billed amount appears in Bills by itself.
- A subscription charged to a card is not listed again as a bill to pay.
- Captured payments count only after you approve them.
- Money is stored in paise as whole numbers.

## Approaches

1. **On the phone only, SQLite through `sqflite` (chosen).** Works offline and private, like your apps. Moving phones needs a backup file.
2. On the phone only, one JSON file as in `trackwallet`. Simplest, but reports and card cycles are more work.
3. Cloud sync (Firebase). Syncs across devices, but needs sign-in and puts financial data on a server.

## Proposed choices (change any)

Android first, INR only. UI follows an Instagram-like style: thin dividers, round story-style accounts, four bottom tabs (Home, Categories, Analytics, Transactions) with Settings at the top of Home, Cards, Bills, Cash and Salary opening from Home, one green colour family, red only for money out and overdue. Every screen has a white and a black theme.

## Build order

1. Accounts, transactions, categories, home
2. Cash, salary, cards, bills, reminders
3. Analytics, budgets, subscriptions, backup and CSV, app lock
4. Inbox capture (needs native Android code; `subscription-tracker` has Kotlin modules to start from)

## Not included

Notes and to-dos from `subscription-tracker`, multi-currency and design styles from `wallet-app`.
