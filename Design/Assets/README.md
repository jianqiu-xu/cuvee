# Cuvee 素材与手绘指南

所有手绘源文件都放在本目录。应用读取的是导入后的资源目录 Cuvee/Assets.xcassets。更新前先保留源稿，导入脚本会覆盖相应的应用资源和参考图。文件名区分大小写。

## 酒柜

![完整酒架](Cabinet/Guides/Bottles.png)

[空柜](Cabinet/Guides/Empty.png) · [轴线与切格辅助线](Cabinet/Guides/Alignment.png) · [可替换分层](Cabinet/Layers)

画布原点在左上角。单层 1600 × 780 px，每个酒格 400 × 780 px。平躺瓶裁切图以 350 × 672 px 置于每格左上角偏右 25 px 处。瓶帽轴心约在 (311, 56)，瓶底内凹处的中心约在 (164, 547)。酒瓶从下向上向右倾斜约 16.6°。辅助图中，白线表示触控分格，青线表示瓶轴。前挡板从 y = 680 开始。酒柜按整体宽度等比缩放。

| 文件 | 尺寸（px） | 替换内容 |
| --- | --- | --- |
| 01-Back.png | 1600 × 780 | 内侧背板，保证全画布有底色 |
| 02-Deck.png | 1600 × 780 | 木质底板和亮面 |
| 03-Recess.png | 1600 × 780 | 深处明暗分区和内壁投影 |
| 04-Dividers.png | 1600 × 780 | 四格的隔板主体，不要单独旋转 |
| 05-Edges.png | 1600 × 780 | 朝左上方受光的隔板边缘 |
| 06-Sides.png | 1600 × 780 | 隔板右侧的暗面 |
| 07-Rail.png | 1600 × 780 | 前挡板及上沿，覆盖瓶子前方 |
| 08-RailShade.png | 1600 × 780 | 连接下一层的阴影 |
| 09-Cast.png | 400 × 780 | 单瓶右后方投影，空格不显示 |
| 10-Contact.png | 400 × 780 | 瓶底接触阴影，空格不显示 |

在绘画软件里将同尺寸的图层按编号从下至上叠加。09、10 放到单格中，绘制时排在 06 上方、酒瓶下方。07、08 位于最前方。仅导出要替换的同名 PNG，不要裁空白、合并背景、烘焙酒瓶或辅助线。建议先精修底板和隔板，再处理阴影。

在项目根目录执行：

~~~sh
swift Design/Cabinet.swift
~~~

脚本校验画布，合成 CabinetBack、CabinetRail、CabinetShadow 三个运行时资源，并刷新 Guides 下的参考图。仅在需要恢复缺失的几何底稿时使用 --draw 参数，已存在的图层不会重画。若调整瓶轴、画布或格数，请同步修改 Design/Cabinet.swift 和 WineShelfRow.swift 中的 CabinetGeometry。

## 酒瓶

[平躺原稿](Bottles/Reclining) · [直立原稿](Bottles/Standing)

两套源稿都保留原有的 1000 × 1500 px 画布和编码格式。文件已改成英文，原始像素没有改变。

| 文件主名 | 对应内容 |
| --- | --- |
| Artwork | 整瓶合成，平躺为 PNG，直立为 JPG |
| Glass / GlassShade | 瓶身 / 高光与明暗 |
| Capsule / CapsuleShade / CapsuleHighlight | 瓶帽 / 阴影 / 高光 |
| Label / LabelShade | 标签 / 标签阴影 |
| Base | 瓶底细节，仅平躺 |

当前显示完整 Artwork，文字由应用动态叠加。仅修改阴影等分层不会改变当前瓶图，还需同步导出 Artwork。导入器用 Glass 的轮廓生成透明通道，直立图额外合并 Capsule 的轮廓。请保持分层、整瓶的对齐和白底约定。修改分层墨色后同步调整 Design/ImportBottle.swift 的颜色参数。避免将文字画进空白酒标。

~~~sh
swift Design/ImportBottle.swift
swift Design/Cabinet.swift
~~~

平躺裁切范围为 (135, 100, 700, 1344)，直立为 (332, 104, 336, 1340)，后两个数字是宽与高。修改裁切框后须同步校正 BottleArtwork.swift 的 labelBounds、labelAngle 和应用中对应姿态的留白。

### 给下次直立瓶手绘的参考

本次没有改动两个瓶型。现有直立瓶可见轮廓约 320 × 1320 px。平躺视图有透视缩短，不宜按外接框直接拉伸。可以在原画布副本上试画约 350–365 px 宽、1320 px 高的轮廓，瓶肩更圆，瓶颈略短，酒标高度先缩约一成。保持左侧受光和右侧暗面。若瓶身变宽，要同时扩大当前 336 px 的裁切框，不能直接套用原框。试画时分别检查酒卡与酒格缩略尺寸。
