<p align="center"><img src="docs/icon.png" width="128" height="128" alt="zStore icon"></p>

# zStore

> [!WARNING]
> **This project is not actively maintained.** It's shared as is. Issues are turned off, pull requests may go unanswered, and a change by Apple, AltStore or LiveContainer can break it at any time.

[AltStore Classic](https://github.com/altstoreio/AltStore) running inside [LiveContainer](https://github.com/LiveContainer/LiveContainer), installed as a single app. It refreshes through a stock AltServer on the same Wi-Fi or over USB, so it doesn't need a loopback VPN.

It also:

- fixes the `-20970` sign-in error ([AltSign #68](https://github.com/rileytestut/AltSign/pull/68))
- installs apps from your sources straight into LiveContainer, where they don't count toward your Apple ID's app limit
- refreshes when you open it near AltServer
- finds your device's UDID by itself, or lets you pick your device by name if several have the same chip
- tells you when a new version is out, by asking GitHub for the latest release when it opens
- copies diagnostics without your Apple ID or UDID (Settings > Copy Diagnostics)

## Install

You need a computer with [AltServer](https://altstore.io) and [iloader](https://github.com/nab138/iloader) 2.4.8 or later.

1. Download `zStore.ipa` from [Releases](../../releases/latest).
2. In iloader, sign in, choose **Import IPA** and select the file. To update, import a newer IPA the same way.
3. Open zStore, tap the store icon in the toolbar and allow local network access.
4. With AltServer running, sign in with the Apple ID you used in iloader. This also gives LiveContainer the certificate it needs to run apps.
5. Open zStore near AltServer at least once every 7 days. To refresh without opening it, create a daily automation in Shortcuts that runs "Refresh All Apps".

Don't use AltServer's "Install AltStore" to update zStore. It installs regular AltStore instead.

## Tested with

| | |
|---|---|
| iPhone | iOS 27: installs, signs in and refreshes |
| AltServer | 1.8.7 for Mac |
| iloader | 2.4.8 |

AltServer for Windows, iPads and other iOS versions haven't been tested.

## Build

Requires Xcode 16.2 to 16.4.

```sh
git clone --recurse-submodules https://github.com/RazvanO2/zStore.git
cd zStore
./build.sh
```

This creates `build/zStore.ipa` from this repository and a pinned LiveContainer build. To publish a release, change `ZSVersion` in `AltStore/Info.plist` and push a matching tag, such as `v1.1`.

The code still uses the names AltStore and SideStore internally. LiveContainer, AltServer and existing databases find things by those names, so renaming them would break the app.

## Credits and license

zStore is a modified version of AltStore by Riley Testut and contributors, packaged with LiveContainer by its contributors. It isn't affiliated with or endorsed by AltStore, LiveContainer, SideStore or iloader.

Licensed under the [GNU AGPLv3](LICENSE), like AltStore and LiveContainer.
