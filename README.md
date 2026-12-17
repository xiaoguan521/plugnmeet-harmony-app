# plugnmeet-harmony-app（鸿蒙 NEXT 简化验证版）

面向 **HarmonyOS NEXT（API 12+ / Stage 模型）** 的自包含视频会议验证工程，已内置修复版 `plugnmeet_sdk`（`plugnmeet-harmony-sdk`），可直接上传至**华为云开发者工具 / CodeArts / DevEco Studio** 编译生成 `.hap` 安装包。

## 已预置配置（对齐 Android 简化版）

- 会议服务器地址：固定 `https://meet.jbysoft.com`
- 快速建会口令：固定 `Sy123456`
- 令牌模式：固定 `client_type: "WEB"`（鸿蒙 ArkWeb WebRTC 模式，不走 `HYBRID_WEB`）
- 首页功能：姓名设置、权限预授权（摄像头 + 麦克风）、快速开会、会议号+口令加入、链接直入
- 避坑配置已内置：
  - `PlugNmeetMeetingView.ets` 已改用 `javaScriptOnDocumentStart` 提前注入 `window.__PNM_MOBILE_SDK__ = true`
  - `entry/src/main/module.json5` 已配置 `audioPlayback` + `audioRecording` 后台长时任务与 `KEEP_BACKGROUND_RUNNING`、`CAMERA`、`MICROPHONE`、`INTERNET` 权限
  - `EntryAbility` 已配置 `auto_rotation_restricted` 支持横竖屏切换，会议页已重写 `onBackPress()` 联动退会确认弹窗

## 华为云在线编译 / DevEco Studio 打包步骤

1. 将整个 `plugnmeet-harmony-app` 目录导入华为云开发者工具（或用 DevEco Studio 5.x 打开）。
2. 如需改包名，修改 `AppScope/app.json5` 中的 `bundleName`（默认 `com.shineyue.plugnmeet.hm`）。
3. 配置签名（`File -> Project Structure -> Signing Configs` 勾选自动签名，或在云构建中绑定华为调试证书与 Profile）。
4. 执行 `ohpm install` 与 `hvigorw assembleHap`（或点击 `Build -> Build Hap(s)`），产物位于：
   `entry/build/default/outputs/default/entry-default-signed.hap`
