# Brochure Design Pro 3.0.1

商业画册 SOP、72 类原创构图母版、Windows CorelDRAW X8 生成工具。

- 在私有插件中调用 **Brochure Design Pro**，上传客户资料后，可生成逐页策划、跨页组件表和可执行项目 JSON。
- 在 Windows 中解压后双击 `Generate-CDR.cmd`，调用本地 X8 生成原生母版。可直接使用交付库中的 CDR，也可重跑全部或指定编号。
- `Sample-Project.json` 是可执行的三画板示例。实际替换照片时，在项目目录新建素材文件夹，并按协议向页面加入 `"images": {"hero": {"path": "assets/photo.jpg", "crop": [0.5, 0.5]}}`。
- 成品画册按印厂要求核对出血、ICC、内容和拼版。

| 查阅 | 位置 |
|---|---|
| 作业流程及行业视觉策略 | [SOP](skills/brochure-design-pro/references/SOP.md) |
| 母版编号与调用条件 | [组件规则](skills/brochure-design-pro/references/components.md) |
| 项目 JSON 与素材键 | [排版协议](skills/brochure-design-pro/references/layout-protocol.md) |
| 批处理、命令及 VBA | [Windows 运行说明](skills/brochure-design-pro/references/Windows.md) |

标准画板 210 × 297 mm，跨页画板 420 × 297 mm。文字、矢量、PowerClip 与页码分层。示意图位于可替换蒙版内，可选用不同的行业色与品牌资产。
