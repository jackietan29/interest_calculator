# Interest Calculator

A Flutter app for calculating scheduled investment interest payouts.

## Features

- Enter a placed date, amount, investment term, and interest rate
- Choose whether payouts happen every few months or every few years
- View each payout date with the calculated interest amount
- See the total interest amount for the full schedule

## How the calculation works

- Interest is **simple and non-compounding**. Every whole payout period earns
  `amount x rate / 12 x months in the period`; the principal is not modelled.
- Money is held as **integer sen**. Each payout is rounded once, and the total is
  the sum of those rounded payouts, so the rows always add up to the total.
- Payouts land on the **15th** of the target month when the placed date is on or
  before the 15th, and on the **last day** of that month otherwise.
- The schedule only pays **whole periods**. When the term does not divide evenly
  (a 12-month term paying every 5 months), the leftover months earn nothing and
  the app says so rather than dropping them silently.
- Input limits live in `lib/services/interest_rules.dart`, which is the single
  source of truth for both the form validators and the calculation.

## Requirements

- Flutter 3.50 or later (Dart 3.14+)

This project uses [`package:material_ui`](https://pub.dev/packages/material_ui)
rather than the in-framework `package:flutter/material.dart`, which is
[deprecated as of Flutter 3.50](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui).

## Getting Started

1. Install Flutter
2. Run `flutter pub get`
3. Run `flutter run`

## Quality Checks

- `flutter analyze`
- `flutter test`

## Android build

Versions are kept in step with what the Flutter SDK's own project template
ships (see `gradle_utils.dart` in `flutter_tools`):

| Tool | Version |
|---|---|
| Gradle | 9.5.0 |
| Android Gradle Plugin | 9.3.1 |
| Kotlin | 2.4.20 |
| Java | 17 |

`android/gradle.properties` sets `android.builtInKotlin=false` and
`android.newDsl=false`. These match the current Flutter template defaults, so
leave them alone until Flutter's template changes them.

The app module does not apply the Kotlin Gradle Plugin (KGP). As long as
`android.builtInKotlin=false`, the Flutter Gradle Plugin applies
`kotlin-android` to the app module itself, resolving it from the
`org.jetbrains.kotlin.android` declaration in `android/settings.gradle.kts`,
which is why that declaration stays. Applying `id("kotlin-android")` in
`android/app/build.gradle.kts` makes the build warn that it "will cause build
failures in future versions of Flutter", so leave it out, exactly as Flutter's
template does. Switching to `android.builtInKotlin=true` would also drop the
settings declaration, but the template has not made that move yet.

Kotlin JVM target is set through the `kotlin { compilerOptions { } }` block.
The older `kotlinOptions` block inside `android { }` is a hard error under
AGP 9 / Kotlin 2.4, because it forces the build script onto the deprecated
`BaseAppModuleExtension`.

## Known tech debt

- A release build falls back to **debug signing** when `android/key.properties`
  is absent (see `android/app/build.gradle.kts`), which can quietly produce an
  unshippable APK. Consider failing the build instead.
- The term is entered in **whole years** while payouts are in months, so an
  18-month deposit cannot be expressed. Making the term months-based would also
  remove most uneven-term cases.
- `lib/screens/interest_calculator_screen.dart` is ~715 lines holding the form,
  the results table and the results list; worth splitting into widgets.
