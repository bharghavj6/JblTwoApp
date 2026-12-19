# JBL Bar Remote — iOS app + Home Screen widget (no-Mac build)

A personal iOS app + interactive widget that turn **Smart Mode** and **PureVoice**
on/off on your JBL Bar 1300 over Wi-Fi (JBL One httpapi, mutual-TLS with the
bundled client cert).

> Runtime toggles only — the bar forgets them on a full reboot. This gives you a
> real Home Screen **widget / Control Center tiles** instead of the remote.

## What you get
- **App**: two toggles with live state + an IP field.
- **Home Screen widget** (small/medium): interactive buttons (iOS 17+).
- **Control Center / Lock Screen controls** (iOS 18+).
- **Siri / Shortcuts / Action button** intents.

---

## Build it with NO Mac (GitHub Actions + Sideloadly)

The repo includes a workflow that compiles an **unsigned** `.ipa` on a free cloud
macOS runner. You then sign + install it from Windows with **Sideloadly** using
your Apple ID.

### 1. Put the project on GitHub
1. Create a free GitHub account if needed, and a **new repository** (private is
   fine), e.g. `jbl-bar-remote`.
2. Upload this whole `JBLBarRemote` folder's contents to the repo — including the
   hidden `.github/` folder. Easiest in a browser: repo → **Add file → Upload
   files** → drag everything in. (If `.github` is hard to drag, use GitHub
   Desktop or `git push`; the `.github/workflows/build.yml` must end up in the
   repo for the build to run.)

### 2. Run the build
- Push to `main` triggers it automatically, or go to the **Actions** tab →
  **Build unsigned IPA** → **Run workflow**.
- When it finishes (green check, ~3–5 min), open the run → **Artifacts** →
  download **JBLBarRemote-ipa** (a zip containing `JBLBarRemote.ipa`). Unzip to
  get the `.ipa`.

### 3. Install on your iPhone from Windows (Sideloadly)
1. Install **Sideloadly** (sideloadly.io) and **iTunes** (for the USB driver) on
   your PC. Plug in the iPhone, trust the computer.
2. Open Sideloadly → drag in `JBLBarRemote.ipa` → enter your **Apple ID** →
   **Start**. It re-signs the app with your account and installs it.
3. On the iPhone: **Settings → General → VPN & Device Management** → tap your
   Apple ID → **Trust**.

**Free Apple ID limits:** the app stops launching after **7 days** (re-run
Sideloadly to refresh), and a free account allows ~3 sideloaded apps at once. A
paid Apple Developer account ($99/yr) makes it last a year. This app uses **no
App Groups / entitlements**, so a free ID signs it fine.

### 4. First run
1. Open the app once on the **same Wi-Fi** as the bar → allow the **Local
   Network** prompt (needed before the widget can reach the bar).
2. Add the widget: long-press Home Screen → **+** → "JBL Bar Toggles". Control
   Center (iOS 18): edit controls → add "JBL Smart Mode" / "JBL PureVoice".

---

## Changing the bar IP
The default is `192.168.31.232` (in `Shared/JBLConfig.swift`). The in-app IP field
updates the **app**; the **widget/controls** use the baked-in default (no App
Group on a free ID to share it). If your bar's IP differs, edit `defaultHost` in
`Shared/JBLConfig.swift`, commit, and rebuild. Best: give the bar a **DHCP
reservation** in your router so the IP never changes.

## Prefer to build on a Mac?
`brew install xcodegen && xcodegen generate && open JBLBarRemote.xcodeproj`, set
your Team on both targets, Run. (Signing is automatic there.)

## The certificate
`Shared/certs/client.p12` (password `jbl`, in `JBLClient.swift`) is the JBL One
app's client cert — required because the bar rejects the TLS handshake without it
(verified against your bar). No special privilege; cannot touch firmware. The app
accepts the bar's self-signed server cert in the URLSession delegate, which is why
`NSAllowsArbitraryLoads` is set (local IP, no DNS name to pin).

## Files
```
.github/workflows/build.yml  cloud build -> unsigned .ipa artifact
project.yml                  XcodeGen project (app + widget, no entitlements)
App/                         SwiftUI app
Widget/                      WidgetKit widget + iOS 18 controls
Shared/                      JBLClient (mTLS), JBLConfig, App Intents
Shared/certs/client.p12      bundled client certificate
```
