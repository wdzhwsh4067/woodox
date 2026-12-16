<p align="center"><img src="docs/images/banner-en.png" alt="YoDive, an open-source alternative to OpenAI Skydive for macOS" width="100%"></p>
<h1 align="center">YoDive: the open-source Skydive alternative that speaks Chinese and English</h1>
<p align="center">
  <a href="https://github.com/wdzhwsh4067/yodive/actions/workflows/ci.yml"><img src="https://github.com/wdzhwsh4067/yodive/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-12b886" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-14213d?logo=apple" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Swift-no%20dependencies-ff4b2b?logo=swift&logoColor=white" alt="Swift, no dependencies">
</p>
<p align="center"><b>English</b> | <a href="README.zh-CN.md">简体中文</a></p>

<p align="center"><img src="docs/images/demo-en.gif" alt="Illustrated demo: you ask YoDive to message Mom, it finds her on screen, types, asks before sending, and sends" width="760"><br><sub>Illustrated demo, not a screen recording.</sub></p>

YoDive streams your voice and your screen to a realtime model, and the model clicks, types and scrolls for you. Bring your own key: **Qwen** (works in mainland China) or **Gemini Live**.

> **Status: early preview (v0.2).** The whole loop passes tests against a local stand-in server. It has **not yet been measured with the real Qwen and Gemini services**, so expect rough edges. Reports are very welcome.

## Why YoDive

- **Live, not screenshot by screenshot.** One open connection carries your voice and about one frame per second, plus a fresh frame after every action.
- **The model decides what, your Mac decides where.** The model says "click 发送". Text recognition on your Mac finds the exact spot, so it does not depend on the model guessing pixels, or on the app supporting accessibility.
- **Chinese and English from day one**, in the interface, on screen and by voice.
- **Small.** Native Swift, no Python, no Electron, no third-party packages. The download is about 1 MB.
- **Careful by default.** It only says what it would do until you choose "Really do it".

## Install

macOS 14 or later, Apple silicon or Intel.

**[Download YoDive for Mac](https://github.com/wdzhwsh4067/yodive/releases/latest/download/YoDive.dmg)** (about 1 MB), open it, and drag YoDive to Applications.

YoDive is not notarized by Apple yet, so macOS blocks the first open. Open it once, then go to System Settings > Privacy & Security and click **Open Anyway**. Once is enough.

Or use one line in Terminal. It checks the download, then installs the app and the `yodive` command:

```bash
curl -fsSL https://raw.githubusercontent.com/wdzhwsh4067/yodive/main/install.sh | sh
```

## Use

<img src="docs/images/app-en.png" alt="YoDive's settings window, the approval question, and the listening bar">

1. Open YoDive. A small parachute appears in the menu bar, and Settings opens.
2. Paste your key: [Gemini](https://aistudio.google.com/apikey), or [Qwen](https://bailian.console.aliyun.com/) with its workspace ID (Beijing region). It is kept in your Keychain.
3. Allow Screen Recording and Microphone, then reopen YoDive.
4. Press **⌃⌥Y** anywhere and say what you want. It starts in practice mode: it says what it would do and touches nothing.
5. Happy with it? Choose **Really do it** and allow Accessibility.

The first start can take a minute while macOS prepares its text recognizer. After an update, macOS may ask for the permissions again.

<details><summary>Command line</summary>

```bash
yodive key gemini
```

```bash
yodive doctor
```

```bash
yodive live --text "open Safari and scroll down"
```

`yodive live` listens to the microphone instead. Add `--act` to let it really click and type. Permissions go to your terminal app.

</details>

<details><summary>Build it yourself</summary>

Needs Xcode. Everything ends up in `dist/`.

```bash
git clone https://github.com/wdzhwsh4067/yodive && cd yodive && ./App/build.sh
```

</details>

## How it works

<img src="docs/images/flow-en.png" alt="Your voice and screen go to a realtime model, which says what to do. Text recognition on your Mac finds where. A safety check asks you about risky steps, then the mouse and keyboard act and a fresh frame goes back.">

## Skydive and YoDive

| | OpenAI Skydive | YoDive |
|---|---|---|
| Source code | Closed | Open, MIT |
| Who can use it | ChatGPT Pro outside the EEA, UK and Switzerland, and Business Premium | Anyone with a Qwen or Gemini key |
| Models | OpenAI | Qwen Omni Realtime, Gemini Live |
| Screen | Live video | About 1 frame a second, plus one after each action |
| Speed | Much faster, and tuned for this | Not measured yet |
| App | Built into the ChatGPT app | Menu bar app and command line |

Skydive details are from [OpenAI's announcement](https://openai.com/index/meet-skydive/) on December 14, 2026.

## Safety and privacy

- **Esc stops everything.**
- It asks before pressing Return, and before clicking things that look like send, delete, pay, submit or install. This works from a word list and can miss things. Watch it while it works.
- It will not type while a password field has focus.
- **While it runs, your whole main screen and your voice go to the model provider you chose.** Close anything private first. YoDive has no server and collects nothing.

## Not there yet

Notarized downloads, more than one display, working in the background without taking your pointer, spoken replies, speed and accuracy numbers with real models, Windows and Linux.

## Questions

**Is this made by OpenAI?** No. It is an independent project and does not use OpenAI's Skydive service.

**Does it work in China?** Yes, with a Qwen key from Alibaba Model Studio's Beijing region.

**What does it cost?** YoDive is free. You pay your model provider for what you use.

**Does it work with WeChat?** That is a goal, and why it reads the screen instead of relying on accessibility. It is not tested yet, and automating some apps may break their rules.

## Contributing

`swift test` runs everything without a key. Good first contributions: [reports from real apps](https://github.com/wdzhwsh4067/yodive/issues/new/choose) and new models. See [CONTRIBUTING.md](CONTRIBUTING.md).

If this is useful to you, a star helps other people find it.

MIT licensed. Not affiliated with OpenAI, Alibaba or Google.
