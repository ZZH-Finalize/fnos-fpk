---
name: fnos-app-development
description:
  飞牛 fnOS 应用开放平台开发技能。用于创建、打包、签名、测试、上架
  fnOS 应用（Native / Docker），以及调用应用中心 Open API（JS SDK /
  后端 API）、申请文件授权、注册统一网关、配置 Manifest 与生命周期脚本。
  当用户问题涉及飞牛 fnOS、fnpack、appcenter-cli、Manifest、
  应用包结构、Open API 授权、网关路由、用户向导时激活本技能。
---

# 何时使用本技能
当用户请求满足以下任一条件时激活：

1. 创建一个飞牛 fnOS 应用（Native 或 Docker）
2. 编写或修改 manifest、生命周期脚本（install/upgrade/uninstall/start/stop）
3. 配置应用权限、资源、入口、统一网关、用户向导、依赖、中间件、运行时、图标
4. 使用 fnpack 打包/签名，使用 appcenter-cli 安装测试
5. 调用应用中心 Open API（JS SDK / 后端 API）
6. 申请应用共享授权 / 用户个人授权、检查文件权限、路径转换
7. 使用页面路由 / 页面交互 API
8. 排查开发、权限、上架审核中的问题
9. 不要用于：fnOS 系统本身的使用问题（非开发者场景）。

# 核心工作流（新应用从 0 到上架）
按顺序执行，每一步先读取对应文档再动手, 基础 URL：https://developer.fnnas.com，下表路径均拼接此前缀。

| # |	阶段 | 必读文档 |
| - | - | - |
| 1 | 准备测试设备、开发机、访问权限、工具 | /docs/quick-started/prerequisites/index.md |
| 2 | 创建最小应用包 | /docs/quick-started/create-application/index.md |
| 3 |	选择应用类型（Native / Docker）参照案例 | /docs/examples/native/index.md <br/> /docs/examples/docker/index.md |
| 4 |	编写 Manifest、生命周期、权限、入口、资源 | 见 §4 概念地图|
| 5 |	用 fnpack 创建与打包 | /docs/cli/fnpack/index.md|
| 6 |	安装并验证(appcenter-cli) | /docs/cli/appcentercli/index.md <br/> /docs/quick-started/test-application/index.md |
| 7 |	申请开发者证书并签名 | /docs/quick-started/app-signing/index.md|
| 8 |	开发者中心上传、提交审核、发布上线 | /docs/quick-started/publish-application/index.md |


# 文档路由表（任务 → 必读页）
## 应用包与运行
| 任务关键词 | 文档路径 |
| - | - |
| 应用目录结构、生命周期 | /docs/core-concepts/framework/index.md |
| Manifest 字段、兼容范围、运行方式 | /docs/core-concepts/manifest/index.md |
| 运行时环境变量 | /docs/core-concepts/environment-variables/index.md |
| 运行用户与权限模型 | /docs/core-concepts/privilege/index.md |
| 应用资源、系统集成 | /docs/core-concepts/resource/index.md |
| 应用入口（用户如何打开） | /docs/core-concepts/app-entry/index.md |
| 统一网关、路由注册、网关鉴权 | /docs/core-concepts/gateway-registration/index.md |
| 安装/升级/卸载/配置表单（向导） | /docs/core-concepts/wizard/index.md |
| 应用依赖声明 | /docs/core-concepts/dependency/index.md |
| 中间件服务 | /docs/core-concepts/middleware/index.md |
| 打包运行时环境 | /docs/core-concepts/runtime/index.md |
| 应用图标 | /docs/core-concepts/icon/index.md |

## 工具链
| 任务 | 文档 |
| - | - |
| 创建/打包 | /docs/cli/fnpack/index.md |
| 安装/测试管理 |	/docs/cli/appcentercli/index.md |

## Open API（应用中心开放能力）
| 任务 | 文档 |
| - | - |
| 能力范围与文档组织 | /api/overview/index.md |
| JS SDK / 后端 API 通用调用规则 | /api/calling/index.md |
| 读取宿主语言、主题、系统版本、格式 | /api/platform-config/index.md |
| 文件授权总览 | /api/authorization/overview/index.md |
| 应用共享授权路径（面向管理员） | /api/authorization/shared-access/index.md |
| 用户个人授权路径（面向当前用户） | /api/authorization/user-access/index.md |
| 文件权限检查（读/写/删） | /api/authorization/file-acl/index.md |
| 路径转换（内部 → 语义化展示） | /api/authorization/path-convert/index.md |
| 页面路由（打开文件/详情/管理器/设置/外链） | /api/page/routing/index.md |
| 页面交互（前后端桥接） | /api/page/ui/index.md |
| 错误码与处理建议 | /api/error-codes/index.md |

## 问题排查
| 场景 | 文档 |
| - | - |
| 开发、权限、上架审核常见问题 | /docs/faq/index.md |
| 文档与 API 主要变更 | /docs/update-log/index.md |
| AI 辅助开发接入说明 | /docs/ai-guide/index.md |

# 关键概念速查

- **应用包** = 目录 + Manifest + 生命周期脚本 + 资源/入口/权限等声明，由 fnpack 生成包体。
- **Manifest**：定义元数据、兼容范围、运行方式（Native/Docker）、入口、权限、向导等，是应用的"契约"。
- **生命周期脚本**：install / upgrade / uninstall / start / stop 等，由应用框架按阶段调用。
- **权限模型**：区分运行用户（应用共享 vs 当前用户），文件访问需显式授权。
- **统一网关**：应用通过网关注册路由，网关负责鉴权与转发；前端无需自建暴露端口。
- **用户向导**：声明安装/升级/卸载/配置的交互表单，降低用户操作成本。
- **Open API 两种调用形态**：前端 JS SDK + 后端 API；通用规则先读 /api/calling/index.md。
- **授权两类路径**：shared-access（管理员授权共享目录）与 user-access（当前用户授权目录/文件）。

# 常见任务配方

## 创建最小 Native 应用
1. 读 quick-started/prerequisites → 准备环境
2. 读 quick-started/create-application → 生成骨架
3. 读 examples/native → 参考可运行示例
4. 读 core-concepts/manifest 与 framework → 补全 Manifest 与生命周期
5. fnpack 打包 → appcenter-cli 安装测试

## 创建 Docker 应用
1. 读 examples/docker
2. 在 Manifest 中声明 Docker 运行方式（读 core-concepts/manifest）
3. 声明资源/入口/网关（按需读 resource / app-entry / gateway-registration）
4. 打包 → 测试 → 签名 → 上架

## 接入统一网关
1. 读 core-concepts/gateway-registration → 注册路由与鉴权约定
2. 在 Manifest 声明入口指向网关路由
3. 前端通过 JS SDK 调用（参考 api/calling）

## 访问用户/共享文件
1. 先读 api/authorization/overview
2. 按场景选 shared-access（管理员）或 user-access（当前用户）发起授权
3. 用 file-acl 校验权限；用 path-convert 转语义化路径展示
4. 错误处理对照 api/error-codes

## 前端打开宿主页面能力
1. 读 api/page/routing → 打开文件、文件详情、文件管理器、应用设置页、外部 URL
2. 读 api/page/ui → 前后端交互（如消息、事件、数据传递）

## 申请签名并上架
1. 读 quick-started/app-signing → 申请开发者证书、fnpack 签名
2. 读 quick-started/publish-application → 开发者中心上传、提交审核、发布
3. 审核问题查 faq

# Agent 行为约定

- **先定位再回答**：涉及具体实现前，先按文档路由表读取对应文档页，再给出方案；不要凭记忆臆造 Manifest 字段或 API 签名。
- **给出可执行步骤**：输出应包含文件路径、命令（fnpack、appcenter-cli）、配置片段。
- **版本敏感**：涉及 API 或文档变更时，提醒查阅 /docs/update-log/index.md。
- **完整上下文兜底**：当路由表无法覆盖时，读取 /llms-full.txt 获取全量文档。
- **链接规范**：所有文档链接使用 https://developer.fnnas.com 前缀。
- **错误处理**：涉及 Open API 失败场景，主动引用 /api/error-codes/index.md 的处理建议。
- **不要混淆两类授权**：面向管理员用 shared-access，面向当前用户用 user-access。

# 参考入口

- 全量文档：https://developer.fnnas.com/llms-full.txt
- 开发者欢迎页：/docs/guide/index.md
- AI 辅助开发：/docs/ai-guide/index.md
