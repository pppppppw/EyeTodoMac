# EyeTodoMac

[English](../README.md) · [MIT 许可证](../LICENSE)

EyeTodoMac 是一款原生 macOS 应用，用于管理待办、计时专注并定时提醒双眼休息。菜单栏显示倒计时，也可以直接在菜单栏管理任务和控制计时。

前往 [最新版本发布页](https://github.com/pppppppw/EyeTodoMac/releases/latest) 下载 macOS 应用并查看安装说明。

![EyeTodoMac 主面板，显示示例待办、运行中的专注计时和护眼休息设置](images/dashboard.png)

## 功能

- 添加、重命名、完成、拖动排序和筛选任务。可以随时开始专注，也可以将专注时段关联到指定任务。
- 默认专注 20 分钟后，显示 20 秒的护眼休息画面。可以在设置中调整专注和休息时长。
- 在历史页面查看每日统计和单次专注记录。
- 自定义休息画面的背景，选择简体中文或英文界面。

## 从源码运行

需要 macOS 13 或更高版本，以及 Swift 6 工具链。安装 Xcode 16 或对应的命令行工具即可获得该工具链。项目使用 Apple 系统框架，无第三方软件包依赖。

```sh
git clone https://github.com/pppppppw/EyeTodoMac.git
cd EyeTodoMac
swift run EyeTodoMac
```

在 macOS 菜单栏点击 EyeTodoMac 图标，选择 **打开主面板**。选择 **快速专注** 后点击 **开始专注**，也可以点击任务行上的 **专注**。

### 运行 macOS 应用包

如需 macOS 系统通知或开机登录时启动，在完整的 Xcode 中打开 `EyeTodoMac.xcodeproj`，选择 **EyeTodoMac** 方案和 **My Mac**，然后选择 **Product → Run**。如需通知横幅，在系统提示时允许发送通知。分发签名步骤见 [Mac App Store 发布清单](app-store-release.md)。

## 本地数据

任务、偏好设置和专注历史存放在当前用户的 Application Support 目录下的 `EyeTodoMac/state.json` 中。用户选中的休息背景会复制到同一目录下的 `OverlayImages/`。Xcode 构建的应用使用沙盒容器。数据保存在本机。

## 开发与贡献

[项目目录说明](../README.md#project-structure) 列出了应用入口、计时与持久化、界面和 macOS 集成代码的位置。

通过 [GitHub Issues](https://github.com/pppppppw/EyeTodoMac/issues) 提交反馈。报告问题时，请附上 macOS 版本、应用启动方式和复现步骤。提交拉取请求前，在仓库根目录运行 `swift test`。如果修改了窗口或菜单栏交互，在应用中验证并记录检查结果。

## 许可证

EyeTodoMac 采用 [MIT 许可证](../LICENSE)。
