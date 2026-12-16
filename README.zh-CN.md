<p align="center"><img src="docs/images/banner-zh.png" alt="动口 YoDive：OpenAI Skydive 的开源替代" width="100%"></p>
<h1 align="center">动口 YoDive：中英双语的开源版 Skydive</h1>
<p align="center">
  <a href="https://github.com/wdzhwsh4067/yodive/actions/workflows/ci.yml"><img src="https://github.com/wdzhwsh4067/yodive/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-12b886" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-14213d?logo=apple" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Swift-no%20dependencies-ff4b2b?logo=swift&logoColor=white" alt="Swift, no dependencies">
</p>
<p align="center"><a href="README.md">English</a> | <b>简体中文</b></p>

<p align="center"><img src="docs/images/demo-zh.gif" alt="示意动画：你让动口给妈妈发消息，它在屏幕上找到妈妈、打字、发送前先问你，然后发出" width="760"><br><sub>示意动画，不是真实录屏。</sub></p>

动口把你的声音和屏幕实时传给大模型，由它替你点击、打字、滚动。自带 key 即可使用：**通义千问**（国内可用）或 **Gemini Live**。

> **当前是早期预览版（v0.2）。** 整条流程已用本地模拟服务器测试通过，但**还没有用真实的千问和 Gemini 服务实测过**，肯定有不完善的地方，欢迎反馈。

## 特点

- **实时画面，不是一张张截图来回传。** 一条连接同时传声音和画面，约每秒一帧，每次操作后再补一帧。
- **模型决定点什么，Mac 决定点哪里。** 模型说「点发送」，本机文字识别找出准确位置，不靠模型猜坐标，也不要求软件支持辅助功能。
- **中英文都支持**：界面、屏幕文字、语音都是。
- **小。** 原生 Swift，不用 Python，不用 Electron，没有第三方依赖，下载约 1 MB。
- **默认不动手。** 不选「真的动手」，它就只说会做什么。

## 安装

macOS 14 或更高版本，苹果芯片和 Intel 都支持。

**[下载 Mac 版动口](https://github.com/wdzhwsh4067/yodive/releases/latest/download/YoDive.dmg)**（约 1 MB），打开后把 YoDive 拖进「应用程序」。

动口还没有经过苹果公证，所以第一次打开会被拦住。先打开一次，再到「系统设置 > 隐私与安全性」点 **仍要打开**，只需一次。

也可以在终端用一行命令安装。它会先校验下载文件，再装好 App 和 `yodive` 命令：

```bash
curl -fsSL https://raw.githubusercontent.com/wdzhwsh4067/yodive/main/install.sh | sh
```

## 使用

<img src="docs/images/app-zh.png" alt="动口的设置窗口、确认提示和悬浮条">

1. 打开动口，菜单栏会出现一个小降落伞，并弹出设置窗口。
2. 填 key：[通义千问](https://bailian.console.aliyun.com/)（北京区，还要填业务空间 ID）或 [Gemini](https://aistudio.google.com/apikey)。key 存在系统钥匙串里。
3. 允许「屏幕录制」和「麦克风」，然后重新打开动口。
4. 随时按 **⌃⌥Y**，直接说想做什么。一开始是演练模式：只说会做什么，不碰你的电脑。
5. 觉得靠谱了，选「真的动手」，再允许「辅助功能」。

第一次启动时 macOS 要准备文字识别，可能要等一分钟。更新版本后，系统可能会要求重新授权。

<details><summary>命令行用法</summary>

```bash
yodive key qwen
```

```bash
yodive doctor
```

```bash
yodive live --text "打开微信，找到文件传输助手"
```

`yodive live` 会改用麦克风听你说。加 `--act` 才会真的点击和打字。权限要授给你的终端。

</details>

<details><summary>自己编译</summary>

需要 Xcode，成品在 `dist/` 里。

```bash
git clone https://github.com/wdzhwsh4067/yodive && cd yodive && ./App/build.sh
```

</details>

## 原理

<img src="docs/images/flow-zh.png" alt="声音和屏幕实时传给模型，模型决定做什么；本机文字识别找准位置；安全检查遇到危险操作先问你；然后鼠标键盘执行，新画面再传回去。">

## 和 Skydive 对比

| | OpenAI Skydive | 动口 YoDive |
|---|---|---|
| 源代码 | 不公开 | 公开，MIT 协议 |
| 谁能用 | ChatGPT Pro（欧洲经济区、英国、瑞士除外）和 Business Premium | 有千问或 Gemini 的 key 就行 |
| 模型 | OpenAI | 千问 Omni Realtime、Gemini Live |
| 画面 | 实时视频 | 约每秒一帧，每次操作后再补一帧 |
| 速度 | 快得多，专门优化过 | 还没实测 |
| 形式 | 内置在 ChatGPT App 里 | 菜单栏 App 和命令行 |

Skydive 的信息来自 [OpenAI 2026 年 12 月 14 日的公告](https://openai.com/index/meet-skydive/)。

## 安全和隐私

- **按 Esc 立刻停止。**
- 按回车前，以及点击像「发送、删除、支付、提交、安装」这类按钮前，会先问你。这靠关键词判断，可能有遗漏，使用时请看着它。
- 光标在密码框里时，它不会打字。
- **运行期间，整个主屏幕和你的声音都会发给你选的模型服务商。** 请先关掉私密内容。动口没有自己的服务器，不收集任何数据。
- 自动操作微信等软件可能违反其使用规则，并有账号被限制的风险，请自行判断。

## 还没做到的

苹果公证的安装包、多显示器、不占用鼠标的后台操作、语音回复、真实模型的速度和准确率数据、Windows 和 Linux。

## 常见问题

**是 OpenAI 官方的吗？** 不是。这是独立项目，也不调用 OpenAI 的 Skydive 服务。

**国内能用吗？** 能，用阿里云百炼北京区的千问 key。

**要花钱吗？** 动口免费，模型按用量付费给服务商。

**能操作微信吗？** 这是目标，所以它靠识别屏幕文字，而不依赖软件的辅助功能。目前还没实测。

## 参与

`swift test` 不需要 key 就能跑全部测试。最需要的帮助是[真实软件里的使用反馈](https://github.com/wdzhwsh4067/yodive/issues/new/choose)和接入新模型，详见 [CONTRIBUTING.md](CONTRIBUTING.md)。

觉得有用的话，点个 Star 能让更多人看到它。

MIT 协议。与 OpenAI、阿里巴巴、Google 没有关联。
