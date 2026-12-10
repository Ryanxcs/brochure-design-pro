# 排版协议 v1

项目 JSON 使用 UTF-8。最小配置为 `{"schema_version":1,"pages":[{"id":"A03"}]}`。打开工具包内的 `Sample-Project.json` 可查看页码、色彩和图片覆盖。执行 `-ValidateOnly` 可离线验证对象键、素材路径、色彩和页面参数。

| 字段 | 含义 |
|---|---|
| schema_version | 固定为 1 |
| name | 项目识别名 |
| page_width_mm / page_height_mm | 单页尺寸，默认 210 × 297。整体几何按宽高比分别缩放，文字按较小缩放比；改大比例后复查光学对齐 |
| bleed_mm | 默认 3，可设 0–20。背景加出血底，按实际版边检查其他贴边对象 |
| gutter_mm | 跨页中缝两侧单边警戒宽度，默认 8。跨页指导线宽由装订条件决定 |
| binding | saddle 骑马钉、perfect 胶装、hardcover 精装、loose 散页。记录工艺，页序与帖组交付时复核 |
| fonts | 可覆盖 title、body、display 字体角色。值为实际安装的字体家族 |
| colors | 可覆盖 paper、ink、muted、accent、light、tone、line。每项为 0–100 的四个整数 CMYK |
| pages[].id | 组件编号，可重复调用；递增文件名或一个多页书稿由模式决定 |
| pages[].name | CorelDRAW 画板名，最多 80 字符 |
| pages[].text | 对象键到替换字符串的映射。空字符串删除该文字。用 folio1 / folio2 指定可见页码 |
| pages[].images | 图框键到相对文件路径或 `{"path":"assets/photo.jpg","crop":[0.5,0.5]}`。允许 PNG、JPEG、TIFF |

图片裁切采用比例铺满。锚点 `[0,0]` 为左上、`[0.5,0.5]` 为中心、`[1,1]` 为右下。照片和矢量占位进入对应 PowerClip。未传图片时保留示意图。照片粘贴后核对有效分辨率、源图色彩模式和裁切结果。

母版库定义为毫米、左上原点、X 向右、Y 向下。每条 `component` 均有宽高、`span`、和连续的可编辑 `objects`。对象使用 rect、ellipse、path、text、frame。类型 text 的 `key` 包括 title、section、正文、标签、指标和 folio；类型 frame 的键是 `hero`、`detail1` 等。用库中该组件实际提供的键。以默认尺寸的 A03 为例，`hero` 为 x=18、y=79、宽 174、高 103 mm；同时可替换 `title`、`profile`、`metric` 和 `source`。

双页作为 420 × 297 mm 完整构图输出一个 CDR 画板，A01 为封底与封面联审用。项目多页模式按输入画板顺序输出，含不同尺寸画板。正式印刷时按骑马钉、胶装或精装的需要，拆分/拼版并检查完整面顺序。
