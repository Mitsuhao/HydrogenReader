# 氢阅读 · HydrogenR

**简体中文**

<p align="center">
  <img src="https://img.shields.io/badge/HarmonyOS-API%2026-0D8BFF?logo=harmonyos&logoColor=white" alt="HarmonyOS">
  <img src="https://img.shields.io/badge/ArkTS-ArkUI-0D8BFF" alt="ArkTS">
  <img src="https://img.shields.io/badge/React-19-61DAFB?logo=react&logoColor=white" alt="React">
  <img src="https://img.shields.io/badge/license-GPL--3.0-FF7CA8" alt="License">
</p>

## 声明

这个只是本人兴趣使然的项目，因为找不到适合我自己使用的源阅读类app，所以开发的满足自己需求的阅读应用。用于个人学习，使用了强大的AI大人辅助开发和移植。本仓库所有内容仅供学习交流使用。应用本身不提供任何书源或内容，书源、搜索结果与正文均来自用户自行导入的第三方服务。请确保你使用的内容来源和方式符合当地法律法规。如果本仓库内容侵犯了你的权益，请在 issue 中联系，我们会尽快处理。

## 简介

氢阅读（HydrogenR）是面向 HarmonyOS 的本地阅读应用，使用 ArkTS / ArkUI 原生壳与 React 阅读页构建。兼容 Legado 社区的书源格式，可以导入书源完成搜索、发现、目录读取与在线阅读，同时保留书架、本地书籍、阅读排版、朗读和数据备份等能力。

项目已发布首个正式版，当前版本为 **1.0.0**。如果你觉得项目有帮助，欢迎 **star** 支持。

## 目录

- [声明](#声明)
- [简介](#简介)
- [界面预览](#界面预览)
- [版本说明](#版本说明)
- [当前功能](#当前功能)
- [源码运行](#源码运行)
- [隐私与数据](#隐私与数据)
- [项目结构](#项目结构)
- [致谢](#致谢)
- [许可证](#许可证)

## 界面预览

<p align="center">
  <img src="docs/screenshots/01-shelf.jpg" width="180" alt="书架">
  <img src="docs/screenshots/02-discover.jpg" width="180" alt="发现">
  <img src="docs/screenshots/03-search.jpg" width="180" alt="在线搜书">
</p>

<p align="center">
  <sub>书架 · 发现 · 在线搜书</sub>
</p>

<p align="center">
  <img src="docs/screenshots/04-detail.jpg" width="180" alt="书籍详情">
  <img src="docs/screenshots/05-toc.jpg" width="180" alt="目录">
  <img src="docs/screenshots/06-reader.jpg" width="180" alt="阅读界面">
</p>

<p align="center">
  <sub>书籍详情 · 目录 · 阅读界面</sub>
</p>

> 截图使用内置的「示例书源」演示，书目与正文均为虚构的演示文本；仓库不附带任何真实书源或测试数据。

## 版本说明

**v1.0.0 · 首个正式版（相对 v0.5.2）**

- **沉浸式界面与导航**：五个主页签及二级页面统一全屏背景与透明系统栏，兼顾安全区、键盘和折叠屏；阅读器上下工具栏重新整理，书签图标、操作反馈与设置说明更清晰。
- **阅读交互完善**：翻页、切章和阅读进度保存以最新操作为准；统一书籍打开防重入保护；隐藏悬浮控件不再拦截触摸，菜单、面板、返回手势和页面切换更稳定。
- **书架与书源管理增强**：书架“全部”完整包含本机、书源和在线书籍；优化下拉更新与取消、批量管理、最近阅读和删除状态提示；完善书源搜索、导入、编辑及变量配置与缓存保留。
- **搜索与内容展示优化**：提升多源搜索和目录处理性能；全书搜索区分完成、读取失败与不可搜索章节；修复简介特殊字符显示，完善章评、段评和评论加载失败后的提示与重试。
- **稳定性提升**：优化阅读内存、缓存和批量任务处理，修复重复打开、进度回退、状态残留、界面命中冲突等一批问题；最新自动回归 408 项通过，0 失败。

**v0.5.2（相对 v0.2.0 的重大更新）**

- **发现页与书源管理**：重新设计发现页，支持快速切换书源、展开分类和筛选书籍；书源列表支持轻点展开详情、长按拖动排序。
- **书源兼容性增强**：补充 Java 正则、MD5/SHA/HMAC 脚本能力与 CSS 选择器支持；支持 `imageDecode` 图片字节解密规则及 DES/TripleDES 等旧式加解密入口；完善书源登录态隔离与兼容性处理。
- **阅读体验**：优化图文混排分页和 GIF 播放；支持章评/段评分页浏览；双页排版或折叠屏展开时左右两页共用页眉；新增阅读内存保护，低内存时暂停预加载并在退出阅读后释放页面资源。
- **书架与缓存**：优化书架排序、封面缓存与重复书籍处理；改进目录加载、批量刷新及下载缓存的内存占用和稳定性。
- **问题修复**：修复阅读进度、设置保存、下载任务管理等问题，以及多个已知缺陷。

**v0.2.0**

本次更新以修复为主：

- 修复书源登录相关问题。
- 修复多个已知缺陷，提升稳定性。
- 优化部分界面细节与交互体验。

**v0.1.6**

本次更新以修复为主：

- 修复一批界面问题，调整阅读页与主界面的显示细节。
- 修复应用内若干已知缺陷，提升稳定性。

**v0.1.5**

- 修复多个已知问题，提升稳定性。
- 更新界面细节与阅读排版。
- 支持一批新的书源。

**v0.1.3**

- 修复一批 UI 问题。
- 支持一批新的书源。

**v0.1.2**

本次更新以修复为主：

- 修复多个已知问题，提升稳定性。
- 修复一批 UI 细节问题。
- 修复段评、章评功能。

**v0.1.1 · 首个公开源码版本**

- 支持导入 Legado 格式书源（本地文件或链接），提供书源管理、收藏、筛选、编辑与健康检查。
- 发现页按书源加载探索分类，支持打开分类列表与书籍详情。
- 在线搜书支持多源搜索、收藏书源 / 全部书源切换与来源筛选。
- 书籍详情、目录与章节缓存状态展示，支持加入书架、更换书源与阅读进度记录。
- 阅读页支持分页 / 滚动阅读、翻页动效、羊皮纸 / 护眼绿 / 纯白等配色，以及字号、行距、段距、边距、页眉页脚等排版设置。
- 支持导入字体、导入背景、导入安卓主题，支持文字朗读、本地备份、下载管理与缓存管理。
- 内置浏览器支持广告规则、外观、安全与 Cookie 设置；支持 RSS 订阅。

应用包名为 `com.hydrogen.reader`，目标版本 API 26，最低兼容 HarmonyOS 5.1.1（API 19）。

Release 中提供的是**未签名 HAP**，需要自行签名后安装：

- 未签名安装包不能直接安装；请使用 DevEco Studio 或自己的签名工具生成签名后再安装。
- 升级时请使用与旧版相同的签名覆盖安装，以保留本地数据。

[GitHub 发布页](https://github.com/Mitsuhao/HydrogenReader/releases)

## 当前功能

### 书架

- 封面网格书架，支持「全部 / 本机书籍 / 在线书籍 / 最近阅读」筛选。
- 搜索书名、作者或标签，按分组管理藏书，支持长按封面进入详情、多选、删除与批量操作。
- 继续阅读入口与最近阅读记录，阅读进度自动保存。

### 书源与发现

- 书源管理：导入本地 JSON 或从链接导入，收藏、启用 / 停用、分组、编辑、导出与健康检查。
- 发现页按书源展示探索分类，支持分类筛选与分页加载。
- 书源规则兼容 Legado 的搜索、探索、详情、目录与正文规则。

### 搜索与书籍详情

- 在线搜书支持多源聚合搜索，可在收藏书源与全部书源之间切换，并按类型、分组筛选。
- 搜索结果展示书名、作者、来源、评分与标签；支持分页与失败重试。
- 书籍详情支持开始 / 继续阅读、加入 / 移出书架、更换书源、评分与标签标记。
- 目录页展示章节列表与缓存状态，支持自动缓存与手动下载。

### 阅读器

- 分页阅读与滚动阅读，可调翻页动效。
- 配色：羊皮纸、护眼绿、纯白及自定义颜色。
- 排版：正文字号、行距、段距、正文边距、页眉页脚、章首标题等独立设置。
- 支持导入字体、导入背景、导入安卓主题，支持图片与媒体内容展示。
- 阅读进度、本章 / 全书进度滑条与快速跳转。

### 朗读与媒体

- 文字朗读支持音源、系统声音、语速与定时设置。
- 音频章节支持后台播放与播放进度记录。

### 其他

- 浏览器：自定义主页、广告规则、外观、安全与 Cookie 设置。
- 订阅：RSS 源管理与文章阅读。
- 数据与存储：本地备份导入导出、下载管理器、缓存管理。
- 替换规则：管理正文和标题的替换规则。

## 源码运行

仓库包含两个子工程：

- `harmony-shell/`：HarmonyOS 壳工程（ArkTS / ArkUI），负责书架、书源、设置与阅读容器。
- `react-reader/`：React 阅读页源码，构建产物会被复制到壳工程的 `rawfile/reader/`。

前置条件：DevEco Studio、HarmonyOS SDK API 26 或更新版本、Node.js 20 及以上。

```bash
# 1. 构建 React 阅读页，并同步到 harmony-shell 的 rawfile
cd react-reader
npm ci
npm run build:harmony

# 2. 用 DevEco Studio 打开 harmony-shell
#    在 build-profile.json5 中配置自己的签名材料（默认不写入任何签名）
#    选择 entry 模块与已连接设备 / 模拟器，编译运行
```

也可以在 DevEco Studio 中使用 `File → Sync and Refresh Project` 同步 ohpm 依赖后直接运行。

命令行构建示例（路径按本机 DevEco Studio 安装位置调整）：

```bash
node "$DEVECO_SDK_HOME/../tools/hvigor/bin/hvigorw.js" \
  --mode module -p product=default -p buildMode=debug assembleHap --no-daemon
```

生成的 HAP 位于 `harmony-shell/entry/build/default/outputs/default/`。

`harmony-shell/tests/` 下的 Node.js 校验脚本用于检查部分源码约束，可按需运行：

```bash
cd harmony-shell
node tests/verify_default_reader_typography.cjs
```

## 隐私与数据

- 本仓库不包含开发者的签名材料、个人账号、真实书源或测试书源。
- 应用中的书源、账号与登录信息由用户自行配置；书源请求由对应第三方服务处理，具体网络行为取决于所使用的书源与功能。
- 书架、阅读进度、备份与缓存保存在应用沙箱内，卸载应用后随沙箱一并清除。
- 本地备份仅在你主动导出时写入你选择的位置。

## 项目结构

```text
harmony-shell/                       HarmonyOS 壳工程
  AppScope/                          应用级配置、图标与版本信息
  entry/src/main/ets/
    entryability/                    应用入口与窗口 / 颜色模式
    core/book/                       书架、书籍、备份、下载与缓存
    core/source/                     书源解析、请求、搜索、目录、正文、登录
    core/browser/                    浏览器、广告规则与订阅
    core/media/                      音频 / 媒体播放与朗读
    components/                      可复用 ArkUI 组件
    pages/                           书架、发现、我的、详情、目录、阅读等页面
    workers/                         后台校验任务
  entry/src/main/resources/rawfile/  Web 阅读页、规则沙盒与本地资源
  tests/                             Node.js 源码校验脚本
react-reader/                        React 阅读页
  src/                               main.jsx、online-reader.jsx、阅读桥接与样式
  scripts/build.mjs                  构建并同步产物到壳工程
docs/screenshots/                    README 截图
```

## 致谢

本项目在实现过程中参考了以下项目，特此致谢：

- [Legado](https://github.com/gedoor/legado) — 开源阅读，书源格式与阅读交互的重要参考。
- [阅读 Sigma](https://github.com/Luoyacheng/legado-E) — 书源规则语义与阅读体验参考。
- [React](https://github.com/facebook/react)、[esbuild](https://github.com/evanw/esbuild) — 阅读页与构建工具。
- [Quick Chinese Transfer](https://github.com/liuyueyi/quick-chinese-transfer) — 中文字典来源。

第三方版权与许可声明保留在仓库和 `harmony-shell/entry/src/main/resources/rawfile/` 下的对应文件中。

## 许可证

本仓库源码以 [GNU General Public License v3.0](LICENSE) 发布。第三方组件与数据使用各自的许可证，详见 `THIRD_PARTY_NOTICES.md` 与资源目录内的声明文件。
