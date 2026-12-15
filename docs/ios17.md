# iOS 17 sideload build

This branch backports Kettu 0.0.10, tag `v0.0.10+40`, to iOS 17.
The current sideload build number is 42. Successful IPA builds publish both
installation packages and their SHA-256 checksums to this fork's Releases.
The workflow uses the macOS 26 Intel runner to avoid the ARM64 capacity queue.

The `iOS 17 IPA` GitHub Actions workflow builds an unsigned arm64 device app,
checks the minimum OS recorded in the app and all extension executables, and
uploads `Kettu-iOS17-unsigned`. Download the artifact ZIP and extract the IPA.
Sign it with your own Apple account or signing certificate before installing.

For TrollStore, download `Kettu-iOS17-TrollStore` instead. This artifact embeds
production push, App Group and shared Keychain entitlements in the app and its
extensions before TrollStore re-signs them. The workflow resolves the public
application identifier prefix from Apple's cached association file for kettu.sh
at build time and verifies the capabilities in each executable. It also retains
access to the legacy TrollStore Keychain group so an existing pairing key
remains readable after an overlay install. The unsigned artifact has no
embedded capability entitlements and is intended for a signing
tool that provisions them itself.

The system notification permission switch only authorizes presentation; APNs
registration and the notification/widget extensions also need their signed
capabilities. Remote delivery still goes through Kettu's push service. After
installing the TrollStore artifact, open the app, connect to the computer and
allow notifications so its production token is registered with that computer.

On iOS 17, the app uses the older five-item tab bar, grouped system forms,
UIKit scroll observation, system switches, and plain inline mention/link text without the
iOS 18 text renderer's chip backgrounds. Control Center controls remain
available only on iOS 18 and later. Existing newer-system glass adaptations
remain in place.

Remote push-to-start for Live Activities requires iOS 17.2; locally started
activities remain available on iOS 17.0. Sign-in uses the earlier custom-scheme
authentication method on iOS 17.0–17.3.

On iOS 17, session screens place the composer below the message list in a
vertical stack. Keyboard frame notifications and the UIKit keyboard layout
guide drive one spacer above the hardware safe area. While an editor has
focus and the guide still overlaps the screen, a transient hide notification
during an input method switch does not collapse the spacer. Guide frames
deferred during a keyboard animation stay out of the deduplication cache.
The session rereads the live guide after the completion notification or,
if it never arrives, after the animation lock expires. New-session and task
screens continue to use system keyboard avoidance.

On a portrait iPhone, type with WeChat Input's nine-key layout, expand and
collapse candidates, switch to the system keyboard and back, then dismiss
by dragging the list. Check that the draft and caret stay visible, the last
message clears the composer and no keyboard-sized gap remains after dismissal.

Open a picture from a conversation and from Files. Tap the center and edge
of each top control: Close should dismiss the viewer, Share should present
the system share sheet, and Save to Photos should request access when needed
and save the picture. Repeat after paging and zooming. For videos, check the
top rotation, export and close controls in portrait and landscape.

Synchronization uses Apple's allocated unfair locks, available since iOS 16.
The `iOS 17 core tests` workflow runs the package tests on macOS.

Signing must provision the entitlements needed by each extension and shared
app group. Push delivery and associated-domain links depend on the signing
team and server configuration; an unsigned build does not provide those
capabilities by itself.

Compilation and binary minimum-OS checks do not replace testing on an iOS 17
device. In particular, verify pairing, streamed conversations, keyboard
dismissal, forms, file viewing and workflow canvas scrolling after signing.
