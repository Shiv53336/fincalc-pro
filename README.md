# FinCalc Pro

Tax, loan, savings and salary calculators for India, for FY 2026-27 (1 April 2026 to 31 March 2027).

- 25 tools, from income tax in both regimes to a loan prepayment table
- Works offline, and what people type stays on their phone
- PDF reports for tax, SIP, EMI and prepayment
- One-time Premium purchase, and ads in the free version

For Android phones, in India at first. The iPhone app isn't supported yet: the `ios` folder is there, but it was never built, which needs a Mac, and it has no ad number of its own.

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

## Build on GitHub

`.github/workflows/build-apk.yml` runs the checks and builds the app for Android 16 (level 36), which Google Play asks for. It starts on a push to a `claude/` branch, unless the commit says `[skip ci]`.

- **Without signing keys** it makes a test app to put on a phone, and opens it once on an Android 16 emulator. It installs beside the real app as “FinCalc Test”, always shows Google's test ads, and Google Play doesn't take it.
- **With signing keys** it also makes the signed files for Google Play. Upload the one ending in `.aab`.

### Signing keys, once

If this app was ever uploaded to Google Play, use the key from then. Otherwise make one on your own computer:

```
keytool -genkeypair -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Keep the file and its password somewhere safe, and never put them in this repository, which anyone can read. Then add four secrets on GitHub, under Settings > Secrets and variables > Actions:

- `KEYSTORE_BASE64`: the file as text. On Windows, in PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks")) | Set-Clipboard`. On Linux: `base64 -w 0 upload-keystore.jks`. On a Mac: `base64 -i upload-keystore.jks | pbcopy`.
- `KEY_ALIAS`: `upload`
- `STORE_PASSWORD` and `KEY_PASSWORD`: the password you chose

### Each upload

Raise the number after the plus in `version:` in `pubspec.yaml`. Google Play refuses a number it has seen before. Change `AppInfo.version` too when the first part changes.

## Each new tax year

- Slabs, rebate, surcharge and limits: `lib/engine/tax_engine.dart` and `lib/engine/tax_input.dart`
- PF, gratuity, NPS and capital gains: `lib/engine/finance.dart`
- PPF and Sukanya rates, set every three months: `lib/screens/ppf_calculator.dart` and `ssy_calculator.dart`

## Privacy policy page

The policy is in `lib/screens/privacy_screen.dart` and, word for word, in `privacy_policy.html`. A test compares them, and checks that both carry the app's name.

Google Play needs it at a web address. To put it on GitHub Pages, copy `privacy_policy.html` as `index.html` to a branch called `gh-pages` with nothing else in it. Then choose that branch under Settings > Pages > Deploy from a branch. The address holds the repository's name and is not passed on when the repository is renamed, so rename first.
