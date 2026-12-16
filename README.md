<p align="center"><img src="docs/images/banner-en.png" alt="Woodox, an open-source alternative to OpenAI Skydive for macOS" width="100%"></p>
<h1 align="center">Woodox: the open-source Skydive alternative that speaks Chinese and English</h1>
<p align="center">
  <a href="https://github.com/wdzhwsh4067/woodox/actions/workflows/ci.yml"><img src="https://github.com/wdzhwsh4067/woodox/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-12b886" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-14213d?logo=apple" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Swift-no%20dependencies-ff4b2b?logo=swift&logoColor=white" alt="Swift, no dependencies">
</p>
<p align="center"><b>English</b> | <a href="README.zh-CN.md">简体中文</a></p>

<p align="center"><img src="docs/images/demo-en.gif" alt="Illustrated demo: you ask Woodox to message Mom, it finds her on screen, types, asks before sending, and sends" width="760"></p>

<p align="center"><a href="https://github.com/wdzhwsh4067/woodox/releases/latest/download/Woodox.dmg"><img src="https://img.shields.io/badge/Download-Woodox%20for%20Mac-ff4b2b?style=for-the-badge&logo=apple&logoColor=white" alt="Download Woodox for Mac"></a></p>

Press **Control + Option + Y** (⌃⌥Y) and say what you want. Woodox reads your screen, finds the right button, and clicks, types and scrolls for you.

Connect Qwen or Gemini Live (beta) to speak freely. Without a key, it runs on your Mac and understands only plain commands, which is enough to try it out.

Woodox is named after the wooden ox, the self-moving cart of Chinese legend: hand it the load, and it does the work.

## Why Woodox

- **Easy to start.** Download, allow the permissions, talk. No account, no key, no card.
- **Private by design.** In On this Mac mode, speech, screen reading and understanding all happen on your Mac.
- **Finds buttons by reading them.** It looks for the words on screen, so it is not limited to apps with good accessibility support.
- **Real Chinese and English.** Say "打开备忘录" or "open Notes": same app, same result.
- **Tiny and native.** Pure Swift, about a 1 MB download. No Python, no Electron, no third-party packages.
- **You stay in charge.** It starts in practice mode, asks before steps that look like sending, deleting or paying, and Esc stops everything.

## Pick your mode

| | On this Mac | Qwen (beta) | Gemini Live (beta) |
|---|---|---|---|
| API key | None | [Alibaba Model Studio](https://bailian.console.aliyun.com/) | [Google AI Studio](https://aistudio.google.com/apikey) |
| How you talk | Plain commands | Freely | Freely |
| What leaves your Mac | Nothing | Voice and main screen, to Alibaba | Voice and main screen, to Google |
| Good for | Everyday hands-free control | Multi-step requests, works in mainland China | Multi-step requests |

## Install

macOS 14 or later, Apple silicon or Intel.

1. **[Download Woodox for Mac](https://github.com/wdzhwsh4067/woodox/releases/latest/download/Woodox.dmg)**, open it, and drag Woodox to Applications.
2. Open it. The first time, macOS asks you to confirm in System Settings > Privacy & Security: click **Open Anyway**.

Or use one line in Terminal. It checks the download, then installs the app and the `woodox` command:

```bash
curl -fsSL https://raw.githubusercontent.com/wdzhwsh4067/woodox/main/install.sh | sh
```

## Use

<img src="docs/images/app-en.png" alt="Woodox's settings window, the approval question, and the listening bar">

1. Allow the permissions in Settings, then reopen Woodox.
2. Press **⌃⌥Y** and talk. Practice mode shows what it would do without touching anything.
3. Happy with it? Choose **Really do it**.

### Things to say

| Say | It does |
|---|---|
| "open Notes" · "打开微信" | Opens the app, by its English or Chinese name |
| "click Send" · "点发送" | Finds the words on screen and clicks them |
| "the second one" · "第二个" | Picks one when several match |
| "type hello" · "输入你好" | Types into the focused field |
| "press command F" · "按回车" | Presses keys |
| "scroll down" · "往下滚" | Scrolls |
| "copy", "undo", "new tab" · 「复制」「撤销」 | Common shortcuts |
| "open Notes **then** type hello" · 「……**然后**……」 | Several steps in a row |
| "stop" · "停" | Stops |

See [every phrase it knows](docs/commands.md). Speech follows your Mac's language. After an update, macOS may ask for the permissions again.

<details><summary>Command line</summary>

```bash
woodox do "open Notes then type hello"
```

```bash
woodox key gemini
```

```bash
woodox live --text "open Safari and find the weather"
```

`woodox do` runs one plain command without a key. `woodox live` uses Qwen or Gemini and listens to the microphone unless you pass `--text`. Both only describe what they would do until you add `--act`. Permissions go to your terminal app.

</details>

<details><summary>Build it yourself</summary>

Needs Xcode. Everything ends up in `dist/`.

```bash
git clone https://github.com/wdzhwsh4067/woodox && cd woodox && ./App/build.sh
```

</details>

## How it works

<img src="docs/images/how-en.gif" alt="Your voice and screen go to a realtime model, which says what to do. Text recognition on your Mac finds where. A safety check asks you about risky steps, then the mouse and keyboard act and a fresh frame goes back.">

**What and where are separate.** Models often miss when asked for exact coordinates. So the model mainly says what to click, and text recognition on your Mac finds where. Coordinates are the fallback for icons without words.

<img src="docs/images/find-en.gif" alt="Illustrated demo: the model says click Send, the Mac reads the words on screen, finds Send and clicks it. The approval step is left out." width="760">

In **On this Mac** mode, the realtime model is replaced by on-device speech recognition and a small command parser. Everything after it is the same.

## Skydive and Woodox

| | OpenAI Skydive | Woodox |
|---|---|---|
| Source code | Closed | Open, MIT |
| Who can use it | ChatGPT Pro outside the EEA, UK and Switzerland, and Business Premium | Anyone with a Mac |
| Use without an account | No | Yes |
| On-device mode | No | Yes |
| Models | OpenAI | On-device, Qwen, Gemini Live |

Skydive details are from [OpenAI's announcement](https://openai.com/index/meet-skydive/) on December 14, 2026.

## Safety and privacy

- **Esc stops everything.** Saying "stop" works too.
- It asks before pressing Return, and before clicking things that look like send, delete, pay, submit or install. This works from a word list and can miss things, so keep an eye on it.
- It will not type while a password field has focus, and it can never press its own Allow button.
- **On this Mac:** nothing is sent anywhere. **Qwen and Gemini:** your whole main screen and your voice go to that provider while Woodox is listening, so close anything private first. On Gemini's free tier, Google may use that data to improve its products.
- Woodox has no server and collects nothing.

## Roadmap

- Longer tasks that keep going on their own
- Published speed and accuracy results for each mode
- Apple-notarized downloads
- More than one display, and working in the background
- Spoken replies
- More models, Windows and Linux

## Questions

**Something not working?** See [troubleshooting](docs/troubleshooting.md).

**Is this made by OpenAI?** No. It is an independent project and does not use OpenAI's Skydive service.

**Is it free?** Yes. On this Mac mode costs nothing. With Qwen or Gemini, you pay them for what you use beyond any free allowance.

**Does it work in China?** Yes. On this Mac mode needs no service at all, and Qwen works with a Beijing region key.

**Which apps does it work with?** It finds buttons by the words on screen, so it does not need special support from the app. Some apps do not allow automation, so check their rules.

## Contributing

`swift test` runs everything without a key. Good first contributions: [reports from real apps](https://github.com/wdzhwsh4067/woodox/issues/new/choose), new phrases and new models. See [CONTRIBUTING.md](CONTRIBUTING.md).

If this is useful to you, a star helps other people find it.

MIT licensed. Not affiliated with OpenAI, Alibaba or Google.
