# 数据 Schema 与报告模板

## 产品 schema（验证 Agent 输出，is_product = true）

```json
{
  "fullName": "owner/repo",
  "url": "https://github.com/owner/repo",
  "stars": 1234,
  "created_at": "2026-01-15",
  "age_days": 171,
  "stars_per_day": 7.2,
  "description_zh": "一句话中文介绍",
  "tech_stack": ["Next.js", "TypeScript", "Tailwind CSS", "Supabase"],
  "demo": { "type": "live_url | screenshot | gif | video | readme_only", "url": "https://..." },
  "learning_value": ["全栈 Next.js App Router 架构", "Supabase Auth + RLS"],
  "completeness_notes": "定性描述：README 完整、有在线 Demo、可一键部署（不参与排序）",
  "stack_match_notes": "定性描述：与用户偏好栈的匹配情况（不参与排序）",
  "complexity": { "level": "low | medium | high", "reason": "纯前端 + BaaS，无需自建后端" },
  "category": "个人效率工具",
  "scout_tag": "明星产品 | 潜力发现",
  "growth_rate": { "label": "爆发式增长 | 极速增长 | 快速增长 | 稳步增长 | 缓慢增长", "stars_per_day": 7.2 },
  "source": "github | product_hunt",
  "is_product": true,
  "rejection_category": null,
  "rejection_reason": null
}
```

## 非产品 schema（is_product = false）

```json
{
  "fullName": "owner/repo",
  "url": "https://github.com/owner/repo",
  "is_product": false,
  "rejection_category": "library",
  "rejection_reason": "这是一个 React 组件库，不是独立产品"
}
```

`rejection_category` 枚举（必填，只能取以下值）：

| 值 | 含义 |
|----|------|
| `library` | 组件库 / 工具库 |
| `sdk` | SDK / API 客户端 / wrapper |
| `framework` | 框架 / 脚手架 |
| `tutorial` | 教程 / 课程 / 文档 |
| `cli` | 纯 CLI 工具（无产品形态） |
| `content` | 内容仓库（awesome 列表、论文、笔记等） |
| `other` | 其他非产品 |

## 输出 JSON 文件结构（`{FILENAME}.json`）

```json
{
  "metadata": {
    "generated_at": "2026-07-05T12:00:00Z",
    "search_params": { "channels": ["github"], "star_range": "500..5000", "rising_range": "50..500",
                        "created_after": "2026-01-05", "scale": "standard", "product_types": ["AI 应用"] },
    "stats": {
      "total_collected": 1158,
      "after_filter": 394,
      "verified_products": 176,
      "star_products": 140,
      "rising_stars": 36,
      "rejection_breakdown": { "library": 8, "sdk": 3, "framework": 2, "tutorial": 1, "cli": 2, "content": 3, "other": 1 },
      "channels": { "github": 170, "product_hunt": 6 }
    }
  },
  "star_products": [ "…产品 schema 对象，按 stars 降序…" ],
  "rising_stars": [ "…产品 schema 对象，按 stars_per_day 降序…" ]
}
```

## Markdown 报告模板（`{FILENAME}.md`）

````markdown
# {搜索主题} — Product Scout 报告

> 生成时间：{时间} | 渠道：{渠道} | 收录：{N}（明星 {S} + 潜力 {R}）

## 概览

| 维度 | 数据 |
|------|------|
| 总收录 | {N}（明星 {S} + 潜力 {R}） |
| 分类数 | {M} |
| 复现难度 | 低 {x} / 中 {y} / 高 {z} |
| 排除项分布 | library {a} / sdk {b} / … |

## 潜力发现 TOP 10（按 stars/天）

> Star 不高但增长极快的"未来之星"

| 排名 | 项目 | Stars | 创建天数 | Stars/天 | 增长评级 | 类型 |
|------|------|-------|---------|---------|---------|------|
| 1 | [{fullName}]({url}) | {stars} | {age_days} | {stars_per_day} | {label} | {category} |

## 明星产品（按类别）

### {类别名}（{数量} 个）

#### {fullName}
- **GitHub**: [{fullName}]({url})
- **Star**: {stars} | 创建于 {created_at} | {growth_label}（{stars_per_day} stars/天）
- **简介**: {description_zh}
- **技术栈**: {tech_stack}
- **Demo**: {demo.type} {demo.url}
- **学习价值**: {learning_value 逐条}
- **完整度**: {completeness_notes}
- **复现难度**: {complexity.level} — {complexity.reason}

## 潜力发现（按类别）

（同上卡片格式，学习价值中含增长原因分析）
````
