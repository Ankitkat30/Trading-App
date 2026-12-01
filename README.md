# 021 Trade — Real-Time Indian Equity Trading App

A production-quality Flutter trading application built with **Clean Architecture**, **Cubit/BLoC** state management, **integer-paise financial precision**, **Hive** offline persistence, and a **centralized real-time `MarketDataEngine`** capable of 50+ ticks/sec stress mode with selective widget rebuilds.

---

## 1. Project Overview

021 Trade simulates an Indian NSE equity trading platform (₹10,00,000 starting capital) across 10 blue-chip NSE stocks (`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`). Every screen subscribes to a single centralized market data stream, ensuring consistent Last Traded Prices (LTP), exact financial calculations, and persistent state across restarts.

---

## 2. Features

- **Live Market Overview & Stock Detail Chart**: Real-time price updates for all 10 stocks, market breadth summary (advancers/decliners), live ticks/sec counter, green/red directional flash animations, and a **Stress 50+** toggle for 60+ ticks/sec stress testing. Tapping any stock opens `StockDetailPage` (`/stock/:symbol`) featuring an interactive `CustomPainter` price chart (`1D`, `1W`, `1M`, `1Y` timeframes + touch scrubbing), Market Stats, Your Position card, and an Upstox-style **Profit & ROI Calculator** (`TradeCalculatorSheet`).
- **Multi-Watchlist Management**: Create, rename, and delete watchlists with confirmation; add stocks from the 10-stock picker (duplicate prevention per watchlist, allowed across different watchlists); drag-and-drop reordering with immediate persistence; symbol-keyed rows.
- **Buy/Sell Order Ticket & Confirmation**: Live-updating LTP and estimated order value, strict whole-number quantity validation, atomic execution across Wallet, Holdings, and Orders with rollback on failure, duplicate-submit protection, and a full Order Confirmation screen.
- **Holdings / Portfolio**: Real-time unrealized P&L per holding and aggregate portfolio summary (Invested, Current Value, Total Unrealized P&L, P&L %), deterministic sorting via bottom sheet (P&L descending, Symbol, Market Value), and automatic removal when quantity reaches zero.
- **Order History & Wallet**: Persistent executed order ledger with drill-down details and a simulated INR wallet (`₹10,00,000.00` initial balance) with **Add Funds** support in Profile.
- **In-App Trade Notifications**: Real-time top slide-down execution banner on Buy/Sell orders (swipeable to dismiss), Notification Bell with live unread badge, dedicated `NotificationsPage` (auto-marks all read on open), and phone-scoped notification persistence.
- **Upstox-Style Onboarding, Profile & Phone-Scoped Persistence**:
  - 10-digit Indian mobile login -> Demo OTP (`123456`) -> 6-digit Trading PIN setup & real device Biometric unlock (`local_auth`: Face ID / Touch ID / Android BiometricPrompt).
  - App-reopen lock screen (`AppLockPage`) with native 6-digit PIN input, Forgot PIN (OTP reset), and real Biometric unlock.
  - All user data (Watchlists, Wallet, Holdings, Orders, Notifications) is persisted per phone number across restarts and logouts.
- **NSE / BSE Exchange Selector, Branding & Themes**: Switch between `NSE` / `BSE` in Market, custom `021 Trade` app icon and branded launch splash, Light & Dark themes with compact Poppins typography and tabular numerals (`FontFeature.tabularFigures()`), and edge-to-edge system navigation bar matching.

---

## 3. Technology Stack

| Layer | Technology |
| :--- | :--- |
| Framework | Flutter (Stable) & Dart 3 |
| State Management | `flutter_bloc` (Cubit + `BlocSelector`) & `equatable` |
| Dependency Injection | `get_it` |
| Navigation | `go_router` (`StatefulShellRoute.indexedStack`) |
| Local Persistence | `hive_flutter` (JSON boxes) & `shared_preferences` (UI settings) |
| Formatting | `intl` (`en_IN` Indian numbering format) |
| Biometrics | `local_auth` (Face ID, Touch ID, Android BiometricPrompt) |
| Testing | `flutter_test`, `integration_test`, `mocktail`, `bloc_test` |
| Static Analysis | `flutter_lints` |

---

## 4. Architecture Explanation

The project follows **Clean Architecture** with **feature-first** organization:

- **Presentation**: Pages, small reusable widgets, and feature-scoped `Cubit` + immutable `State` classes. Zero business logic or `setState()` in widgets.
- **Domain**: Pure entities (`Stock`, `StockPrice`, `Watchlist`, `Holding`, `TradeOrder`), repository interfaces, and `ExecuteOrderUseCase` (atomic transaction coordinator).
- **Data**: Local data sources (Hive / SharedPreferences), JSON models with defensive parsing, and repository implementations returning `AppResult<T>`.
- **Core**: Centralized `MarketDataEngine`, `MockMarketFeed`, `PersistenceService`, `DecimalUtils`, `CurrencyFormatter`, `Validators`, and typed `AppFailure` / `AppException`.

---

## 5. Folder Structure

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── di/injection_container.dart
│   ├── router/
│   │   ├── app_router.dart
│   │   └── route_names.dart
│   └── theme/
│       ├── app_colors.dart
│       ├── app_dimensions.dart
│       ├── app_text_styles.dart
│       └── app_theme.dart
├── core/
│   ├── constants/
│   ├── error/
│   ├── services/
│   │   ├── biometric_service.dart
│   │   ├── market_data_engine.dart
│   │   ├── mock_market_feed.dart
│   │   └── persistence_service.dart
│   ├── utils/
│   │   ├── currency_formatter.dart
│   │   ├── date_formatter.dart
│   │   ├── decimal_utils.dart
│   │   └── validators.dart
│   └── widgets/
├── features/
│   ├── holdings/
│   ├── market/
│   ├── orders/
│   ├── profile/
│   ├── splash/
│   ├── wallet/
│   └── watchlist/
└── shared/
    ├── models/app_result.dart
    └── widgets/
```

---

## 6. Market Data Engine Explanation

`MarketDataEngine` is registered as a singleton in `get_it` and started once in `main.dart`.

```text
MockMarketFeed ──► MarketDataEngine (Single Source of Truth)
                        │
                        ├── MarketRepository ──► MarketCubit ──► MarketOverviewPage / Watchlist / Holdings
                        ├── watchSymbol(sym) ──► OrderTicketCubit
                        └── getStockPrice(sym) ► ExecuteOrderUseCase (submission-time LTP)
```

- **Normal Mode**: Updates 4 stocks in round-robin every 600ms.
- **Stress Mode**: Updates all 10 stocks every 150ms (~66.7 ticks/sec overall, ~6.7 ticks/sec per stock).
- **Tab Navigation**: `StatefulShellRoute.indexedStack` + root-provided Cubits ensure switching tabs never restarts or duplicates the feed.

---

## 7. State Management Approach

- Separate Cubits per feature (`MarketCubit`, `StockDetailCubit`, `WatchlistCubit`, `OrderTicketCubit`, `HoldingsCubit`, `WalletCubit`, `OrderHistoryCubit`, `NotificationCubit`, `AuthCubit`).
- Immutable `Equatable` states with `List.unmodifiable` / `Map.unmodifiable`.
- Selective subscriptions via `BlocSelector` keyed by `stock.symbol` so only the affected stock row rebuilds on a tick.

---

## 8. Decimal Precision Strategy

- **Zero `double` arithmetic** in financial calculations.
- All monetary values are stored and computed in **integer paise** (`₹125.50 = 12550 paise`).
- `DecimalUtils` uses `BigInt` intermediate arithmetic with **half-up rounding** for weighted average cost and basis-point (`100 bps = 1.00%`) P&L percentages.
- `CurrencyFormatter` formats integer rupees with `intl` (`en_IN`) and appends exact 2-digit paise (e.g., `₹1,25,500.50`).

---

## 9. Persistence Strategy

- **Hive** stores watchlists, wallet balance, holdings, and executed orders as JSON strings (zero codegen, resilient to corrupted data).
- **SharedPreferences** stores lightweight UI preferences (`theme_mode`, `active_watchlist_id`).
- Startup sequence in `main.dart`: `WidgetsFlutterBinding.ensureInitialized()` -> `PersistenceService.init()` -> `configureDependencies()` -> `MarketDataEngine.start()` -> `runApp()`.

---

## 10. Performance Optimization & Measured Verification

- **Selective Rebuilds**: Each `MarketStockTile`, `WatchlistStockTile`, and `HoldingTile` uses `BlocSelector<MarketCubit, MarketState, StockPrice?>` for its own symbol.
- **Stable Symbol Keys**: All list items use `ValueKey(symbol)` (never list indices), preventing price misbinding during drag-and-drop reordering.
- **Filtered Holdings Updates**: `HoldingsCubit` skips sorting and state emission when incoming ticks do not affect any held stock.
- **Tabular Figures**: `FontFeature.tabularFigures()` prevents horizontal layout jitter during rapid price ticks.
- **Declarative Flash**: `PriceFlashWidget` uses `TweenAnimationBuilder` keyed on tick sequence without `setState()`.
- **Measured Automated Proof** (`test/unit/performance_verification_test.dart`):
  - **Stress Mode**: Emits and delivers `>= 50` ticks/sec overall (`>= 5` ticks/sec per stock) with `0` dropped snapshots (`receivedSnapshots == totalSnapshotsEmitted`).
  - **Zero Unrelated Rebuilds**: Emitting 10 consecutive ticks for `RELIANCE` triggers `10` rebuilds on `RELIANCE` and **`0` extra rebuilds** on `TCS` and `INFY`.

---

## 11. Setup Instructions

No backend, API keys, or environment variables required.

```bash
flutter pub get
```

---

## 12. Run Instructions

```bash
flutter run
```

---

## 13. Test Instructions

Run static analysis, unit/widget tests, and end-to-end integration tests:

```bash
flutter analyze
flutter test
flutter test integration_test/app_flow_test.dart
```

---

## 14. Screenshots & Walkthrough Video

- **Walkthrough Video**: [Watch End-to-End Demo on Google Drive](https://drive.google.com/file/d/1k3ghuBgQOe1kU2P0W8zbP4_qye_g5lih/view?usp=sharing)

| Screen 1 | Screen 2 | Screen 3 | Screen 4 |
| :---: | :---: | :---: | :---: |
| ![Screenshot 1](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.00.06.png) | ![Screenshot 2](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.00.23.png) | ![Screenshot 3](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.00.30.png) | ![Screenshot 4](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.00.36.png) |

| Screen 5 | Screen 6 | Screen 7 | Screen 8 |
| :---: | :---: | :---: | :---: |
| ![Screenshot 5](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.00.42.png) | ![Screenshot 6](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.00.47.png) | ![Screenshot 7](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.00.58.png) | ![Screenshot 8](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.01.09.png) |

| Screen 9 | Screen 10 | Screen 11 | Screen 12 | Screen 13 |
| :---: | :---: | :---: | :---: | :---: |
| ![Screenshot 9](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.01.14.png) | ![Screenshot 10](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.01.16.png) | ![Screenshot 11](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.01.23.png) | ![Screenshot 12](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.01.27.png) | ![Screenshot 13](docs/screenshots/Simulator%20Screenshot%20-%20iPhone%2017%20Pro%20-%202026-12-01%20at%2014.01.35.png) |

---

## 15. Known Limitations

- Market prices are simulated locally via `MockMarketFeed` and reset to `StockConstants.masterStocks` initial prices on app restart (while watchlists, wallet, holdings, orders, and notifications persist per phone number).
- All orders execute as market orders at the current `MarketDataEngine` LTP.
- Device biometrics (`local_auth`) require enrolled Face ID / Touch ID / fingerprint on a physical device or configured emulator; simulators without enrolled biometrics fall back cleanly to the 6-digit PIN.

---

## Git Commit Plan

1. `chore: initialize project dependencies, lints, and clean architecture scaffold`
2. `feat(core): add exact-paise DecimalUtils, CurrencyFormatter, theme, and router`
3. `feat(market): implement centralized MarketDataEngine, MockMarketFeed, and stress mode`
4. `feat(watchlist): add multi-watchlist CRUD, stock picker, drag-reorder, and Hive persistence`
5. `feat(orders): implement atomic ExecuteOrderUseCase, Wallet, OrderTicket, and Confirmation`
6. `feat(holdings): add Portfolio summary, live P&L, and deterministic sorting`
7. `test: add unit, widget, and end-to-end integration tests`
8. `docs: add architecture, performance, and walkthrough documentation`

---

## Submission Checklist

- [x] `flutter analyze` passes with 0 issues
- [x] Unit, widget, and integration tests pass
- [x] `flutter pub get` & `flutter run` work without external setup
- [x] Zero `setState()`, Provider, or GetX usage
- [x] Integer-paise exact arithmetic across all financial flows
- [x] Persistence verified across app restarts

---

## Walkthrough Video Script (2–3 Minutes)

1. **Onboarding & Security (0:00–0:25)**: Splash screen -> enter 10-digit mobile number -> Demo OTP `123456` -> set 6-digit PIN (and optional Biometric unlock).
2. **Market Overview (0:25–0:55)**: Show live ticks for all 10 NSE/BSE stocks, green/red price flashes, and enable **Stress 50+** to demonstrate smooth 50+ ticks/sec updates.
3. **Watchlist (0:55–1:30)**: Create a new watchlist, add `RELIANCE` and `TCS`, drag-and-drop reorder them, and show identical LTPs updating in real time.
4. **Buy Order & Confirmation (1:30–2:05)**: Tap `RELIANCE` -> Quote sheet -> `BUY` -> enter quantity, review payment breakdown, submit Buy order, and inspect the Order Confirmation receipt.
5. **Portfolio, Partial Sell & Profile (2:05–2:45)**: Open Portfolio, verify aggregate Invested/Current/P&L and sorting, tap `RELIANCE` to sell via the Sell bottom sheet, and show Profile (**Add Funds**, Biometric/PIN settings, **Logout**).
