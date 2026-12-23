# Installing this build on an iPhone or iPad from Windows

This repo publishes an **unsigned** IPA on its Releases page. That means it is not signed by
anybody, and it cannot be installed by itself: AltStore or SideStore signs it on your behalf
with your own **free Apple ID**, straight from a Windows PC. No Mac and no paid Apple developer
account are needed.

Two things to know before you start, because they come from Apple and nothing here can avoid
them:

- A free Apple ID signs apps for **7 days**. After that the app stops opening until it is
  refreshed. Your library, downloads and settings stay on the device; only the signature lapses.
- A free Apple ID can have **3 sideloaded apps** at a time and registers about **10 app IDs a
  week**.

## Option A — AltStore (simplest setup, needs the PC once a week)

1. On Windows, install **iTunes** and **iCloud** from apple.com, not from the Microsoft Store.
   AltServer talks to the device through them, and the Store versions do not work.
2. Download **AltServer** for Windows from altstore.io, install it, and run it. It sits in the
   system tray.
3. Connect the iPhone or iPad by USB, unlock it, and tap **Trust** on the device.
4. AltServer tray icon -> **Install AltStore** -> pick your device -> enter your Apple ID and
   password. If the account has two-factor on, it asks for the 6-digit code.
5. On the device: **Settings -> General -> VPN & Device Management** -> tap your Apple ID ->
   **Trust**.
6. Turn on **Developer Mode**: Settings -> Privacy & Security -> Developer Mode -> on -> restart
   the device and confirm.
7. Download the IPA from this repo's **Releases** page, then open **AltStore -> My Apps -> +**
   and choose the IPA.
8. To keep it alive, leave AltServer running on the PC with the phone on the same Wi-Fi; AltStore
   refreshes in the background, or you can tap **Refresh All** with the device plugged in.

## Option B — SideStore (harder setup, refreshes without the PC)

SideStore does the same job but refreshes on the device over its own local VPN, so the PC is
only needed for the first install.

1. Install **iTunes** and **iCloud** from apple.com on Windows, as above.
2. Follow SideStore's Windows guide to install SideServer, generate a **pairing file** from the
   connected device, and install SideStore onto the device.
3. In SideStore, import the pairing file and let it install its VPN profile.
4. Open the IPA from **Files** -> Share -> **SideStore**.
5. Refresh from inside SideStore whenever it is due; no PC needed.

## When the 7 days run out

The app stops launching (iOS says it cannot verify the app, or it closes on open). Nothing is
lost. Refresh it:

- AltStore: open AltStore with the PC running AltServer and the device on the same Wi-Fi, tap
  **Refresh All**. If it has been lapsed for a long time, plug the device in and refresh from
  AltServer.
- SideStore: open SideStore and tap **Refresh All**.

## Notes about this particular build

- It is built by GitHub Actions with signing switched off, from the upstream source at
  https://github.com/maanya145/BitChord-iOS (GPLv3). The licence and credits are unchanged.
- Because it is unsigned at build time, the app is signed later by AltStore/SideStore with your
  own certificate. Anything that needs a specific entitlement or App Group (the widget, the
  share extension, push) may not work in a sideloaded build.
- Google sign-in for your YouTube Music library has not been tested in a sideloaded build. The
  app plays without signing in.
- Keep the app open in the foreground for listening; iOS suspends background audio for sideloaded
  builds in some cases.
