---
name: product-scout
description: "产品星探：不只找高星明星项目，更擅长捕捉低星但增速惊人的潜力产品。多渠道搜索（GitHub + Product Hunt）、三轮自动化过滤、并行 Agent 验证，输出 JSON + Markdown 产品卡片。全链路可定制，上下文安全——所有重计算走 Agent/文件，不撑爆主对话。"
allowed-tools: Bash(gh:*), Bash(jq:*), Bash(base64:*), Bash(wc:*), Bash(sort:*), Bash(uniq:*), Bash(grep:*), Bash(cat:*), Bash(echo:*), WebFetch, WebSearch, Agent, Workflow, AskUserQuestion, Read, Write, Edit
metadata:
  author: Tuan
  version: "1.0.0"
  requires:
    runtime: "gh CLI (authenticated), jq, browser-pilot (optional, for Product Hunt)"
  permissions:
    - "GitHub API access via gh CLI — search repos, read READMEs, repo metadata"
    - "Web access — Product Hunt page scraping via WebFetch/WebSearch or browser-pilot"
    - "Filesystem write — output JSON + Markdown files to user-specified location"
---

# Product Scout

> **定位：产品星探**——不只是搜索引擎，更像一个有品味的星探。
> 它有两种眼光：一种看向已经证明自己的**明星产品**（高 Star、成熟架构）；
> 另一种嗅觉更敏锐，专门捕捉那些**还没被多数人发现、但增长曲线陡峭的潜力产品**——
> 创建才几周就攒了几百 Star 的项目，往往是最值得学习和复现的金矿。

多渠道搜索（GitHub + Product Hunt）→ 三轮自动化过滤 → 并行 Agent 验证 → JSON + Markdown 结构化报告。

## 核心理念

### 星探模式：明星 + 潜力股双轨发现

| 模式 | 目标 | Star 范围 | 核心指标 |
|------|------|-----------|----------|
| 明星产品 | 已被验证的优质项目 | 500-5000+ | 绝对 Star 数、架构完整度 |
| 潜力发现 | 增速惊人的新项目 | 50-500 | **stars/天**、创建天数、增长加速度 |

**增长速率计算：**
```
stars_per_day = stars / max(1, (today - created_at).days)

评级标准：
- 🔥 爆发式增长：>20 stars/天
- 🚀 极速增长：10-20 stars/天
- ⚡ 快速增长：5-10 stars/天
- 📈 稳步增长：2-5 stars/天
- 🌱 缓慢增长：<2 stars/天
```

**潜力判断因子（加权排序）：**
1. **增长速率**（权重 40%）：stars/天越高越优先
2. **创建时间新鲜度**（权重 25%）：越新说明增长越集中
3. **产品完整度**（权重 20%）：有 Demo、有 README、代码结构完整
4. **技术栈匹配度**（权重 15%）：与用户偏好的技术栈匹配

### 上下文保护：绝不撑爆主对话

**原则：主对话只做调度和展示摘要，所有重计算都在 Agent/文件中完成。**

| 阶段 | 主对话中的内容 | 放在 Agent/文件中的内容 |
|------|---------------|----------------------|
| 搜索 | 进度数字（"GitHub 收集到 847 个"） | 原始 JSON 列表 → 写入临时文件 |
| 过滤 | 每轮过滤后的数量变化 | 过滤逻辑 + 中间结果 → Agent 内部处理 |
| 验证 | 验证完成统计（"176/186 确认为产品"） | 逐个 README 读取 + 判断 → 并行 Agent |
| 报告 | 完成提示 + Top 5 摘要 | 完整报告 → 写入文件 |

**具体措施：**

1. **搜索结果不回传主对话**：所有 `gh search repos` 的原始 JSON 输出直接写入临时文件（scratchpad 目录），主对话只看到条数
2. **过滤在 Bash 管道中完成**：用 `jq` 在命令行内完成关键词匹配和过滤，不把中间列表加载到对话中
3. **验证工作全部委托给 Agent**：每个验证 Agent 独立读取 README + 代码结构 + 判断 + 输出 JSON，结果直接写入文件
4. **最终报告由 Agent 生成**：一个专门的报告生成 Agent 读取验证结果文件，生成 JSON + Markdown，写入输出目录
5. **主对话只展示摘要**：完成后在主对话展示统计数据 + Top 5 增长最快 + 文件路径

**临时文件路径规范：**
```
{scratchpad}/product-scout/
├── raw_github.json          # GitHub 搜索原始结果（去重后）
├── raw_producthunt.json     # Product Hunt 搜索结果
├── filtered_round1.json     # 第一轮过滤后
├── filtered_round2.json     # 第二轮过滤后
├── filtered_final.json      # 最终过滤结果
├── verified_batch_{N}.json  # 各 Agent 验证结果
└── verified_merged.json     # 合并后的验证结果
```

## 执行流程概览

```
Phase 0: 加载配置 → Phase 1: 需求澄清 → Phase 2: 多渠道搜索 → Phase 3: 自动化过滤 → Phase 4: 并行验证 → Phase 5: 生成报告
```

---

## Phase 0 — 加载配置（如有）

检查当前工作目录和 `~/.claude/` 下是否存在配置文件：

```bash
# 按优先级查找配置文件（当前目录 > 用户全局）
ls ./product-scout.yaml ./product-scout.yml ./product-scout.json ~/.claude/product-scout.yaml ~/.claude/product-scout.yml ~/.claude/product-scout.json 2>/dev/null
```

**配置文件格式（YAML 示例）：**

```yaml
# product-scout.yaml — 所有字段均可选，未指定的在澄清阶段必须由用户确认
channels:
  github:
    enabled: true
    stars: "500..5000"           # Star 范围
    created: ">2026-01-01"      # 创建时间
    language: ""                 # 编程语言筛选，空表示不限
    topics: []                   # Topic 标签列表
    keywords: []                # 额外搜索关键词
  product_hunt:
    enabled: true
    time_range: "2026"          # 时间范围
    min_upvotes: 100            # 最低投票数
    categories: []              # PH 分类

product_types:                  # 产品类型偏好，按优先级排列
  - "个人效率工具"
  - "AI 应用"
  - "SaaS 工具"
  - "游戏"
  - "社交/娱乐"

tech_stack_preference:          # 技术栈偏好
  - "Next.js"
  - "React"
  - "TypeScript"
  - "Python"
  - "Tailwind CSS"

filter_rules:
  exclude_keywords:             # 排除关键词（仓库名或描述中包含则排除）
    - "awesome"
    - "tutorial"
    - "course"
    - "plugin"
    - "mcp-server"
    - "sdk"
    - "library"
    - "framework"
    - "benchmark"
    - "lint"
    - "dotfile"
    - "config"
  include_keywords:             # 包含关键词（优先收录）
    - "app"
    - "client"
    - "dashboard"
    - "editor"
    - "player"
    - "game"
    - "alternative"
  exclude_types:                # 排除的项目类型
    - "组件库"
    - "SDK"
    - "Agent 框架"
    - "MCP Server"
    - "教程/文档"
    - "Awesome 列表"
    - "CLI 工具库"

scout_mode:                     # 星探模式配置
  enable_rising_stars: true     # 是否启用潜力项目发现
  rising_star_range: "50..500"  # 潜力项目的 Star 范围
  min_stars_per_day: 3          # 潜力项目的最低增长速率（stars/天）
  max_age_days: 90              # 潜力项目的最大创建天数

verification:
  check_readme: true            # 读取 README 判断产品形态
  check_code_structure: true    # 检查代码目录结构判断架构质量
  check_demo: false             # 是否访问 Demo 链接截图验证

scale: "standard"               # quick（<30项） / standard（30-100项） / deep（100-200项）

output:
  language: "zh-CN"             # 输出语言，专业术语保留英文
  filename: ""                  # 用户指定文件名（不含扩展名），空表示澄清时询问
  include_process_log: false    # 是否附带搜索过程日志
```

如果找到配置文件，读取并作为预设值，在澄清阶段展示给用户确认。未找到配置文件则所有参数在澄清阶段逐一确认。

---

## Phase 1 — 需求澄清（必须执行，不可跳过）

无论是否有配置文件，都必须经过澄清阶段。有配置文件时展示预设值供用户确认/覆盖；无配置文件时逐项询问。

**使用 AskUserQuestion 工具一次性收集所有参数，不要分多轮。**

### 必须澄清的参数（分 2 组，每组用一个 AskUserQuestion 调用）

**第一组 — 搜索范围：**

1. **搜索渠道**：启用哪些渠道？（GitHub / Product Hunt / 全部）
2. **产品类型偏好**：想找什么类型的产品？（个人效率 / AI 应用 / SaaS / 游戏 / 社交娱乐 / 全部类型）
3. **时间范围**：搜索什么时间段？（如 2026 年、近 6 个月、近 1 年）
4. **星探模式**：搜索策略？
   - 只找明星：仅搜索高 Star 成熟项目（500+）
   - 只找潜力股：专注低 Star 高增速项目（50-500，>3 stars/天）
   - 双轨并行（推荐）：明星 + 潜力股都找，分别标注

**第二组 — 规模与输出：**

5. **搜索规模**：
   - 快速扫描：<30 个项目，2-3 分钟，1 个验证 Agent
   - 标准搜索：30-100 个项目，5-10 分钟，3 个并行验证 Agent
   - 深度搜索：100-200 个项目，15-30 分钟，6 个并行验证 Agent
6. **GitHub Star 范围**（仅 GitHub 渠道）：明星产品的 Star 范围，如 500-5000
7. **技术栈偏好**：有无特定技术栈偏好？（主流 AI 栈 / React 生态 / Python 生态 / 不限）
8. **输出文件名**：输出文件命名？（不含扩展名，会生成 `.json` 和 `.md` 两个文件）

### 澄清完成后

将所有参数整合为一个结构化的执行计划，**展示给用户确认**后再进入 Phase 2。

展示格式：
```
━━━ Product Scout 执行计划 ━━━

搜索渠道：GitHub + Product Hunt
星探模式：双轨并行（明星 500-5000 + 潜力股 50-500）
产品类型：个人效率、AI 应用、SaaS
时间范围：2026-01-01 ~ 2026-06-30
技术栈偏好：Next.js, React, TypeScript, Python
搜索规模：标准（30-100 项，~5-10 分钟）
排除规则：默认（SDK/库/框架/教程/awesome）
输出文件：{用户指定名称}.json + .md

确认后开始执行？
```

---

## Phase 2 — 多渠道搜索

**上下文保护：所有搜索结果直接写入临时文件，不在主对话中展示原始 JSON。**

搜索开始前，创建临时目录：
```bash
SCOUT_DIR="{scratchpad}/product-scout"
mkdir -p "$SCOUT_DIR"
```

所有 `gh search repos` 命令的输出通过管道 `>> "$SCOUT_DIR/raw_github.json"` 追加写入文件，主对话只报告条数。

### 2.1 GitHub 搜索 — 明星产品轨道

使用 `gh search repos` 命令组合多种搜索策略。根据搜索规模决定搜索广度：

**快速扫描：**
- 按 Star 区间 1 段搜索，取 top 50
- 按产品关键词搜索 5 个关键词，各取 20 条

**标准搜索：**
- 按 Star 区间分 2 段搜索，各取 top 100
- 按产品关键词搜索 15 个关键词，各取 30 条
- 按 Topic 标签搜索 8 个标签，各取 30 条

**深度搜索：**
- 按 Star 区间分 4 段搜索，各取 top 100
- 按产品关键词搜索 30+ 关键词，各取 50 条
- 按 Topic 标签搜索 16 个标签，各取 30 条
- 按时间段分季度搜索
- 按排序方式搜索（stars + updated）

### 2.2 GitHub 搜索 — 潜力项目轨道（星探模式）

**这是 Product Scout 的核心差异化能力。**

潜力项目搜索的核心逻辑：搜索低 Star 区间（默认 50-500），然后按增长速率排序筛选。

**搜索策略：**
```bash
# 搜索低星但近期创建的项目（按 stars 降序 — Star 最高的低星项目往往增速最快）
gh search repos --stars="{RISING_STAR_RANGE}" --created=">{RECENT_DATE}" --sort=stars --order=desc --limit=100 --json name,url,stargazersCount,createdAt,description,repositoryTopics

# 按关键词搜索低星项目
gh search repos "{KEYWORD}" --stars="{RISING_STAR_RANGE}" --created=">{RECENT_DATE}" --sort=stars --order=desc --limit=50 --json name,url,stargazersCount,createdAt,description,repositoryTopics

# 按最近更新排序（发现活跃维护的新项目）
gh search repos --stars="{RISING_STAR_RANGE}" --created=">{RECENT_DATE}" --sort=updated --order=desc --limit=100 --json name,url,stargazersCount,createdAt,description,repositoryTopics
```

**增长速率计算与筛选（用 jq 在命令行完成，不进入主对话）：**
```bash
# 计算每个项目的 stars/天并筛选
jq --arg today "$(date +%Y-%m-%d)" '
  [.[] | 
    .age_days = (($today | strptime("%Y-%m-%d") | mktime) - (.createdAt[:10] | strptime("%Y-%m-%d") | mktime)) / 86400 |
    .stars_per_day = (if .age_days > 0 then .stargazersCount / .age_days else .stargazersCount end) |
    select(.stars_per_day >= {MIN_STARS_PER_DAY})
  ] | sort_by(-.stars_per_day)
' "$SCOUT_DIR/raw_rising.json" > "$SCOUT_DIR/rising_ranked.json"
```

**潜力评级标签：**
```
stars_per_day >= 20  → "爆发式增长"
stars_per_day >= 10  → "极速增长"
stars_per_day >= 5   → "快速增长"  
stars_per_day >= 3   → "稳步上升"
```

### 2.3 搜索命令模板

```bash
# 明星产品搜索
gh search repos --stars="{STAR_RANGE}" --created="{TIME_RANGE}" --sort=stars --order=desc --limit={LIMIT} --json name,url,stargazersCount,createdAt,description,repositoryTopics

# 带关键词
gh search repos "{KEYWORD}" --stars="{STAR_RANGE}" --created="{TIME_RANGE}" --sort=stars --order=desc --limit={LIMIT} --json name,url,stargazersCount,createdAt,description,repositoryTopics

# 按 Topic
gh search repos --topic="{TOPIC}" --stars="{STAR_RANGE}" --created="{TIME_RANGE}" --sort=stars --order=desc --limit={LIMIT} --json name,url,stargazersCount,createdAt,description,repositoryTopics
```

**产品关键词库（根据产品类型偏好选取相关子集）：**

| 类型 | 关键词 |
|------|--------|
| 通用产品 | app, tool, platform, dashboard, alternative, clone, self-hosted, web app |
| 个人效率 | productivity, manager, tracker, organizer, calendar, finance, note, todo, bookmark, cleaner, clipboard |
| AI 应用 | ai app, ai assistant, ai agent, chatbot, copilot, ai writer, ai image, ai video, text-to, voice |
| SaaS | saas, analytics, cms, crm, erp, billing, subscription, landing page, admin panel |
| 游戏 | game, puzzle, rpg, simulator, sandbox, multiplayer, pixel, retro, arcade |
| 社交/娱乐 | social, chat, music, video, player, streaming, feed, community, forum, blog |
| 编辑器/创作 | editor, ide, markdown, wysiwyg, canvas, design, draw, diagram, whiteboard |
| 桌面/移动 | electron, tauri, desktop, mobile, ios, android, pwa, native |

**去重（在文件层面完成）：**
```bash
# 合并所有搜索结果并按 url 去重
jq -s 'flatten | unique_by(.url)' "$SCOUT_DIR"/raw_*.json > "$SCOUT_DIR/raw_merged.json"
echo "去重后共 $(jq length "$SCOUT_DIR/raw_merged.json") 个唯一仓库"
```

### 2.4 Product Hunt 搜索（如启用）

使用 WebSearch 或 browser-pilot 抓取 Product Hunt 数据：

```
搜索策略：
1. 用 WebSearch 搜索 "site:producthunt.com {关键词} {时间范围}" 获取产品链接
2. 对每个产品页面用 WebFetch 提取：产品名称、描述、投票数、标签、官网链接
3. 检查是否有 GitHub 链接 → 如有则与 GitHub 搜索结果合并去重
4. 无 GitHub 链接的 PH 产品单独列出（标记为"仅 Product Hunt"）
```

PH 关键词根据产品类型偏好动态生成，与 GitHub 关键词库对应。

**搜索完成后向主对话报告（仅数字，不含原始数据）：**
```
━━━ Phase 2 搜索完成 ━━━
GitHub 明星轨道：{N} 个唯一仓库
GitHub 潜力轨道：{R} 个高增速项目（>{MIN} stars/天）
Product Hunt：{M} 个产品
合并去重后：{T} 个候选项目
数据已写入：{SCOUT_DIR}/raw_merged.json
```

---

## Phase 3 — 自动化过滤

**上下文保护：所有过滤逻辑使用 jq 在 Bash 管道中完成，读写临时文件，主对话只看到每轮的数量变化。**

对候选列表进行多轮过滤。过滤规则来自配置文件 + 用户澄清的排除规则。过滤操作全部在文件层面完成：

```bash
# 示例：第一轮关键词排除
jq '[.[] | select(
  (.name | ascii_downcase | test("awesome|tutorial|sdk|framework|library|plugin|mcp")) | not
  and
  ((.description // "") | ascii_downcase | test("awesome|tutorial|sdk|framework|library|plugin|mcp")) | not
)]' "$SCOUT_DIR/raw_merged.json" > "$SCOUT_DIR/filtered_round1.json"
echo "第一轮过滤后：$(jq length "$SCOUT_DIR/filtered_round1.json") 个"
```

### 第一轮：关键词排除（排除非产品类）

根据 `filter_rules.exclude_keywords` 排除仓库名或描述中包含特定关键词的项目。

**默认排除关键词：**
```
awesome, curated, tutorial, course, guide, handbook, cheatsheet,
mcp-server, mcp server, plugin, extension, addon,
framework, sdk, library, lib, api-client, wrapper,
benchmark, lint, linter, rules-for, eslint, prettier,
dotfile, dotfiles, config, starter, template, boilerplate,
prompt, prompts, skill, skills, sub-agent,
agent-os, multi-agent, agent framework,
compiler, parser, lexer, transpiler,
reverse, proxy, vpn, relay,
cve-, exploit, crack, decrypt, bypass,
leetcode, algorithm, data-structure,
research, paper, thesis, survey
```

### 第二轮：正向信号加权 + 负向信号过滤

根据 `filter_rules.include_keywords` 和项目描述做更精确的分类：

- **强正向信号**（保留）：名称/描述包含 app, client, player, editor, dashboard, game, alternative, 播放器, 应用, 客户端
- **强负向信号**（排除）：名称/描述表明是中间件、协议实现、模型训练、学术研究
- **灰色地带**：保留到第三轮人工/Agent 判断

### 第三轮：补充清理

- 排除无描述的低 Star 项目
- 排除明显的二次封装（描述中包含 "wrapper for", "bindings for", "client for" 且无自身产品功能）
- 排除纯 API 服务端（无前端 UI 的纯后端项目）

**每轮过滤后输出进度和数量变化：**
```
━━━ Phase 3 过滤完成 ━━━
初始候选：{T} 个
第一轮排除后：{A} 个（排除 {T-A} 个非产品类）
第二轮分类后：{B} 个（排除 {A-B} 个）
第三轮清理后：{C} 个（排除 {B-C} 个）
进入验证阶段：{C} 个候选
```

---

## Phase 4 — 并行 Agent 验证

**上下文保护：验证工作全部委托给 Agent，每个 Agent 将结果写入文件。主对话只看到最终统计。**

**关键约束：Agent 的验证结果必须写入文件，不要在主对话中展开 Agent 返回的完整 JSON。**

实现方式：
1. 从临时文件 `$SCOUT_DIR/filtered_final.json` 读取候选列表
2. 分批启动并行 Agent，每个 Agent 将结果写入 `$SCOUT_DIR/verified_batch_{N}.json`
3. Agent 完成后，合并所有结果到 `$SCOUT_DIR/verified_merged.json`
4. 主对话只报告统计数字

### Agent 数量（根据搜索规模）

| 规模 | Agent 数 | 每 Agent 处理数 |
|------|----------|----------------|
| 快速 | 1 | 全部 |
| 标准 | 3 | 平均分配 |
| 深度 | 6 | 平均分配 |

### 每个 Agent 的验证任务

对分配到的每个仓库，Agent 执行以下操作：

**1. 读取 README：**
```bash
gh api repos/{owner}/{repo}/readme --jq .content | base64 -d
```

**2. 检查代码目录结构：**
```bash
gh api "repos/{owner}/{repo}/contents" --jq '.[].name'
```

**3. 判断标准：**
- 是否有完整产品形态（前端 UI、可独立运行、面向终端用户）
- 代码是否完整可运行（有 package.json/requirements.txt + 源代码目录）
- 不是库/框架/SDK/工具链/教程/内容仓库

**4. 确认为产品后，提取信息：**

```json
{
  "name": "仓库名",
  "owner": "owner",
  "url": "GitHub 链接",
  "stars": 1234,
  "created_at": "2026-01-15",
  "description_zh": "一句话中文介绍",
  "tech_stack": ["Next.js", "TypeScript", "Tailwind CSS", "Supabase"],
  "demo": {
    "type": "live_url | screenshot | gif | video | readme_only",
    "url": "https://..."
  },
  "learning_value": [
    "全栈 Next.js App Router 架构",
    "Supabase Auth + Row Level Security",
    "AI Agent 工作流集成"
  ],
  "complexity": {
    "level": "low | medium | high",
    "reason": "纯前端 + BaaS，无需自建后端"
  },
  "category": "个人效率工具",
  "scout_tag": "明星产品 | 潜力发现",
  "growth_rate": {
    "label": "爆发式增长 | 极速增长 | 快速增长 | 稳步上升",
    "stars_per_day": 12.5
  },
  "is_product": true,
  "rejection_reason": null
}
```

**5. 判定为非产品时：**
```json
{
  "name": "仓库名",
  "url": "GitHub 链接",
  "is_product": false,
  "rejection_reason": "这是一个 React 组件库，不是独立产品"
}
```

### Agent Prompt 模板

```
你是产品验证专家。请逐个检查以下 GitHub 仓库，判断是否为具有完整产品形态的应用。

判断标准：
- 产品：有前端 UI 界面、可独立运行、面向终端用户的 app/web/桌面/移动应用
- 非产品：组件库、SDK、框架、CLI 工具库、教程、文档、内容仓库、纯 API 服务

对每个仓库：
1. 用 `gh api repos/{owner}/{repo}/readme --jq .content | base64 -d` 读取 README
2. 用 `gh api "repos/{owner}/{repo}/contents" --jq '.[].name'` 查看代码结构
3. 根据 README 内容和代码结构判断是否为产品
4. 如果是产品，提取技术栈、Demo 信息、学习价值点、复现难度、分类
5. 将所有结果输出为 JSON 数组

特别注意：对于潜力发现类项目（scout_tag: "潜力发现"），要在学习价值中特别标注其增长原因分析。

仓库列表：
{REPO_LIST}

将验证结果写入文件：{OUTPUT_FILE}
```

### 使用 Workflow 编排并行验证

```javascript
const BATCH_SIZE = Math.ceil(candidates.length / AGENT_COUNT)
const batches = chunk(candidates, BATCH_SIZE)

const results = await parallel(batches.map((batch, i) => () =>
  agent(buildVerificationPrompt(batch, `${SCOUT_DIR}/verified_batch_${i+1}.json`), {
    label: `verify-batch-${i+1}`,
    phase: 'Verify'
  })
))
```

**验证完成后合并并向主对话报告（仅统计数字）：**
```bash
# 合并所有验证结果
jq -s 'flatten' "$SCOUT_DIR"/verified_batch_*.json > "$SCOUT_DIR/verified_merged.json"

# 统计
echo "确认为产品：$(jq '[.[] | select(.is_product)] | length' "$SCOUT_DIR/verified_merged.json") 个"
echo "其中明星产品：$(jq '[.[] | select(.is_product and .scout_tag == "明星产品")] | length' "$SCOUT_DIR/verified_merged.json") 个"
echo "其中潜力发现：$(jq '[.[] | select(.is_product and .scout_tag == "潜力发现")] | length' "$SCOUT_DIR/verified_merged.json") 个"
```

```
━━━ Phase 4 验证完成 ━━━
候选项目：{C} 个
确认为产品：{P} 个
排除：{C-P} 个（排除原因分布：组件库 {x}、SDK {y}、框架 {z}、...）
```

---

## Phase 5 — 生成报告

**上下文保护：报告生成委托给一个专门的 Agent。Agent 读取 `$SCOUT_DIR/verified_merged.json`，在其内部生成 JSON + Markdown 文件，写入用户指定的输出目录。主对话只展示最终摘要。**

### 报告生成 Agent Prompt

```
你是报告生成专家。请根据验证结果文件生成产品报告。

输入文件：{SCOUT_DIR}/verified_merged.json
输出目录：{OUTPUT_DIR}（当前工作目录）
输出文件：{FILENAME}.json 和 {FILENAME}.md
语言：{LANGUAGE}

请执行以下操作：
1. 读取验证结果文件
2. 过滤出 is_product=true 的项目
3. 按 scout_tag 分为"明星产品"和"潜力发现"两大组
4. 各组内按 category 分类
5. 生成 JSON 和 Markdown 文件，写入输出目录
6. 返回统计摘要（总数、分类数、复现难度分布、Top 5 增长最快）
```

### 5.1 JSON 文件结构

```json
{
  "metadata": {
    "generated_at": "2026-06-30T12:00:00Z",
    "search_params": { "..." },
    "stats": {
      "total_collected": 1158,
      "after_filter": 394,
      "verified_products": 176,
      "star_products": 140,
      "rising_stars": 36,
      "channels": { "github": 170, "product_hunt": 6 }
    }
  },
  "star_products": [ "..." ],
  "rising_stars": [ "..." ]
}
```

### 5.2 Markdown 报告结构

```markdown
# {搜索主题} — Product Scout 报告

> 生成时间：{时间} | 搜索渠道：{渠道} | 收录项目：{数量}

## 概览

| 维度 | 数据 |
|------|------|
| 总收录 | {N}（明星 {S} + 潜力 {R}） |
| 分类数 | {M} |
| 复现难度 | 低 {x} / 中 {y} / 高 {z} |

## 潜力发现 TOP 10（增速排名）

> 这些项目 Star 不高但增长极快，是最值得关注的"未来之星"

| 排名 | 项目 | Stars | 创建天数 | Stars/天 | 增长评级 | 类型 |
|------|------|-------|---------|---------|---------|------|
| 1 | [{name}]({url}) | {stars} | {days} | {rate} | {label} | {category} |

## 明星产品（按类别）

### {类别名}（{数量} 个）

---

#### {项目名}
- **GitHub**: [{owner}/{repo}]({url})
- **Star**: {stars} | 创建于 {created_at} | {growth_label}（{stars_per_day} stars/天）
- **简介**: {description_zh}
- **技术栈**: {tech_stack}
- **Demo**: {demo_info}
- **学习价值**: {value_1}; {value_2}
- **复现难度**: {level} — {reason}

---

## 潜力发现（按类别）

### {类别名}（{数量} 个）

（同上卡片格式，额外标注增长速率和潜力评级）

---
```

### 5.3 主对话最终输出（仅此摘要，不含完整数据）

```
━━━ Product Scout 完成 ━━━

JSON 数据：./{filename}.json（{N} 个产品）
Markdown 报告：./{filename}.md
统计：明星 {S} 个 + 潜力 {R} 个 | {M} 个类别

潜力 TOP 3（增速最快）：
1. {name} — {stars} stars / {days} 天 = {rate} stars/天
2. {name} — {stars} stars / {days} 天 = {rate} stars/天
3. {name} — {stars} stars / {days} 天 = {rate} stars/天

明星 TOP 3（Star 最高）：
1. {name} — {stars} stars | {category}
2. {name} — {stars} stars | {category}
3. {name} — {stars} stars | {category}
```

---

## 错误处理

- **GitHub API 限流**：遇到 403/rate limit 时，等待提示的 reset 时间后重试，最多重试 3 次
- **README 获取失败**：跳过该仓库的 README 检查，仅用描述和代码结构判断
- **Product Hunt 抓取失败**：提示用户 PH 渠道不可用，继续使用 GitHub 结果
- **Agent 超时**：单个 Agent 超时后重试 1 次，仍失败则跳过该批次，将未验证项目标记为"未验证"

---

## 扩展渠道指南（V2+）

未来添加新渠道时，需实现以下接口：

1. **搜索函数**：输入搜索参数，输出标准化的候选列表 `{name, url, description, stars/upvotes, created_at, source}`
2. **过滤适配**：映射到通用过滤规则（关键词排除/包含）
3. **验证适配**：提供 Agent 可访问的信息源（README 等价物 + 代码结构等价物）
4. **输出适配**：映射到标准 JSON schema

**计划支持的渠道：**
- Hacker News（Show HN 帖子 → 提取 GitHub 链接）
- Reddit（r/SideProject, r/webdev 等 → 提取链接）
- Indie Hackers（产品页 → 提取链接）
- Dev.to / Hashnode（技术博客中推荐的项目）
