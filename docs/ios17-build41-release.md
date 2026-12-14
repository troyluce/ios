iOS 17 compatibility build 41, including the TrollStore notification capabilities from build 40.

## Keyboard compatibility

- On iOS 17, session chats place the composer below the message list and use a single manual spacer instead of system keyboard avoidance.
- The spacer follows keyboard height changes and rechecks the final position when WeChat Input's candidate bar changes or you switch keyboards.
- New-session, bot and task input areas continue to use system keyboard avoidance.

## Installation

Use `Kettu-0.0.10-41-iOS17-TrollStore.ipa` with TrollStore. The unsigned IPA is provided for other signing setups. `SHA256SUMS.txt` contains the installation package checksums.

The build checks the minimum iOS version and the signed capabilities of the app and its three extensions. The WeChat Input layout needs confirmation on an iOS 17 device after installation.

Locally started Live Activities are available on iOS 17.0. Remote push-to-start requires iOS 17.2 or later.
