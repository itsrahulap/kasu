# Architecture

## Layers

```mermaid
flowchart TD
    UI["Screens (lib/screens)"] --> W["Shared widgets and theme"]
    UI -->|reads and saves| S["Store (ChangeNotifier)"]
    UI -->|calculates| L["ledger.dart (pure functions)"]
    S --> L
    S --> M["models.dart"]
    S --> DB[("SQLite: records table")]
```

| File | Responsibility |
|------|----------------|
| `lib/main.dart` | App start, theme mode, four tabs and the add button |
| `lib/store.dart` | Holds all records in memory and writes each change to SQLite |
| `lib/ledger.dart` | Balances, card statements, due dates, totals |
| `lib/models.dart` | Account, Txn, Bill, Budget, categories and the icon and colour lists |
| `lib/widgets.dart` | `StoreScope`, money formatting, cards, rows, charts |
| `lib/theme.dart` | Light and dark themes |

## Saving data

One table, `records(kind, id, json)`. Every record is stored as JSON and loaded into memory at start.

```mermaid
sequenceDiagram
    participant U as Screen
    participant S as Store
    participant D as SQLite
    U->>S: saveTxn(txn)
    S->>S: update memory
    S-->>U: notify, screen redraws
    S->>D: insert or replace
```

## Data model

```mermaid
erDiagram
    ACCOUNT ||--o{ TXN : "money from"
    ACCOUNT ||--o{ TXN : "transfer to"
    ACCOUNT ||--o{ BILL : "paid from"
    ACCOUNT {
        string id
        string name
        enum type "bank, cash, card"
        int opening "paise, negative on a card means owed"
        int limit
        int statementDay
        int dueDay
    }
    TXN {
        string id
        enum kind "income, expense, transfer"
        int amount "paise"
        date date
        string category
        bool salary
    }
    BILL {
        string id
        string name
        int amount
        date due
        int everyMonths "0 means once"
        bool subscription
    }
    BUDGET {
        string name
        int limit
        enum period "day, week, month, year, once"
        int every
        date start
        set accounts "empty means all"
        set categories "Name or Name/Sub, empty means all"
    }
    CATEGORY {
        string name
        int icon
        int color
        list subs
    }
```

## Money rules

- Money is a whole number of paise.
- A balance is the opening balance plus its transactions.
- A transfer (ATM withdrawal, card bill payment) is not spending.
- A card spend counts as spending on the day it is made.
- A monthly due date keeps its day: 31 January, 28 February, 31 March.

### Card statement

```mermaid
flowchart TD
    A[Today] --> B["Last statement date: most recent statement day"]
    B --> C["Billed = owed on that date, minus payments made since"]
    C --> D["Unbilled = outstanding minus billed"]
    B --> E["Due date = first due day after the statement"]
```

### Paying a bill

```mermaid
flowchart TD
    P[Mark paid] --> T["Record an expense from the pay-from account"]
    T --> R{Repeats?}
    R -->|yes| N["Move the due date forward"]
    R -->|no| D["Store the paid date"]
```

## Tests

`test/ledger_test.dart` covers the money rules and `test/calc_test.dart` the keypad calculator.

## Future-dated entries

An entry dated after today counts in the totals of its period and in budget forecasts. It does not count in current balances or daily averages until its date.
