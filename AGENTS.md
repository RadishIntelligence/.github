# RadishIntelligence/.github 协作约定

本仓库维护萝卜智能（Radish Intelligence）的 GitHub 组织主页、共享二进制资产规则（`asset-policy/v1/`）、共享源码/文档体量门禁（`size-policy/v1/`）与人机协作基线（`agent-policy/v1/`）。通用协作准则继承 [agent-policy/v1/README.md](agent-policy/v1/README.md)。

## 任务路由

| 任务 | 优先读取 |
| --- | --- |
| 仓库结构、品牌展示与维护口径 | [README.md](README.md) |
| GitHub 组织主页文案与产品矩阵 | [profile/README.md](profile/README.md) |
| 跨仓人机协作基线 v1 | [agent-policy/v1/README.md](agent-policy/v1/README.md) |
| 跨仓二进制资产门禁 v1 | [asset-policy/v1/README.md](asset-policy/v1/README.md) |
| 跨仓源码与文档体量门禁 v1 | [size-policy/v1/README.md](size-policy/v1/README.md) |

## 本仓库专属红线

- 保持“由个人发起和维护、尚未成立公司”的如实口径，两份 README 同步维护暂定名称与 V9 Logo 说明。
- 仅列出有仓库与公开依据的产品入口，不将规划域名或未上线服务写成已上线。
- 修改 `asset-policy/v1/check.sh` 或 `size-policy/v1/check.sh` 时须同步更新对应 `README.md` 中的 SHA-256 并通过 `bash asset-policy/v1/test.sh` / `bash size-policy/v1/test.sh`。
- 本仓默认单分支 `main`；未明确要求提交或推送时，只交付本地差异与验证结果。
- 保持 `CLAUDE.md` 为 `@AGENTS.md` 指针。

## 子代理调度

- 默认由主代理独立完成任务；仅当存在边界清晰、低耦合、可并行或适合独立验证的子问题时，才派发子代理。任务难度本身不是增派子代理的理由，难而耦合紧密的工作由主代理亲自推进。
- 每个子代理只承担一个明确的交付物，派发时说明目标、范围、输出格式和停止条件；需要写文件时，各子代理的写入范围不得重叠。
- 控制规模：简单任务不派；一般任务允许派 1～2 个；确有多个独立子问题时再并行派发 3～4 个，单轮任务最大并发不超过 5 个，如需更大并发可向用户申请增派；非用户明确要求不做多层嵌套。
- 子代理只回传结论、关键证据（文件路径与行号、命令或测试结果）、不确定性和未完成项；不回传原始日志、大段代码和探路过程。
- 主代理负责汇总、决策、写回和最终验收；子代理的结论须核对关键证据后方可采信。
