## Unreleased

## 2.3.12

### Changed

- Native SDKs: RevnixSDK-iOS 2130345 → 7c6ce9f, RevnixSDK-Android 0c547f5 → 56f5699.

## 2.3.11

### Changed

- Native SDKs: RevnixSDK-iOS 3555755 → 2130345, RevnixSDK-Android ba61e69 → 0c547f5.

## 2.3.10

### Added

- Block paywalls can branch between intro screens. A `next` block with `goto` set to a screen number opens that screen, and `goto: "paywall"` opens the paywall. `back` returns to the screen the customer came from. Text, image and button blocks gain `goto`, `BlockRenderContext` gains `screenHistory`, and `revnixStepScreen` holds the rule.
- `RevnixCustomerCenter` shows active entitlements, restores purchases and runs the cancel flow with an optional save offer. New `cancelReasons()`, `showManageSubscriptions()`, `canReplaceWith(productIds)` and `purchase(productId, replace: true)` (Android only).
- `redeemWebPurchase(linkOrCode)` gives a purchase made on a Revnix paywall link to the current customer. Pass the link your app was opened from the link's Open button, or the bare `rvx_web_` code. It returns false when the link carries no Revnix code. A code another customer already redeemed throws `RevnixPurchaseBlockedException`. Needs native SDKs that have it (the next RevnixSDK-iOS and RevnixSDK-Android release) and the `/v1/web-purchases/redeem` route on the server.

### Changed

- Native SDKs: RevnixSDK-iOS 4b0f0e0 → 3555755, RevnixSDK-Android 07614c0 → ba61e69.

## 2.3.9

### Changed

- Native SDKs: RevnixSDK-iOS 23c083f → d05b735, RevnixSDK-Android 115a65d → 6c02083.

## 2.3.8

### Changed

- Google Play Billing Library bumped from 8.3.0 to 9.1.0. On devices where the Play Store is blocked (for example OEM kids modes) Google now reports BILLING_UNAVAILABLE instead of ERROR.
- Native SDKs: RevnixSDK-iOS b3e24eb → 23c083f, RevnixSDK-Android 3b44e71 → 115a65d.

## 2.3.7

### Added

- `checkout(productId, successUrl:, cancelUrl:)` starts a web checkout and returns the Stripe Checkout URL for your app to open. Selling digital goods through a web checkout inside an iOS or Android app is subject to App Store and Google Play rules.

### Changed

- Native SDKs: RevnixSDK-iOS 71635f0 → b3e24eb, RevnixSDK-Android 7be1d60 → 3b44e71.

## 2.3.6

### Changed

- Native SDKs: RevnixSDK-iOS 40a5a8d → 88e6fcd, RevnixSDK-Android e67e384 → 4371113.

## 2.3.5

### Changed

- Native SDKs: RevnixSDK-iOS fa26070 → 40a5a8d, RevnixSDK-Android 8386a59 → e67e384.

## 2.3.4

### Changed

- Native SDKs: RevnixSDK-iOS a377e29 → fa26070, RevnixSDK-Android d01246d → 8386a59.

## 2.3.3

### Changed

- Native SDKs: RevnixSDK-iOS de0495f → a377e29, RevnixSDK-Android 26a7446 → d01246d.

## 2.3.2

### Changed

- Native SDKs: RevnixSDK-iOS 2590b8f → de0495f, RevnixSDK-Android 26a7446 → 26a7446.

## 2.3.1

### Changed

- Native SDKs: RevnixSDK-iOS 63c7345 → 2590b8f, RevnixSDK-Android 7ebdee7 → 26a7446.

## 2.3.0

### Changed

- Native SDKs: RevnixSDK-iOS 5e9fca1 → 63c7345, RevnixSDK-Android d1919bc → 7ebdee7.

## 2.0.2

### Changed

- Native SDKs: RevnixSDK-iOS 3d082f3 → 5e9fca1, RevnixSDK-Android 93e80e0 → d1919bc.

## 2.0.1

### Changed

- Native SDKs: RevnixSDK-iOS d9dc4eb → 3d082f3, RevnixSDK-Android 7a26525 → 93e80e0.

## 2.0.0

### Changed

- Native SDKs: RevnixSDK-iOS 095c4f1 → d9dc4eb, RevnixSDK-Android 035ffb6 → 7a26525.

## 1.11.0

### Added

- `logPaywallShown(productsShown:)` and `RevnixPaywallProductShown`: the display beacon can carry the products a paywall showed (`productId`, `priceLabel`, `amountMinor`, `currency`); `RevnixPaywall` fills it from packages that have a `productId`. Omitted when empty.

### Changed

- Native SDKs: RevnixSDK-iOS 28dcb7c → 095c4f1, RevnixSDK-Android 42914f9 → 035ffb6.

## 1.10.1

### Changed

- Native SDKs: RevnixSDK-iOS 3acce2c → 2c65edf, RevnixSDK-Android 986f79d → f1b54dd.

## 1.10.0

### Added

- `Future<String> identify(String userId)`: adopts the given customer id on the device with no network call, using the native 1.9.0 `identify`. Trims the id; an empty id or one over 200 characters is ignored and the current id is returned. Your backend must still call `POST /v1/identify` with a secret key to merge the anonymous history.

### Changed

- The offline entitlement cache is not signed yet: the bundled native SDKs (1.9.0) do not verify the server's new entitlement signature. Verification arrives when the plugin next bumps its native iOS and Android SDKs.
- Native SDKs: RevnixSDK-iOS 46e92d7 → 3acce2c, RevnixSDK-Android 26255ae → 986f79d.

## 1.9.0

### Added

- `collectAdvertisingId` option on `configure` (default false, Android only): reports the Google Advertising ID as `gps_adid`. Needs `com.google.android.gms:play-services-ads-identifier` and the `AD_ID` permission in the app. With limit ad tracking on, no id is sent and a previously sent id is cleared; without the dependency no id is sent and the `diagnostics` stream reports it.

### Changed

- Native SDKs: RevnixSDK-iOS 4e83602 → 46e92d7, RevnixSDK-Android 8e29fcd → 26255ae.

## 1.8.1

### Changed

- Native SDKs: RevnixSDK-iOS 56a5ac8 → 4e83602, RevnixSDK-Android 8e29fcd → 8e29fcd.

## 1.8.0

### Added

- **Paywall blocks: onboarding screens.** A designed paywall can open on intro `screens` with progress dots, moved through by the new `next` and `back` actions, before the paywall itself; one display, one view report, and older SDKs open straight on the paywall.

### Changed

- Native SDKs: RevnixSDK-iOS d2bac3a → 56a5ac8, RevnixSDK-Android 8077d6e → 8e29fcd.

## 1.7.0

- **`deviceIntegrity` option on `configure`.** Opt in to Apple App Attest / Google Play Integrity evidence on install reports.
- **Paywall blocks: `timer`, `video`, `toggle` and the card `carousel` layout.** Countdown to a date or from when the paywall opens, a video drawn as its poster (Flutter has no built-in player), a free-trial switch that flips the selected package, and swipeable pages with dots and optional auto-advance.

### Changed

- Native SDKs: RevnixSDK-iOS ef5d1a9 → d2bac3a, RevnixSDK-Android 1b6799a → 8077d6e.

## 1.6.0

- **`flushEvents()` and `preload(placementKeys)`.** Events are now batched and persisted, and placements resolve cache-first, via the 1.6.0 natives.
- Release automation: `release.yml` lands the version bump and tags it; `publish.yml` publishes the tag to pub.dev through automated publishing.

### Changed

- Native SDKs: RevnixSDK-iOS d1979df → ef5d1a9, RevnixSDK-Android 0c952db → 1b6799a.

## 1.5.0

First release on pub.dev. Version numbers now follow the Revnix app and the
other Revnix SDKs.

- **Built-in `purchase(productId)` and `restore()`.** The plugin now runs the
  store purchase itself through StoreKit 2 / Play Billing, validates the
  receipt and grants the entitlement; `in_app_purchase` is no longer required.
  `registerPurchase` stays for apps that keep their own store plugin.
- **Native SDKs bumped** to revnix-swift 1.5.0 and revnix-kotlin 1.5.0
  (3779134). What reaches Flutter: on iOS the IDFA goes out with the install
  report when tracking is authorized; on Android install reports now carry a
  device key so restored reinstalls are counted. Device integrity evidence is in the pins but
  not exposed by this plugin yet.
- **`PlacementResolution.preview`** is now forwarded by both native bridges
  instead of always reading `false`.
- **`diagnostics` fires on iOS.** The sink was captured at `configure()`
  time, before Dart could subscribe, so the stream stayed silent.
- **Re-`configure()` cleans up.** The previous StoreKit observer is cancelled
  and the previous Play Billing connector closed instead of leaking.
- **Unexpected native failures** surface as `RevnixException` code `unknown`
  with `isRetryable: false`, not as a retryable `network` error.
- **`setAttributes` rejects booleans** on both platforms with an
  `ArgumentError` (iOS silently coerced them to `1`/`0`, Android threw).
- **`diagnostics` and `implicitPaywalls`** are shared broadcast streams, so a
  second listener's cancel no longer tears down the first.
- Dart SDK floor is now `^3.8.0` with Flutter 3.32 or later; the unused
  `plugin_platform_interface` dependency is gone.
- **README rewritten** as a landing page. The long-form guides moved to
  [revnix.io/docs/flutter](https://www.revnix.io/docs/flutter).

- **`setPushToken`.** Register the device push token for uninstall
  measurement (APNs token on iOS, FCM on Android); fire-and-forget, deduped
  per customer+token. (MS1)

- **`RevnixClient.setLocale(tag)` and localized footer links.** Forces every
  `RevnixPaywall` built afterwards into that language; the links element's
  Restore/Terms/Privacy labels now render in 43 languages.

- **iOS privacy manifest.** The plugin now bundles revnix-swift's
  `PrivacyInfo.xcprivacy` (CocoaPods `revnix_flutter_privacy` bundle; SwiftPM
  through the Revnix package) in place of the empty template, which was never
  bundled. (TP8)

- **`requestTrackingAuthorization` and `configure(attWaitTimeout:)`.** Show
  Apple's App Tracking Transparency prompt and get its status back (0–3, -1
  off iOS); the answer and, when authorized, the IDFA are stored on the
  customer. `attWaitTimeout` holds the first install report until the prompt
  is answered. (TP3)

- **`track`.** Report a custom in-app event (name + optional properties),
  recorded on the ledger as `custom.<event>`. Fire-and-forget like the other
  beacons; not for purchases. (MS8)

- **`updateSkanConversionValue(value, coarse:, lockWindow:)` and
  `configure(skan:)`** (iOS only, AT10).

- **`logAdRevenue`.** Report impression-level ad revenue from your mediation
  SDK's paid-event callback (AdMob `onPaidEvent`, AppLovin MAX
  `onAdRevenuePaid`). Fire-and-forget like the other beacons. (PT8)

- **`setAttribution`.** Hand the SDK an attribution verdict your MMP (Adjust,
  AppsFlyer, …) already reached, from that MMP's own callback, so Revnix can
  credit revenue to the right network and campaign. (PT11)

- **`getAttribution` / `onAttribution`.** The install-attribution verdict —
  which channel gets credit for this install, and the campaign fields that
  came with it — straight from the native SDK's own record.
  `getAttribution()` is a point-in-time read; `onAttribution` delivers the
  same verdict once the native SDK settles on it after cold-start install
  registration, and again whenever it later changes (de-duplicated
  natively). (AT11)

- **`getLastDeepLink`.** Reads the link the customer clicked most recently,
  straight from the native SDK's own deep-link handling, without waiting on
  a stream. Never throws; returns null when nothing has been recorded yet.

- **`resolveDeepLink`.** Unwraps a link an email service provider (Mailchimp,
  SendGrid, ...) wrapped in its own click-tracking domain, e.g.
  `https://click.mailchimp.com/track/abc` becomes
  `com.voigu.app://promo?utm_source=email&utm_campaign=summer50`. Route on
  the result and pass it to `handleDeepLink`; never throws, and a failure
  hands the input `url` back unchanged. (REV-299)

- **`onDeferredDeepLink` / `handleInstallReferrer`.** The link a customer
  clicked before installing, echoed once per install through the
  `onDeferredDeepLink` stream — exact on Android (from the install
  referrer), probabilistic on iOS (same-network click within the last hour).
  `handleInstallReferrer(referrer)` hands the raw Play Install Referrer
  string to the native Android SDK; a no-op on iOS. (REV-299)

- **On-device QR paywall preview.** `PlacementResolution.preview` and
  `revnixPreviewPlacementKey` decode a dashboard QR/link preview trigger, and
  `RevnixPaywall` refuses to purchase for that placement key. Needs the
  revnix-swift / revnix-kotlin submodule pins that recognize the preview deep
  link and forward it on `implicitPaywalls` — inert here until those land
  (the plugin bridges must then also forward `preview`; until then detect a
  preview by `placementKey`).

- **Device attribute contract.** The native SDKs now send the device facts —
  platform, OS version, app version, locale, currency, storefront, model,
  install date, SDK version, sandbox, first open — with every placement
  resolve (`X-Revnix-Device`), so targeting rules and audiences can use them
  from the first launch and the dashboard shows them on the customer as
  `device.*` attributes. `configure(device: {…})` overrides individual keys.
  Requires revnix-swift 0.3.0 / revnix-kotlin 0.3.0 (the submodules).
  (REV-268)

- **Five style fields the designs use now reach the renderer.** `translate`,
  `clipPath`, `fillSize`, `textWrap` and `filter` were named by no property on
  `BlockStyle`, so `fromJson` dropped them before the renderer ever saw them.
  `translate` is now drawn: 5 of the 25 template categories centre a pinned
  badge with `left: 50%` plus `translate: "-50% 0"`, and without the second
  half the chip sat half its own width off centre — on Flutter only, never in
  the dashboard preview the design was approved in. `clipPath`, `fillSize` and
  `filter` are decoded and reported through `onDiagnostic` (`clipPath not
  drawn`, `fillSize not tiled`, `filter not drawn`) rather than silently
  ignored, so a design that renders approximately says so in your logs.
  `textWrap` is decoded but not reported: it moves a line break, not the
  design, and half the gallery sets it.
- **`logPaywallEvent` — the six paywall interactions** (`selected`,
  `purchaseStarted`, `purchaseAbandoned`, `purchaseFailed`, `restore`,
  `error`), i.e. what the customer did BETWEEN the display and the close.
  `RevnixPaywall` sends all but the purchase outcome, which only your app can
  see. All six are pure history: over-reporting skews a report, it never
  grants or revokes access. `logPaywallShown` now resolves with the `viewId` it
  minted — hold it and pass it to `logPaywallClosed` and `logPaywallEvent` so
  the whole life of one impression threads together.
- **The selected plan is drawn from the design.** Every block carries
  `selectedStyle` and `visibility`, so a plan card can change its fill, border
  and text when its package is the selected one, and a block can be drawn only
  while selected (a filled radio dot) or only while not.
- The native SDKs are git submodules (`ios/revnix_flutter/Revnix` → RevnixSDK-iOS,
  `android/revnix-kotlin` → RevnixSDK-Android) instead of vendored copies,
  which had already drifted from upstream. Clone with
  `--recurse-submodules`. Both bridges now forward the placement's `paywall`
  as the raw wire value (upstream `paywallJSON` / `paywallJson`), so a
  designed paywall from a newer dashboard reaches Dart untouched. Until the
  package is on pub.dev, install it as a path dependency from a recursive
  clone: a pubspec `git:` dependency does not fetch submodules.
- The Swift package's iOS floor is 16.0, matching the podspec and
  revnix-swift (it said 13.0).

## 0.2.0

A/B experiments (REV-219) — parity with `revnix-swift` 0.2.0 and
`revnix-kotlin` 0.2.0, whose vendored copies are updated in step.

- `PlacementResolution.experiment` — the running experiment's sticky
  assignment (`PlacementExperiment`: `key`, `variantId`). Null when no
  running experiment covers the placement (or the server predates
  experiments); the served offering/paywall are already the variant's, so
  this is attribution metadata, not something to branch on.
- `resolvePlacement` now sends the customer id (`?customer=`) so the server
  can pin a sticky variant; older servers ignore the parameter.
- `setAttributes(Map<String, Object?>)` (REV-033) — the write half of
  audience targeting. String/num values upsert, `null` deletes. Awaits the
  write and throws on failure, unlike the fire-and-forget beacons, since the
  next `resolvePlacement` may depend on it. `email`/`username` are reserved
  (secret key only) and a server-set attribute cannot be changed from a
  device; both reject the whole batch.

## 0.1.0

Initial release — feature parity with `revnix-swift` 0.1.0 and
`revnix-kotlin` 0.1.0, which this plugin bridges (vendored until they ship to
CocoaPods / Maven Central).

- `RevnixClient.configure` / `instance` — publishable-key client, one per app
- Entitlements: network-first `entitlements()` with offline cache (`stale`
  survives the channel), `cachedEntitlements()`, fail-closed `isEntitled()`,
  read-your-writes `waitForEntitlements(seq)`
- Purchases: `registerPurchase` (StoreKit 2 JWS proof path on iOS,
  purchase-token claims on Android), durable retry queue
  (`retryPendingPurchases`, `pendingPurchaseCount`); Play Billing
  acknowledgement ordering lives in the native connector
- Placements: `resolvePlacement` with remote paywall config
- Telemetry: `registerInstall`, `logPaywallShown`, `diagnostics` stream
- Typed error taxonomy (`RevnixException` subclasses) — retryable vs
  deliberate is preserved across the platform channel
