# v0.1.5

构建来源：codex/offline-relationship-parity分支297a5a3。镜像仓库main为默认更新入口，版本由0.1.4递增为0.1.5。

新增Hive和Inceptor离线数据源与DDL处理，优化模型思考参数的协议自动适配及配置展示，覆盖主查询和离线关联分析。新增产品支持指离线结构导入与SQL工作流，不是在线数据库驱动支持。

旧用户在原Semra_Deploy目录继续运行update.ps1或update.sh即可。不切分支、不新建目录、不改变原项目名或.env，保留原本地数据源、模型配置与Key、业务域、历史记录和上传资料。自定义过COMPOSE_PROJECT_NAME的用户继续沿用原值。更新前备份，正在运行的任务先结束。此次迁移与0.1.4相同。

镜像交付仓库保持公开，优先匿名下载，无需登录GitHub。提供Linux AMD64、ARM64；Windows/macOS使用Linux容器后端。后端均为原生编译，前端无source map；编译不是无法逆向的保证。运行包不包含业务数据或真实密钥。
