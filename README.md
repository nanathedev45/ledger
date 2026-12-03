# Ledger

A personal finance tracker for Android, iOS, desktop, and web, built with Flutter.

Built as a learning project (personal use) and portfolio piece. Zero third-party UI packages — everything renders with the Flutter SDK.

---

## Features

### Core tracking
- **One day at a time** — Home shows only the selected day's transactions (00:00–23:59)
- **Day navigation** — ← / → arrows, swipe on the balance card, or the calendar button (bottom right)
- **Calendar sheet** — tap any day to jump to it; days with activity are dotted (green = net in, red = net out)
- **Balance card** — wallet balance at 23:59:59 for the chosen day (or "now" for today), compared with the balance at 00:00:00, plus money in / money out; eye icon masks every amount
- **Add / Deduct** money with category and optional note
- **Transaction list** across three tabs — All, In, Out — with category icons and times
- **Currency formatting** — thousands separators (GH₵ 12,345.67)
- **Light & dark mode** follow the system setting

### Security & settings
- **6-digit PIN** set on first launch and asked on every launch; auto-submits on the sixth digit
- Wrong-PIN lockout (30 s after 5 misses, doubling up to 1 h); "Forgot PIN?" erases local data to start over
- **Profile › Settings** — Change PIN, Backup & restore, Reset all data

### Reports
- **Daily report** — today's totals + last-7-days net bar chart
- **Weekly report** — Monday-to-Sunday totals, with per-day bar chart
- **Monthly report** — full-month totals, with per-day bar chart
- **Scope filters** — each weekly/monthly report can show:
    - **Full period** (all days)
    - **Weekdays only** (Mon–Fri)
    - **Weekends only** (Sat–Sun)
- All reports recalculate on every transaction — no stale data

### Budget
- Per-category monthly limits (Food, Transport, Housing, Utilities, Entertainment, Shopping, Health, Education, Other)
- Progress bars with color thresholds — green <75%, amber 75–100%, red ≥100%
- Edit / delete existing budgets

### Savings
- Monthly savings target
- Log contributions (amount + optional note)
- Circular progress indicator + running total
- Contribution history with delete

### Financial profile ("ML")
- Rule-based classifier that analyzes the last 30 days of transactions
- Classifies you into one of 7 archetypes:
    - Steady Saver, Disciplined Builder, Cautious Spender, Balanced User,
      Impulse Spender, Paycheck-to-Paycheck, YOLO Spender
- Reports **4 feature signals** (savings rate, expense-to-income ratio, spending consistency, transaction frequency)
- Shows **confidence** based on how dominant the top archetype is
- Generates **tailored advice** based on archetype + context
- Works with any amount of data — falls back to "Insufficient Data" on empty history

### Navigation
- **App drawer** with 7 destinations: Home, Budget, Savings, Daily / Weekly / Monthly Report, Profile
- Settings live under Profile (gear icon)
- Drawer accessible from every screen, current screen highlighted

---

## What's working vs. planned

### Working on device
- All features listed above
- Transactions, budgets, and savings persist locally in SQLite across restarts

### Planned
- **Bottom navigation** — deferred; drawer covers navigation for now.
- **Backdating** — date picker in the amount dialog so reports can show historical data.

---

## Tech stack

- **Flutter 3.7.2 / Dart 2.19.2** — a version pinned by the development machine (macOS Big Sur, Xcode 13.2)
- Encrypted local SQLite storage uses sqflite, AES-GCM, and the platform secure-storage service
- Charts are **hand-rolled** (lib/widgets/simple_bar_chart.dart), not a package
- The "ML" engine is **deterministic rule-based scoring**, not a neural network — chosen for explainability, testability, and the ability to work with zero historical data

### Deliberate constraints

- **Dart 2.19** — no records, no patterns, no switch expressions. Every file conforms.
- SQLite runs on Android, iOS, macOS, Windows, Linux, and web; desktop uses SQLite FFI and web stores SQLite in IndexedDB via WebAssembly. The included SQLite web worker and WASM assets are required for web builds.

---

## Project structure

lib/
├── main.dart                          Entry point; constructs state objects
├── app.dart                           MaterialApp root
├── models/
│   ├── transaction.dart               MoneyTransaction (immutable) + TransactionType enum
│   └── category.dart                  Preset categories (food, transport, salary, …)
├── state/
│   ├── ledger_state.dart              ChangeNotifier — transaction list, balance, add/clear
│   └── budget_state.dart              ChangeNotifier — per-category monthly limits
├── reports/
│   ├── reports.dart                   Pure functions: getDailySummary, getWeeklyReport,
│   │                                  getMonthlyReport, getCategoryBreakdown
│   │                                  + ReportScope enum (all / weekdays / weekends)
│   └── savings.dart                   SavingsGoal ChangeNotifier + contribution model
├── ml/
│   └── financial_profile.dart         Rule-based archetype classifier + advice generation
├── navigation/
│   └── screen_id.dart                 Screen identifier enum
├── utils/
│   ├── date_format.dart               formatDateTime helper (no intl dependency)
│   └── currency_format.dart           formatAmount — thousands separators
├── screens/
│   ├── launch_gate.dart               PIN setup/unlock while data loads in the background
│   ├── pin_setup_screen.dart          Create / change PIN
│   ├── pin_unlock_screen.dart         Unlock on launch, lockout countdown, forgot PIN
│   ├── settings_screen.dart           Change PIN, backup & restore, reset
│   ├── home_screen.dart               Day view: navigator + balance card + tabs + calendar FAB
│   ├── budget_screen.dart             Category budget editor
│   ├── savings_screen.dart            Monthly target + contributions
│   ├── daily_report_screen.dart       Today + last-7-days chart
│   ├── weekly_report_screen.dart      Weekly totals + scope chips + chart
│   ├── monthly_report_screen.dart     Monthly totals + scope chips + chart
│   └── profile_screen.dart            Archetype + signals + advice
└── widgets/
├── balance_card.dart              Day balance: 00:00 vs 23:59, in/out, mask toggle
├── day_picker_sheet.dart          Month calendar bottom sheet
├── pin_pad.dart                   6-dot PIN entry + number pad
├── ledger_drawer.dart             Shared navigation drawer
├── transaction_buttons.dart       Add (green) / Deduct (red)
├── transaction_tile.dart          One row — hand-built for width safety
└── simple_bar_chart.dart          Hand-rolled bar chart (no dependencies)

test/
├── reports/
│   └── reports_test.dart              Daily/weekly/monthly/breakdown unit tests
└── ml/
└── financial_profile_test.dart    Archetype classifier unit tests

### Architecture notes

- **state/** holds ChangeNotifier classes. UI rebuilds via AnimatedBuilder. Three state objects (LedgerState, BudgetState, SavingsGoal) live for the app's lifetime, constructed in main.dart and threaded through constructors to every screen and the drawer. No Provider, no InheritedWidget — deliberate zero-dependency choice.
- **reports/** contains **pure functions** (no Flutter imports). Testable in isolation with plain Dart. test/reports/reports_test.dart exercises them.
- **ml/** is likewise pure Dart — computeProfile(transactions, ...) returns a FinancialProfile. No I/O, no timers, no randomness.
- **widgets/** are presentation-only. No screen depends on another screen; all cross-screen navigation goes through Navigator.push from the drawer.

---

## Running

### Prerequisites
- Flutter SDK 3.7.2 or later (project pins environment: sdk: '>=2.19.2 <3.0.0')
- macOS with Xcode for iOS, or Android SDK for Android (or both)

### Setup

git clone https://github.com/nanathedev45/ledger.git
cd ledger
flutter pub get

### Run

flutter devices                              # list connected devices
flutter run -d <device-id>                   # Android, iOS, macOS, Windows, Linux, or web

### Build

flutter build apk --release                  # Android APK
flutter build ipa --release                  # iOS IPA (requires signing setup)

### Test

flutter test                                 # run all tests
flutter test test/reports/reports_test.dart  # just reports
flutter test test/ml/financial_profile_test.dart

### Analyze

flutter analyze                              # static analysis (0 issues expected)

---

## Currency

Currently hardcoded as **Ghanaian Cedi (GH₵)** in lib/utils/currency_format.dart and in every display site. A CurrencyConfig refactor (symbol, decimal places, locale-aware separators) is planned but not blocking — all occurrences are string literals, easily grepped and replaced.

---

## Known limitations

- **Local, encrypted storage.** AES-GCM protects the SQLite snapshot using a device key held by platform secure storage. The web secure-storage implementation is origin-bound; deploy the web app over HTTPS.
- **No backdating.** You can only log transactions at "now." Reports for past days therefore show flat bars until backdating is added.
- **Charts are minimal.** The bar chart shows bars only; labels are dropped below a certain bar width (e.g., the 30-day monthly chart). No line charts, no pie charts.

---

## Roadmap

Roadmap items, in suggested order:

1. **Backdating** — date picker in the amount dialog
2. **Category breakdown in reports** — wire existing category totals into report screens
3. **Bottom navigation bar** — promote 3–4 screens; drawer for the rest
4. **Currency config** — configurable symbol and decimal places
5. **Month axis labels** on the monthly bar chart

---

---

## License

Personal project. No license specified — treat as all rights reserved unless explicitly stated.

---

## Acknowledgments

Built with Flutter (https://flutter.dev). Charts hand-rolled. No design system used — Material 3 widgets from the SDK only.

The financial archetypes and advice text are inspired by common patterns in budget apps (YNAB, Copilot Money, Mint), interpreted through a rule-based classifier. The engine is deliberately **transparent** — every signal and every score is inspectable and editable in lib/ml/financial_profile.dart.
