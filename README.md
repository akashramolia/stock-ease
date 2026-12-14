# StockEase – simple stock management app (Flutter)

Works fully offline. All data is saved on the phone (SQLite).

## First-time setup (run once)

Open a terminal in `D:\Akash\StockManagement` and run:

```
flutter create --org com.akash --project-name stock_ease --platforms android,ios .
flutter pub get
flutter run
```

`flutter create .` only adds the missing Android/iOS folders. It does not touch the `lib` code.

To show the name **StockEase** under the app icon, open
`android/app/src/main/AndroidManifest.xml` and change `android:label="stock_ease"` to `android:label="StockEase"`.

## Build for Play Store

```
flutter build appbundle --release
```

## Modules

| Tab | What it does |
|---|---|
| Home | Stock value, today's sales/purchase, you will get/give, 7-day chart, low stock, quick Sell/Buy |
| Items | Item list, prices, stock, stock ledger (every IN/OUT), stock adjustment |
| Orders | Sales orders and purchase orders. "Give now / Got goods now" = direct sell/buy. "Deliver later / Receive later" = order |
| Parties | Customers and suppliers with Khatabook-style ledger, payments in/out |
| More | Reports, Payments, Work Orders (turn on in Settings), Settings |

## Code layout

```
lib/
  main.dart                 app start
  theme.dart                colours and styles
  utils.dart                money/date formatting, dialogs
  data/models.dart          Item, Party, Order, Payment, WorkOrder ...
  data/db.dart              SQLite tables and all queries
  widgets/                  shared UI pieces and pickers
  screens/                  all screens, grouped by module
```

## How stock and money are calculated

- Stock of an item = sum of all its stock entries (opening, purchase, sale, adjust, work order).
- Party balance = old balance + sales − purchases − money received + money given.
  Positive = you will get. Negative = you will give.
- Cancelling a completed order reverses its stock and its payments.
