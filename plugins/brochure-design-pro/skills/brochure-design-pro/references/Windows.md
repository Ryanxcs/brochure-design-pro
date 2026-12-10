# Windows 使用说明

同一 CorelDRAW X8 排版引擎提供 PowerShell COM 命令、批处理一键入口和 CorelDRAW VBA 入口。需要已可正常打开文档的 CorelDRAW X8 和 Windows PowerShell 5.1；无额外 Python 包、管理员权限或联网依赖。新版可显式指定已安装的 COM ProgID，输出仍请求 X8 格式。

## 一键生成

1. 解压工具包至本机普通文件夹。保持 `skills/brochure-design-pro/tools` 与 `references` 的目录关系。
2. 双击根目录 `Generate-CDR.cmd`。CorelDRAW 打开其工作窗口，新建独立模板。成功文件生成在 `Generated/CDR-日期-随机号`，每次运行一个独立目录。
3. 按 A01–F08 查找、打开并另存项目副本。图层面板可启用 `06 Guides - off for print` 查看网格、裁切、出血和跨页警戒线。照片框已有独立可替换的内容。

## 按编号和项目执行

```powershell
$tool = ".\skills\brochure-design-pro\tools\Generate-CDR.ps1"
& $tool -Ids A03,B01,C01,D07 -OutputRoot .\Generated
& $tool -Project .\Sample-Project.json -ValidateOnly
& $tool -Project .\Sample-Project.json -Mode Book -OutputRoot .\Generated
& $tool -Ids B01,B03 -ProgId CorelDRAW.Application.27 -OutputRoot .\Generated
```

`-Mode Files` 每个母版单独保存。 `-Mode Book` 合为多画板 CDR。 `-Mode Both` 同时输出。默认使用 `CorelDRAW.Application.18`。一次生成 72 套会逐份保存和回开，期间不要切换当前操作文档。

## VBA 入口

在 CorelDRAW X8 按 Alt+F11，把 `tools/BrochureDesignPro.bas` 导入自己的宏项目。运行 `BDP_GenerateLibrary` 生成全库，也可运行 `BDP_GenerateById` 或 `BDP_GenerateProject`。首次选择解压后的插件根目录。宏启动同一 COM 引擎并立即返回，以便 CorelDRAW 能继续处理自动化请求。命令窗口显示输出路径和结果。

插件提供画册策划与本地文件工作流。在支持本地执行的 Windows Codex 中，可按用户请求直接运行脚本。远程 ChatGPT 会话可产出布局 JSON，Windows 排版在本机执行。

## 成品交接

文字是可编辑对象，图片框和矢量图形分层；Windows 母版默认微软雅黑与 Arial。可按项目调整字体、品牌 CMYK 值和照片。示意图和空数据槽用于排版验证。正式工序包含真实照片、数据、色彩管理、溢出、拼版和印厂 PDF/X 校验。

技术参考 [CorelDRAW X8 自动化 API](https://community.coreldraw.com/sdk/api/draw/18/c/application?lang=vb) · [X8 文件版本枚举](https://community.coreldraw.com/sdk/api/draw/18/e/cdrfileversion?lang=vb) · [PowerClip](https://community.coreldraw.com/sdk/api/draw/18/m/shape.addtopowerclip?lang=vb)
