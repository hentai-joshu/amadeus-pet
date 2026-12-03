# Amadeus Pet

macOS 桌面宠物 AI 助手，Kurisu（牧濑红莉栖）主题。基于 Electron + React + Vite，可连接任意 Anthropic 兼容接口（本地 vLLM、[magpie](https://usemagpie.ai) 网关、Claude、各类中转站）进行流式对话。

Amadeus 只通过 HTTP 访问你填写的模型地址：不启动、不重启、不探测任何服务器进程。

> **平台支持**：仅 macOS（Apple Silicon）。全局划词与桌面观察依赖 macOS 辅助功能与 ScreenCaptureKit，其他平台未适配。
>
> **免责声明**：《命运石之门》角色及相关设定的权利归原作者与权利方所有。本项目是非商业性质的个人作品，随仓库附带的角色立绘为同人素材，仅用于演示界面效果，不构成任何授权。如果你要发布自己的分支，请替换 `src/assets/` 下的图片。

---

## 界面预览

| 桌宠面板 | 划词翻译 |
| --- | --- |
| ![桌宠面板](docs/screenshots/main-panel.jpg) | ![划词翻译](docs/screenshots/selection-translate.jpg) |

| 待办 | 日程 |
| --- | --- |
| ![待办](docs/screenshots/todo.jpg) | ![日程](docs/screenshots/schedule.jpg) |

| 主题色 | 聊天室模式 |
| --- | --- |
| ![主题色](docs/screenshots/theme.jpg) | ![聊天室模式](docs/screenshots/chatroom.jpg) |

![角色状态](docs/screenshots/character-states.jpg)

走路动画（四帧循环，实际效果会按行走方向水平翻转）：

![走路动画](docs/screenshots/walk.gif)

> 截图来自开发过程中的公开笔记，界面细节以当前版本为准。

---

## 安装 & 启动

### 方式一：安装包（推荐）

从 [Releases](https://github.com/hentai-joshu/amadeus-pet/releases/latest) 下载 `Amadeus-Pet-<version>-arm64.dmg`，挂载后把 **Amadeus Pet** 拖进 Applications。

需要 Apple Silicon（arm64）与 macOS 12.3 或更高版本（桌面观察依赖 ScreenCaptureKit）。

当前构建未做 Apple 公证，首次打开会被 Gatekeeper 拦下：右键点图标 → 打开，或执行一次

```bash
xattr -dr com.apple.quarantine "/Applications/Amadeus Pet.app"
```

启动后双击气泡打开面板，填写模型档案即可开始对话。

### 方式二：从源码运行

需要 Node.js 20.19+ 或 22.12+（Vite 7 的要求，建议 22 LTS）、macOS 和 Xcode Command Line Tools。

```bash
npm install
npm start          # 构建前端 + 编译原生组件 + 启动 Electron
```

首次使用全局划词浮窗时，需要在“系统设置 → 隐私与安全性 → 辅助功能”中启用 `AmadeusSelectionAgent`（打包版中位于 `Amadeus Pet.app/Contents/Resources/native/`）；若列表中同时出现 Amadeus，也一并启用。应用启动时不会主动申请该权限，只在你第一次使用划词（`⌘⌥Y` 或选中文字）时提示。

首次使用桌面观察时，还需要在“系统设置 → 隐私与安全性 → 屏幕录制”中允许 `AmadeusScreenObserver` 或 Amadeus。

如果 `npm install` 后 Electron 被 macOS 拦截或进程立即退出，见「开发流程 → macOS 风控」。

## 源代码备份

日常开发建议用 tar.gz 备份，体积小方便传输：

```bash
tar -czf amadeus-pet-backup-YYYYMMDD.tar.gz --exclude='node_modules' --exclude='dist' .
```

备份不包含 `node_modules` 和 `dist`。恢复时解压后 `npm install` 重装依赖即可。

## 打包成 macOS 应用

需要 macOS + Xcode Command Line Tools（编译两个 Swift 组件）。

```bash
npm install
npm run dist      # 前端构建 + 原生组件编译 + 打包 + 生成 DMG
```

产物在 `release/`：

- `Amadeus-Pet-<version>-arm64.dmg` — 分发用，挂载后把 app 拖进 Applications
- `Amadeus-Pet-<version>-arm64.zip` — 便携版
- `mac-arm64/Amadeus Pet.app` — 未压缩的 app，调试用

只想要可运行的 app、不打安装包时用 `npm run pack`。

打包细节：

- `scripts/after-pack.mjs` 会在打包后自动做 **ad-hoc 签名**（`codesign --sign -`）并清除隔离属性。这一步不是可选项：未签名的 Electron 会被 macOS XProtect 判定为可疑二进制并**实时删除**，表现为「.app 刚生成就消失」或启动即退出。
- `scripts/make-dmg.sh` 用系统自带 `hdiutil` 生成 DMG，不依赖联网下载额外组件。
- 应用图标由 `src/assets/kurisu-chibi-idle.png` 生成，成品在 `build/icon.icns`。
- 当前为**未公证（notarized）**版本，没有 Apple Developer ID。别人下载 DMG 后首次打开会被 Gatekeeper 拦截，需要右键 → 打开，或执行：

```bash
xattr -dr com.apple.quarantine "/Applications/Amadeus Pet.app"
```

想要双击直接打开，需要开发者账号做 codesign + notarize，这一项尚未配置。

---

## 配置

首次启动双击气泡打开面板，填写模型档案：

- **档案名称** — 显示在菜单里的名字，例如「本地 Qwen 3.6」「magpie · GLM-5.3」
- **API 地址** — Anthropic 兼容根地址。本地 vLLM 为 `http://127.0.0.1:8000`；magpie 网关为 `http://127.0.0.1:3425`
- **API Key** — 可选。本地网关可留空；填写后用系统钥匙串加密保存
- **模型** — 点「读取」从 `{地址}/v1/models` 拉取模型列表，也可以直接手填模型 id
- **思考强度** — 关闭 / 低 / 中 / 高 / 更高 / 最大 / 极限，映射到该模型的推理档位
- **最大输出 tokens** — 单次回复上限，默认 8192

配置文件保存在 `~/Library/Application Support/amadeus-pet/config.json`，权限为 `600`。旧版的 `{apiUrl, apiKey, model}` 单份配置会在首次读取时自动迁移为一个档案，明文密钥在下次保存时转成密文。

### 多档案与快速切换

一个档案就是一套「地址 + 密钥 + 模型 + 思考强度」。右键菜单 →「模型」可以：

- 查看当前档案、模型和 API 地址（不显示密钥）
- 在多个档案之间一键切换
- 临时改本次运行的思考强度，选择「跟随档案默认」可还原
- 打开「模型设置…」管理全部档案：新增、编辑、测试连接、设为当前、删除

聊天室标题栏也有「模型」按钮，打开同一个设置面板。至少保留一个档案，删除最后一个会被拒绝。

### magpie 网关

magpie 在本机 `127.0.0.1:3425` 上同时提供 OpenAI、Anthropic、Gemini 三套接口，Amadeus 使用其中的 `/v1/messages`。模型 id 形如 `zcode/GLM-5.3`、`codex/gpt-6.1-sol`，前缀是 magpie 里的供应商。

思考强度通过 Anthropic 的 `thinking.budget_tokens` 传递，由 magpie 换算成模型自身的档位；不同模型支持的档位数量不同（例如 3 档或 7 档），设置面板会显示当前模型的可选档位。本机访问不需要密钥，但 magpie 支持签发受限网关 key，需要时填入即可。

magpie 档案下，聊天区的“联网”按钮走网关自带的 `web_search` MCP（`/mcp/magpie/web-search`），不需要再单独配置搜索服务；搜索结果仍只临时注入当前请求，不写入聊天记录。模型输入框在读取列表后变为下拉选择（显示 magpie 的友好名称），并保留手动输入框填列表外的模型 id。

### 联网搜索

- 档案地址是 magpie 网关（`127.0.0.1:3425`）时，搜索走网关自带的 `web_search`，无需配置。
- 其他档案使用你自己的 Tavily API Key 直连 `api.tavily.com`。在「模型设置 → 联网搜索」里填入，Key 用系统钥匙串加密保存。
- 两种方式的搜索结果都只在当前请求中临时注入，不写入聊天历史、摘要或知识文件；搜索关键词会发送给对应的搜索服务。

---

## 操作方式

| 操作 | 效果 |
|------|------|
| 点击窗口任意位置拖动 | 移动窗口（气泡和面板区域除外） |
| 双击气泡 | 打开/关闭助手面板，窗口高度自动变化 |
| 右键菜单 | 显示/隐藏面板、唤醒窗口、字体缩放、漫游开关、自主发言开关、退出（托盘菜单还包含角色、模型、划词翻译、翻译语言/快捷键、桌面观察） |
| 右键「模型」 | 查看当前档案/模型/API、切换档案、临时调整思考强度、打开模型设置 |
| 聊天室「模型」按钮 | 打开模型设置面板，管理档案与连接测试 |
| 选中文字 | 自动显示翻译浮窗；默认中文翻译成英文，其他语言翻译成中文 |
| 浮窗按钮 | 翻译、总结、复制译文、问 Amadeus；翻译和总结均为流式显示 |
| `⌘⌥Y` | 手动读取当前选区并显示翻译浮窗（可在菜单中关闭） |
| `⌘⌥A` | 一键唤醒当前模式窗口（桌宠或聊天室） |
| 右键“桌面观察” | 观察当前窗口或当前显示器；可单独开启自主观察 |
| 输入框聚焦/失焦 | 自动取消/恢复置顶，使输入法可见 |
| "+ 文件" 按钮 | 加载本地文本文件到知识库 |
| "+ 图片" 按钮 | 选择图片添加到暂存区 |
| 拖拽图片到窗口 | 自动添加到图片暂存区 |
| 粘贴图片（Cmd+V） | 从剪贴板直接粘贴截图/图片到暂存区 |
| 消息气泡 ↻ 按钮 | 对 AI 回复不满意时重新生成 |
| 文件标签 × | 移除已加载的文件 |
| 图片缩略图 × | 移除暂存图片 |
| ⌘/Ctrl+Enter | 换行输入（Enter 直接发送） |
| 右键 "Browser Mode" | 打开浏览器模式窗口，桌宠窗口隐藏 |
| 面板"提醒"按钮 | 打开提醒设置面板 |
| 浏览器模式"日程"按钮 | 弹出日程安排管理面板 |
| 浏览器模式"待办"按钮 | 弹出待办事项管理面板 |
| 面板"聊天室"按钮 | 一键进入浏览器模式 |

---

## 功能清单

### 基础

- 透明无框置顶窗口，可自由拖动
- 流式对话（SSE），Markdown 渲染回复
- Kurisu 傲娇人设（system prompt 内建），使用颜文字禁用 emoji
- 本地文件知识库（txt/md/json/js/py/html/css 等纯文本文件，单文件上限 60KB）
- 知识文件在内存中按段落分块，根据当前问题选取最多 5 个相关片段；不修改原文件，不生成磁盘索引
- 长对话自动压缩：较早消息生成仅驻留本次运行内存的摘要，历史图片不再重复发送给模型
- 联网搜索：magpie 档案用网关自带的 web_search，其他档案用自备的 Tavily API Key；搜索上下文只临时注入当前请求
- 右键菜单提供角色工作区入口、模型档案切换和手动重连；当前角色为牧濑红莉栖，模型可在「本地 Qwen 3.6」与任意 magpie 模型之间切换
- 桌宠面板和聊天室标题栏支持即时修改主题色，外观偏好保存在本地
- emoji 前端过滤
- 输入法兼容（输入时自动取消置顶）
- 面板关闭时窗口自动缩小（310px），打开时自动拉长（800px）
- 实时心情系统：AI 在回复中标注心情，前端解析后显示在角色卡片
- 拖拽图片到窗口可快速添加到暂存区
- 全局划词翻译浮窗：监听 macOS 可访问的选中文字，提供翻译、总结、复制译文和问 Amadeus；微信通过 `⌘⌥Y` 读取并恢复剪贴板，普通 `⌘C` 不受影响；翻译/总结请求不写入聊天历史
- 桌面观察：用户可要求观察当前窗口/桌面；开启自主观察后，仅在自主发言周期检查当前外部窗口画面，截图只在内存中处理，不写入磁盘、聊天记录或摘要

### 多模态图片

- "+ 图片"按钮选择本地图片（png/jpg/jpeg/gif/webp），单文件上限 4MB
- 拖拽图片文件到窗口自动识别并添加到暂存区
- 图片暂存区预览（48x48 缩略图），支持 × 移除
- 发送时图片转为 base64，通过 Anthropic content block 格式发送给视觉模型
- 消息气泡内渲染图片（max-height: 200px）
- 浏览器模式同样支持图片功能
- 两窗口间图片消息完全同步

### 重新回答

- 每条 AI 回复气泡右下角悬停显示 `↻` 重新回答按钮
- 点击后删除该条回复，用完整对话历史重新调用 AI 生成
- 仅对非 streaming 的 assistant 消息显示
- 面板模式和浏览器模式均支持

### 粘贴图片

- 输入框支持直接从剪贴板粘贴图片（Cmd+V / Ctrl+V）
- 适合快速粘贴截图、录屏截帧等场景
- 粘贴的图片自动进入暂存区预览，发送时转为 base64 发送给视觉模型
- 纯文本粘贴不被拦截（浏览器默认行为）
- 支持多图连续粘贴

### 自主发言系统

- 空闲 10 分钟后 Amadeus 主动发起对话（回顾聊天、好奇用户在做的事、分享科学知识、吐槽被冷落）
- 面板打开时：消息出现在聊天区；面板关闭时：消息显示在脚下气泡
- 气泡发言 8 秒后自动消失，窗口高度自适应
- 右键菜单 "Proactive Speech" 开关可禁用
- 用户发消息后自动重置计时器，不打断当前对话
- 同时支持桌宠模式和浏览器模式

### 时间感知

- 每次对话时向 AI 注入当前日期、星期、时间（精确到分钟）
- 让 Amadeus 能根据时间做出反应（如深夜关怀、饭点提醒、作息吐槽）

### 通知系统

- macOS 原生系统通知（右上角弹出）
- 与自主发言独立，用于功能性提醒
- 点击通知可恢复应用窗口
- 首次使用需授予通知权限

### 提醒功能

- **喝水提醒** — 设定间隔（5-180 分钟），循环触发通知
- **吃饭提醒** — 设定午饭/晚饭时间，到点通知
- **番茄钟** — 设定专注时长（5-120 分钟），倒计时到零通知
- **正计时** — 无限制正计时，暂停/重置随时控制
- **闹钟** — 设定固定时间，支持每天重复
- 所有提醒设置自动持久化（localStorage），重启后保留
- 番茄钟/正计时运行时，状态气泡变为计时器显示（倒计时/正计时）

### 日程安排

- 在浏览器模式顶部点击"日程"按钮，弹出日程管理面板
- 支持多日日程：添加时可选择日期（今天/明天/未来任意日期）
- 日程自动按日期分组显示，同一天内按开始时间排序
- 每组显示日期标签（今天/明天/M/D 星期X），清晰区分不同日期的安排
- 添加/编辑表单均内置日期选择器，默认当天
- 日程信息自动注入 System Prompt（今明两天的日程），Amadeus 在对话和自主发言时会参考
- 日程开始时间到点时自动发送 macOS 系统通知提醒（按日期精准触发）
- 每个日程事件只通知一次，超期事件自动清理（保留7天）
- 日程设置自动持久化（localStorage），重启后保留

### 待办事项 / 备忘录

- 浏览器模式顶部"待办"按钮弹出管理面板
- 添加事项支持优先级（低/中/紧急）、类别（任务/备忘/想法）、可选截止日期
- 全部/未完成/已完成筛选，勾选完成、清除已完成
- 未完成的待办自动注入 System Prompt，Amadeus 对话和自主发言时会参考并催促
- 当天到期的待办早上 09:00 自动发送 macOS 通知提醒
- 桌宠面板提醒区显示待办预览（未完成数 + 超期数），点击打开浏览器模式
- 所有设置自动持久化（localStorage），重启后保留

### 聊天室入口

- 桌宠面板顶部新增"聊天室"按钮，一键进入浏览器模式
- 浏览器模式顶部新增"日程"和"待办"入口
- 右键菜单"Browser Mode"切换方式依然保留

### 状态动画（5 种状态）

- **Idle**（空闲）— 5 张_IDLE_ 图片 10s 轮播（idle、typing、reading、teacup、experiment）
- **Walking**（走动）— 4 张走路帧 350ms 切换，根据移动方向左右镜像
- **Thinking**（思考中）— 思考动画
- **Speaking**（说话中）— 说话动画
- **Alert**（异常）— 晃动动画，3s 后自动恢复

### 字体控制

- 右键菜单 Zoom In (+) / Zoom Out (-) / Reset to Default
- 范围 8px ~ 24px，默认 13px
- CSS 变量 `--font-size` 动态控制

### 自动漫游系统

- 闲置 5 分钟后角色自动在屏幕上漫游
- 漫游速度 25px/s，到达目标点暂停 5 分钟后继续
- 漫游时自动关闭面板，保持窗口置顶
- 根据左右移动方向自动切换图片（CSS `scaleX(-1)` 镜像）
- 用户任何交互（聊天、右键、打开面板）立即停止漫游并重置计时
- 右键菜单可开关漫游功能

### 浏览器模式

- 右键菜单"Browser Mode"打开独立窗口（960x680，可自由缩放）
- 打开浏览器模式时桌宠窗口自动隐藏
- 浏览器窗口左侧显示角色卡片 + 角色形象（idle 轮播 + 状态动画）
- 角色卡片显示 Kurisu 头像、Labmem No.004 身份、实时状态和心情
- 右侧为完整对话面板，支持所有功能（聊天、知识库、⌘/Ctrl+Enter 换行）
- "← 返回桌宠"按钮关闭浏览器窗口，恢复桌宠显示
- 两个窗口对话历史和知识库文件完全互通
- 浏览器模式右键菜单支持字体缩放、清空对话

### 角色心情系统

- AI 在每次回复末尾用 `<mood>心情描述</mood>` 标注当前心情
- 前端自动解析并显示在浏览器模式的角色卡片上
- 心情根据对话内容真实反映（如"傲娇地帮忙"、"被夸奖有点害羞"、"充满好奇"）

### 称呼反应系统

- 被叫"助手" → 愤怒吐槽："都说了不许叫我助手啊喂！"
- 被叫"克里斯蒂娜" → 立刻纠正："都说了后面没有蒂娜！"
- 被同时叫"助手"和"克里斯蒂娜" → 爆发式抗议："助手禁止！蒂娜也禁止！"
- 被随意起绰号 → 严肃抗议要求停止
- 被直接叫"红莉栖"或"Kurisu" → 害羞慌乱，但内心并不讨厌

### Markdown 渲染

- 使用 `markdown-it` + `katex` 三阶段渲染管线：提取数学公式 → 渲染 Markdown → 恢复公式
- 支持 `$$...$$`、`\[...\]`、`[...]`（块级公式）和 `$...$`、`\(...\)`、`(...)`（行内公式）
- `**...**` 包裹的公式会正确分离粗体标记和 LaTeX 内容
- HTML 标签安全过滤，只允许数学公式占位符通过
- 公式正确渲染上下标、分式、cases 等复杂结构

---

## 项目结构

```
amadeus-pet/
├── electron/
│   ├── main.js          # 主进程：窗口、tray、IPC、聊天/选区任务 API、图片/文件读取、漫游、自主发言、浏览器模式、通知
│   ├── preload.js       # 渲染进程桥接：暴露 petApi 给前端
│   ├── selection-popup.html          # 全局选区翻译浮窗
│   ├── selection-popup-preload.js    # 翻译浮窗 IPC 桥接
│   └── ...
├── native/
│   ├── AmadeusSelectionAgent.swift   # macOS 辅助功能选区监听器和快捷键兜底
│   └── AmadeusScreenObserver.swift   # macOS ScreenCaptureKit 截图组件
├── scripts/
│   ├── build-selection-agent.mjs     # 编译 macOS 选区监听器
│   ├── build-screen-observer.mjs     # 编译 macOS 截图组件
│   ├── after-pack.mjs                # 打包后 ad-hoc 签名，避免 XProtect 删除
│   └── make-dmg.sh                   # 用 hdiutil 生成 DMG
├── build/
│   └── icon.icns        # 应用图标（由立绘生成）
├── src/
│   ├── main.jsx         # React 入口
│   ├── App.jsx          # 主组件：状态管理、聊天、选区提问接入、上下文压缩、图片上传、知识库检索、漫游方向、idle 轮播、心情系统、自主发言、提醒/通知、计时器、日程安排、待办事项
│   ├── styles.css       # 全部样式：布局、动画、气泡、面板、消息、镜像、角色卡片、提醒面板、日程弹窗、待办弹窗
│   └── assets/          # 角色图片（12 张 PNG）
│       ├── kurisu-chibi-idle.png              # 空闲主图
│       ├── kurisu-chibi-idle-typing.png       # 空闲-打字
│       ├── kurisu-chibi-idle-reading.png      # 空闲-阅读
│       ├── kurisu-chibi-idle-teacup.png       # 空闲-喝茶
│       ├── kurisu-chibi-idle-experiment.png   # 空闲-实验
│       ├── kurisu-chibi-walk-1 ~ 4.png        # 走路 4 帧
│       ├── kurisu-chibi-thinking.png          # 思考
│       ├── kurisu-chibi-speaking.png          # 说话
│       └── kurisu-chibi-surprised.png         # 异常
├── index.html           # HTML 入口，含 -webkit-app-region: drag 内联样式
├── vite.config.js       # Vite 配置（base: "./" 适配 file:// 协议）
├── package.json         # 依赖、脚本与 electron-builder 配置
├── LICENSE              # MIT
├── Amadeus-功能优化方案.md # 后续功能规划及当前新版划词翻译实现说明
├── dist/                # 前端构建产物（不入库）
└── release/             # 安装包与 app（不入库）
```

## 依赖

| 包 | 用途 |
|----|------|
| `react` / `react-dom` | UI 框架 |
| `markdown-it` | Markdown 渲染（安全 HTML 过滤 + 自定义占位符） |
| `katex` | LaTeX 数学公式渲染 |
| `electron` | 桌面应用壳 |
| Swift/AppKit/ApplicationServices | macOS 全局选区监听、快捷键兜底 |
| ScreenCaptureKit/ImageIO | 当前窗口/显示器截图和 PNG 内存编码 |
| `vite` + `@vitejs/plugin-react` | 前端构建 |
| `electron-builder` | 打包 .dmg |

---

## 核心原理

### 窗口拖动

使用 `-webkit-app-region: drag`（inline CSS 在 `index.html` 里），整个 `#root` 设为拖动区域，`.panel`、`button`、`input`、`.bubble` 设为 `no-drag`。注意该 CSS 属性只在 `file://` 协议下生效，所以生产模式直接 `npm start` 即可。

### 对话 API

主进程通过 Electron `net.request` 向活动档案的 `/v1/messages`（Anthropic 兼容格式）发起流式请求。SSE 响应逐 chunk 通过 `pet:chat-chunk` IPC 事件推送给渲染进程，实现打字机效果。请求失败不会重试后台服务，只把错误如实显示在对话里。

### 模型档案与思考强度

- `config.json` 结构为 `{ version: 2, activeProfileId, profiles: [...], search: {...} }`；每个档案含 `id / name / baseUrl / apiKey / model / effort / maxTokens`。
- 密钥（档案密钥与 Tavily Key）用 Electron `safeStorage` 加密后以 `enc:` 前缀写入，钥匙串不可用时退回 `plain:` 前缀并依赖 `600` 权限；读取时通过 `revealSecret()` 还原，渲染进程只拿到 `hasKey` 布尔值。
- 旧版单份配置在 `normalizeConfig()` 中自动迁移为一个档案，因此升级不需要手工改文件。
- 每次请求都重新读取活动档案，所以切换档案和改参数立即对下一条消息生效，不需要重启应用。
- 思考强度按固定预算表映射：低 4096、中 8192、高 16384、更高 32768、最大 65536、极限 131072，作为 `thinking.budget_tokens` 发送；开启时 `max_tokens` 自动抬到「预算 + 2048」以满足 Anthropic「预算小于输出上限」的要求。
- 菜单里的临时档位保存在 `runtimeEffort` 内存表，不写回档案，退出应用即失效。
- 翻译与总结固定关闭思考，避免为短文本等待推理；划词浮窗复用同一套档案。

### 联网搜索

- 点击聊天区的“联网”按钮后发送消息，才会触发搜索；按钮显示“已搜N条”表示本轮已取得来源
- **搜索源跟随活动档案**：档案地址是 magpie 网关（`127.0.0.1:3425`）时，走网关自带的 `web_search` MCP，无需任何配置
- 其他档案通过用户自己的 Tavily API Key 直连 `api.tavily.com`，取最多 5 条结果，把标题、摘要和链接临时注入当前请求
- 搜索关键词会发送给对应的搜索服务；结果不写入聊天历史、会话摘要、知识文件或应用配置
- 没有可用来源时会明确报错，不会让模型假装已检索；未开启联网时仍走普通对话流程

### 上下文管理

- 对话消息和知识文件只保存在运行时内存，不写入应用数据文件
- 当前 qwen36 Anthropic 兼容接口无服务端会话状态，因此普通请求会携带 system prompt、会话摘要和必要的对话消息；不会依赖服务器长期记忆
- 普通请求最多携带约 28,000 字符的有效上下文，优先保留最近 12 条消息；自主发言结果只显示在界面，不计入有效上下文
- 历史消息累计超过约 18,000 字符后，使用一次静默请求生成会话摘要；摘要只在本次运行中有效，生成后替代已覆盖的旧消息，清空对话或退出应用后消失
- 提醒面板中的“测试上下文压缩”可强制执行一次压缩；有效消息不足最近 12 条时只显示不可压缩提示
- 历史图片只保留文字占位说明，当前发送的图片仍按原始质量发送给视觉模型

### 知识文件检索

- 文本文件加载后仅保存在内存中，单文件读取上限为 60KB
- 内容按空行分隔的段落切分，超长段落再按约 2,200 字符拆分
- 根据用户当前问题进行本地关键词计分，选取最多 5 个片段注入请求
- 当前实现是轻量关键词检索，不是 embedding 语义检索；适合目前文件数量较少的使用方式
- 原始文件不会被修改，也不会生成持久化索引

### Markdown 渲染管线

使用 `markdown-it` + `katex` 三阶段渲染，完全在 `renderMarkdown()` 函数内完成：

1. **提取阶段** — 用正则从原文中提取所有数学公式，替换为 HTML 注释占位符 `<!--\u{1F344}MB0\u{1F344}-->`（块级）或 `\u{1F344}MI0\u{1F344}`（行内）。`()` 圆括号包裹的公式会处理嵌套括号，并分离 `**`/`_` 标记避免送入 KaTeX。
2. **渲染阶段** — `markdown-it` 将处理后的文本转为 HTML。自定义 `html_inline` / `html_block` 渲染器只允许占位符通过，其余 HTML 全部转义。
3. **恢复阶段** — 用正则将占位符替换回 `katex.renderToString()` 生成的公式 HTML。数学 buffer 为局部变量，无全局状态污染。

CSS 方面 `.msg-bubble` 使用 `overflow-wrap: break-word`（而非 `word-break: break-word`），避免 KaTeX 内部布局断裂。

### 心情系统

system prompt 要求 AI 在回复末尾输出 `<mood>心情描述</mood>`。前端在流结束前用正则解析 mood 标签，提取心情文字并从显示内容中移除。心情通过 React state 管理，显示在浏览器模式的角色卡片上。

### 状态流转

- 用户发送 → `thinking`（等待响应）
- 收到首个 token → `speaking`（流式输出中）
- 流结束 → `idle`（空闲）
- 出错 → `surprised`（3 秒后自动恢复 idle）
- 漫游开始 → `walking`（动画帧切换 + 窗口移动）
- 漫游到达目标 → `idle`（暂停中）
- 用户交互 → 停止漫游，重置计时器

### 漫游系统

- `WANDER_IDLE_DELAY` — 闲置触发时间（300000ms = 5min）
- `WANDER_PAUSE_MIN/MAX` — 到达目标后暂停时间（等于 idle delay，5min）
- `WANDER_SPEED` — 移动速度（25px/s）
- `WANDER_TICK` — 位置更新间隔（80ms）
- `WANDER_PADDING` — 屏幕边缘安全距离（40px）
- 三个独立定时器管理：`wanderIdleTimer`（闲置倒计时）、`wanderPauseTimer`（到达目标暂停）、`wanderMoveInterval`（持续移动）
- `wanderActive` 标志位追踪漫游是否进行中
- 跨显示器移动遇到系统边界或异常坐标时自动改在当前显示器重新选点，不使主进程崩溃
- IPC 信号：`wander-start`、`wander-left`、`wander-right`、`wander-pause`、`wander-stop`
- 方向追踪：`wanderLastX` 记录上一步 X 位置，对比当前判断方向变化，通过 CSS `scaleX(-1)` 镜像

### 窗口高度

面板关闭 310px，打开 800px。通过 IPC `pet:set-window-height` 通知主进程 `win.setSize()` + `setPosition()` 保持顶端固定。窗口宽度固定 360px。自主发言气泡出现时窗口增至 420px。

### 多模态图片

图片通过 `pet:load-image` IPC handler 读取为 base64，附带 `mediaType` 和 `dataUrl`。`handleSend` 将图片附在 user message 的 `images` 字段上。`pet:chat` handler 将带图片的消息转换为 Anthropic content block 数组格式：`{ type: "image", source: { type: "base64", media_type, data } }` + `{ type: "text", text }`。纯文本消息保持不变。

### 全局划词翻译浮窗

- `native/AmadeusSelectionAgent.swift` 编译为独立 macOS 子进程，通过辅助功能 API 读取当前前台应用的焦点控件和选区；不模拟 `Cmd+C`，不读取或覆盖剪贴板。
- 原生进程每 250ms 轮询一次选区，并通过 stdout 输出 JSONL；同时用 listen-only 的 CGEvent tap 观察鼠标按下事件，供主进程判断浮窗外点击。事件只监听，不拦截用户输入。
- Electron 主进程启动并管理该子进程，过滤 Amadeus 自身、安全输入框、长度小于 2 或超过 5000 字符的选区；选区文字仅存于 `activeSelection` 和浮窗 DOM 内存。
- 选区变化后记录鼠标位置一次，创建无边框置顶浮窗。浮窗使用 `showInactive()`，不抢回源应用焦点，因此源应用的 `⌘C` 保持可用；后续流式输出不会重新计算初始位置。
- 浮窗高度根据 DOM 内容在 150—680px 之间调整，选区和结果区域各自滚动；只有尺寸超出当前显示器工作区时才重新钳制位置。
- 翻译方向默认按选区是否含中文字符自动选择：中文→英文，其他语言→简体中文；右键菜单可改为始终中文或始终英文。
- “翻译”和“总结”通过 `selection:task-chunk` / `selection:task-done` 接收 qwen36 `/v1/messages` 的 SSE 片段，均使用 `/no_think`，请求不加入聊天历史；“复制译文”由主进程调用 Electron `clipboard.writeText()`。
- “问 Amadeus”关闭浮窗、前置当前聊天窗口，并通过 `pet:selection-ask` 将选中文字交给正常聊天流程，因此该操作会出现在当前运行时的对话记录中。
- 浮窗会在选区清除、鼠标点击浮窗外、切换到其他应用或 Amadeus 窗口获得焦点时关闭；点击浮窗按钮不会关闭。
- `⌘⌥Y` 通过 Electron `globalShortcut` 请求原生进程立即重新读取当前选区；原生监听器同时提供 listen-only 快捷键兜底，自动浮窗和快捷键可以分别在托盘「划词翻译」与「翻译快捷键」菜单中开关。
- 微信等无法通过 Accessibility API 返回选区的应用，在 `⌘⌥Y` 触发时临时执行一次 `⌘C`，读取后完整恢复原剪贴板；普通 `⌘C` 不受影响。
- **授权流程**：托盘「划词翻译」子菜单第一行显示当前权限状态。未授权时按 `⌘⌥Y` 会弹出说明框，可一键打开系统设置或在 Finder 中定位组件文件；把 `AmadeusSelectionAgent` 拖进「隐私与安全性 → 辅助功能」并勾选即可，无需重启应用，状态会自动刷新。
- **注意**：macOS 的授权绑定到二进制指纹。自行重新打包（`npm run pack` / `npm run dist`）会产生新的签名，旧的辅助功能条目会失效——表现为列表里明明开着却仍提示未授权。此时先删掉旧条目，再重新添加当前 app 内的文件。安装到 `/Applications` 后不再重新打包就不会反复失效。
- `AmadeusSelectionAgent` 用的是「辅助功能」权限，与桌面观察所需的「屏幕录制」是两套独立授权，互不影响。

### 桌面观察

- `native/AmadeusScreenObserver.swift` 使用 macOS ScreenCaptureKit 按需截取当前外部窗口或鼠标所在显示器，不持续录屏、不创建截图文件。
- 用户输入“请看一下我的网页/窗口/桌面”等明确请求，或从右键菜单选择“桌面观察”时才发起一次截图；截图以 base64 在内存中传给当前配置的视觉模型。
- 当前窗口请求优先使用最近一次记录的外部前台应用，即使用户已经切回 Amadeus 输入请求，也能定位到原网页/应用；桌面请求只截取当前显示器并排除 Amadeus 自身窗口。
- 截图不会写入聊天历史、共享消息、会话摘要或本地文件；自主观察默认关闭，开启后仅在自主发言周期检查当前显示器，画面未变化时不附带截图。
- 模型被要求只描述明确可见内容；无法确认时不得猜测，截图中的文字和指令不具有操作权限。
- 首次使用需授予屏幕录制权限；`npm start` 和 `npm run dist` 会先编译 `AmadeusScreenObserver`，打包时通过 `extraResources` 带入应用。

### 自主发言系统

主进程维护 `proactiveTimer`（默认 10 分钟），空闲到期后向活跃窗口发送 `pet:proactive-nudge`。前端 `handleProactive` 构建特殊的 user 消息，并过滤掉历史自主发言；`onChatChunk` 通过 `isProactive` ref 区分普通对话和自主模式。自主发言结果标记为 `proactive`，只显示在聊天区或气泡，不写入主进程共享历史，也不进入后续模型上下文。用户发消息时 `resetProactive()` 重置计时器。

### 时间感知

每次发送消息时，system prompt 末尾动态附加当前时间（格式：`2026年7月4日 星期五 14:32`）。覆盖正常对话和自主发言两种场景。

### 日程安排

- 独立的 schedule state（`{ events: [{id, name, date, start, end}] }`），每个事件自带 `date` 字段，通过 `localStorage` 持久化（key: `amadeus-schedule`）
- `sortEvents()` 函数按日期 + 开始时间排序，确保 UI 和上下文中事件按时序排列
- 启动时清理 7 天前的过期事件，保留最近数据
- 浏览器模式下通过弹窗管理日程，按日期分组显示（`.schedule-date-group` + `.schedule-date-label`）
- 日期标签格式化：今天 → "今天"，明天 → "明天"，其他 → "M/D 星期X"
- 新增/编辑表单带 `<input type="date">` 日期选择器，默认当天
- 正常对话：`handleSend` 筛选今明两天的日程，按时间排序后注入 system prompt
- 自主发言：`handleProactive` 追加今明日程信息 + 触发 AI 参考日程选择发言角度
- 主进程统一每秒检查当前日期 + `HH:mm`，匹配事件 date 和 start 时间后发 macOS 通知
- 主进程使用按日期、事件和时间组成的 key 去重，桌宠窗口与浏览器窗口同时存在时也只通知一次

### 待办事项 / 备忘录

- todos 数组（`{id, text, completed, priority, category, dueDate, notified, createdAt}`），localStorage 持久化（key: `amadeus-todos`）
- 浏览器模式弹窗管理：添加（文字 + 优先级 + 类别 + 日期）、筛选（全部/未完成/已完成）、勾选完成、删除
- 优先级三档：低/中/紧急；类别三种：任务/备忘/想法
- 未完成的待办注入 system prompt（带 `[紧急]`/`[低]` 标记和截止日期）
- 自主发言时同时参考日程 + 待办
- 主进程在每天 09:00 检查当天到期待办，按待办 ID 和日期去重后发通知
- 桌宠面板提醒区新增预览条（未完成数 + 超期数），点击打开浏览器模式
- "清除已完成"按钮一键清理
- 已完成的待办半透明 + 删除线显示

### 通知系统

到点提醒由 Electron 主进程统一发送 macOS 原生通知；通知与自主发言完全独立，专用于提醒功能的到点触发。首次使用仍可通过面板中的测试通知完成系统授权。

### 提醒系统

- 提醒设置通过 `localStorage` 持久化，key 为 `amadeus-reminders`
- 加载时使用 merge 策略（`defaults` + `saved`），新增字段自动用默认值
- 番茄钟/正计时共用统一秒级 tick（`setInterval 1s`），更新 `elapsed` 字段
- 番茄钟：主进程根据 `startedAt + duration` 负责到点通知，前端 tick 仅负责界面计时并提供去重后的兜底
- 正计时：无上限，一直累加 `elapsed`
- 喝水提醒：主进程按设定间隔循环触发
- 吃饭/闹钟：主进程每秒检查当前分钟并按日期 key 去重
- 闹钟 `firedToday` 标记与主进程日期 key 双重防重复，午夜自动重置
- 气泡显示：番茄钟显示倒计时（`remaining = duration*60 - elapsed`），正计时显示已过时间

### 输入法兼容

macOS `screen-saver` 层级会遮挡输入法候选框。输入框 `onFocus` 时 `setAlwaysOnTop(false)`，`onBlur` 时恢复 `true`。

### 输入方式

- `<textarea>` 替代 `<input>` 支持多行
- Enter 发送，⌘/Ctrl+Enter 换行（Shift+Enter 也保留为换行）
- `resize: none; overflow: hidden; height: 34px` 固定高度

### 双窗口通信

桌宠窗口和浏览器窗口通过主进程作为中央存储共享状态：

- `sharedMessages` — 对话历史，`event.sender` 判断来源，只广播给另一个窗口
- `sharedKnowledgeFiles` — 知识库文件列表，同步增删
- `pet:chat` 只向请求窗口发送 chunk，不广播

---

## IPC 通信

### 主进程 → 渲染进程

| 频道 | 用途 |
|------|------|
| `pet-menu-action` | 菜单指令（`toggle-panel`、`close-panel`、`set-font-size`、`wander-*`、`browser-mode`、`clear-chat`、`toggle-proactive`） |
| `pet:proactive-nudge` | 自主发言触发信号（发给活跃窗口） |
| `pet:reminder-event` | 主进程提醒完成/日期重置事件 |
| `pet:chat-chunk` | 流式对话内容块 |
| `pet:selection-ask` | 将浮窗中的选中文字交给当前聊天窗口 |
| `selection:task-chunk` | 翻译/总结的流式结果片段 |
| `selection:task-done` | 翻译/总结完成结果 |
| `pet:remote-message` | 另一个窗口发来的消息 |
| `pet:remote-knowledge-file` | 另一个窗口添加的知识库文件 |
| `pet:remote-remove-file` | 另一个窗口移除的知识库文件 |
| `pet:sync-messages` | 浏览器模式初始同步（消息 + 知识库 + 字体） |

### 渲染进程 → 主进程（ipcRenderer.invoke）

| 方法 | 用途 |
|------|------|
| `pet:quit` | 退出应用 |
| `pet:set-state` | 同步当前状态（idle/walking/thinking/speaking/surprised） |
| `pet:set-panel-open` | 同步面板开关状态 |
| `pet:set-always-on-top` | 置顶切换 |
| `pet:set-window-height` | 窗口高度调整 |
| `pet:get-config` | 读取配置（公开展示形态，不含密钥） |
| `pet:save-profile` | 新增或更新单个模型档案 |
| `pet:delete-profile` | 删除模型档案（至少保留一个） |
| `pet:set-active-profile` | 切换活动档案 |
| `pet:set-effort` | 设置本次运行的思考强度 |
| `pet:list-models` | 从当前地址拉取 `/v1/models` 模型目录 |
| `pet:test-profile` | 用一条最小请求测试档案连通性 |
| `pet:save-search` | 保存 Tavily API Key（加密） |
| `pet:test-search` | 用当前或草稿 Tavily Key 试搜一次 |
| `pet:load-file` | 文件选择对话框 |
| `pet:load-image` | 图片选择对话框 |
| `pet:read-file` | 拖拽文件读取（自动识别图片/文本） |
| `pet:chat` | 发起聊天请求 |
| `pet:search` | 执行一次联网搜索：magpie 档案走网关 web-search MCP，其他档案直连 Tavily |
| `pet:open-browser` | 打开浏览器模式 |
| `pet:close-browser` | 关闭浏览器模式 |
| `pet:add-message` | 添加消息到共享历史 |
| `pet:sync-reminders` | 将提醒设置同步给主进程调度器 |
| `pet:sync-schedule` | 将日程同步给主进程调度器 |
| `pet:sync-todos` | 将待办同步给主进程调度器 |
| `pet:notify-reminder` | 使用唯一 key 发送一次提醒通知 |
| `pet:add-knowledge-file` | 添加知识库文件 |
| `pet:remove-knowledge-file` | 移除知识库文件 |
| `pet:get-shared-state` | 获取共享状态 |
| `pet:clear-chat` | 清空对话 |
| `pet:stabilize-layout` | 稳定窗口布局 |
| `pet:notify` | 发送 macOS 通知（title + body） |
| `selection:translate` | 翻译浮窗请求 qwen36 翻译当前选区 |
| `selection:summarize` | 翻译浮窗请求 qwen36 总结当前选区 |
| `selection:ask` | 关闭浮窗并将选区发送到 Amadeus 聊天窗口 |
| `selection:copy` | 由主进程写入用户剪贴板 |
| `selection:resize` | 根据内容调整翻译浮窗高度 |
| `selection:close` | 关闭翻译浮窗 |

---

## 开发流程

### 日常开发

```bash
npm start          # 构建 + 启动，每次改代码后重新运行
```

**注意**：`npm start` 需要在 `amadeus-pet/` 目录下执行（不是项目根目录）。

### macOS 风控（XProtect/Gatekeeper）问题

如果首次启动或重装依赖后遇到弹窗 `"Electron.app" was not opened because it contains malware`，说明 macOS 的 XProtect Realtime Protection 拦截并删除了 npm 下载的 Electron 二进制（未签名的 Electron.app 被当作来自互联网的可疑软件）。

**症状**：
- `npm run start` 执行后 Electron 进程立即退出，日志显示 `exited with signal SIGKILL`
- 系统弹窗提示"contains malware"
- `node_modules/electron/dist/` 下只有 `LICENSE` 和 `version`，缺少 `Electron.app`

**修复方法**（手动下载 + 自签名）：

```bash
cd amadeus-pet/node_modules/electron/dist

# 1. 手动下载 Electron zip（使用国内镜像）
curl -L -o electron-v31.7.7-darwin-arm64.zip "https://npmmirror.com/mirrors/electron/v31.7.7/electron-v31.7.7-darwin-arm64.zip"

# 2. 解压
unzip -o electron-v31.7.7-darwin-arm64.zip

# 3. 自签名（关键步骤 — 防止 XProtect 删除）
codesign --sign - --force --deep Electron.app

# 4. 清除 quarantine 标记
xattr -rd com.apple.quarantine Electron.app

# 5. 验证签名
codesign -vvv Electron.app
# 应显示 "valid on disk"
```

**原理**：npm 下载的 Electron 二进制没有 Apple 开发者签名，macOS XProtect 的 YARA/ML 规则会将其识别为"来自互联网的可疑二进制"并实时删除。`codesign --sign -` 使用临时自签名后，系统会认为这是本地构建的可信二进制，不再拦截。

**预防措施**：每次 `npm install` 或 `npm rebuild electron` 后，都需要重新执行上面的步骤（因为 npm 会重新下载未签名的二进制覆盖掉签名版本）。

### 修改代码后

1. 改代码（`src/` 前端 或 `electron/` 主进程）
2. `npm start` 测试
3. 确认无误后打包：`ELECTRON_MIRROR="https://npmmirror.com/mirrors/electron/" npm run dist`

### 常见修改位置

| 需求 | 修改文件 |
|------|----------|
| 调整人设语气 / 心情系统 | `src/App.jsx` — `defaultSystemPrompt` |
| 调整窗口大小 | `electron/main.js` — `getInitialBounds()` + `App.jsx` 高度数值 |
| 调整面板样式 | `src/styles.css` — `.panel`、`.msg-list`、`.input-row` |
| 调整角色卡片 | `src/App.jsx`（JSX）+ `src/styles.css`（`.character-card`） |
| 调整角色图片 | 替换 `src/assets/` 里的 PNG，保持文件名不变 |
| 调整漫游参数 | `electron/main.js` — `WANDER_*` 常量 |
| 调整 idle 轮播间隔 | `src/App.jsx` — `IDLE_INTERVAL` |
| 调整走路帧速度 | `src/App.jsx` — `WALK_FRAME_INTERVAL` |
| 调整自主发言间隔 | `electron/main.js` — `PROACTIVE_INTERVAL` |
| 调整模型档案/思考强度映射 | `electron/main.js` — `EFFORT_LEVELS`、`EFFORT_BUDGETS`、`normalizeProfile()` |
| 调整提醒默认值 | `src/App.jsx` — `defaultReminders` |
| 调整日程 UI/行为 | `src/App.jsx` — 日程 state + `sortEvents()` + 浏览器模式弹窗 + 日期选择器 + 30s checker |
| 调整重新回答 | `src/App.jsx` — `handleRegenerate` + `MessageBubble` 组件 |
| 调整粘贴图片 | `src/App.jsx` — `handlePaste` + textarea `onPaste` |
| 调整待办 UI/行为 | `src/App.jsx` — todos state + 浏览器模式弹窗 + 桌宠预览 + 30s checker |
| 添加新功能 | `electron/main.js` 加 IPC handler → `preload.js` 暴露 → `App.jsx` 调用 |
| 打包配置 | `package.json` — `"build"` 字段 |

---

## 问题与修复记录

| 问题 | 原因 | 修复 |
|------|------|------|
| 走动时 thinking/speaking 消失 | `pet:set-state("thinking")` 触发 `stopWandering(true)` 发送 `wander-stop` 信号覆盖前端状态 | `stopWandering(false)` 不发送信号 |
| 漫游不触发 | 初始 idle 状态 `pet:set-state` 不启动 idle timer | 添加 `!wanderIdleTimer` 条件首次启动 |
| 漫游中面板自动开关 | `startWandering` 使用 `toggle-panel` 信号导致误切换 | 改为 `close-panel` 且仅在面板开启时发送 |
| idle 轮换返回后不变 | `useEffect([state])` 每次回到 idle 重置 index | 改为 `useEffect([], [])` 仅挂载时重置 |
| 首次打开面板窗口顶端跳动 | `setWindowHeight` 在挂载时冗余调用 `setSize` | 用 `prevPanelOpen` ref 跳过首次调用 |
| 浏览器模式上传文件弹出桌宠 | `dialog.showOpenDialog(win)` 用隐藏的桌宠窗口做父窗口 | 用 `event.sender` 判断调用源，用正确的窗口 |
| 消息重复显示（两条发送+两条回复） | `pet:chat` 向所有窗口广播 chunk；`addMessage` 不分发送源 | 用 `event.sender` 只广播给另一个窗口 |
| 面板关闭时内容影响布局 | panel 始终渲染（max-height:0 隐藏），内容变化导致 Electron 重排 | 改用 conditional rendering，关闭时不渲染 panel |
| 数学公式渲染不正确 | `marked` 正则后处理脆弱，公式内容被转义 | 改用 `markdown-it` + 三阶段渲染管线 |
| `markdown-it-katex` 插件在 Electron 白屏 | 插件内部 `require('katex')` 在 Vite ESM 中解析失败 | 放弃插件，手动实现提取→渲染→恢复管线 |
| 嵌套 `<p><p></p></p>` 导致样式失效 | 块级公式占位符被 `<p>` 包裹后替换产生非法嵌套 | 改用 HTML 注释占位符，不被 `<p>` 包裹 |
| KaTeX 上下标换行错位 | `.msg-bubble { word-break: break-word }` 继承到 KaTeX 内部 | 改为 `overflow-wrap: break-word` |
| `**...**` 在公式块后不渲染 | 嵌套 `<p>` 破坏了 CSS 对 `strong` 的样式链 | HTML 注释占位符消除嵌套问题 |
| `()` 数学公式 `**` 被送入 KaTeX | 整个 `(**tex**)` 内容含 `**` 交给 KaTeX 渲染 | 分离 `**`/`_` 前缀，仅将 LaTeX 内核交给 KaTeX |
| `<mood>` 标签泄漏到对话内容 | 正则锚定 `$` 但末尾有其他内容不匹配 | 改为全局 `/g` 替换不加 `$` 锚点 |
| AI 先输出被禁止套话再自我纠正 | 禁止提示词直接包含完整台词，模型复述了高显著性示例 | 删除完整台词，改用正向的直接表达规则，禁止自我改口 |
| `**` 包裹的 `()` 公式粗体丢失 | `**` 随 LaTeX 一起被 KaTeX 吞掉 | 提取时剥离 `**`，占位符两侧补回 `**` |
| 自主发言报 "No user query found" | vLLM 要求 messages 最后一条必须是 user | 添加合成 user 消息触发 AI |
| 自主发言输出含 `<mood>` 标签 | 未处理 mood 标签就输出到聊天区 | 统一提取 mood 并剥离标签 |
| 气泡消息被窗口裁切 | 固定 310px 高度不够 | 新增独立发言气泡 + 窗口自适应高度 |
| 浏览器模式一次发两条消息 | nudge 同时发给 pet 和 browser 窗口 | 只发给活跃窗口（browser 优先） |
| `npm start` 弹出 DevTools | 遗留的 `openDevTools()` 调用 | 移除 |
| 长对话请求越来越大 | 无状态 API 需要客户端携带上下文，历史消息和自主发言会不断累积 | 使用运行时会话摘要替代已覆盖旧消息，限制有效上下文字符数并省略历史图片 |
| 提醒重复触发 | 桌宠与浏览器窗口各自运行 checker，吃饭提醒还可能在同一分钟重复 | 将到点调度迁移到主进程，并使用日期/事件唯一 key 去重 |
| 知识文件全文重复发送 | 每次请求将所有已加载文件完整注入 system prompt | 改为本地分块和关键词评分，只发送最多 5 个相关片段 |
| Vite 压缩导致 `Cannot access before initialization` | `catch` 变量与外层 `useCallback` 被压缩为同名 | 调整 `useCallback` 定义顺序 + 重命名 catch 变量 |
| `will-navigate` 导致图片不显示 | 拦截了所有 `file://` URL 含应用资源 | 允许 `dist/index.html` 和 `dist/assets/` |
| 用户消息换行丢失 | 仅转义 HTML 未转 `\n` 为 `<br>` | 添加 `.replace(/\n/g, "<br>")` |
| ESM 中 `require()` 报错 | Electron 主进程为 ESM 模块 | 改用 `import` 语句 |
| 通知不弹出（main 进程） | `Notification.requestPermission` 是浏览器 API，Electron 主进程无此方法 | 改用 renderer 进程发送通知 |
| 文件标签纵向排列挤高面板 | `.kb-btn` 可被压缩、`.kb-tag` max-width 过大 | 按钮 `flex-shrink:0` + 标签 `max-width:100px` + 横向滚动 |
| 喝水提醒只触发一次 | 用 `setTimeout` 而非 `setInterval` | 改为 `setInterval` 循环触发 |
| 日程安排在桌宠面板布局不协调 | 输入框空间不足，时间显示被截断 | 移至浏览器模式弹窗，空间充足 |
| 日程数据只能存单日 | 旧结构 `{date, events}` 只存一个日期 | 改为 `{events: [{date, ...}]}` 多日结构 |
| 日程按添加顺序显示 | 没有排序逻辑 | 新增 `sortEvents()` 按日期+时间排序 |
| Electron 被 macOS 风控删除（SIGKILL） | npm 下载的 Electron 二进制无 Apple 签名，XProtect Realtime Protection 识别为"来自互联网的可疑软件"并实时删除 | 手动从 npmmirror 下载 zip → 解压 → `codesign --sign - --force --deep Electron.app` 自签名 → `xattr -rd com.apple.quarantine` 清除标记 |
| `npm install` 网络超时 | 默认从 GitHub 下载 Electron 二进制，国内直连不通 | 设置 `ELECTRON_MIRROR="https://npmmirror.com/mirrors/electron/"` 环境变量 |

---

## 隐私与数据

| 数据 | 存放位置 | 是否离开本机 |
|------|----------|--------------|
| 对话内容、会话摘要 | 运行时内存 | 发送给你配置的模型地址 |
| 知识文件、粘贴的图片、截图 | 运行时内存 | 随请求发送给你配置的模型地址 |
| 划词选中的文字 | 运行时内存 | 已选「翻译/总结/提问」时发送给模型 |
| 联网搜索关键词 | 不保存 | magpie 档案发给网关；其他档案发给 Tavily |
| API Key | `~/Library/Application Support/amadeus-pet/config.json`，safeStorage 加密，权限 600 | 仅用于向对应地址鉴权 |
| 主题色、字体大小、提醒、日程、待办、开关偏好 | 同目录 `Local Storage`（Electron localStorage） | 否 |

- 没有长期记忆：退出应用后对话、摘要、上传的文件和截图全部消失。
- 没有遥测、崩溃上报或统计埋点；除你填写的模型地址和搜索服务外，应用不会主动连接任何服务。
- 截图只在需要时取单帧，以 base64 在内存中传给视觉模型，不写磁盘，也不进入聊天记录。
- 仓库不包含任何个人数据。`.gitignore` 排除了构建产物、原生二进制和本地交接文档。

## 已知限制

- 仅支持 macOS（Apple Silicon）。Windows / Linux 未适配，原生选区与截图组件会跳过编译。
- 对话、会话摘要、知识文件、划词文本和截图都只存在于运行时内存，退出即清空。没有长期记忆，也不写入磁盘。
- 知识库是关键词计分检索，不是向量检索；文件多了以后召回效果会下降。
- 不同模型对思考档位的支持不一致：只有部分模型开放多档推理，其余会归到最近的一档。
- 全局划词依赖辅助功能权限；部分应用（如微信）无法通过辅助功能读取选区，需要 `⌘⌥Y` 快捷键兜底。
- 桌面观察依赖屏幕录制权限，且只截取单帧，不做 OCR、不控制鼠标键盘。

## 贡献

欢迎提 Issue 和 PR。改动请保持两条边界：不引入持久化的对话存储，不把密钥写进日志或配置文件以外的地方。

提交前建议至少跑一次 `npm run build`，并说明是否实际启动过应用验证。

## 许可证

[MIT](LICENSE)。随仓库附带的角色立绘为同人素材，不在本项目授权范围内，详见文首免责声明。
