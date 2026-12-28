# zStore

> [!WARNING]
> **This project is not actively maintained.** It's shared as is. Issues and pull requests may go unanswered, and a change by Apple, AltStore or LiveContainer can break it at any time.

[AltStore Classic](https://github.com/altstoreio/AltStore) running inside [LiveContainer](https://github.com/LiveContainer/LiveContainer), installed as a single app. It refreshes through a stock AltServer on the same Wi-Fi or over USB, so it doesn't need a loopback VPN.

It also includes the fix for the `-20970` sign-in error ([AltSign #68](https://github.com/rileytestut/AltSign/pull/68)).

## Install

You need a computer with [AltServer](https://altstore.io) and [iloader](https://github.com/nab138/iloader) 2.4.8 or later.

1. Download `zStore.ipa` from [Releases](../../releases/latest).
2. In iloader, sign in, choose **Import IPA** and select the file. To update, import a newer IPA the same way.
3. Open zStore, tap the store icon in the toolbar and allow local network access.
4. With AltServer running, sign in with the Apple ID you used in iloader. This also gives LiveContainer the certificate it needs to run apps.
5. Tap **Refresh All** in My Apps at least once every 7 days, or automate LiveContainer's "Refresh All Apps" shortcut.

Don't use AltServer's "Install AltStore" to update zStore. It installs regular AltStore instead.

zStore finds your device's UDID by itself. It only asks for it if your Apple ID has several devices with the same chip.

## Build

Requires Xcode 16.2 or later.

```sh
git clone --recurse-submodules https://github.com/RazvanO2/zStore.git
cd zStore
./build.sh
```

This creates `build/zStore.ipa` from this repository and LiveContainer's latest nightly build.

The AltStore target's module is named `SideStore` because LiveContainer finds the embedded store's refresh intents by that name.

## Credits and license

zStore is a modified version of AltStore by Riley Testut and contributors, packaged with LiveContainer by its contributors. It isn't affiliated with or endorsed by AltStore, LiveContainer, SideStore or iloader.

Licensed under the [GNU AGPLv3](LICENSE), like AltStore and LiveContainer.
