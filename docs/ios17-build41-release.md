iOS 17 compatibility build 41, including the TrollStore notification capabilities from build 40.

## Keyboard compatibility

- Restore system keyboard safe-area avoidance on iOS 17 for chat, new-session, bot and task input areas.
- Disable manual keyboard spacers and overlay offsets on iOS 17 to prevent double insets.
- Address the reported WeChat Input case where the keyboard covers the entire message composer.

## Installation

Use `Kettu-0.0.10-41-iOS17-TrollStore.ipa` with TrollStore. The unsigned IPA is provided for other signing setups. `SHA256SUMS.txt` contains the installation package checksums.

The build checks the minimum iOS version and the signed capabilities of the app and its three extensions. The WeChat Input layout needs confirmation on an iOS 17 device after installation.

Locally started Live Activities are available on iOS 17.0. Remote push-to-start requires iOS 17.2 or later.
