# Product Scout

**AI-powered product discovery skill for AI coding assistants.**  
Finds both proven open-source products AND fast-rising hidden gems across GitHub & Product Hunt.

Works with Claude Code, Cursor, Windsurf, Codex and other AI coding tools that support the skill/prompt format.

[English](#what-is-product-scout) | [中文](#product-scout-是什么)

---

## Product Scout 是什么

大多数人搜开源项目，只会按 Star 排序翻前几页。但真正值得学习和复现的好产品，往往藏在两个地方：

1. **已经被验证的明星产品**——Star 500-5000，架构成熟，有完整 Demo
2. **还没被发现的潜力产品**——创建才几周，Star 不高，但增长曲线陡得像火箭

Product Scout 是一个 **AI Coding Skill**，像星探一样同时盯住这两类项目。它不是简单的搜索工具——它会搜索、过滤、验证、评级，最后交给你一份结构化的产品报告。

```
你输入：/product-scout
它输出：176 个经过验证的产品卡片（JSON + Markdown）
       其中包括 36 个 "潜力发现"——增速 >3 stars/天的未来之星
```

---

## 它比手动搜索好在哪

### 1. 双轨发现——别人找不到的项目它能找到

| 搜索方式 | 明星产品 | 潜力产品 |
|---------|---------|---------|
| GitHub 手动搜索 | 能找到，但只看前几页 | 找不到，淹没在噪声中 |
| GitHub Trending | 只有当天/周/月热门 | 偶尔能发现 |
| **Product Scout** | **多维度交叉搜索，覆盖全** | **计算 stars/天，自动发现高增速项目** |

潜力发现的核心指标：

```
stars_per_day = stars / 项目存在天数

>20 stars/天 → 爆发式增长
10-20       → 极速增长
5-10        → 快速增长
3-5         → 稳步上升
```

一个创建 18 天就有 498 Star 的项目（27 stars/天），比一个存在半年有 2000 Star 的项目（11 stars/天）更值得立刻关注——Product Scout 自动帮你算出来。

### 2. 三轮过滤——只留真正的产品

GitHub 搜出来的结果里，大量是 SDK、框架、教程、awesome 列表、MCP Server。手动翻一遍？累死。

Product Scout 自动做三轮过滤：

```
原始结果 1158 个
    ↓ 第一轮：关键词排除（SDK/框架/教程/awesome...）
剩余 588 个
    ↓ 第二轮：正向信号加权 + 负向信号过滤
剩余 513 个
    ↓ 第三轮：灰色地带清理
剩余 394 个 → 进入 Agent 验证
```

### 3. 并行 Agent 验证——不是只看 Star 数

过滤后的每个项目，都会被 Agent 逐一验证：

- 读 README，判断是不是真正的产品（有 UI、可运行、面向用户）
- 看代码目录结构，判断架构质量
- 提取技术栈、Demo 信息、学习价值点
- 评估复现难度（低/中/高 + 原因）

深度搜索时 6 个 Agent 并行工作，验证 200 个项目只需要 15-30 分钟。

### 4. 上下文保护——不会撑爆你的对话

搜索 1000+ 个 repo、读 200 个 README——这些数据如果全部进入 AI 助手的对话上下文，会直接撑爆。

Product Scout 的解决方案：**所有重计算都在 Agent 和文件中完成，主对话只看到进度数字和最终摘要。**

| 阶段 | 主对话看到的 | 实际发生的 |
|------|------------|----------|
| 搜索 | "GitHub 收集到 847 个" | 原始 JSON → 临时文件 |
| 过滤 | "第一轮过滤后：588 个" | jq 管道处理 → 临时文件 |
| 验证 | "176/186 确认为产品" | 6 个 Agent 并行 → 写入文件 |
| 报告 | Top 3 摘要 + 文件路径 | 完整报告 → JSON + Markdown 文件 |

### 5. 全链路可定制

搜索条件、过滤规则、验证标准、输出格式——全部可以通过配置文件或对话式参数定制。

放一个 `product-scout.yaml` 在工作目录，下次直接复用上次的配置。

---

## 安装

### 一键安装（Claude Code）

```bash
curl -fsSL https://raw.githubusercontent.com/tuanzaai/product-scout/main/install.sh | bash
```

安装脚本会：
1. 将 `SKILL.md` 复制到 `~/.claude/skills/product-scout/`
2. 自动检查环境依赖并提示缺失项

### 手动安装（Claude Code）

```bash
mkdir -p ~/.claude/skills/product-scout
curl -fsSL https://raw.githubusercontent.com/tuanzaai/product-scout/main/SKILL.md -o ~/.claude/skills/product-scout/SKILL.md
```

### 其他 AI 编程工具

Product Scout 的核心是 `SKILL.md`——一份结构化的 AI 指令文件。你可以将它适配到任何支持自定义指令/提示词的 AI 编程工具：

| 工具 | 安装方式 |
|------|---------|
| **Claude Code** | 复制到 `~/.claude/skills/product-scout/SKILL.md` |
| **Cursor** | 将 SKILL.md 内容作为 `.cursorrules` 或项目 prompt |
| **Windsurf** | 将 SKILL.md 内容加入 Rules 配置 |
| **其他工具** | 将 SKILL.md 作为 system prompt 或自定义指令使用 |

---

## 环境要求

Product Scout 依赖以下工具，请确保已配置好：

### 必需

| 工具 | 用途 | 安装方式 | 验证命令 |
|------|------|---------|---------|
| **AI 编程助手** | Skill 运行环境 | Claude Code / Cursor / Windsurf 等 | — |
| **gh CLI** | GitHub 搜索 + API 访问 | [cli.github.com](https://cli.github.com) | `gh --version` |
| **gh 认证** | 访问 GitHub API | `gh auth login` | `gh auth status` |
| **jq** | JSON 过滤和处理 | `brew install jq` / `apt install jq` | `jq --version` |
| **base64** | 解码 README 内容 | 系统自带 | `which base64` |

### 可选

| 工具 | 用途 | 安装方式 |
|------|------|---------|
| **[browser-pilot](https://github.com/tuanzaai/browser-pilot)** | Product Hunt 页面抓取（浏览器自动化） | 见 [browser-pilot 安装指南](https://github.com/tuanzaai/browser-pilot#installation) |

### 快速检查

```bash
# 一键检查所有依赖
gh --version && gh auth status && jq --version && echo "base64: $(which base64)" && echo "All required dependencies OK"
```

如果 `gh auth status` 显示未认证，先运行：

```bash
gh auth login
```

---

## 使用方式

### 基本用法

在 AI 编程助手中输入：

```
/product-scout
```

Skill 会先问你几个关键问题（搜索渠道、产品类型、时间范围、搜索规模等），确认后全自动执行。

### 带配置文件使用

在工作目录放一个 `product-scout.yaml`（参考 [product-scout.example.yaml](product-scout.example.yaml)），Skill 会自动加载预设值，你只需确认或覆盖。

```bash
# 下载示例配置
curl -fsSL https://raw.githubusercontent.com/tuanzaai/product-scout/main/product-scout.example.yaml -o ./product-scout.yaml

# 编辑配置
vim product-scout.yaml

# 启动——在 AI 编程助手中输入 /product-scout
```

### 搜索规模

| 规模 | 产出项目数 | 耗时 | 验证 Agent 数 | 适合场景 |
|------|----------|------|-------------|---------|
| 快速扫描 | <30 | 2-3 分钟 | 1 | 快速了解某个领域 |
| 标准搜索 | 30-100 | 5-10 分钟 | 3 | 日常产品调研 |
| 深度搜索 | 100-200 | 15-30 分钟 | 6 | 全面市场扫描 |

### 输出示例

运行完成后，当前目录会生成两个文件：

**`{你指定的名称}.json`** — 结构化数据，方便程序处理

```json
{
  "metadata": {
    "stats": {
      "verified_products": 176,
      "star_products": 140,
      "rising_stars": 36
    }
  },
  "star_products": [...],
  "rising_stars": [...]
}
```

**`{你指定的名称}.md`** — 可读的产品卡片报告

```markdown
## 潜力发现 TOP 10（增速排名）

| 排名 | 项目 | Stars | 创建天数 | Stars/天 | 增长评级 |
|------|------|-------|---------|---------|---------|
| 1 | Solar-Wanderer | 498 | 18 | 27.7 | 爆发式增长 |
| 2 | vimhjkl | 497 | 29 | 17.1 | 极速增长 |

## 明星产品（按类别）

### 个人效率工具（45 个）

#### BetterClean
- **GitHub**: [aspect-build/BetterClean](...)
- **Star**: 4200 | 创建于 2026-02-10 | 快速增长（8.9 stars/天）
- **简介**: macOS 系统清理与优化工具，CleanMyMac 开源替代品
- **技术栈**: Swift, SwiftUI, Combine
- **学习价值**: macOS 原生应用架构; 系统级 API 调用; SwiftUI 复杂界面
- **复现难度**: 高 — 需要 macOS 系统级权限和 Swift 经验
```

---

## 配置参考

完整配置项见 [product-scout.example.yaml](product-scout.example.yaml)，核心参数：

```yaml
channels:
  github:
    stars: "500..5000"           # 明星产品 Star 范围
    created: ">2026-01-01"      # 创建时间

scout_mode:
  enable_rising_stars: true     # 开启潜力发现
  rising_star_range: "50..500"  # 潜力项目 Star 范围
  min_stars_per_day: 3          # 最低增长速率

scale: "standard"               # quick / standard / deep
```

所有参数都是可选的——不提供配置文件也能用，Skill 会在启动时逐项询问。

---

## 工作原理

```
Phase 0  加载配置文件（如有）
   ↓
Phase 1  需求澄清（产品类型、时间、规模、星探模式...）
   ↓
Phase 2  多渠道搜索
         ├── GitHub 明星轨道（高 Star 多维搜索）
         ├── GitHub 潜力轨道（低 Star + 增速计算）
         └── Product Hunt（Web 抓取）
   ↓
Phase 3  三轮自动化过滤
         ├── 关键词排除（SDK/框架/教程/awesome...）
         ├── 正负信号分类
         └── 灰色地带清理
   ↓
Phase 4  并行 Agent 验证
         ├── 读 README 判断产品形态
         ├── 查代码结构判断架构质量
         └── 提取技术栈 / Demo / 学习价值 / 复现难度
   ↓
Phase 5  生成报告（JSON + Markdown）
```

---

## 常见问题

**Q: 只能在 Claude Code 中使用吗？**  
A: 不是。Product Scout 的核心是一份结构化指令文件（SKILL.md），可以适配到任何支持自定义指令的 AI 编程工具。Claude Code 支持一键安装，其他工具将 SKILL.md 内容作为 prompt 使用即可。

**Q: 深度搜索消耗多少 token？**  
A: Agent 并行验证是主要消耗点。深度搜索（6 个 Agent 验证 200 个项目）大约消耗 200K-500K output tokens，建议使用较高额度的订阅。

**Q: GitHub API 限流怎么办？**  
A: Skill 内置了限流处理，遇到 403 会自动等待重试。如果频繁限流，可以缩小搜索规模或分次执行。

**Q: Product Hunt 渠道不工作？**  
A: PH 搜索依赖 Web 抓取，可能因页面结构变化失效。安装 [browser-pilot](https://github.com/tuanzaai/browser-pilot) 可以提升稳定性。如果 PH 不可用，Skill 会自动跳过并只使用 GitHub 结果。

**Q: 可以搜索其他渠道吗？**  
A: V1 支持 GitHub + Product Hunt。架构已预留扩展点，未来计划支持 Hacker News、Reddit、Indie Hackers 等。

**Q: 支持英文输出吗？**  
A: 配置文件中设置 `output.language: "en"` 即可。默认中文输出，专业术语保留英文。

---

## What is Product Scout

Product Scout is an **AI coding skill** that discovers open-source products across GitHub and Product Hunt. Unlike simple star-sorting, it runs a dual-track discovery:

- **Star Track**: finds proven products (500-5000 stars) with mature architecture
- **Rising Track**: catches fast-growing hidden gems (50-500 stars, >3 stars/day growth rate)

It automatically searches, filters (3 rounds), verifies (parallel agents read READMEs + code structure), and outputs structured reports (JSON + Markdown).

Works with Claude Code, Cursor, Windsurf, Codex and other AI coding tools.

### Quick Install (Claude Code)

```bash
curl -fsSL https://raw.githubusercontent.com/tuanzaai/product-scout/main/install.sh | bash
```

### Other AI Tools

Copy the content of `SKILL.md` into your tool's custom instructions / rules / system prompt.

### Requirements

- AI coding assistant (Claude Code, Cursor, Windsurf, etc.)
- [gh CLI](https://cli.github.com) (authenticated)
- [jq](https://jqlang.github.io/jq/)
- base64 (built-in)
- [browser-pilot](https://github.com/tuanzaai/browser-pilot) (optional, for Product Hunt)

### Usage

```
/product-scout
```

---

## Author

**Tuan** — [@tuanzaai](https://github.com/tuanzaai)

## License

MIT
