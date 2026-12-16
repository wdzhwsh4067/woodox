<h1 align="center">动口 · YoDive</h1>
<p align="center"><b>君子动口，电脑动手。</b><br>开源的 Mac 实时语音操作助手，OpenAI Skydive 的独立开源替代。</p>
<p align="center"><a href="README.md">English</a> | 简体中文</p>

动口把你的声音和屏幕实时传给大模型，由它替你点击、打字、滚动。自带 key 即可使用：**通义千问**（国内可用）或 **Gemini Live**。

> **当前是早期预览版（v0.1）。** 整条流程已用本地模拟服务器测试通过，但**还没有用真实的千问和 Gemini 服务实测过**，肯定有不完善的地方，欢迎反馈。

## 特点

- **实时画面，不是一张张截图来回传。** 一条连接同时传声音和画面，约每秒一帧，每次操作后再补一帧。
- **模型决定点什么，Mac 决定点哪里。** 模型说「点发送」，本机文字识别找出准确位置，不靠模型猜坐标，也不要求软件支持辅助功能。
- **中英文都支持**：界面、屏幕文字、语音都是。
- **小。** 原生 Swift，不用 Python，不用 Electron，没有第三方依赖，程序不到 1 MB。
- **默认不动手。** 不加 `--act`，它只说会做什么。

## 安装

需要 macOS 14 或更高版本，以及苹果命令行工具（`xcode-select --install`）。

```bash
git clone https://github.com/wdzhwsh4067/yodive && cd yodive && swift build -c release
```

```bash
sudo mkdir -p /usr/local/bin && sudo cp .build/release/yodive /usr/local/bin/
```

## 使用

1. 保存 key，会存进系统钥匙串。API key 和业务空间 ID 在[阿里云百炼](https://bailian.console.aliyun.com/)获取，选北京区。

   ```bash
   yodive key qwen
   ```

   用 Gemini 就运行 `yodive key gemini`。

2. 检查权限。你的终端需要「屏幕录制」「麦克风」，用 `--act` 时还需要「辅助功能」。

   ```bash
   yodive doctor
   ```

3. 先安全试用：它边听边看，但什么都不碰。

   ```bash
   yodive live
   ```

4. 让它真的动手。

   ```bash
   yodive live --act
   ```

不想说话可以打字：`yodive live --text "打开微信，找到文件传输助手"`。第一次运行时 macOS 要准备文字识别，可能要等将近一分钟。

## 安全和隐私

- **按 Esc 立刻停止。**
- 按回车前，以及点击像「发送、删除、支付、提交、安装」这类按钮前，会先问你。这靠关键词判断，可能有遗漏，使用时请看着它。
- 光标在密码框里时，它不会打字。
- **运行期间，整个主屏幕和你的声音都会发给你选的模型服务商。** 请先关掉私密内容。动口没有自己的服务器，不收集任何数据。
- 自动操作微信等软件可能违反其使用规则，并有账号被限制的风险，请自行判断。

## 还没做到的

菜单栏 App、签名安装包、多显示器、不占用鼠标的后台操作、语音回复、真实模型的速度和准确率数据、Windows 和 Linux。

## 参与

`swift test` 不需要 key 就能跑全部测试。最需要的帮助：在真实软件里的使用反馈，以及接入新模型（在 [`Wire.swift`](Sources/YoDiveCore/Wire.swift) 里加一个类型）。

MIT 协议。与 OpenAI、阿里巴巴、Google 没有关联。
