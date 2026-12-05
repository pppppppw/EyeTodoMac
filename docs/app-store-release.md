# EyeTodoMac Mac App Store Release Checklist

Last reviewed: 2026-06-23

## Done in this repository

- App Sandbox is enabled.
- Unused network entitlement was removed.
- User-selected overlay images are copied into the app container instead of relying on external file paths.
- macOS AppIcon image sizes were regenerated to match the asset catalog slots.
- SwiftPM test coverage was added for settings decoding and focus controller basics.

## Developer account setup

1. Join the Apple Developer Program.
2. Open Apple Developer Certificates, Identifiers & Profiles.
3. Create an App ID for the final bundle identifier, for example `com.yourcompany.EyeTodoMac`.
4. In App Store Connect, create a new macOS app using that bundle identifier.

## Xcode signing setup

1. Install the full Xcode app from the Mac App Store or Apple Developer Downloads.
2. Select it:

   ```bash
   sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
   xcodebuild -version
   ```

3. Open `EyeTodoMac.xcodeproj`.
4. Select the `EyeTodoMac` target.
5. Set Team to your Apple Developer team.
6. Set Bundle Identifier to the App ID created in App Store Connect.
7. Keep App Sandbox enabled.
8. Confirm entitlements only include:
   - `com.apple.security.app-sandbox`
   - `com.apple.security.files.user-selected.read-only`

## Local validation

Run:

```bash
swift test
swift build
xcodebuild -project EyeTodoMac.xcodeproj -scheme EyeTodoMac -configuration Release -destination 'platform=macOS' build
```

Then test the built app manually:

- Add, complete, rename, and delete tasks.
- Start, pause, stop, and resume a focus session.
- Let a focus session complete and confirm the break overlay appears and closes.
- Choose a custom break background image, quit, reopen, and confirm the image still loads.
- Toggle launch at login.
- Deny notification permission once and confirm the app still works.
- Test light mode and dark mode.

## Archive and upload

1. In Xcode, choose `Product > Archive`.
2. When Organizer opens, select the archive.
3. Choose `Distribute App`.
4. Choose `App Store Connect`.
5. Upload.
6. Wait for App Store Connect processing to finish.

## App Store Connect metadata

Suggested values:

- Category: Productivity
- Age rating: 4+
- Data collection: None, if no analytics, network calls, crash reporters, ads, or third-party SDKs are added.
- Privacy policy: Required. Host a simple page that says task data, settings, focus history, and selected images stay on device.

Suggested review note:

```text
EyeTodoMac is a local-only macOS productivity and eye-care reminder app. It stores tasks, settings, and focus history in the app container. Notifications are used only for focus and break reminders. The optional launch-at-login feature is controlled by the user in Settings. The optional break background image is copied into the app container after user selection.
```

## Screenshot checklist

Prepare macOS screenshots that show:

- Main dashboard with task list and timer.
- Menu bar popover.
- Settings window.
- Break overlay.
- History/statistics view.

Avoid showing private task names or personal files.

## Known manual decisions

- Final app name.
- Final bundle identifier.
- Apple Developer Team ID.
- Privacy policy URL.
- Support URL.
- Marketing description, keywords, and screenshots.
