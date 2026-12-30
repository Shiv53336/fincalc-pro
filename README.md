# FinCalc Pro

Tax, loan, savings and salary calculators for India, for FY 2026-27 (1 April 2026 to 31 March 2027).

- 25 tools, from income tax in both regimes to a loan prepayment table
- Works offline, and what people type stays on their phone
- PDF reports for tax, SIP, EMI and prepayment
- One-time Premium purchase, and ads in the free version

## Run it

Needs Flutter 3.50 or newer.

```
flutter pub get
flutter run
```

Debug builds show Google's test ads. Only a release build uses the real ad number.

## Check it

```
flutter analyze --no-fatal-infos
flutter test
```

The sums are in `lib/engine/` with no screens in them, and `test/` checks them against answers worked out separately. `test/layout_test.dart` opens every page on small and large phones, with large text and in dark mode.

## Build for Google Play

1. Raise the number after the plus in `version:` in `pubspec.yaml`. Google Play refuses a number it has seen before. Change `AppInfo.version` too when the first part changes.
2. Set `KEYSTORE_PATH`, `KEY_ALIAS`, `KEY_PASSWORD` and `STORE_PASSWORD`.
3. `flutter build appbundle`

## Each new tax year

- Slabs, rebate, surcharge and limits: `lib/engine/tax_engine.dart` and `lib/engine/tax_input.dart`
- PF, gratuity, NPS and capital gains: `lib/engine/finance.dart`
- PPF and Sukanya rates, set every three months: `lib/screens/ppf_calculator.dart` and `ssy_calculator.dart`

The privacy policy is in `lib/screens/privacy_screen.dart` and, word for word, in `privacy_policy.html`.
