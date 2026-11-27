# v0.1.6

- 离线关联分析中，进入 Agent 的大组最多补资料两轮。结论失败时最多重试一次。
- 在线和离线关联分析的单任务模型调用默认预算提高到 20,000。
- 更新 API 与离线建模的 Linux AMD64、ARM64 原生编译镜像。原目录运行 `update.sh` 或 `update.ps1`，继续使用已有配置与数据卷。

构建来源：`codex/offline-relationship-parity` 分支 `ede6a93`。
