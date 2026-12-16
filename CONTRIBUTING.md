# Contributing · 参与贡献

English or Chinese, both are fine. 中文、英文都可以。

```bash
swift test
```

No key or permission is needed: a local stand-in server plays the model. 不需要 key，也不需要系统权限。

| File | What it does |
|---|---|
| [`Wire.swift`](Sources/YoDiveCore/Wire.swift) | Message formats for each realtime model. **Add a model here.** |
| [`LocalCommand.swift`](Sources/YoDiveCore/LocalCommand.swift) | Plain commands without a key. **Add a phrase here.** |
| [`Performer.swift`](Sources/YoDiveCore/Performer.swift) | Finds, asks, then acts |
| [`Grounding.swift`](Sources/YoDiveCore/Grounding.swift) | Turns "click Send" into an exact point |
| [`Action.swift`](Sources/YoDiveCore/Action.swift) | What the model may do, and what needs your approval |
| [`Screen.swift`](Sources/YoDiveCore/Screen.swift) | Screen capture and text recognition |
| [`Session.swift`](Sources/YoDiveCore/Session.swift) | The live loop |
| [`Hands.swift`](Sources/YoDiveCore/Hands.swift) | Mouse and keyboard |
| [`Sources/YoDiveApp`](Sources/YoDiveApp) | The menu bar app |
| [`App/build.sh`](App/build.sh) | Packages the app and DMG |

Most wanted · 最需要的帮助

- Reports from real apps. 真实软件里的使用反馈。
- More risky words in more languages. 补充更多语言的危险操作关键词。
- New realtime models. 接入新的实时模型。

Keep changes small and add a test for new behavior. Please do not weaken the approval step.
