# 离线建模分支预览版

源码分支：codex/offline-relationship-parity；提交49e83cb。此为独立预览发布，不替换main正式版，也不合并源码分支。

新增DDL和文档导入的离线数据源，支持DOCX/XLSX/TXT/SQL资料动态编目、分块提取与断点记录；离线关联分析采用关键词召回、分组研究和关系审核，保留人工调整。离线业务域支持SQL生成工作流；离线仅表示无需连接业务数据库，语义分析仍需配置可用模型。

包含近期main的数据源、本体及查询配置界面更新。新增017查询会话删除字段迁移，本体服务也有结构初始化更新；更新前备份.env及数据卷，不保证旧二进制可直接回退新写入的数据。

API/Agent、Executor及新增离线后端均以Cython原生扩展交付，本体服务为Go二进制，Web无source map。提示词等运行时字符串仍可能提取，编译不等于加密或无法逆向。镜像不包含业务数据、模型密钥和真实连接配置。

## 部署预览版

```sh
git clone --branch codex/offline-preview https://github.com/EatingsoilLang/Semra_Deploy.git Semra_Offline
cd Semra_Offline
```

Windows运行 `powershell -ExecutionPolicy Bypass -File .\install.ps1`；macOS/Linux运行 `sh ./install.sh`。建议独立部署，避免覆盖正式版。预览版默认端口5183，使用独立项目名与数据卷，和正式版隔离；已有端口冲突时修改本目录.env的SEMRA_WEB_PORT。使用页面添加离线数据源，配置自己的模型和资料。

本分支的update脚本只跟踪本分支；正式版main的update脚本保持不变。

## 验证结果

源码892项通过、6项跳过；两种架构的编译API相关测试各50项、编译离线后端各29项通过，完整空环境启动通过。未做生产模型准确率验证或Windows桌面实机验收。详见VERIFICATION.md。

## 私有仓库访问

仓库目前为私有。安装GitHub CLI并执行`gh auth login`，使用拥有本仓库读取权限的账号；克隆及下载均需要授权。预览安装脚本优先使用已登录的gh下载并继续校验SHA-256；不会将GitHub凭据写入部署仓库。
