<h1 align="center">YoDive · 动口</h1>
<p align="center"><b>You say it. Your Mac does it.</b><br>An open-source, real-time voice and screen agent for macOS. An independent alternative to OpenAI Skydive.</p>
<p align="center">English | <a href="README.zh-CN.md">简体中文</a></p>

YoDive streams your voice and your screen to a realtime model, and the model clicks, types and scrolls for you. Bring your own key: **Qwen** (works in mainland China) or **Gemini Live**.

> **Status: early preview (v0.1).** The whole loop passes tests against a local stand-in server. It has **not yet been measured with the real Qwen and Gemini services**, so expect rough edges. Reports are very welcome.

## Why YoDive

- **Live, not screenshot by screenshot.** One open connection carries your voice and about one frame per second, plus a fresh frame after every action.
- **The model decides what, your Mac decides where.** The model says "click 发送". Text recognition on your Mac finds the exact spot, so it does not depend on the model guessing pixels, or on the app supporting accessibility.
- **Chinese and English from day one**, in the interface, on screen and by voice.
- **Small.** Native Swift, no Python, no Electron, no third-party packages. The program is under 1 MB.
- **Careful by default.** It only says what it would do until you add `--act`.

## Install

You need macOS 14 or later and Apple's command line tools (`xcode-select --install`).

```bash
git clone https://github.com/wdzhwsh4067/yodive && cd yodive && swift build -c release
```

```bash
sudo mkdir -p /usr/local/bin && sudo cp .build/release/yodive /usr/local/bin/
```

## Use

1. Save a key. It goes into your Keychain.

   ```bash
   yodive key gemini
   ```

   Or `yodive key qwen`, with an API key and workspace ID from [Alibaba Model Studio](https://bailian.console.aliyun.com/) (Beijing region).

2. Check permissions. Your terminal app needs Screen Recording, Microphone and, for `--act`, Accessibility.

   ```bash
   yodive doctor
   ```

3. Try it safely. It listens and watches, but touches nothing.

   ```bash
   yodive live
   ```

4. Let it work.

   ```bash
   yodive live --act
   ```

Prefer typing? `yodive live --text "open Safari and scroll down"`. The first run can take most of a minute while macOS prepares its text recognizer.

## How it works

```mermaid
flowchart LR
    V[Your voice] --> M[Realtime model<br/>Qwen or Gemini]
    S[Your screen<br/>about 1 frame/s] --> M
    M -->|"click 发送"| G[Text recognition<br/>on your Mac]
    G --> C{Risky?}
    C -->|yes| Y[You approve]
    C -->|no| A[Mouse and keyboard]
    Y --> A
    A -->|fresh frame| S
```

## Safety and privacy

- **Esc stops everything.**
- It asks before pressing Return, and before clicking things that look like send, delete, pay, submit or install. This works from a word list and can miss things. Watch it while it works.
- It will not type while a password field has focus.
- **While it runs, your whole main screen and your voice go to the model provider you chose.** Close anything private first. YoDive has no server and collects nothing.

## Not there yet

A menu bar app, signed downloads, more than one display, working in the background without taking your pointer, spoken replies, speed and accuracy numbers with real models, Windows and Linux.

## Contributing

`swift test` runs everything without a key. Good first contributions: reports from real apps, and new models (one type in [`Wire.swift`](Sources/YoDiveCore/Wire.swift)).

MIT licensed. Not affiliated with OpenAI, Alibaba or Google.
