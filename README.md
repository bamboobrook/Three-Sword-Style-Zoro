# 索隆 · 三刀流 Codex 主题

这是一份用于 macOS Codex Desktop 的本地主题包。它使用 Codex Dream Skin Studio 的本机回环 CDP 注入，不修改官方应用、`app.asar` 或代码签名。

## 内容

- `theme/`: 2560x1440 索隆三刀流背景和主题元数据。
- `engine/`: Codex Dream Skin Studio 1.3.3。
- `autostart/`: 仅在 Codex 应用版本变化后重配皮肤的 watchdog 与 LaunchAgent 模板。
- `install.sh`: 部署主题、生成本机路径的 LaunchAgent，并加载自动重配服务。

## 安装

运行 `./install.sh --load-agent`。该命令只部署主题和自动重配服务，不重启 Codex。

之后运行：

```bash
~/.codex/codex-dream-skin-studio/scripts/start-dream-skin-macos.sh --prompt-restart
```

首次应用会要求确认重启。之后 watchdog 每 90 秒检查一次已安装 Codex 的构建版本；仅检测到版本变化且 Codex 正在运行时，才会用同一套本机回环注入重新启动并应用皮肤。它不会读取或修改 API Key、登录令牌或官方应用文件。
