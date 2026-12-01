# Semra_Deploy

**本体驱动的智能数据分析平台 · 标准容器镜像部署**

提供自然语言查询、智能关联发现与跨数据源分析，通过容器镜像交付，不绑定特定操作系统或容器品牌。这里提供部署清单、安装与更新入口。应用实现以编译镜像发布到本仓库 Releases，仓库不包含业务源码，也不在演示电脑上编译应用。运行界面沿用 Semora 品牌。

## 当前推荐版本

**独立部署推荐 [v0.1.7](https://github.com/EatingsoilLang/Semra_Deploy/releases/tag/v0.1.7)**，支持 Linux AMD64、ARM64 Docker 引擎。已有本仓库的 **v0.1.6 独立部署**可直接在原目录执行更新脚本，沿用原 `.env`、Compose 项目名及数据卷。更新命令见[日常启动、停止与更新](#日常启动停止与更新)。

**首次安装 CheersAI + WeKnora** 可使用原 [v0.1.7 联合离线包](https://github.com/EatingsoilLang/Semra_Deploy/releases/tag/v0.1.7-weknora-amd64)，适用 Linux AMD64 Docker 引擎。已安装联合包的用户按原交付渠道的联合部署升级说明操作。

## 镜像如何匹配电脑

镜像区分容器操作系统和CPU架构。本次发布Linux容器的AMD64、ARM64两套镜像；Windows/macOS由兼容容器工具提供Linux运行环境，不需要分别编译三个宿主机操作系统安装包。

安装器读取容器引擎报告的架构：Apple芯片Mac通常使用ARM64，Intel Mac及普通Intel/AMD Windows电脑通常使用AMD64；Linux服务器按实际CPU选择。Windows需要Linux容器后端，而不是Windows容器模式。具体容器工具本身仍有宿主系统版本要求。

## 核心能力

| 能力 | 说明 |
|---|---|
| Ontology-grounded NL2SQL | 结合本体语义与结构化需求契约生成、校验和执行只读SQL |
| Schema Intelligence | 数据库结构采集、表间关联召回、语义分组及关系管理 |
| Federated Query | 支持跨数据源步骤编排、键绑定和结果合并 |
| Agentic Workflow | 按需补充资料、必要口径澄清、任务事件与有界修复 |

## 已验证的一键部署方式

准备 Docker Desktop（使用 Linux containers）或 Linux Docker Engine，以及 Docker Compose v2；建议至少为 Docker 分配 4 个 CPU、8GB 内存，预留 10GB 以上磁盘空间。模型推理与业务数据库均为外部连接，不包含在这个内存建议中。

```sh
git clone https://github.com/EatingsoilLang/Semra_Deploy.git
cd Semra_Deploy
```

**Windows PowerShell：**

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

**macOS / Linux：**

```sh
sh ./install.sh
```

安装器自动识别 Docker 的 AMD64 / ARM64 架构，下载对应 Release，核验 SHA-256，再加载成品镜像并启动。首次下载镜像需要网络；后续启动复用已下载镜像。

完成后打开 **http://127.0.0.1:5173**。端口冲突时，在 `.env` 修改 `SEMRA_WEB_PORT`，再运行安装器。

## 其他容器运行时

应用镜像与数据卷、网络、环境变量的配置相互独立。发布归档可由支持相应镜像格式的工具导入，例如 Podman 或 containerd/nerdctl；这些工具的镜像导入能力不代表当前整套部署清单已经逐一实测。

- [Podman load 官方说明](https://docs.podman.io/en/v5.6.2/markdown/podman-load.1.html)：可导入 Docker archive 或 OCI archive。
- [nerdctl 官方说明](https://github.com/containerd/nerdctl)：支持镜像归档导入及 Compose 工作流。

替换运行时时，需按 `compose.yaml` 保持服务DNS、持久化卷、环境变量、健康检查及迁移顺序；Web启动入口从容器的 `/etc/resolv.conf` 选择DNS，也可通过 `SEMRA_DNS_RESOLVER` 指定；仍需验证具体运行时的编排与权限行为，不能只把命令中的docker替换掉；Kubernetes等编排环境需转换相应部署清单。当前 `install.sh`、`install.ps1` 使用 Docker CLI / Compose，一键脚本不会自动切换其他运行时。Colima、OrbStack等如果提供兼容的Docker CLI环境，可按该环境实际能力使用，但尚未纳入本轮实测。

## 开始演示

1. 在设置页面配置并测试模型连接。
2. 添加你自己的只读数据源，完成结构扫描。
3. 显式点击更新关联关系，查看生效与待审核关系。
4. 创建业务域并绑定数据源；需要业务知识时，再配置外部 WeKnora 与知识库绑定。
5. 在查询工作台输入自然语言问题，查看结果、SQL 和执行记录。

默认不安装客户数据库、不附带客户数据或任何真实模型密钥。模型和数据库可位于本机或远程，演示电脑需要能访问它们。

## 日常启动、停止与更新

```sh
# 已安装后，直接启动；无须再次下载镜像
docker compose up -d web

# 停止，保留数据库与配置
docker compose stop

# 查看运行情况和日志
docker compose ps
docker compose logs --tail 100 api executor
```

更新到发布方提供的新版本：Windows 执行 `powershell -ExecutionPolicy Bypass -File .\update.ps1`；macOS / Linux 执行 `sh ./update.sh`。更新会拉取最新部署清单，下载并核验对应镜像；不会删除数据卷。更新前应备份 `.env` 及 Docker 数据卷，数据库迁移不保证可由旧版本自动回退。

### 累计升级规则

- 新版本包含此前的应用变更和所需迁移，从首页标明的起始版本可直接升级，跳过中间版本。
- 首页仅展示一个当前推荐版本，并标明可直升的起始版本和支持架构。历史版本在 Releases 中查找。更新前请核对现有部署类型及对应发布说明。
- 联合部署的 CheersAI 升级包继续使用原 WeKnora。WeKnora 有版本变更时，按联合部署发布说明核对兼容版本和操作步骤。

## 交付内容

| 内容 | 形式 |
|---|---|
| API / Agent / Executor 自有实现 | Cython 原生扩展，最终镜像不附带实现 `.py`、`.pyc` 或生成的 C 文件 |
| 本体服务 | Go 二进制 |
| Web | 关闭 source map 的构建产物 |
| PostgreSQL、元数据迁移 | 独立容器与必要的 schema 迁移资产 |
| 连接与研究状态 | 本地加密配置卷、元数据库和持久化检查点卷 |

公开仓库中的安装脚本、部署配置、许可证与初始化 SQL 是可读资产。编译提高实现提取与修改的门槛，不是加密；前端 JavaScript 和运行时字符串仍可检查。源码开发和成品构建由发布方维护；演示方通过网页配置和已发布镜像更新系统。

本地自动生成的 `.env` 包含随机平台凭据，不应上传或发送给其他人。数据库凭据在 Executor 中加密保存，卷与加密密钥须一起备份。默认只将网页端口绑定到本机，平台 PostgreSQL 与内部执行接口不对宿主机开放。

## 常见情况

- **浏览器能访问GitHub但命令行下载超时**：检查终端网络或代理配置。命令行工具可能不会自动使用桌面系统代理，需按实际网络设置 `HTTPS_PROXY`；本地就绪检查应通过 `NO_PROXY=localhost,127.0.0.1` 直连。
- **缺少发布文件或校验失败**：安装器会停止，不加载未校验镜像。检查所用仓库版本是否已有对应 Release，并确认能访问 GitHub Releases。
- **模型尚未配置**：页面可以正常启动，查询需要先配置可用模型。
- **查询不到业务表**：确认数据源只读账号、网络访问、扫描范围与业务域绑定。
- **数据库或模型服务在演示电脑上**：容器里的 `localhost` 指容器自身。Windows/macOS 的本机服务通常使用 `host.docker.internal`；Linux 使用容器可访问的宿主机地址，并确认服务监听及访问范围允许容器连接。
- **停止后数据是否保留**：`docker compose stop` 和常规更新保留卷。不要执行 `docker compose down -v`，该命令会删除数据。
- **换电脑部署**：除部署文件外，还需迁移 `.env`、元数据库、连接配置与检查点卷；只复制仓库不包含既有业务配置。

更新内容见 [CHANGELOG.md](CHANGELOG.md)，构建信息见 [BUILD_INFO.json](BUILD_INFO.json)。

发布版本见 [Releases](https://github.com/EatingsoilLang/Semra_Deploy/releases)，第三方说明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
