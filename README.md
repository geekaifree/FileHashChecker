# FileHashChecker - 文件哈希校验

秒算文件 MD5/SHA-1/SHA-256 哈希值，校验文件完整性。

## 功能

| 功能 | 说明 | 系统调用 |
|:-----|:-----|:---------|
| 📄 选择文件 | 系统文件选择器 | `file_picker` |
| 🔢 MD5 | 秒级计算 | `md5 -q` |
| 🔢 SHA-1 | 秒级计算 | `shasum -a 1` |
| 🔢 SHA-256 | 秒级计算 | `shasum -a 256` |
| 📋 一键复制 | 复制哈希到剪贴板 | `Clipboard` |
| 🔄 文件对比 | 自动对比 SHA-256 | `shasum` |

## 安装

下载 `FileHashCheckerGUI.dmg` → 拖拽安装 → 右键打开
