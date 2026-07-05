---
name: product-scout
description: "产品星探：不只找高星明星项目，更擅长捕捉低星但增速惊人的潜力产品。多渠道搜索（GitHub + Product Hunt）、三轮自动化过滤、并行 Agent 验证，输出 JSON + Markdown 产品卡片。全链路可定制，上下文安全——所有重计算走 Agent/文件，不撑爆主对话。"
allowed-tools: Bash(gh:*), Bash(jq:*), Bash(base64:*), Bash(wc:*), Bash(sort:*), Bash(uniq:*), Bash(grep:*), Bash(cat:*), Bash(echo:*), Bash(mkdir:*), Bash(date:*), Bash(ls:*), Bash(sleep:*), Bash(head:*), WebFetch, WebSearch, Agent, AskUserQuestion, Read, Write, Edit, Skill
metadata:
  author: Tuan
  version: "2.0.0"
  requires:
    runtime: "gh CLI (authenticated), jq; browser-act（可选，用于 Product Hunt）"
---

# Product Scout

> **定位：产品星探**——两种眼光：一看已证明自己的**明星产品**（高 Star、成熟架构），
> 二嗅**低星高增速的潜力股**——创建几周就攒几百 Star 的项目往往是最值得学习复现的金矿。

流程：配置/澄清 → 多渠道搜索 → 三轮过滤 → 并行 Agent 验证 → JSON + Markdown 报告。
**上下文保护原则：主对话只做调度和摘要，原始数据全部走临时文件，重计算全部走 Agent。**

## 增长评级表（全技能唯一标准，所有阶段引用此表）

`stars_per_day = stars / max(1, 今天 - createdAt 的天数)`

| 评级 | stars/天 |
|------|----------|
| 🔥 爆发式增长 | > 20 |
| 🚀 极速增长 | 10 – 20 |
| ⚡ 快速增长 | 5 – 10 |
| 📈 稳步增长 | 2 – 5 |
| 🌱 缓慢增长 | < 2 |

**排序原则（如实声明）**：搜索与排名阶段仅按 **stars/天** 排序（明星轨道按绝对 Star 数）。
产品完整度与技术栈匹配度是验证阶段的**定性加分项**，在报告卡片中标注但不参与排序。

## 变量解析表

所有 `{...}` 占位符在运行时按此表解析：

| 变量 | 解析方式 |
|------|----------|
| `{scratchpad}` | Claude Code 系统提示中提供的 scratchpad 目录（"Scratchpad Directory" 一节） |
| `$SCOUT_DIR` | `{scratchpad}/product-scout`，Phase 0 中 `mkdir -p` 创建 |
| `{RECENT_DATE}` | 由配置 `created_within` 解析：macOS `date -v-6m +%Y-%m-%d`（"6 months" → `-v-6m`；Linux 用 `date -d '6 months ago' +%Y-%m-%d`） |
| `{TODAY}` | `date +%Y-%m-%d` |
| `{OUTPUT_DIR}` | 用户当前工作目录（除非用户在计划确认时另行指定） |
| `{FILENAME}` | 默认 `product-scout-$(date +%Y%m%d)`，在执行计划中展示，用户可在确认时覆盖 |
| `{STAR_RANGE}` / `{RISING_STAR_RANGE}` | 来自配置或澄清，默认 `500..5000` / `50..500` |

## 规模参数表（所有数字参数的唯一来源）

| 参数 | quick | standard | deep |
|------|-------|----------|------|
| 明星轨道搜索次数 | 3 | 8 | 16 |
| 潜力轨道搜索次数 | 3 | 6 | 12 |
| 搜索总次数上限 | 6 | 14 | **28** |
| 每次搜索 `--limit` | 30 | 50 | 100 |
| 过滤后候选目标 | <30 | 30–100 | 100–200 |
| 预计耗时 | 2–3 分钟 | 5–10 分钟 | 15–30 分钟 |

**验证 Agent 数量动态计算：`ceil(过滤后候选数 / 15)`，上限 8 个。**

## 数据流契约（每个文件：谁写、谁读）

| 文件（均在 `$SCOUT_DIR/`） | 写入者 | 读取者 |
|---------------------------|--------|--------|
| `raw_star_01.json` … `raw_star_NN.json` | Phase 2.1 每条搜索命令各写一个 | Phase 2.3 合并 |
| `raw_rising_01.json` … `raw_rising_NN.json` | Phase 2.2 每条搜索命令各写一个 | Phase 2.3 合并 |
| `star_merged.json` / `rising_merged.json` | Phase 2.3 | Phase 2.4 |
| `rising_ranked.json` | Phase 2.4（增速计算+筛选） | Phase 2.6 |
| `raw_producthunt.json`（可选） | Phase 2.5 | Phase 2.6 |
| `candidates.json` | Phase 2.6（打 scout_tag + 合并去重） | Phase 3 |
| `filtered_round1.json` → `filtered_round2.json` → `filtered_final.json` | Phase 3 各轮 | 下一轮 / Phase 4 |
| `batch_input_{N}.json` | Phase 4 拆分 | 验证 Agent N |
| `verified_batch_{N}.json` | 验证 Agent N | Phase 4 合并 |
| `verified_merged.json` | Phase 4 | Phase 5 报告 Agent |
| `{OUTPUT_DIR}/{FILENAME}.json` / `.md` | Phase 5 报告 Agent | 用户 |

---

## Phase 0 — 预检与配置加载

**预检（任一失败则报错停止，给出修复指引）：**
```bash
gh auth status && jq --version
gh api rate_limit --jq '.resources.search | "search 剩余 \(.remaining)/\(.limit)，重置于 \(.reset | strftime("%H:%M:%S"))"'
```
若 search 剩余额度低于本次规模所需搜索次数（见规模参数表），提示用户等待重置或降级规模。

**加载配置**（优先级：当前目录 > 用户全局）：
```bash
ls ./product-scout.yaml ./product-scout.yml ~/.claude/product-scout.yaml ~/.claude/product-scout.yml 2>/dev/null
```
完整配置格式与字段语义见 `references/config-schema.yaml`。要点：
- 时间用相对语义（如 `created_within: "6 months"`），运行时按变量解析表转为绝对日期
- 关键词配置默认**追加**到 `references/keywords.md` 的默认列表；`override: true` 才完全替换

```bash
mkdir -p "$SCOUT_DIR"
```

## Phase 1 — 需求澄清（三级路径，能省则省）

| 情形 | 做法 |
|------|------|
| 配置完整（渠道/类型/模式/规模均有值） | 直接展示执行计划，**单次确认**即开始 |
| 配置部分缺失 | 只用 AskUserQuestion 询问**缺失项** |
| 无配置 | 只问 **3 个高杠杆问题**（见下），其余用智能默认值 |

**3 个高杠杆问题**（一次 AskUserQuestion 调用；每题最多 4 个选项）：
1. **产品类型**：`个人效率工具` / `AI 应用` / `SaaS 工具` / `全部类型`（游戏、社交娱乐、编辑器等可通过"Other"自由输入）
2. **星探模式**：`双轨并行（推荐）` / `只找明星（500+ Star）` / `只找潜力股（50-500，高增速）`
3. **搜索规模**：`快速 quick` / `标准 standard` / `深度 deep`

**智能默认值**：渠道=仅 GitHub；时间=近 6 个月；技术栈=不限；排除规则=`references/keywords.md` 默认列表；输出=`{OUTPUT_DIR}/product-scout-{YYYYMMDD}.json/.md`。

**执行计划确认**（所有路径都要展示一次，含默认值与输出文件名，用户可在此覆盖任何项）：
```
━━━ Product Scout 执行计划 ━━━
渠道：GitHub | 模式：双轨并行（明星 500..5000 + 潜力 50..500）
类型：AI 应用 | 时间：2026-01-05 之后（近 6 个月） | 规模：standard（≤14 次搜索）
排除规则：默认关键词列表 | 输出：./product-scout-20260705.json + .md
确认后开始执行？（可直接说要改哪一项）
```

## Phase 2 — 多渠道搜索

**限流保护：每两条 `gh search` 命令之间 `sleep 2`；总搜索次数不得超过规模参数表上限（deep ≤ 28）。**
**每条搜索命令写一个独立编号文件（`>` 覆盖写，绝不用 `>>` 追加），避免拼出非法 JSON。**

### 2.1 明星轨道

搜索命令模板（JSON 字段固定为 `fullName,url,stargazersCount,createdAt,description,language`）：
```bash
gh search repos --stars="{STAR_RANGE}" --created=">{RECENT_DATE}" --sort=stars --order=desc \
  --limit={LIMIT} --json fullName,url,stargazersCount,createdAt,description,language \
  > "$SCOUT_DIR/raw_star_01.json"
sleep 2
gh search repos "{KEYWORD}" --stars="{STAR_RANGE}" --created=">{RECENT_DATE}" --sort=stars --order=desc \
  --limit={LIMIT} --json fullName,url,stargazersCount,createdAt,description,language \
  > "$SCOUT_DIR/raw_star_02.json"
# …按规模参数表分配剩余次数：关键词（选自 references/keywords.md 搜索关键词库）+ --topic= 搜索
```

### 2.2 潜力轨道（核心差异化能力）

同样的命令模板，改用 `--stars="{RISING_STAR_RANGE}"`，输出写 `raw_rising_NN.json`。
搜索次数中留 1 次给 `--sort=updated`（发现活跃维护的新项目），其余按关键词。

### 2.3 各轨道内合并去重

```bash
jq -s 'flatten | unique_by(.url)' "$SCOUT_DIR"/raw_star_*.json   > "$SCOUT_DIR/star_merged.json"
jq -s 'flatten | unique_by(.url)' "$SCOUT_DIR"/raw_rising_*.json > "$SCOUT_DIR/rising_merged.json"
```

### 2.4 潜力轨道增速计算与筛选

```bash
jq '[.[]
  | .age_days = (((now - (.createdAt[:10] | strptime("%Y-%m-%d") | mktime)) / 86400) | floor | if . < 1 then 1 else . end)
  | .stars_per_day = ((.stargazersCount / .age_days) * 10 | round / 10)
  | select(.stars_per_day >= {MIN_STARS_PER_DAY})
] | sort_by(-.stars_per_day)' "$SCOUT_DIR/rising_merged.json" > "$SCOUT_DIR/rising_ranked.json"
```
增长评级标签统一按顶部**增长评级表**赋值（在验证/报告阶段标注）。

### 2.5 Product Hunt（如启用）

**预期管理：PH 无公开免费 API，数据靠页面抓取，质量和数量不稳定，仅作 GitHub 的补充信号。**
降级链，逐级尝试，全部失败则告知用户并仅用 GitHub 结果继续：
1. **browser-act**（通过 Skill 工具调用 `browser-act` 技能）抓取 PH 榜单页，提取产品名/描述/票数/官网
2. WebSearch `site:producthunt.com {关键词}` + WebFetch 逐页提取
3. 跳过 PH，主对话提示"PH 渠道不可用，已跳过"

结果标准化为 `{fullName: null, name, url, description, upvotes, createdAt, source: "product_hunt"}` 写入 `raw_producthunt.json`；有 GitHub 链接的条目补全 `fullName` 以便参与验证。

### 2.6 打标 + 全局合并（scout_tag 在此赋值，缺此步下游全断）

```bash
jq -s '
  (.[0] | map(. + {scout_tag: "潜力发现", source: (.source // "github")})) +
  (.[1] | map(. + {scout_tag: "明星产品", source: (.source // "github")}))
  | unique_by(.url)
' "$SCOUT_DIR/rising_ranked.json" "$SCOUT_DIR/star_merged.json" > "$SCOUT_DIR/candidates.json"
# 潜力条目在前，unique_by 去重时同一仓库保留"潜力发现"标签
# PH 结果（如有）：jq -s 'flatten | unique_by(.url)' candidates.json raw_producthunt_tagged.json 再合并
echo "合并去重后候选：$(jq length "$SCOUT_DIR/candidates.json") 个"
```

主对话只报数字：明星 N 个 / 潜力 R 个 / PH M 个 / 合并后 T 个。

## Phase 3 — 三轮自动化过滤（全部在 jq 管道中完成）

关键词列表的唯一来源：`references/keywords.md`（含"全文匹配"与"仅名称匹配"两类）。

**第一轮 — 关键词排除**（注意 `| not` 的括号优先级、词边界 `\\b`）：
```bash
jq '[.[] | select(
  (([.fullName, (.description // "")] | join(" ") | ascii_downcase
    | test("\\b(awesome|curated|tutorial|course|guide|handbook|cheatsheet|plugin|extension|framework|sdk|library|wrapper|benchmark|linter|dotfiles|starter|template|boilerplate|mcp)\\b")) | not)
  and
  ((.fullName | ascii_downcase | test("\\b(config|prompt|prompts|lib|cve|exploit|leetcode|algorithms?)\\b")) | not)
)]' "$SCOUT_DIR/candidates.json" > "$SCOUT_DIR/filtered_round1.json"
```
（实际执行时把完整关键词列表从 `references/keywords.md` 读出后拼入 test()；上面仅示意结构。）

**第二轮 — 信号分类**：强正向信号（include 关键词命中）保留；强负向（协议实现/模型训练/学术）排除；灰色地带保留给 Agent 判断。写 `filtered_round2.json`。

**第三轮 — 补充清理**：排除无描述的低星项目、纯二次封装（"wrapper for"/"bindings for"）。写 `filtered_final.json`。

**零候选处理**：任一轮过滤后若为 0，停止并向用户报告最后非空一轮的数量与建议（放宽 Star 范围 / 时间范围 / 减少排除词），不要空跑后续阶段。

每轮报告数量变化：`初始 T → 一轮 A → 二轮 B → 三轮 C`。

## Phase 4 — 并行 Agent 验证

1. 拆分：`jq '.[0:15]' / '.[15:30]' …` 将 `filtered_final.json` 拆为 `batch_input_{N}.json`（N = ceil(候选数/15)，上限 8）
2. **在同一条消息中发出 N 个 Agent 工具调用以实现并行**（不存在 Workflow 工具，勿虚构）
3. 每个 Agent 的 prompt 用 `references/agent-prompts.md` 中的"验证 Agent 模板"，填入 `batch_input_{N}.json` 与 `verified_batch_{N}.json` 路径
4. **Agent 回复约束（必须写进 prompt）：结果只写入文件。回复只含一行统计，禁止在回复中包含任何 JSON 或项目列表。**

验证要点（详见 prompt 模板）：`gh api repos/{fullName}/readme --jq .content | base64 -d` 读 README、`gh api repos/{fullName}/contents --jq '.[].name'` 看结构；产品/非产品 JSON schema 及 `rejection_category` 枚举见 `references/report-template.md`。

**合并前校验每个输出文件**（缺失或非法 JSON 的批次重试 1 次，仍失败则跳过并在报告中标注"未验证"）：
```bash
for f in "$SCOUT_DIR"/verified_batch_*.json; do jq empty "$f" || echo "INVALID: $f"; done
jq -s 'flatten' "$SCOUT_DIR"/verified_batch_*.json > "$SCOUT_DIR/verified_merged.json"
echo "确认为产品：$(jq '[.[] | select(.is_product)] | length' "$SCOUT_DIR/verified_merged.json") 个"
```

## Phase 5 — 生成报告

委托 1 个报告 Agent（prompt 见 `references/agent-prompts.md` 的"报告 Agent 模板"）：
读取 `verified_merged.json` → 按 scout_tag 分组、组内按 category 分类 → 按 `references/report-template.md` 的 schema 与模板生成 `{OUTPUT_DIR}/{FILENAME}.json` 和 `.md`。同样只回复一行统计。

主对话最终输出（仅摘要）：文件路径、总数（明星 S + 潜力 R）、潜力 TOP 3（stars/天）、明星 TOP 3（Star 数）。

## 错误处理

- **预检失败**：`gh` 未认证 → 提示 `gh auth login`；`jq` 缺失 → 提示 `brew install jq`
- **API 限流（403/429）**：读取 `gh api rate_limit` 的 reset 时间，告知用户等待时长，经确认后重试，最多 3 次
- **README 获取失败**：跳过 README，仅用描述 + 目录结构判断
- **PH 抓取失败**：按 2.5 降级链处理，不阻塞主流程
- **Agent 超时/输出非法**：重试 1 次，仍失败则跳过该批次并标注"未验证"
- **零候选**：见 Phase 3 零候选处理
