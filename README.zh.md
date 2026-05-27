# remote-pbcopy

> 一条命令，把远程机器的输出直接复制到本地 Mac 剪切板 — 无需额外工具，通过 SSH 即可。

**痛点：** SSH 到远程机器后，在 tmux 或 Zellij 这类多窗口工具里工作时，想把一个 pane 的输出传给另一个 pane，或者传给 AI agent，只能靠手动框选 → 复制 → 粘贴，反复横跳，极其繁琐。Linux 上没有 `pbcopy`，`xclip`/`xsel` 也无法跨 SSH 使用。

**解决方案：** 一个极简脚本，将输出包装成 [OSC 52](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html#h3-Operating-System-Commands) 终端转义序列。本地终端（iTerm2）识别到该序列后，直接将内容写入 macOS 剪切板 — 全程透明，复用现有 SSH 连接，零额外配置。

---

[English](README.md)

---

## 工作原理

```
远程命令输出
  → base64 编码
  → 包装成 \033]52;c;<data>\a
  → 通过 SSH 发回本地终端
  → iTerm2 将内容写入 macOS 剪切板
```

无 socket、无端口转发、无后台进程。只是一个终端转义序列。

## 前提条件

**本地 Mac（一次性配置）：**

iTerm2 → Settings → General → Selection → 勾选 **"Applications in terminal may access clipboard"**

**终端复用器透传：**
- **Zellij：** 开箱即用，无需配置
- **tmux：** 在 `~/.tmux.conf` 中添加 `set -s set-clipboard on`

## 安装

在**远程 Linux 机器**上执行：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Meteors27/remote-pbcopy/main/install.sh)
```

然后重新加载 shell 配置：

```bash
source ~/.bashrc   # 或 source ~/.zshrc
```

### 手动安装

```bash
# 1. 安装 pbcopy
sudo tee /usr/local/bin/pbcopy << 'EOF'
#!/bin/bash
printf "\033]52;c;$(cat | base64 | tr -d '\n')\a"
EOF
sudo chmod +x /usr/local/bin/pbcopy

# 2. 添加 cpy alias（同时显示输出并复制）
echo "alias cpy='tee >(pbcopy)'" >> ~/.bashrc
source ~/.bashrc
```

## 使用方法

```bash
# 复制到剪切板（无终端输出）
echo "hello" | pbcopy
cat file.txt | pbcopy
git log --oneline | head -20 | pbcopy

# 显示输出的同时复制
ls -la | cpy
grep -r "TODO" . | cpy
```

## 验证安装

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Meteors27/remote-pbcopy/main/install.sh) --verify
```

## 局限性

- **需要 iTerm2**（或其他支持 OSC 52 的终端，如 WezTerm、Kitty）
- **大内容**（>100KB）在某些终端下可能被截断
- **多跳 SSH**（跳板机场景）：OSC 52 信号只能穿透直接连接的那一层终端

## License

MIT
