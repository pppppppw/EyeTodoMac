# EyeTodoMac

[简体中文](docs/README.zh-CN.md) · [MIT License](LICENSE) · [![macOS CI](https://github.com/pppppppw/EyeTodoMac/actions/workflows/ci.yml/badge.svg)](https://github.com/pppppppw/EyeTodoMac/actions/workflows/ci.yml)

EyeTodoMac is a native macOS app for managing tasks, timing focus sessions, and taking regular eye breaks. The menu bar shows the countdown and gives you access to the timer and task list.

Download the macOS app and see the installation instructions on the [latest release page](https://github.com/pppppppw/EyeTodoMac/releases/latest).

![EyeTodoMac dashboard with a sample task list, an active focus timer, and eye break settings](docs/images/dashboard.png)

## Features

- Add, rename, complete, reorder, and filter tasks. Start a focus session with or without a task.
- Alternate between focus and breaks. The default is 20 minutes of focus followed by a 20-second break with a screen overlay. Set your own durations in Settings.
- Review daily totals and individual focus sessions in History.
- Customize the break overlay and choose English or Simplified Chinese.

## Run from source

Use macOS 13 or later and a Swift 6 toolchain, available with Xcode 16 or its Command Line Tools. The project uses Apple frameworks and has zero third-party package dependencies.

```sh
git clone https://github.com/pppppppw/EyeTodoMac.git
cd EyeTodoMac
swift run EyeTodoMac
```

Select the EyeTodoMac icon in the macOS menu bar, then select **Open Dashboard**. To time a session without a task, select **Quick focus** and then **Start Session**. To time a task, select **Focus** on its row.

### Run the macOS app bundle

To use macOS notifications and the optional launch-at-login setting, run the app bundle. Open `EyeTodoMac.xcodeproj` in the full Xcode app, select the **EyeTodoMac** scheme and **My Mac**, then choose **Product → Run**. To receive notification banners, allow notifications when macOS prompts you. For distribution signing, see the [Mac App Store release checklist](docs/app-store-release.md).

## Local data

Tasks, preferences, and focus history are stored in `EyeTodoMac/state.json` under the current user's Application Support directory. The app copies selected break backgrounds into a sibling `OverlayImages/` directory. The Xcode app uses its sandbox container. All of this data stays on the Mac.

## Project structure

| Path | Contents |
| --- | --- |
| [`Sources/EyeTodoMac/`](Sources/EyeTodoMac/) | Swift Package Manager executable entry point |
| [`Sources/EyeTodoMacApp/App/`](Sources/EyeTodoMacApp/App/) | App lifecycle and localized strings |
| [`Sources/EyeTodoMacApp/Core/`](Sources/EyeTodoMacApp/Core/) | Models, persistence, and focus timer |
| [`Sources/EyeTodoMacApp/Views/`](Sources/EyeTodoMacApp/Views/) | Dashboard, history, settings, and menu bar views |
| [`Sources/EyeTodoMacApp/System/`](Sources/EyeTodoMacApp/System/) | macOS menu bar, break window, notifications, and login integration |
| [`AppProject/`](AppProject/) | App icon, bundle metadata, and entitlements |
| [`Tests/`](Tests/) | Swift Testing suite |

## Contribute

Open an [issue](https://github.com/pppppppw/EyeTodoMac/issues) for a bug or a feature request. For a bug report, include your macOS version, how you launched the app, and the steps to reproduce the problem.

Before submitting a pull request, run the tests from the repository root.

```sh
swift test
```

GitHub Actions runs the Swift tests and builds the Xcode app on macOS. If you change window or menu bar behavior, verify it in the app and describe the checks in your pull request.

## License

EyeTodoMac is available under the [MIT License](LICENSE).
