# 浮笺

一个本机自用的 macOS 菜单栏纯文本悬浮记录工具。

## 功能

- 顶部菜单栏图标入口
- `Show Note` 显示悬浮记录面板
- `Quit` 退出应用
- 菜单栏菜单支持 English / 中文两种界面语言切换
- 不显示 Dock 图标
- 窗口只保留关闭和最小化按钮，隐藏绿色最大化按钮
- 顶部工具栏靠右并与窗口按钮保持同一行
- 首次显示为右侧抽屉
- 拖动或调整大小后记住窗口位置
- 支持在全屏 Space 中悬浮
- 当前草稿自动保存到 `~/Documents/FloatNote/current.txt`
- 点击 `Save` 后归档到 `~/Documents/FloatNote/history/*.txt` 并清空当前草稿
- `History` 面板按时间倒序查看历史记录
- `History` 面板支持搜索框按关键词过滤历史标题和全文
- `History` 列表区和预览区使用不同背景色分隔
- `History` 列表和预览区域使用可拖动分隔条调整上下占比
- 历史记录支持 `Load to Current` 和 `Delete`
- 支持 `Command+V` 粘贴、`Command+A` 全选等标准编辑快捷键
- 关闭按钮仅隐藏窗口
- 外观跟随系统浅色/深色

## 构建

```bash
./scripts/build_app.sh
```

构建产物会生成在：

```text
build/浮笺.app
```

## 运行

```bash
open build/浮笺.app
```

启动后，点击 macOS 顶部菜单栏的笔记图标，选择 `Show Note`。
