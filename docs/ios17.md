# iOS 17 sideload build

This branch backports Kettu 0.0.10 (40), tag `v0.0.10+40`, to iOS 17.

The `iOS 17 IPA` GitHub Actions workflow builds an unsigned arm64 device app,
checks the minimum OS recorded in the app and all extension executables, and
uploads `Kettu-iOS17-unsigned`. Download the artifact ZIP and extract the IPA.
Sign it with your own Apple account or signing certificate before installing.

On iOS 17, the app uses the older five-item tab bar, grouped system forms,
UIKit scroll observation, system switches, and plain inline mention/link text without the
iOS 18 text renderer's chip backgrounds. Control Center controls remain
available only on iOS 18 and later. Existing newer-system glass adaptations
remain in place.

Remote push-to-start for Live Activities requires iOS 17.2; locally started
activities remain available on iOS 17.0. Sign-in uses the earlier custom-scheme
authentication method on iOS 17.0–17.3.

Synchronization uses Apple's allocated unfair locks, available since iOS 16.
The `iOS 17 core tests` workflow runs the package tests on macOS.

Signing must provision the entitlements needed by each extension and shared
app group. Push delivery and associated-domain links depend on the signing
team and server configuration; an unsigned build does not provide those
capabilities by itself.

Compilation and binary minimum-OS checks do not replace testing on an iOS 17
device. In particular, verify pairing, streamed conversations, keyboard
dismissal, forms, file viewing and workflow canvas scrolling after signing.
