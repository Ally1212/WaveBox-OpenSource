# Claude Code Skills & Agents 配置指南

> 全局配置位置：`~/.claude/`

---

## 目录结构

```
~/.claude/
├── CLAUDE.md              # 全局开发规范（自动生效）
├── skills/                # Skills（通过 /命令 调用）
├── agents/                # Agents（自动/手动调用）
├── plugins/               # 插件
└── settings.json          # 配置文件
```

---

## Skills 列表（31个）

Skills 是可通过 `/skill-name` 手动调用的专业技能模块。

### 开发类

| Skill | 命令 | 用途 |
|-------|------|------|
| **swiftui-expert** | `/swiftui-expert` | SwiftUI 开发专家，iOS 17+ 特性、状态管理、导航、动画 |
| **ios-simulator** | `/ios-simulator` | iOS 模拟器交互，simctl 命令、截图录屏、UI 自动化 |
| **xcode-build** | `/xcode-build` | Xcode 构建系统，xcodebuild、代码签名、CI/CD |
| **flutter-expert** | `/flutter-expert` | Flutter/Dart 开发，Widget、状态管理、性能优化 |
| **react-expert** | `/react-expert` | React 开发，组件、Hooks、状态管理 |
| **typescript-expert** | `/typescript-expert` | TypeScript 开发，类型系统、高级类型 |
| **python-expert** | `/python-expert` | Python 开发，类型提示、异步编程 |
| **frontend-design** | `/frontend-design` | 前端设计，UI/UX、CSS、组件架构 |

### 架构与设计

| Skill | 命令 | 用途 |
|-------|------|------|
| **api-design** | `/api-design` | API 设计，RESTful、GraphQL |
| **database-design** | `/database-design` | 数据库设计，Schema、查询优化 |
| **mcp-builder** | `/mcp-builder` | MCP Server 构建 |
| **code-quality** | `/code-quality` | 代码质量检查 |
| **git-workflow** | `/git-workflow` | Git 工作流，分支策略、提交规范 |

### 测试与调试

| Skill | 命令 | 用途 |
|-------|------|------|
| **test-driven-development** | `/test-driven-development` | TDD 开发，RED-GREEN-REFACTOR |
| **webapp-testing** | `/webapp-testing` | Web 应用测试，Playwright |
| **debugging-expert** | `/debugging-expert` | 调试专家，问题定位 |
| **security-audit** | `/security-audit` | 安全审计，漏洞检测 |

### DevOps

| Skill | 命令 | 用途 |
|-------|------|------|
| **ci-cd-workflow** | `/ci-cd-workflow` | CI/CD 流水线，GitHub Actions、GitLab CI |
| **docker-expert** | `/docker-expert` | Docker 容器化 |

### 产品与文档

| Skill | 命令 | 用途 |
|-------|------|------|
| **prd-writer** | `/prd-writer` | PRD 产品需求文档撰写 |
| **product-strategist** | `/product-strategist` | 产品策略设计 |
| **requirements-analyzer** | `/requirements-analyzer` | 需求分析与整理 |
| **tdd-architect** | `/tdd-architect` | 技术设计文档（TDD）架构 |
| **brainstorming** | `/brainstorming` | 头脑风暴，设计精化 |

### 其他工具

| Skill | 命令 | 用途 |
|-------|------|------|
| **brand-guidelines** | `/brand-guidelines` | 品牌设计规范 |
| **codex** | `/codex` | Codex CLI 集成 |
| **developer-growth-analysis** | `/developer-growth-analysis` | 开发者成长分析 |
| **resume-tailoring** | `/resume-tailoring` | 简历定制 |
| **web-artifacts-builder** | `/web-artifacts-builder` | Web Artifacts 构建 |

---

## Agents 列表（14个）

Agents 是自动化专家代理，会根据任务自动被调用，也可手动请求。

### iOS/Swift 开发

| Agent | 用途 |
|-------|------|
| **ios-swift-developer** | iOS/Swift/SwiftUI 开发专家，MVVM、TCA 架构 |
| **swiftui-ui-reviewer** | SwiftUI UI/UX 审查，可访问性、性能、HIG 合规 |

### 代码质量

| Agent | 用途 |
|-------|------|
| **code-reviewer** | 代码审查，最佳实践、模式、潜在问题 |
| **architecture-analyst** | 架构分析，代码结构、依赖、设计模式 |
| **refactor-expert** | 重构专家，代码结构优化、复杂度降低 |
| **performance-optimizer** | 性能优化，瓶颈识别、内存问题 |
| **security-auditor** | 安全审计，漏洞识别、合规检查 |

### 测试与调试

| Agent | 用途 |
|-------|------|
| **bug-hunter** | Bug 猎手，错误诊断、根因分析 |
| **test-generator** | 测试生成，单元测试、集成测试 |

### 产品与设计

| Agent | 用途 |
|-------|------|
| **product-designer** | 产品设计，用户体验、商业模式 |
| **requirements-analyst** | 需求分析，需求提取、优先级排序 |
| **tdd-architect** | PRD 转技术设计文档 |
| **ui-ux-designer** | UI/UX 设计审查 |

### 文档

| Agent | 用途 |
|-------|------|
| **doc-generator** | 文档生成，API 文档、README |

---

## 使用方式

### 1. Skills - 斜杠命令调用

```bash
# 直接在对话中输入
/swiftui-expert 帮我实现一个下拉刷新列表

/ios-simulator 如何录制模拟器视频

/xcode-build 构建项目到 iPhone 15 Pro 模拟器
```

### 2. Agents - 自动/请求调用

```bash
# 描述任务，自动匹配 Agent
"审查这个 SwiftUI 代码的质量"  → swiftui-ui-reviewer

"分析项目架构"                 → architecture-analyst

"帮我找这个 crash 的原因"      → bug-hunter

"生成单元测试"                 → test-generator
```

### 3. CLAUDE.md - 自动生效

全局规范始终生效，无需手动调用：

```markdown
## Swift/SwiftUI 规范（自动遵循）
- 优先使用 `let` 而非 `var`
- 使用 `guard` 进行早期退出
- 避免强制解包 `!`
- 使用 `@Observable` (iOS 17+) 管理状态
- 使用 `os_log` 而非 `print()`
```

---

## 配置文件示例

### Skills 格式 (`~/.claude/skills/skill-name/SKILL.md`)

```markdown
---
name: skill-name
description: 技能描述，何时使用
---

# Skill 标题

技能内容...
```

### Agents 格式 (`~/.claude/agents/agent-name.md`)

```markdown
---
name: agent-name
description: Agent 描述
tools: Read, Glob, Grep, Bash, Edit
model: sonnet
---

# Agent 标题

Agent 指令...
```

---

## 参考资源

| 资源 | 链接 |
|------|------|
| Anthropic Skills 官方仓库 | https://github.com/anthropics/skills |
| Awesome Claude Skills | https://github.com/ComposioHQ/awesome-claude-skills |
| Superpowers Skills | https://github.com/obra/superpowers |
| Skills Marketplace | https://skillsmp.com/ |
| Claude Code 文档 | https://docs.anthropic.com/claude-code |

---

## 快速参考

```bash
# 查看所有 Skills
ls ~/.claude/skills/

# 查看所有 Agents
ls ~/.claude/agents/

# 查看全局规范
cat ~/.claude/CLAUDE.md
```

---

*最后更新：2026-01-04*
