<p align="center"><img src="docs/images/banner-zh.png" alt="木牛 Woodox：OpenAI Skydive 的开源替代" width="100%"></p>
<h1 align="center">木牛 Woodox：中英双语的开源版 Skydive</h1>
<p align="center">
  <a href="https://github.com/wdzhwsh4067/woodox/actions/workflows/ci.yml"><img src="https://github.com/wdzhwsh4067/woodox/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-12b886" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-14213d?logo=apple" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Swift-no%20dependencies-ff4b2b?logo=swift&logoColor=white" alt="Swift, no dependencies">
</p>
<p align="center"><a href="README.md">English</a> | <b>简体中文</b></p>

<p align="center"><img src="docs/images/demo-zh.gif" alt="示意动画：你让木牛给妈妈发消息，它在屏幕上找到妈妈、打字、发送前先问你，然后发出" width="760"></p>

<p align="center"><a href="https://github.com/wdzhwsh4067/woodox/releases/latest/download/Woodox.dmg"><img src="https://img.shields.io/badge/%E4%B8%8B%E8%BD%BD-Mac%20%E7%89%88%E6%9C%A8%E7%89%9B-ff4b2b?style=for-the-badge&logo=apple&logoColor=white" alt="下载 Mac 版木牛"></a></p>

按 **Control + Option + Y**（⌃⌥Y），说出想做的事。木牛会看屏幕、找到按钮，替你点击、打字、滚动。

**不用 API key 就能开始。** 简单命令全部在你的 Mac 上完成，免费。想随意说话时，再接入通义千问或 Gemini Live。

名字来自诸葛亮的「木牛流马」：把活交给木牛，你去忙别的。

## 为什么用木牛

- **上手简单。** 下载、授权、开口说。不用注册，不用 key，不用绑卡。
- **隐私优先。** 「本机」模式下，听、看、理解都在你的 Mac 上完成。
- **靠认字找按钮。** 它直接找屏幕上的文字，不受软件是否支持辅助功能的限制。
- **真正的中英双语。** 说「打开备忘录」或 "open Notes"，打开的是同一个软件。
- **小巧原生。** 纯 Swift，下载约 1 MB。不用 Python，不用 Electron，没有第三方依赖。
- **你说了算。** 默认是演练模式；像是发送、删除、付款的步骤会先问你；按 Esc 立刻停止。

## 三种模式

| | 本机 | 通义千问（Beta） | Gemini Live（Beta） |
|---|---|---|---|
| API key | 不需要 | [阿里云百炼](https://bailian.console.aliyun.com/) | [Google AI Studio](https://aistudio.google.com/apikey) |
| 怎么说 | 简单命令 | 随便说 | 随便说 |
| 哪些内容会离开 Mac | 没有 | 声音和主屏幕，发给阿里云 | 声音和主屏幕，发给 Google |
| 适合 | 日常免动手操作 | 多步任务，国内可用 | 多步任务 |

## 安装

macOS 14 或更高版本，苹果芯片和 Intel 都支持。

1. **[下载 Mac 版木牛](https://github.com/wdzhwsh4067/woodox/releases/latest/download/Woodox.dmg)**，打开后把 Woodox 拖进「应用程序」。
2. 打开木牛。第一次打开时，macOS 会让你到「系统设置 > 隐私与安全性」确认，点 **仍要打开**。

也可以在终端用一行命令安装。它会先校验下载文件，再装好 App 和 `woodox` 命令：

```bash
curl -fsSL https://raw.githubusercontent.com/wdzhwsh4067/woodox/main/install.sh | sh
```

## 使用

<img src="docs/images/app-zh.png" alt="木牛的设置窗口、确认提示和悬浮条">

1. 在设置里允许权限，然后重新打开木牛。
2. 按 **⌃⌥Y**，直接说。演练模式会告诉你它打算做什么，但不碰你的电脑。
3. 觉得靠谱了，选「真的动手」。

### 可以这样说

| 说 | 它会 |
|---|---|
| 「打开微信」「打开备忘录」 | 打开软件，中文名英文名都行 |
| 「点发送」「双击简历」 | 在屏幕上找到这几个字并点击 |
| 「第二个」 | 有多个相同的字时，选其中一个 |
| 「输入你好」 | 在光标处打字 |
| 「按回车」「按 command F」 | 按键 |
| 「往下滚」「向上翻」 | 滚动 |
| 「复制」「粘贴」「撤销」「保存」 | 常用快捷键 |
| 「打开微信，**然后**点文件传输助手」 | 连续做几步 |
| 「停」 | 停止 |

查看[全部说法](docs/commands.md)。语音识别跟随系统语言。更新版本后，系统可能会要求重新授权。

<details><summary>命令行用法</summary>

```bash
woodox do "打开备忘录，然后输入你好"
```

```bash
woodox key qwen
```

```bash
woodox live --text "打开微信，找到文件传输助手"
```

`woodox do` 不用 key，执行一句简单命令。`woodox live` 使用千问或 Gemini，不加 `--text` 就用麦克风听。两者都要加 `--act` 才会真的动手。权限要授给你的终端。

</details>

<details><summary>自己编译</summary>

需要 Xcode，成品在 `dist/` 里。

```bash
git clone https://github.com/wdzhwsh4067/woodox && cd woodox && ./App/build.sh
```

</details>

## 原理

<img src="docs/images/how-zh.gif" alt="声音和屏幕实时传给模型，模型决定做什么；本机文字识别找准位置；安全检查遇到危险操作先问你；然后鼠标键盘执行，新画面再传回去。">

**「做什么」和「在哪里」分开。** 让模型直接报坐标，很容易点偏。所以模型主要说点什么，位置由本机文字识别来找。碰到没有文字的图标，才退回去用坐标。

<img src="docs/images/find-zh.gif" alt="示意动画：模型说点发送，本机认出屏幕上的字，找到发送并点击。省略了确认那一步。" width="760">

「本机」模式把实时模型换成了本机语音识别和一个小型命令解析器，后面的步骤完全一样。

## 和 Skydive 对比

| | OpenAI Skydive | 木牛 Woodox |
|---|---|---|
| 源代码 | 不公开 | 公开，MIT 协议 |
| 谁能用 | ChatGPT Pro（欧洲经济区、英国、瑞士除外）和 Business Premium | 有 Mac 就能用 |
| 不注册账号能用吗 | 不能 | 能 |
| 本机模式 | 没有 | 有 |
| 模型 | OpenAI | 本机、通义千问、Gemini Live |

Skydive 的信息来自 [OpenAI 2026 年 12 月 14 日的公告](https://openai.com/index/meet-skydive/)。

## 安全和隐私

- **按 Esc 立刻停止**，说「停」也行。
- 按回车前，以及点击像「发送、删除、支付、提交、安装」这类按钮前，会先问你。这靠关键词判断，可能有遗漏，使用时请看着它。
- 光标在密码框里时，它不会打字；它也永远按不到自己的「允许」按钮。
- **本机模式**：什么都不会发出去。**千问和 Gemini**：木牛在听的时候，整个主屏幕和你的声音会发给对应的服务商，请先关掉私密内容。使用 Gemini 免费额度时，Google 可能会用这些数据改进产品。
- 木牛没有自己的服务器，不收集任何数据。

## 路线图

- 能自己持续推进的长任务
- 公布各模式的速度和准确率
- 经过苹果公证的安装包
- 多显示器和后台操作
- 语音回复
- 更多模型，以及 Windows 和 Linux

## 常见问题

**用着不对劲？** 看[常见问题处理](docs/troubleshooting.md)。

**是 OpenAI 官方的吗？** 不是。这是独立项目，也不调用 OpenAI 的 Skydive 服务。

**免费吗？** 免费。本机模式不花一分钱；用千问或 Gemini 时，超出免费额度的部分按用量付给服务商。

**国内能用吗？** 能。本机模式不需要任何在线服务，千问用北京区的 key。

**能操作哪些软件？** 它靠屏幕上的文字找按钮，不需要软件专门支持。有些软件不允许自动操作，请先了解它们的规则。

## 参与

`swift test` 不需要 key 就能跑全部测试。欢迎提交[真实软件里的使用反馈](https://github.com/wdzhwsh4067/woodox/issues/new/choose)、新的说法和新的模型，详见 [CONTRIBUTING.md](CONTRIBUTING.md)。

觉得有用的话，点个 Star 能让更多人看到它。

MIT 协议。与 OpenAI、阿里巴巴、Google 没有关联。
