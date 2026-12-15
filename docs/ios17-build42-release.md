iOS 17 compatibility build 42, including the keyboard and TrollStore notification changes from build 41.

## Media preview controls

- The viewer's top controls use an explicit button style with a 44-point circular touch target and pressed feedback.
- The glass background and touch shape are part of each button label, addressing unresponsive close, Save to Photos and share controls on iOS 17.
- Video rotation and export use the same button style.

## Installation

Use `Kettu-0.0.10-42-iOS17-TrollStore.ipa` with TrollStore. The unsigned IPA is provided for other signing setups. `SHA256SUMS.txt` contains the installation package checksums.

The build checks the minimum iOS version and the signed capabilities of the app and its three extensions. After installation, verify closing, saving and sharing a picture, including after paging and zooming.

Locally started Live Activities are available on iOS 17.0. Remote push-to-start requires iOS 17.2 or later.
