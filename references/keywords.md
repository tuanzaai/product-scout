# 关键词库（唯一来源 — Single Source of Truth）

所有阶段（配置默认值、Phase 2 搜索、Phase 3 过滤）的关键词都以本文件为准。
**配置文件语义：`filter_rules.*_keywords` 默认追加（append）到本文件的默认列表；仅当配置中 `override: true` 时才完全替换。**

## 排除关键词

### A 类 — 全文匹配（仓库名 + 描述，词边界 `\b`）

误报率低的词，可安全匹配名称和描述：

```
awesome, curated, tutorial, course, guide, handbook, cheatsheet,
plugin, extension, addon,
framework, sdk, library, wrapper, api-client, bindings,
benchmark, linter, eslint, prettier,
dotfiles, starter, template, boilerplate, scaffold,
mcp, mcp-server, sub-agent, multi-agent,
compiler, parser, lexer, transpiler,
leetcode, interview,
paper, thesis, survey
```

### B 类 — 仅名称匹配（高误报词，禁止匹配描述）

这些词在描述里出现极其常见（如描述里写 "configure your prompts"、"mobile app library"），
只允许对仓库名（fullName 的 repo 部分）做词边界匹配：

```
config, configs, prompt, prompts, lib, libs,
skill, skills, dotfile,
cve, exploit, crack, bypass,
proxy, vpn, relay,
algorithm, algorithms, data-structure
```

### jq 过滤表达式（正确的优先级写法）

```jq
[.[] | select(
  (([.fullName, (.description // "")] | join(" ") | ascii_downcase
    | test("\\b(A类词1|A类词2|...)\\b")) | not)
  and
  ((.fullName | ascii_downcase | test("\\b(B类词1|B类词2|...)\\b")) | not)
)]
```

注意：
- `| not` 必须括在 `(...) | not` 里再参与 `and`，否则 jq 会把 `not and select(...)` 解析错
- jq 的 test() 用 Oniguruma 正则，`\b` 在 bash 单引号内的 jq 字符串中写作 `\\b`
- 连字符词（如 `mcp-server`）中 `-` 不是词字符，`\bmcp\b` 已能命中 `mcp-server`

## 包含关键词（正向信号，第二轮保留依据）

```
app, application, client, dashboard, editor, player, game,
alternative, clone, self-hosted, platform, studio, workspace,
播放器, 应用, 客户端
```

## 搜索关键词库（Phase 2 按产品类型选取子集）

| 类型 | 关键词 |
|------|--------|
| 通用产品 | app, tool, platform, dashboard, alternative, clone, self-hosted, web app |
| 个人效率 | productivity, manager, tracker, organizer, calendar, finance, note, todo, bookmark, clipboard |
| AI 应用 | ai app, ai assistant, ai agent, chatbot, copilot, ai writer, ai image, ai video, text-to, voice |
| SaaS | saas, analytics, cms, crm, erp, billing, subscription, landing page, admin panel |
| 游戏 | game, puzzle, rpg, simulator, sandbox, multiplayer, pixel, retro, arcade |
| 社交/娱乐 | social, chat, music, video, player, streaming, feed, community, forum, blog |
| 编辑器/创作 | editor, ide, markdown, wysiwyg, canvas, design, draw, diagram, whiteboard |
| 桌面/移动 | electron, tauri, desktop, mobile, ios, android, pwa, native |

Topic 搜索标签（`--topic=`）：`productivity, ai, saas, self-hosted, game, notes, dashboard, editor, chat, finance, music, video, desktop-app, mobile-app, pwa, opensource-alternative`
