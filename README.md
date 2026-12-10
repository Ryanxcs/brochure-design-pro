# Brochure Design Pro｜商业画册设计与排版

面向企业宣传册、产品册、品牌图录和印刷跨页。通过 S01–S10 作业流程将客户资料整理为逐页策划和可执行排版 JSON，并可在 Windows 上调用 CorelDRAW 生成可编辑 CDR。

## 按用途下载

| 需求 | 发布页文件 | 操作 |
|---|---|---|
| 直接改现成母版 | `Brochure-Design-Pro-Master-Library.zip` | 完整解压，打开 `index.html` 搜索组件编号，进入 `CDR` 或 `SVG` 目录打开源文件。 |
| 浏览全部版式 | `Brochure-Design-Pro-Catalog.pdf` | 查看六大组件的 72 个构图，再按编号定位源文件。 |
| 本地生成 CDR | `Brochure-Design-Pro-Plugin.zip` | 在装有 CorelDRAW X8 的 Windows 电脑完整解压，再运行根目录的 `Generate-CDR.cmd`。 |

以上文件集中在 [GitHub Releases](https://github.com/Ryanxcs/brochure-design-pro/releases)。

## 在 Codex 中安装画册策划插件

1. 在可运行 Codex 命令的终端添加此仓库。

   ```text
   codex plugin marketplace add Ryanxcs/brochure-design-pro
   ```

2. 在支持本地插件的 Codex 桌面端打开「插件」，找到 **Brochure Design Pro** 并安装。若列表尚未刷新，重启客户端后再查看。 [Codex 插件安装文档](https://developers.openai.com/plugins/build/plugins)
3. 在聊天里通过 `@` 选择插件并上传核准文案、Logo、产品图和项目资料。可以输入：

   > 为一份 24P 工业制造画册做 L3 视觉提案。输出逐页组件编号、跨页关系、图片需求和可执行排版 JSON。产品参数使用我上传数据的原值。

## 在 Windows 上批量生成

1. 准备可正常打开文档的 **CorelDRAW X8** 和 **Windows PowerShell 5.1**。安装或运行本地批处理时无需额外 Python 库。
2. 完整解压工具包，双击 **`Generate-CDR.cmd`**。母版保存至解压目录下的 `Generated/CDR-日期-随机号/`。保留 `skills` 目录，生成器会读取其中的几何、颜色和图框数据。
3. 定制时复制 `Sample-Project.json`，填写组件编号、文字、图片路径和裁切锚点。示例命令从解压后的插件根目录运行。

   ```powershell
   $tool = ".\skills\brochure-design-pro\tools\Generate-CDR.ps1"
   & $tool -IdList "A03,B01,C01,D07" -OutputRoot .\Generated
   & $tool -Project .\Sample-Project.json -ValidateOnly
   & $tool -Project .\Sample-Project.json -Mode Book -OutputRoot .\Generated
   ```

可将 `BrochureDesignPro.bas` 导入 CorelDRAW 的 VBA 宏项目，调用同一个 COM 排版引擎。详细操作与项目字段见 [Windows 运行说明](plugins/brochure-design-pro/skills/brochure-design-pro/references/Windows.md) 与 [排版协议](plugins/brochure-design-pro/skills/brochure-design-pro/references/layout-protocol.md)。

## 母版结构

| 组件库 | 数量 |
|---|---:|
| A 基础功能 | 12 |
| B 创意跨页 | 16 |
| C 视觉叙事 | 12 |
| D 信息可视化 | 12 |
| E 品牌艺术化 | 12 |
| F 高端编辑设计 | 8 |

单页 210 × 297 mm，跨页 420 × 297 mm。母版包含可编辑文字、矢量图形和独立 PowerClip 图框。默认出血参考为 3 mm，正式印刷请按印厂要求核对色彩、裁切与拼版。母版库中的 72 份原生 CDR 已在 CorelDRAW X8 18.1 逐份回开校验。

查阅 [完整 SOP](plugins/brochure-design-pro/skills/brochure-design-pro/references/SOP.md) 与 [72 类组件规则](plugins/brochure-design-pro/skills/brochure-design-pro/references/components.md)。当前分发版本为 **3.0.1**。
