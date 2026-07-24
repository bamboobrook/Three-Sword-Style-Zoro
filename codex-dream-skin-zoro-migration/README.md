# Codex Dream Skin「索隆 · 三刀流」迁移包

这是一个面向 macOS 的自包含迁移包，包含主题、2560×1440 背景、
Codex Dream Skin Studio 1.2.0 引擎，以及 Codex 更新后自动恢复主题的
watchdog 和 LaunchAgent 模板。

本包不包含 API Key、Codex/ChatGPT 登录状态、令牌、`auth.json` 或运行日志。

## 安装

目标 Mac 需要先正常启动过一次 Codex，然后退出 Codex。

```bash
cd "/path/to/codex-dream-skin-zoro-migration"
./install.sh --dry-run
./install.sh --load-agent
```

`--dry-run` 只检查并显示操作。`--load-agent` 会安装文件并加载自动恢复服务；
请在 Codex 已退出时使用。之后正常启动 Codex，watchdog 会在必要时以
`127.0.0.1:9341` 重新应用主题。

若只想复制文件、暂不加载自动恢复服务：

```bash
./install.sh
```

之后可在 Codex 已退出时运行：

```bash
./install.sh --load-agent
```

安装器会把目标机原有引擎、活动主题、同 ID 主题和 LaunchAgent 备份到：

```text
~/Library/Application Support/CodexDreamSkinStudio/migration-backups/<时间戳>/
```

## 启停与移除自动恢复

`launchers/Enable Codex Dream Skin.command` 和
`launchers/Disable Codex Dream Skin.command` 可启停更新恢复服务，不删除主题。

彻底移除自动恢复配置但保留主题和引擎：

```bash
./uninstall-autostart.sh
```

## 目标路径

- 引擎：`~/.codex/codex-dream-skin-studio`
- 活动主题：`~/Library/Application Support/CodexDreamSkinStudio/theme`
- 主题库：`~/Library/Application Support/CodexDreamSkinStudio/themes/custom-1784517458680`
- watchdog：`~/.codex/codex-dream-skin-autostart/watchdog.sh`
- LaunchAgent：`~/Library/LaunchAgents/com.openai.codex-dream-skin-autostart.plist`

LaunchAgent 由安装器按目标机的 `$HOME` 生成，不包含源 Mac 用户名。

## 依赖和兼容性

- macOS
- 官方 Codex 桌面应用，bundle identifier `com.openai.codex`
- Codex 至少启动过一次，存在 `~/.codex/config.toml`
- Dream Skin Studio `1.2.0`
- Node.js `>=20`；引擎默认使用并校验 Codex 应用内置、由 OpenAI 签名的 Node，
  不需要全局安装 Node
- 制作本包时验证的 Codex 内置 Node：`v24.14.0`
- 本包制作时验证的 Codex 版本：`26.721.30844`，build `5813`
- 本包制作时的 macOS：`15.6.1`，build `24G90`

背景图 SHA-256 和完整文件校验见 `SHA256SUMS`。
