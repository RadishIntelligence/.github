# RadishIntelligence/.github 协作约定

本仓库维护萝卜智能（Radish Intelligence）的 GitHub 组织主页、共享二进制资产规则（`asset-policy/v1/`）与人机协作基线（`agent-policy/v1/`）。通用协作准则继承 [agent-policy/v1/README.md](agent-policy/v1/README.md)。

## 任务路由

| 任务 | 优先读取 |
| --- | --- |
| 仓库结构、品牌展示与维护口径 | [README.md](README.md) |
| GitHub 组织主页文案与产品矩阵 | [profile/README.md](profile/README.md) |
| 跨仓人机协作基线 v1 | [agent-policy/v1/README.md](agent-policy/v1/README.md) |
| 跨仓二进制资产门禁 v1 | [asset-policy/v1/README.md](asset-policy/v1/README.md) |

## 本仓库专属红线

- 保持“由个人发起和维护、尚未成立公司”的如实口径，两份 README 同步维护暂定名称与 V9 Logo 说明。
- 仅列出有仓库与公开依据的产品入口，不将规划域名或未上线服务写成已上线。
- 修改 `asset-policy/v1/check.sh` 时须同步更新 `asset-policy/v1/README.md` 中的 SHA-256 并通过 `bash asset-policy/v1/test.sh`。
- 本仓默认单分支 `main`；未明确要求提交或推送时，只交付本地差异与验证结果。
- 保持 `CLAUDE.md` 为 `@AGENTS.md` 指针。
