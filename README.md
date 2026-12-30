# CloakLite

A small web browser for iPhone and iPad, made with SwiftUI and `WKWebView`.
It has an address bar, web search, back and forward, home, reload, share,
tabs, and a proxy setting.

## What it does

- Loads web addresses. Text without a dot goes to DuckDuckGo search.
- Shows page loading progress.
- Tabs: open many tabs. Each tab keeps its own page and its own back and
  forward history. The bottom bar shows the number of open tabs.
- Tab overview: tap the tab count button to see all tabs in a grid.
  Tap a card to open that tab. Tap the xmark on a card to close it.
  Tap "New Tab" to open a new tab. The `+` button in the bottom bar opens
  a new tab too.
- Proxy: tap the gear button next to the address bar. Turn on "Use proxy"
  and enter a proxy address. These forms work:
  - `proxy.example.com:8080` (HTTP proxy)
  - `http://proxy.example.com:8080` (HTTP proxy)
  - `socks5://proxy.example.com:1080` (SOCKS5 proxy)

  The app saves the address and applies it with the iOS 17 WebKit setting
  `WKWebsiteDataStore.proxyConfigurations`. All tabs use the shared web
  data store, so every tab's web view uses the proxy. Open pages reload
  when you save. If the field is off or empty, the app uses the normal
  network of the iPhone or iPad.
- Shows a start screen and a simple error screen with "Try again" and "Close".
- Opens `target="_blank"` links in the same tab.
- Opens `mailto:` and `tel:` links in their own apps.
- Supports swipe back and forward gestures.

## What it does not do

- It has no CloakBrowser fingerprint changes. On iOS, WebKit controls the
  browser engine, and Apple rules do not allow other engines.
- It has no proxy login and password, proxy bypass list, history list,
  or bookmarks.

## Run it

You need a Mac with Xcode 16 or newer. The app needs iOS 17 or newer.

1. Open `CloakLite.xcodeproj` in Xcode.
2. Select the **CloakLite** scheme and an iPhone simulator.
3. Press **Run** (Cmd+R).
4. To run on a real iPhone: open the CloakLite target, go to
   **Signing & Capabilities**, select your team, and change the bundle
   identifier (`com.example.CloakLite`) to your own value.

## GitHub Actions build

GitHub builds the app for you. The workflow is in
`.github/workflows/build.yml`. It runs on every push to `main`. You can
also start it by hand: open the **Actions** tab, select **Build CloakLite**,
and press **Run workflow**.

The workflow builds two things:

- The app for the iOS Simulator (Debug, no signing).
- The app for iPhone (Release, no signing), packed as
  `CloakLite-unsigned.ipa`.

After the build, the workflow adds the IPA to a release named
**Latest unsigned build**. To download the unsigned IPA:

1. Open the **Releases** page of the repository.
2. Open the release named **Latest unsigned build**.
3. Press `CloakLite-unsigned.ipa` under **Assets**.

You do not need to sign in to GitHub for this.

The IPA has no signature. An iPhone does not install it as it is. You must
sign it with your Apple ID or your developer certificate first, for example
with Xcode or a sideload tool.

## Change the app name

1. Rename the `CloakLite` folder.
2. In Xcode, rename the project and target, or edit `project.pbxproj`.
3. Change `INFOPLIST_KEY_CFBundleDisplayName` and
   `PRODUCT_BUNDLE_IDENTIFIER` in the target build settings.

## Files

| File | Purpose |
| --- | --- |
| `CloakLite/CloakLiteApp.swift` | App entry point |
| `CloakLite/BrowserView.swift` | Root view with the tab store, and the screen for one tab |
| `CloakLite/BrowserTab.swift` | One tab: `WKWebView`, navigation state, delegates |
| `CloakLite/TabStore.swift` | List of open tabs, the selected tab, and proxy application |
| `CloakLite/TabOverviewView.swift` | Tab overview grid and tab cards |
| `CloakLite/ProxySettings.swift` | Saved proxy address and parsing into a `ProxyConfiguration` |
| `CloakLite/ProxySettingsView.swift` | Proxy settings sheet |
| `CloakLite/WebView.swift` | SwiftUI wrapper for `WKWebView` |
| `CloakLite/StartPageView.swift` | Start screen |
| `CloakLite/ErrorView.swift` | Error screen |
| `Info.plist` | Allows `http://` pages inside the web view |
| `CloakLite/Assets.xcassets` | App icon |

## App Store note

The app uses `NSAllowsArbitraryLoadsInWebContent` so that it can open
`http://` pages like a normal browser. The App Store asks for a reason for
this key. Say that the app is a web browser and must open web pages.
