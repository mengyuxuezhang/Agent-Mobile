# Agent Mobile 开发与交付

Agent Mobile 是 [dsh-Go](https://github.com/ccch1mneyyy/dsh-Go) 的 Android 衍生客户端，原作者为 ccch1mneyyy。手机端及纳入发行包的二开代码按 AGPL-3.0 提供，第三方组件遵照原许可，见 [LICENSE](../LICENSE) 和 [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md)。

当前上游基线为 [dsh-Go v2.3.3](https://github.com/ccch1mneyyy/dsh-Go/releases/tag/v2.3.3)，完整提交记录在 [UPSTREAM_REV](../UPSTREAM_REV)。品牌 Android 版本由构建机单独指定。品牌账号、会员、模型网关和桌面协作在 `app/lib/managed/` 维护。应用更新只读取 `AGENT_UPDATE_FEED` 指定的 HTTPS 项目清单，无有效地址时禁用远程检查。

跟进时从最新 `origin/main` 建立独立开发分支。在本地参考区分别获取基线和目标稳定版的源码 ZIP，对两份归档都运行 `python tooling/import-android-upstream.py <archive.zip> <目标目录>`，再以旧版筛选结果为共同基线，将上游变化与当前产品代码做三方合并。上游原始历史与排除素材保留在参考区。此前从 v1.3.0 单独移植的功能已纳入完整基线。检查补丁清单和素材后更新 `UPSTREAM_REV`。

在 Linux 上从当前源码运行 `bash runtime/build-runtime.sh arm64-v8a`（x64 对应 `x86_64`），再用 `python tooling/check_runtime_bundle.py arm64` 检查输入。v2.3.3 的运行时为 r17，使用 DSH 0.3.0-rc.2 和 Node 24.22.3。旧版 r15 缓存只供旧版本构建。发布前用原签名覆盖安装验证品牌登录、已有会话、设备配对、本机引擎升级及项目更新入口。

界面现支持中、英、西、日、俄、韩六种语言。账号与桌面协作的二开文案保留中英文，其余四种语言暂用英文。编辑 `app/lib/l10n/parts/` 后运行 `python app/tool/l10n_merge.py --no-gen`，在 `app/` 运行 `flutter gen-l10n`，最后在仓库根目录运行 `python app/tool/guide_sync.py` 同步内置指南。

当前仓库包含 Android 代码、其运行时和共享依赖。导入时排除了上游网站、分发服务、其他平台工程与上游发布工作流。素材排除范围包括上游品牌源图及生成图、Deepy 和鲸娘宠物源文件及生成包、鲸尾活动图、求星弹窗贴纸、带原品牌或吉祥物的展示图和测试图。无品牌图片时使用中性图标。品牌构建可使用项目方提供的 PNG 图标。素材条款见 [ASSETS.md](../ASSETS.md)。

开发 APK 使用上游匹配版本的 Flutter、JDK 17、Android SDK/NDK 与对应 ABI 的运行时。品牌构建使用下列参数：

| 参数 | 配置方式 |
| --- | --- |
| 产品名称 | `AGENT_APP_NAME` Dart define 与 `agentAppName` Gradle 属性 |
| Android 包名 | `agentApplicationId` Gradle 属性 |
| 后台业务项目 | `AGENT_PROJECT_ID` Dart define，使用对应桌面端的项目标识 |
| API 入口 | `AGENT_API_BASE_URL` Dart define，使用 HTTPS 的 YushuHub API 根地址，例如 `https://example.invalid/api/` |
| 更新地址 | `AGENT_UPDATE_FEED` Dart define，未配置时禁用远程版本源 |

配置品牌项目和 API 后，可在首次设置或「设置」顶部的品牌账号入口登录或注册。登录使用图形验证码，注册沿用桌面端项目的自助注册开关与邮箱验证码。登录或注册成功后，客户端读取同一会员、积分余额、最近积分流水和授权模型。本机引擎就绪后自动接入模型，用户可直接在聊天或「设置 → 模型」选择官方模型。

「购买会员」读取后台已有的套餐、价格和会员信息。配置了支付宝电脑网站支付的项目会提示用户在电脑端使用同一账号付款，回到手机刷新权益。后台维护的品牌和套餐文案共用一份。手机内付款需要另行接入支付宝手机网站支付的下单、通知和回跳流程。

模型适配位于 `app/lib/managed/`，沿用上游自定义 provider 接口。应用进程将获授权的模型请求转发至同一个 YushuHub 项目的模型网关。DSH 持有本次启动的临时本地连接密钥。安卓版将品牌登录凭据保存在独立的 Android Keystore 加密存储中，重开应用后先校验凭据再恢复登录。旧版升级后需要登录一次才能建立加密记录。后台仍按签发起 30 天和原撤销规则判定有效性，退出登录会删除本地凭据。模型用量和账务以 YushuHub 记录为准，应用不会本地预扣或自动重发。退出账号立即关闭转发并尝试清理本机 provider。

开发分支的托管模型支持可选会话标记，默认关闭。普通 OEM 构建无需新增参数、服务或域名。仅当本次模型列表请求成功且响应头 `X-Agent-Model-Session` 的值严格等于 `am1/<当前项目 ID>` 时，应用才开启本地会话标记。r17 传入的会话键由本地网关消费，网关只在发往原项目聊天接口的请求头中加入派生的 `X-Agent-Session-Id`。无标记、标记无效或再次获取列表时未声明支持均可正常聊天。是否中转由各站点决定，标记不作为认证凭据。验证时分别覆盖未开启、其他项目、当前项目和撤销声明四种情况。

运行 `dart run tool/managed/verify_model_gateway.dart`（工作目录 `app/`）可验证环回 HTTP 转发、授权模型拦截、流式用量和积分不足响应。Android 模拟器使用 x64 flavor 和同源 x86_64 DSH 运行时。首次后台联调先核对会员、余额和模型，发送一条短消息后刷新积分流水，对照桌面端同账号记录。Android 13 x64 模拟器已验证同项目账号登录、授权模型回复和后台扣费。单条对话有可能触发多笔模型调用，用积分流水汇总核对余额。

羽枢构建机从任务读取品牌数据，生成临时配置并调用 `python tooling/build-managed-android.py <配置文件> --abi arm64 --release`。该命令复用项目 ID、应用名、品牌强调色和 HTTPS API 基址，并从项目 ID 派生独立的 Android 包名与正式更新地址。正式包需要对应 ABI 的运行时和有效的 Android 签名配置，构建机通过 `AGENT_ANDROID_SIGNING_PROPERTIES` 指定受保护的签名配置文件。模拟器可用 `--abi x64` 生成调试包。`--icon <项目图标.png>` 将同一张图用于 Android 启动图标和应用品牌标记，`--version <版本>` 设置手机端版本，默认 `0.1.0`。构建时暂存图标，结束后清理。同一构建目录一次只构建一个品牌。

后台「构建发布」中可下载 Android 测试包并单独推送安卓版。正式推送更新桌面侧栏「手机端」的下载二维码和新版 Android 客户端的更新源。管理者可直接从后台操作。

梦羽 Agent 的正式 Android 版本由构建机指定，与上游 Flutter 工程的默认版本分开维护。发布时锁定版本标签对应的完整源码提交及构建机上的 Android 版本。管理员在「构建发布」检查 arm64 APK、对应源码和更新元数据，验收原签名覆盖升级和品牌登录后，再按项目推送安卓版。

### 梦羽 Agent Android 0.1.14

跟进 dsh-Go 2.3.3，升级手机本地运行时至 r17，更新会话、工具调用和手机操作体验。保留品牌账号、会员、模型、桌面协作和独立更新入口。支持由站点按项目开启长文本和图片传输加速，未开启的品牌沿用原有线路。

标签 `v0.1.14` 对应 `7663e4cca231a37e8f01a296a5a1a28cfd43b008`。官方 Android 源码清单、构建节点对应版本和完整提交核对通过。品牌安装包由负责人独立构建、测试和推送。

公开清单 SHA-256 为 `df093a0ad74da3db5bc07e677ce2667909b877d5edb6203750d0d90474ffd9e0`。 [官方 Android 源码清单](https://updates.okpa.cn/agent/android-source/latest.json)

### 梦羽 Agent Android 0.1.13

仅更新 Android 发布版本号，应用功能保持不变。

标签 `v0.1.13` 对应 `16bde026b62082d347c7b91c64d2de8009d4059d`。官方 Android 源码清单、构建节点对应版本和完整提交核对通过。品牌安装包由负责人独立构建、测试和推送。

公开清单 SHA-256 为 `61e44e628bd4ea05bd3fb997d22d3bcff7405baabfa563cdf936d2200bb87ea0`。 [官方 Android 源码清单](https://updates.okpa.cn/agent/android-source/latest.json)

### 梦羽 Agent Android 0.1.12

为 OKPA 管理服务迁移准备 Android 品牌包，重新构建后使用新站点的登录与更新地址。

标签 `v0.1.12` 对应 `3f4525de4bc8b85f23aad94b4cc22739b7e171a3`。官方 Android 源码清单、构建节点对应版本和完整提交核对通过。品牌安装包由负责人独立构建、测试和推送。

公开清单 SHA-256 为 `5f556ac91fe4f57d03232648af78c6e24742dbfc193a8db4f9d0c70d841dd3bc`。 [官方 Android 源码清单](https://updates.okpa.cn/agent/android-source/latest.json)

### 梦羽 Agent Android 0.1.11

支持品牌安卓包的项目托管签名，保留项目账号与更新地址，支持包含下划线的项目。

标签 `v0.1.11` 对应 `01e86f78a24937335bc4d7471b7971ac51301409`。官方 Android 源码清单、构建节点对应版本和完整提交核对通过。品牌安装包由负责人独立构建、测试和推送。

公开清单 SHA-256 为 `67de26b470873abcadd6d37e0f4a3c11db79405ee6ca08b41ac0a8fd36f11856`。 [官方 Android 源码清单](https://updates.okpa.cn/agent/android-source/latest.json)

### 梦羽 Agent Android 0.1.10

改进远程连接电脑的聊天体验。首次发送会自动新建桌面会话并发出消息，新会话默认全权限并跟随电脑当前默认模型。技能改为折叠摘要，可按名称或 ID 搜索并多选。

标签 `v0.1.10` 对应 `025e44f9eca1aa8548b65c99366db231ce654ecd`。官方 Android 源码清单、构建节点对应版本和完整提交核对通过。品牌安装包由负责人独立构建、测试和推送。

公开清单 SHA-256 为 `50fea70bbfde3ba75d0d24b7d1421b4356b5a7d89ae4d78bbfef1570bba9893b`。 [官方 Android 源码清单](https://updates.okpa.cn/agent/android-source/latest.json)

### 梦羽 Agent Android 0.1.9

验证自动化发版流程，更新安卓端源码版本。

标签 `v0.1.9` 对应 `8137d8b6e25b19b0128cc494051d8a558cacc1de`。官方 Android 源码清单、构建节点对应版本和完整提交核对通过。品牌安装包由负责人独立构建、测试和推送。

公开清单 SHA-256 为 `a914c94e0970bf4da1c6ed95df56834a92216d67bd515b81f13329c27bb26b75`。 [官方 Android 源码清单](https://updates.okpa.cn/agent/android-source/latest.json)

### 梦羽 Agent Android 0.1.8

远程连接可按设备名称保存多台电脑，显示在线状态，并在重开应用后恢复和重连上次使用的电脑。可在手机上回答桌面端 Ask、查看和处理计划审批。持久配对需要新版桌面端和中继。

源码标签 `v0.1.8` 对应提交 `24ae8608d0a20e8314de183196b4e438f2745176`，官方清单和本机构建节点已同步并核对完整提交。模拟器通过了双电脑配对、自动重连和计划审批回传。Ask 回传通过自动化测试。[官方 Android 源码清单](https://updates.okpa.cn/agent/android-source/latest.json)

### 梦羽 Agent Android 0.1.7

品牌登录凭据通过 Android Keystore 加密保存。重开应用、手机重启或覆盖升级后自动校验并恢复登录。后台沿用 30 天有效期和撤销规则。从旧版首次升级后需要登录一次。

### 梦羽 Agent Android 0.1.6

改善本机新建会话、长会话列表、DNS 回退和引擎升级恢复。聊天支持长按选字与引用，保留每轮历史图片，优化模型长名称展示和长图分享。

### 梦羽 Agent Android 0.1.5

安卓 App 的模型消费记录带上客户端来源，并按后台模型配置识别图片输入、思考和工具调用能力。

对应源码为标签 `v0.1.5`，提交 `19e5173f38f8fa19664e231038ba180d63856fd5`。官方 Android 源码清单已发布，双平台构建机已同步。梦羽 Agent 品牌 arm64 包已构建并校验 v1、v2、v3 签名，包名和证书与 0.1.4 签名包一致，构建号为 `11201309`。

### 梦羽 Agent Android 0.1.4

配对后在聊天侧栏切换本机和桌面端，共用同一个聊天界面。支持查看桌面历史、选择工作区、续聊、流式回复和工具审批。优化远程会话刷新节奏，减少中继繁忙时的断线误报。

对外提供 APK 时，在同一下载页提供该版本的对应源码与构建说明，保留版权、许可和变更声明。品牌版关于页显示「基于 DSH-Go 构建」，「开源许可」内可查阅版权及 AGPL-3.0 全文。签名凭据、供应商密钥和用户会话保存在各自的运行环境。
