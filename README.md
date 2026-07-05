# Product Scout

**AI-powered product discovery skill for AI coding assistants.**  
Finds both proven open-source products AND fast-rising hidden gems on GitHub.

Works with Claude Code, Cursor, Windsurf, Codex and other AI coding tools that support the skill/prompt format.

[English](#what-is-product-scout) | [中文](#product-scout-是什么)

---

## Product Scout 是什么

大多数人搜开源项目，只会按 Star 排序翻前几页。但真正值得学习和复现的好产品，藏在两个地方：

1. **已被验证的明星产品** — Star 500-5000，架构成熟，有完整 Demo
2. **还没被发现的潜力产品** — 创建才几周，Star 不高，但增长曲线陡得像火箭

Product Scout 是一个 **AI Coding Skill**，像星探一样同时盯住这两类项目。它搜索、过滤、验证、评级，最后交给你一份结构化的产品报告。

```
你输入：/product-scout
它输出：结构化产品卡片（JSON + Markdown）
       其中包括增速 >3 stars/天的"潜力发现"
```

### v2.0.0 更新要点

- **修复了所有阻断性 Bug** — v1 从未被成功端到端执行过，v2 所有 jq/gh 命令已实机验证
- **文件拆分** — 主文件 245 行（原 707 行），参考文件按需加载，上下文开销降 60%
- **数据流契约化** — 每个文件标注谁写谁读，潜力轨道数据不再丢失
- **智能澄清** — 有配置单次确认即开始，无配置只问 3 个问题
- **限流保护** — 主动节流 + 预检额度，深度模式不再触发 403 循环
- **Agent 回复约束** — 验证结果只写文件，不再撑爆主对话上下文
- **关键词分级** — A 类全文匹配 + B 类仅名称匹配，大幅减少误杀

---

## 它比手动搜索好在哪

### 双轨发现

| 搜索方式 | 明星产品 | 潜力产品 |
|---------|---------|---------|
| GitHub 手动搜索 | 只看前几页 | 找不到 |
| GitHub Trending | 只有当天/周/月热门 | 偶尔发现 |
| **Product Scout** | **多维交叉搜索** | **自动计算 stars/天** |

增长评级（唯一标准，全流程引用）：

```
stars_per_day = stars / max(1, 项目存在天数)

>20  → 🔥 爆发式增长
10-20 → 🚀 极速增长
5-10  → ⚡ 快速增长
2-5   → 📈 稳步增长
<2   → 🌱 缓慢增长
```

### 三轮自动过滤

GitHub 搜索结果中大量是 SDK、框架、教程、awesome 列表。Product Scout 用分级关键词（A 类全文 + B 类仅名称 + 词边界匹配）三轮过滤：

```
原始结果 → 第一轮关键词排除 → 第二轮信号分类 → 第三轮灰色清理 → 进入验证
```

### 并行 Agent 验证

过滤后的每个项目被 Agent 逐一验证（读 README + 看代码结构）：
- 是否有完整产品形态（有 UI、可独立运行、面向终端用户）
- 提取技术栈、Demo、学习价值、复现难度
- 非产品按枚举分类（library/sdk/framework/tutorial/cli/content/other）

Agent 数量动态计算：`ceil(候选数 / 15)`，上限 8 个并行。

### 上下文保护

所有重计算在 Agent 和临时文件中完成，主对话只看到进度数字和最终摘要：

| 阶段 | 主对话看到的 | 实际发生的 |
|------|------------|----------|
| 搜索 | "合并去重后 847 个" | 原始 JSON → 编号文件 |
| 过滤 | "第一轮后 588 → 二轮 513 → 最终 394" | jq 管道 → 临时文件 |
| 验证 | "确认产品 176 个" | N 个 Agent 并行 → 写入文件 |
| 报告 | Top 3 摘要 + 文件路径 | 完整报告 → JSON + Markdown |

---

## 安装

### 一键安装（Claude Code）

```bash
curl -fsSL https://raw.githubusercontent.com/tuanzaai/product-scout/main/install.sh | bash
```

安装脚本会将 SKILL.md + references/ 复制到 `~/.claude/skills/product-scout/` 并检查依赖。

### 手动安装（Claude Code）

```bash
SKILL_DIR="$HOME/.claude/skills/product-scout"
mkdir -p "$SKILL_DIR/references"
BASE="https://raw.githubusercontent.com/tuanzaai/product-scout/main"
curl -fsSL "$BASE/SKILL.md" -o "$SKILL_DIR/SKILL.md"
curl -fsSL "$BASE/references/keywords.md" -o "$SKILL_DIR/references/keywords.md"
curl -fsSL "$BASE/references/agent-prompts.md" -o "$SKILL_DIR/references/agent-prompts.md"
curl -fsSL "$BASE/references/report-template.md" -o "$SKILL_DIR/references/report-template.md"
curl -fsSL "$BASE/references/config-schema.yaml" -o "$SKILL_DIR/references/config-schema.yaml"
```

### 其他 AI 编程工具

| 工具 | 安装方式 |
|------|---------|
| **Claude Code** | 一键安装或手动复制到 skills 目录 |
| **Cursor** | 将 SKILL.md + references 内容作为 `.cursorrules` |
| **Windsurf** | 加入 Rules 配置 |
| **其他工具** | 作为 system prompt 或自定义指令 |

---

## 环境要求

### 必需

| 工具 | 用途 | 安装 | 验证 |
|------|------|------|------|
| **gh CLI** | GitHub 搜索 + API | [cli.github.com](https://cli.github.com) | `gh auth status` |
| **jq** | JSON 过滤处理 | `brew install jq` | `jq --version` |
| **base64** | 解码 README | 系统自带 | `which base64` |

### 快速检查

```bash
gh auth status && jq --version && echo "All OK"
```

---

## 使用

### 基本用法

```
/product-scout
```

Skill 按三级路径决定如何开始：
- **有完整配置文件** → 展示执行计划，单次确认即开始
- **配置部分缺失** → 只问缺失项
- **无配置** → 问 3 个问题（产品类型、星探模式、搜索规模），其余用智能默认

### 配置文件

在工作目录放一个 `product-scout.yaml`（参考 [product-scout.example.yaml](product-scout.example.yaml)）：

```bash
curl -fsSL https://raw.githubusercontent.com/tuanzaai/product-scout/main/product-scout.example.yaml -o ./product-scout.yaml
```

核心参数：

```yaml
channels:
  github:
    stars: "500..5000"
    created_within: "6 months"     # 相对时间，运行时解析

scout_mode:
  enable_rising_stars: true
  rising_star_range: "50..500"
  min_stars_per_day: 3

scale: "standard"                   # quick / standard / deep

filter_rules:
  override: false                   # false = 追加到默认列表；true = 完全替换
  exclude_keywords: []              # A 类（全文匹配）
  exclude_name_only: []             # B 类（仅名称匹配）
```

### 搜索规模

| 规模 | 搜索次数 | 过滤后目标 | Agent 数 | 耗时 |
|------|---------|----------|---------|------|
| quick | ≤6 | <30 | 1-2 | 2-3 分钟 |
| standard | ≤14 | 30-100 | 3-7 | 5-10 分钟 |
| deep | ≤28 | 100-200 | 7-8 | 15-30 分钟 |

### 输出示例

运行完成后生成两个文件：

**`product-scout-20260705.json`**

```json
{
  "metadata": {
    "stats": {
      "verified_products": 76,
      "star_products": 58,
      "rising_stars": 18,
      "rejection_breakdown": { "library": 8, "sdk": 3, "framework": 2, ... }
    }
  },
  "star_products": [...],
  "rising_stars": [...]
}
```

**`product-scout-20260705.md`**

```markdown
## 潜力发现 TOP 10（按 stars/天）

| 排名 | 项目 | Stars | 创建天数 | Stars/天 | 增长评级 |
|------|------|-------|---------|---------|---------|
| 1 | owner/solar-wanderer | 498 | 18 | 27.7 | 🔥 爆发式增长 |
| 2 | owner/vimhjkl | 497 | 29 | 17.1 | 🚀 极速增长 |

## 明星产品 > 个人效率工具

#### user/BetterClean
- **Star**: 4200 | 快速增长（8.9 stars/天）
- **简介**: macOS 系统清理工具，CleanMyMac 开源替代
- **技术栈**: Swift, SwiftUI, Combine
- **学习价值**: macOS 原生应用架构; 系统级 API; SwiftUI 复杂界面
- **复现难度**: 高 — 需要 macOS 系统级权限和 Swift 经验
```

---

## 文件结构

```
product-scout/
├── SKILL.md                       # 主骨架（245 行）：流程、契约、参数表
├── references/
│   ├── keywords.md                # 关键词唯一来源（A/B 类分级 + jq 正确写法）
│   ├── agent-prompts.md           # 验证 Agent + 报告 Agent 模板
│   ├── report-template.md         # JSON/Markdown schema + 输出模板
│   └── config-schema.yaml         # 配置文件完整格式与语义
├── product-scout.example.yaml     # 用户配置示例
├── install.sh                     # 一键安装脚本
├── LICENSE
└── README.md
```

---

## 工作原理

```
Phase 0  预检（gh auth + jq + API 额度检查）+ 加载配置
   ↓
Phase 1  需求澄清（三级路径：配置全→单次确认 / 部分→问缺失 / 无→3 问题）
   ↓
Phase 2  多渠道搜索（每次 sleep 2 主动节流）
         ├── 明星轨道：多维搜索 → star_merged.json
         ├── 潜力轨道：低星搜索 + 增速计算 → rising_ranked.json
         └── 打标合并：scout_tag 赋值 → candidates.json
   ↓
Phase 3  三轮过滤（jq 管道，零候选时提示放宽条件）
         ├── 关键词排除（A 类全文 + B 类仅名称，词边界 \b）
         ├── 信号分类（正向保留 / 负向排除 / 灰色保留）
         └── 补充清理 → filtered_final.json
   ↓
Phase 4  并行 Agent 验证（动态 ceil(N/15) 个，上限 8）
         ├── 读 README（截断 6000 字符）+ 代码结构
         ├── 产品判定 + 信息提取
         └── 结果写入文件，回复只含一行统计
   ↓
Phase 5  报告 Agent 生成 JSON + Markdown → 用户工作目录
```

---

## 常见问题

**Q: GitHub API 限流怎么办？**  
A: v2 内置主动节流（每次搜索间 sleep 2）和预检额度检查。深度模式搜索上限 28 次（GitHub Search API 30 次/分钟）。如额度不足会提示等待或降级规模。

**Q: Product Hunt 渠道不工作？**  
A: PH 默认关闭（`enabled: false`）。启用后按降级链尝试：browser-act → WebSearch → 跳过。PH 数据为尽力获取，可能不含投票数。

**Q: 上下文会被撑爆吗？**  
A: v2 的 Agent 模板包含硬约束："回复只含一行统计，禁止在回复中包含任何 JSON。"所有原始数据走临时文件，主对话只看摘要。

**Q: 搜索规模参数怎么选？**  
A: quick 适合快速了解（2-3 分钟），standard 适合日常调研（5-10 分钟），deep 适合全面扫描但注意 token 消耗（15-30 分钟，建议高额度订阅）。

**Q: 为什么有些好项目被过滤掉了？**  
A: v2 将关键词分为 A 类（全文匹配安全词）和 B 类（仅名称匹配高误报词），并使用词边界 `\b` 避免子串误杀。如仍有误杀，可在配置中调整 `filter_rules`。

**Q: 可以只搜潜力股不搜明星吗？**  
A: 可以。星探模式选"只找潜力股"或配置 `scout_mode.enable_rising_stars: true` + 不设明星 Star 范围。

**Q: 支持英文输出吗？**  
A: 配置 `output.language: "en"` 即可。

---

## What is Product Scout

Product Scout is an **AI coding skill** that discovers open-source products on GitHub using dual-track discovery:

- **Star Track**: proven products (500-5000 stars) with mature architecture
- **Rising Track**: fast-growing hidden gems (50-500 stars, >3 stars/day)

It searches → filters (3 rounds with word-boundary matching) → verifies (parallel agents read README + code structure) → outputs structured reports (JSON + Markdown).

### v2.0.0 Highlights

- All blocking bugs fixed (jq syntax, invalid gh fields, broken data flow)
- File split: 245-line main file + reference files loaded on demand
- Proactive rate limiting (sleep 2 between searches, pre-flight quota check)
- Agent output constrained to files only (no context blowup)
- Smart clarification (config present → single confirm; no config → 3 questions)

### Quick Install (Claude Code)

```bash
curl -fsSL https://raw.githubusercontent.com/tuanzaai/product-scout/main/install.sh | bash
```

### Requirements

- [gh CLI](https://cli.github.com) (authenticated)
- [jq](https://jqlang.github.io/jq/)
- base64 (built-in)

### Usage

```
/product-scout
```

---

## License

MIT

## Author

**Tuan** — [@tuanzaai](https://github.com/tuanzaai)
