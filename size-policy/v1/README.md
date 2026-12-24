# Radish 系列源码与文档体量门禁（v1）

规则版本为 `1.0.0`。本目录维护家族通用的单文件源码与文档体量检查器和回归用例，设计范式与 [`asset-policy/v1`](../asset-policy/v1/README.md) 平行。各仓采用同一版本的 `.radish-size/check.sh`，由各自的 Git 钩子与 CI 调用。版本升级时，统一同步脚本并更新各仓 `policy.tsv` 的版本行。

## 设计目标：四维组合阀 + 存量棘轮

仅靠软警告难以遏制单体文件膨胀，而仅靠“行数上限”会诱发把多段文本或整块 JSX/代码压成超长单行的规避行为。本门禁同时约束四个客观维度（在 `LC_ALL=C` 下按 UTF-8 字节稳定计量，跨 macOS / Linux / Git Bash 一致）：

- **总行数（`lines`）**：控制结构切分粒度；
- **UTF-8 总字节数（`bytes`）**：直接对应阅读与上下文窗口负载；
- **最长单行字节数（`max_line_bytes`）**：阻断把段落或整段组件/调用压成超长单行；
- **非空行平均字节数（`avg_line_bytes`）**：在非空行数 `≥ 20` 时生效，防止将每行都填满到刚好低于单行上限。

为避免一次性爆破历史存量，检查器在增量模式（`--staged` / `--pre-push` / `--range`）采用**存量棘轮（Ratchet）机制**：

- **新增文件**：必须严格满足所属类别（或 `allow` 行）的全部硬上限。
- **已有存量超标文件**：与父提交对比，所有当前超标的维度均**只许缩小或持平，禁止净增长**；允许原地修缺陷或分批拆小，但一旦任一超标维度继续变大即阻断。
- **合并提交继承**：沿用任一父提交完全相同 Git 对象（blob OID）的路径由对应父历史负责，不重复误报。

## 默认分类与硬上限

| 类别 | 匹配范围 | `lines` | `bytes`（UTF-8） | `max_line_bytes` | `avg_line_bytes` |
| --- | --- | ---: | ---: | ---: | ---: |
| `agent_entry` | `AGENTS.md`、`CLAUDE.md` | 300 | 20,480（20 KiB） | 900 | 450 |
| `doc_entry` | 各类 `README.md`、`current.md`、`daily-start.md`、`Docs/index.md` 等入口文档 | 250 | 18,432（18 KiB） | 1,200 | 480 |
| `doc_active` | 其余活跃 `*.md`（架构、规范、设计、专题、任务卡、指南） | 650 | 49,152（48 KiB） | 1,800 | 520 |
| `doc_history` | `devlogs/`、`records/`、`archive/`、`deprecated/`、`changelog/`、`CHANGELOG.md` | 1,200 | 98,304（96 KiB） | 2,400 | 600 |
| `code_source` | 手写源码（`.rs`/`.ts`/`.tsx`/`.js`/`.cs`/`.go`/`.py`/`.dart`/`.gd`/`.css`/`.sh`/`.ps1` 等） | 1,200 | 57,344（56 KiB） | 360 | 160 |
| `code_test` | 测试目录与测试文件（`tests/`、`*Tests/`、`*.test.*`、`*.spec.*`、`*_test.*` 等） | 1,800 | 81,920（80 KiB） | 400 | 180 |

默认免检：二进制文件、lockfile（`package-lock.json` / `pnpm-lock.yaml` / `Cargo.lock` 等）、`*.min.*`、`*.generated.*`、`*.g.dart`、`*.designer.cs`、`migrations/`、`vendor/`、`third-party/`、`docs/reference/`、`LICENSE.md`、`THIRD_PARTY_NOTICES.md`、`.radish-assets/` 与 `.radish-size/`。

## 各仓配置

`.radish-size/policy.tsv` 使用制表符分隔字段。

| 行类型 | 字段 | 说明 |
| --- | --- | --- |
| `version` | `<version>` | 必须与检查器版本一致（当前 `1.0.0`） |
| `baseline` | `<commit-sha>` | 启用时的完整 Git 提交 ID |
| `budget` | `<class>` `<lines>` `<bytes>` `<max_line_bytes>` `<avg_line_bytes>` | 可选，按仓覆写某类别默认预算 |
| `exempt` | `<glob-pattern>` `<reason>` | 可选，豁免仓库专属的生成物或外部参考代码路径（如 `adapters/reference/*`） |
| `allow` | `<exact-path>` `<lines>` `<bytes>` `<max_line_bytes>` `<reason>` | 可选，单文件有界例外（随 PR 审阅，不靠源码内注释静默豁免） |

## 检查入口

- `bash .radish-size/check.sh --staged`：供 `pre-commit` 调用，检查暂存区变更。
- `bash .radish-size/check.sh --pre-push`：供 `pre-push` 调用，从标准输入读取 Git 引用记录。
- `bash .radish-size/check.sh --range <base> <head>`：供 CI 调用，检查范围内每个新增提交（包含中间新增后删除的超标文件）。
- `bash .radish-size/check.sh --audit [--no-policy]`：全仓只读摸底，用于启用前校准阈值和盘点存量超标文件。
- `bash size-policy/v1/test.sh`：在本目录运行回归测试套件。

检查器仅依赖 Bash、Git、`awk` 与 `xargs`，跨 macOS / Linux / Windows Git Bash 可直接运行，不额外要求 Node 或 Python。

## 校验摘要

`check.sh` 的 SHA-256 为 `dbd5509041cf6cc4d51517127b7c022c0b9b7be30d849e7839cf453c487b1c04`。升级时将仓库内脚本和 `policy.tsv` 的版本行一起更新，保留本仓基线、预算覆写、豁免路径与单文件例外；先核对 SHA-256，再运行回归用例。
