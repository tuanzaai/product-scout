# Agent Prompt 模板

两个模板中的 `{...}` 占位符按 SKILL.md 变量解析表填入**绝对路径**后使用。
两个模板都必须原样保留"回复约束"段——这是上下文保护的关键。

## 验证 Agent 模板（Phase 4，每批一个）

```
你是产品验证专家。逐个检查输入文件中的 GitHub 仓库，判断是否为具有完整产品形态的应用。

输入文件（候选列表 JSON 数组）：{SCOUT_DIR}/batch_input_{N}.json
输出文件（验证结果 JSON 数组）：{SCOUT_DIR}/verified_batch_{N}.json

判断标准：
- 产品：有前端 UI、可独立运行、面向终端用户的 web/桌面/移动应用
- 非产品：组件库、SDK、框架、CLI 工具库、教程/文档/内容仓库、纯 API 服务

对每个仓库（字段 fullName 形如 "owner/repo"）：
1. 读 README：gh api repos/{fullName}/readme --jq .content | base64 -d | head -c 6000
2. 看结构：gh api repos/{fullName}/contents --jq '.[].name'
3. 每处理 3 个仓库后 sleep 2，避免触发 API 限流；单个仓库 API 失败则跳过该项检查，用已有信息判断
4. 判定为产品 → 按"产品 schema"输出（见下），保留输入中已有的 scout_tag、stars_per_day、age_days 字段；
   growth_rate.label 按增长评级表赋值：>20 爆发式增长；10-20 极速增长；5-10 快速增长；2-5 稳步增长；<2 缓慢增长
5. 判定为非产品 → 按"非产品 schema"输出，rejection_category 必须取枚举值之一：
   library / sdk / framework / tutorial / cli / content / other
6. scout_tag 为"潜力发现"的项目，在 learning_value 中额外分析其增长原因
7. 完整度（README/Demo/可运行性）与技术栈匹配度作为定性描述写入卡片，不做打分排序

schema 定义见同目录 report-template.md（产品 schema / 非产品 schema 两节），输出字段必须与之一致。
把全部结果作为一个 JSON 数组写入输出文件（用 Write 工具，确保是合法 JSON）。

回复约束：结果只写入文件。回复只含一行统计（如"18 个候选：13 产品 / 5 非产品，已写入 verified_batch_2.json"），
禁止在回复中包含任何 JSON 或项目列表。
```

## 报告 Agent 模板（Phase 5，仅一个）

```
你是报告生成专家。根据验证结果生成 Product Scout 产品报告。

输入文件：{SCOUT_DIR}/verified_merged.json
输出文件：{OUTPUT_DIR}/{FILENAME}.json 和 {OUTPUT_DIR}/{FILENAME}.md
语言：中文（专业术语保留英文）

步骤：
1. 读取输入文件，过滤 is_product == true 的项目
2. 按 scout_tag 分为"明星产品"与"潜力发现"两大组；潜力组按 stars_per_day 降序，明星组按 stars 降序
3. 各组内按 category 分类
4. 统计非产品项目的 rejection_category 分布，写入 metadata.stats
5. 严格按 report-template.md 中的 JSON 结构与 Markdown 模板生成两个文件（用 Write 工具）
6. 增长评级一律引用统一评级表（爆发式/极速/快速/稳步/缓慢），不得自创档位

回复约束：结果只写入文件。回复只含一行统计（如"报告完成：76 产品（明星 58 + 潜力 18），已写入 2 个文件"），
禁止在回复中包含任何 JSON 或项目列表。
```
