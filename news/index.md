# Changelog

## ggutils 0.0.5

### 升级时需要注意

- [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
  和
  [`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md)
  现在用相同的分面筛选规则。`panel = c(g = "G1", h = "T1")`
  只选中同时满足两个条件的面板。若希望匹配任一分面值，请传入未具名向量。
- 跨分面注释（`across = TRUE`）需要用 `group` 或 `aes(group = ...)`
  指定分组，分组值不能缺失。请使用 `place = "inside"` 或
  `"outside"`，不再允许与 `place = "orig"` 组合。
- 自由分面的聚类树重算时遵循指定的 `method`。保序聚类分别实现了
  `median`、`centroid`、`mcquitty`、`ward.D` 和 `ward.D2`
  的距离更新规则。使用这些方法时，树的合并顺序或高度可能与旧版不同。
- 示例脚本默认将图片写入临时目录。要保留输出，可在运行前设置
  `Sys.setenv(ggutils_FIG_DIR = "figures")`。

### 注释和放大图

- 注释数据包含分面列时，先按面板筛选再匹配类别。没有分面列的注释表仍可共享。隐藏刻度、反向轴和对数变换不再导致注释缺失或错位。
- [`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md)
  为各面板复制图层，重复绘图不会改动原图数据。放大图沿用主图配色，坐标轴与图层共用一次构建结果。[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
  和自定义放大图支持完整的 patchwork 组合。
- 修正 `anno_bar(aes(value = ...))`
  的柱长映射，以及点的形状和大小、文字大小和图例。各分面共用一致的类别配色，显式传入的常量仍优先于映射。
- [`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md)
  重排类别时保留已有轴标签、位置和其他比例尺设置。树未覆盖的类别保留在末尾并给出提示。

### 坐标、布局与性能

- 修正
  [`coord_spiral()`](https://junjunlab.github.io/ggutils/reference/coord_spiral.md)
  的等弧长采样、线段端点、反向刻度与网格，支持横坐标只有一个值的情况。
- 修正环形标签顺序以及宽度不等时的智能标签筛选。[`smart_align()`](https://junjunlab.github.io/ggutils/reference/smart_align.md)
  和
  [`box_arrange()`](https://junjunlab.github.io/ggutils/reference/box_arrange.md)
  支持省略范围。负宽度和无效标签索引会给出明确错误。
- 减少保序聚类、密集标签排布和引导线绘制中的重复计算。补充帮助页示例、注释教程导航和回归测试，减小随包安装的教程体积。

## ggutils 0.0.4

- 新增
  [`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md)：在注释轨道中直接画聚类树。`x`
  可为 `hclust`、`dist`、矩阵/数据框或 `hclust`
  列表；传矩阵/数据框时自动聚类（左右轨道按行、上下轨道按列，可用 `by`
  覆盖）。`group` 可按组分别聚类画多棵树，`colours`
  支持单色/按树/按组着色；叶子默认按标签匹配主图离散轴位置，也可用
  `leaf_pos` 指定 npc
  位置。`reorder = TRUE`（默认）会自动把焦点离散轴按聚类叶子顺序重排（设置
  scale limits），`reorder = FALSE` 保留当前顺序。`x`
  可省略：不传矩阵时自动从图层数据与映射推导聚类矩阵；此时 `group`
  可直接传 plot
  数据中的列名，按组分别聚类画多棵树。树在轨道内直接绘制直角树，无需再用
  [`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
  嵌 ggplot。

- 新增
  [`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md)：在注释轨道中按行画变长条形。`value`（或
  `aes(value = ...)`）控制条形长度，`max`
  为满轨道厚度对应的最大值（`NULL` 时取该面板最大值）；`direction` 可选
  `"panel"`（默认，从靠面板一侧向外长）、`"far"`（从远端向面板长）或
  `"center"`（居中）；`width` 控制条形沿焦点轴的粗细，`fill` / `colour`
  / `linewidth` / `linetype` / `alpha` 支持映射并复用
  [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)
  的标准 ggplot2 图例。上下轨道画竖直条，左右轨道画水平条，可用于 Trans
  Fat、Omega 3/6 这类轨道条形图。

- 扩展
  [`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md)：`label`
  现可为 list（每个位置一个字符向量），一个类别可放多个文字注释；新增
  `sep`（默认 `" "`）、`wrap`、`wrap_width`（cm；`NULL` 时按轨道 cell
  宽度减 `padding`）、`lineheight`、`padding`。`wrap = TRUE`
  按宽度自动换行，中文等无空格长文本按字符折行；`wrap = FALSE`
  时左/右轨道自动按最长文字宽度撑开，单行完整显示（`width`
  仍是分组块宽度，不是换行宽度）。

- 新增
  [`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md)（[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
  的注释元素）：放大主图的数据区域并在轨道单元格里展示放大图，同时在主面板上用高亮矩形标出源区域。`xlim`/`ylim`
  指定区域（连续轴数值；离散轴类别名或层级序号；留空一轴表示该轴全范围；两轴都留空则不限制区域，放大图显示整张面板作为总览缩略图）；`x`/`y`/`width`/`height`
  沿用
  [`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
  的单元格 npc 定位；`zoom_plot` 可传入自定义 ggplot/grob，否则用
  [`coord_cartesian()`](https://ggplot2.tidyverse.org/reference/coord_cartesian.html)
  克隆主图（保留图层、scale、主题，矢量重绘）。默认
  `expand = FALSE`、`clean = TRUE`（去掉标题/副标题/caption/tag、隐藏重复图例）、`legend = FALSE`，`theme =`
  可追加缩放图主题；`rect = TRUE` 画出源区域（默认灰色虚线框
  `rect_colour = "grey50"`, `rect_linetype = 2`,
  `rect_linewidth = 0.6`；可用
  `rect_colour`/`rect_linewidth`/`rect_linetype`/`rect_fill`/`rect_alpha`
  自定义）；`border`/`border_colour`/`border_linewidth`/`bg`
  控制放大图边框底色，`label`/`label_size`
  在放大图顶部标题带写标签；`align_panel = TRUE`（默认）去掉放大图坐标轴/刻度/标题与外边距，使缩放数据面板填满整个轨道单元格并与主图面板对齐（例如
  `facet_grid` 中放大 panel
  与子面板同高对齐，标签改为叠加在左上角并加半透明白底；设 `FALSE`
  可保留放大图原生坐标轴和标题带）；`axes = TRUE`（**默认**）在放大框外重画
  x/y 刻度与标签（x 在框下方、y 在框左侧），字号 / 颜色 / 字体 / face /
  角度 / margin 及刻度长度 / 颜色 / 线宽 / 线型全部继承主图坐标轴
  theme，`axes_size = NULL` 表示跟随主题字号（可传 mm
  覆盖），`axes = FALSE` 关闭；轨道自动为框外坐标轴预留 gap / padding 行
  / padding 列（左右轨仅在上方的分面行插入 padding 行，最底行借用主图 x
  轴行，不会把主图 x 轴推离 panel 底部；左轨建议
  `place = "outside"`；自定义 `zoom_plot`
  保留自身坐标轴不叠加）。默认开启源区域灰色虚线高亮框与两条连接虚线（`rect = TRUE`,
  `connect = TRUE`，`connect_colour = "grey50"`,
  `connect_linewidth = 0.6`,
  `connect_linetype = 2`），连接线从源矩形靠轨道一侧的两个角画到主图
  panel 对应边框上、与放大框对应边对齐的位置（放大框填满单元格时即 panel
  该侧的两个角），全程留在主图 panel 内不越出 panel
  边界；`connect = FALSE` 可关闭。连续轴刻度自动按放大区间选择稀疏
  breaks，离散轴只保留区间内类别标签（不会显示区间外的
  C1/C5/C6）。支持连续轴、离散轴、[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html)、log
  变换轴；分面图按外层 `anno_track(panel = ...)`
  选择面板，自动把数据裁剪到该面板并去掉分面（不给 `panel`
  则每个面板各自生成放大图）；`anno_zoom(panel = ...)` 还可按单个 zoom
  元素指定目标分面：未命名向量按“任一维 facet 值匹配”，**具名向量 /
  列表**如 `panel = c(grp = "G1", treat = "T1")` 按二维
  `facet_grid(grp ~ treat)` 的完整行列组合精确匹配单个子面板，从而在同一
  [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
  中为不同子面板配置不同区域/样式的放大图（示例见
  `anno-zoom-10-facet-grid-multi.png` 与 2×2 四面板的
  `anno-zoom-11-facet-grid-2d.png`）；多个
  [`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md)
  可放在同一轨道叠放不同区域（如
  `anno-zoom-12-multi-regions.png`）或分面各面板/同面板多区域（`anno-zoom-13-multi-region-facet.png`），也可在四周
  `top/right/bottom/left`
  四个轨道同时添加放大注释（`anno-zoom-14-four-sides.png`）；示例脚本
  `inst/examples/13-anno-zoom.R` 另含 15（`anno-zoom-15-axes.png`
  框外坐标轴）、16（`anno-zoom-16-axes-theme.png`
  主题样式同步）、17（`anno-zoom-17-axes-four-sides.png`
  四侧框外坐标轴）。`place = "orig"` 不支持。示例脚本
  `inst/examples/13-anno-zoom.R`，测试新增覆盖参数校验、区域解析、放大图坐标、离散/flip/log/分面情形。

- [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)
  /
  [`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md)
  /
  [`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
  新增 `show.legend` 参数（默认
  `TRUE`）：当元素带有变化的颜色美学（映射的 `colour` / `fill`，点的
  `shape` / `size`，或手动色值向量）时，默认显示**标准 ggplot2
  图例**；单一常量颜色未配 `group` 向量不生成图例（配
  `group = c("g5","g5")` 则生成一个 `g5` 键）， 也可用
  `show.legend = FALSE`
  关闭。[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
  支持 `colour` / `linewidth` / `linetype` /
  `alpha`，图例键为标准水平线段。图例由 ggplot2 自身的 guide
  体系生成，因此位置、主题、`guide_*()` 设置以及和主图已有图例的合并
  都与普通 ggplot 图例一致。颜色匹配遵循 scale
  继承规则：主图把**同一列映射到 同一美学**时注释复用主图
  scale（图例与主图图例合并）；否则注释保持原有本地 调色板（含
  `inherit = FALSE`），图例键用该本地调色板生成，因此注释颜色不变且
  与图例一致；`inherit = TRUE` 始终共享主图
  scale。`theme(legend.position = "none")` 照常隐藏。除
  [`aes()`](https://ggplot2.tidyverse.org/reference/aes.html)
  映射外，**手动色值向量**同样支持图例：
  `fill = c("#E31A1C", ..., "#1E78B4", ...)` / `colour = c(...)` 配合
  `group = c("g1", "g1", "g2", "g2")`（或每类一个颜色）时，按 `group`
  首个出现 位置取色生成标准图例，键标签为唯一 `group` 值（标题
  `"group"`）；无 `group` 时以类别名为标签（标题 `"fill"` /
  `"colour"`）。同一标题的手动/本地图例 （如多条
  [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
  都按 `group` 分组）会**在 plot 级合并为一个标准图例**：
  同一标签的键叠加矩形 / 线段 / 点图元，键数 \> 5 / \> 10 时自动排成 2 /
  3 列； 单条轨道的手动色值图例也走这套合成键。示例图
  `cross-facet-grid-xy`、
  `cross-facet-overlap`、`cross-facet-full`、`gap-grid-cross`
  已启用并展示该图例。

- 新增**注释轨道（annotation tracks）**：在面板旁（上 / 下 / 左 /
  右）添加注释。 轨道是 gtable 里独立的一行 / 一列：
  `anno_track("top", anno_rect(...), anno_point(...))` 用 `+` 加到图上，
  永不裁切、不压轴标签，逐面板对齐。

  - `anno_track(side, ..., height, gap, panel, place, across)`：`side`
    取 `"top"` / `"bottom"` / `"left"` / `"right"`；`height` / `gap`
    单位 cm；同侧多条 track 按添加顺序堆叠； `panel = "cell type1"`
    只标注指定分面（默认全部面板）；`place = "inside"`
    （默认）新增行列插在面板与轴标签 / 分面条带之间，`"outside"`
    新增行列插到 轴标签外侧（标签与轴标题之间），`"orig"`
    不新增行列、直接叠加在原轴标签 图层上（画在该侧 `axis-*`
    单元格、轴文字之上）。
  - 新增
    `across = TRUE`：跨分面注释。[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)
    /
    [`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
    /
    [`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md)
    中共享同一 `group` 的多个分面类别连成**一条**跨分面注释 （`group`
    可为逐位置向量、列名或
    `aes(group = )`）；[`facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html)
    与
    [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)（含二维网格）均支持，二维网格里用
    `panel =` 锚定用于定位的 行 / 列；不同跨度重叠的组应拆成多条
    [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
    并用不同 `height` 分层； 跨分面括号的端点 tick 与竖线合并为单条
    mitred polyline，消除转角缺口。
  - 文档新增 “Cross-facet annotations” 小节：跨分面分组、多层混合元素、
    二维
    [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)（x
    / y / 四侧）以及重叠跨度分层示例。
  - [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)：色块，支持
    `round` / `radius` 圆角、`gradient` + `gradient_cols`
    - `gradient_n` + `rev` + `border` 渐变块（沿焦点轴渐变）、`rotate`
      斜切 平行四边形（随旋转的轴标签，按绘制时的物理尺寸自动求斜率）。
  - [`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md)：点，支持
    `size` / `shape` / `colour` / `fill` 映射。
  - [`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md)：文字，支持
    `label` 映射（默认取类别名）、`rot` / `hjust` /
    `vjust`；分组聚合时默认取组名；`width` + `anchor = "auto"`
    控制聚合标签
    在组块内的锚点（水平轨道默认从块左边缘起笔，垂直轨道默认居中），
    `anchor = "start"` / `"center"` / `"end"` 可显式指定；`offset`（默认
    0.5） 控制文字在轨道厚度方向的位置（0 = 贴面板侧，1 = 远端），配合
    `hjust = 0, anchor = "center", offset = 0.06`
    可实现旋转标签从色块中心 贴块上沿向右上方斜排。
  - [`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)：粗线段 +
    `branch` 分支 + `arrow` / `branch_arrow` 箭头； `branch = TRUE`
    的括号改为整条 `polylineGrob`（斜接拐角），修复竖线与横线
    拼接处的缺口。
  - [`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md)：渐变三角形，`type = "RD" / "LU" / "RU" / "LD"`
    四种朝向， `fill_cols` 自定义渐变色，`border`
    描边。三角形按条带解析裁剪渐变（不再用
    白色多边形盖在色块上），任意背景色下都正确。
  - 新增
    [`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)：在轨道
    cell 中嵌入已有图形，支持 `ggplot`、`grid` grob、 `patchwork` /
    `cowplot` 拼图、base `recordedplot`、对象列表（按 panel 循环）
    以及按 panel 调用的 function。`anno_track(height = )` 决定 cell
    大小， `x` / `y` / `width` / `height` 决定对象在 cell
    内的位置与占比；base 图通过 `gridGraphics` 重绘为矢量
    grob（不使用图片），因此保持可编辑并与轨道 cell
    对齐。嵌入小图保留自身默认样式。

- **可映射的注释**：所有元素都像图层一样接受 `mapping = aes(...)` 与
  `data =`， 在
  [`ggplot_build()`](https://ggplot2.tidyverse.org/reference/ggplot_build.html)
  时求值：

  - 位置键默认取图的 x / y
    映射（[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html)
    下自动跟随面板水平轴），与 `panel_params` 的 breaks
    对齐；离散轴、连续轴、[`facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html)
    /
    [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
    /
    [`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)
    的 free 刻度逐面板解析；聚类轴的 `"<panel>__ggcl__<类别>"`
    前缀自动剥除后再匹配，注释跟着聚类重排后的顺序走。
  - 视觉映射复用图的已训练 scale（`inherit = "auto"`
    仅在同一列映射到同一 aesthetic
    时复用，颜色与主图一致、图例共用；`inherit = TRUE` 总是尝试复用；
    `inherit = FALSE` 始终用默认 stallion 调色板）；连续值映射走图的连续
    scale 或本地 viridis 渐变；形状映射走图的 shape scale 或本地 25
    个形状的调色板 （前 6 个同 ggplot2 默认；超过 6 组不再返回 `NA`）。
  - `group = TRUE` / `group = "列名"` / `aes(group = 列名)`
    把同组类别聚合成一个 跨类别块（矩形 / 线段 /
    文字）：按该面板实际类别顺序取组内最小 / 最大位置，
    组在轴上不连续时给出告警并跨整段。
  - 同一键映射多个值时告警并取首行；常量 aesthetic 覆盖映射值。

- 新增**面板内注释图层**（数据坐标，普通 ggplot 图层，跟随 scale / facet
  / coord，映射使用主图 scale 与图例）：

  - [`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md)（`GeomAnnoPoint`）：画点，默认按行取离散调色板，支持
    `colour` / `fill` / `shape` / `size` / `alpha` 映射；
  - [`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md)（`GeomAnnoRect`）：矩形，`xmin`
    / `xmax` / `ymin` / `ymax`（或
    `x = c(xmin, xmax)`、`y = c(ymin, ymax)`），`round` / `radius`
    圆角；
  - [`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md)（`GeomAnnoSegment`）：线段（`x`
    / `y` / `xend` / `yend`），`arrow` 箭头，`branch = TRUE`
    括号（`branch_dir` / `branch_len` / `branch_arrow`）；
  - [`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md)（`GeomAnnoText`）：文字标签（`label`、`size`、`colour`、
    `angle`、`hjust` / `vjust`、`family` / `fontface`）；
  - [`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md)（`GeomAnnoTriangle`）：渐变三角形（`type`
    = `RD` / `LU` / `RU` /
    `LD`、`fill_cols`、`border*`、`alpha`、`n_bins`），单张 raster
    渐变 + 解析三角 alpha 蒙版，任意背景可用。

- 修复旋转矩形方向：底 / 左轨道的远端按标签方向反向偏移（顶 /
  右轨道远端向 右 / 上偏移），靠面板的边始终贴住类别。

- 新增 `R/anno-spec.R`（规格对象与
  `ggplot_add`）、`R/anno-resolve.R`（位置 /
  映射解析）、`R/anno-grob.R`（grob 原语与 gtable 注入，`ggplot_build` /
  `ggplot_gtable` S3 方法）、`R/anno-geom.R`（面板内注释图层）；
  `makeContent.ggutils_anno_rotrect` / `ggutils_anno_roundrect` /
  `ggutils_anno_bracket` 在 `.onLoad()` 注册。

- 渐变三角形（轨道与面板内）改为单张 raster 渐变 + 解析三角 alpha 蒙版
  （`interpolate = TRUE`），彻底消除多色条拼接产生的白色竖线 / 接缝，
  半透明时也不会出现色条叠加条纹。

- 新增测试
  `tests/testthat/test-anno-track.R`（覆盖映射复用、分组聚合、free
  分面、
  连续轴、[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html)、聚类轴、渐变块、三角形、斜切矩形、面板选择、箭头、
  面板内 rect / segment / text / triangle 等）。

- 文档：原合并的英文长文拆分为独立文章页面（Smart axis guides /
  Coordinates / Cluster trees / Facets (facet_gridn) / Annotation
  tracks），Articles 菜单逐项链接；
  [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
  的 `place` 参数在参考页与文章中分别补充 `inside` / `outside` / `orig`
  三种情况的示例。

- 依赖：新增 `gridGraphics`（base 图矢量重绘）与 `grDevices`；`cowplot`
  / `patchwork` 为可选 `Suggests`（仅在
  [`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
  嵌入对应类型对象时需要）； 不再需要 `ggiraphExtra` / `dplyr` /
  `magrittr` / `magick` / `png`。

## ggutils 0.0.3

- [`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  /
  [`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  现在支持
  [`coord_radial()`](https://ggplot2.tidyverse.org/reference/coord_radial.html)：

  - **theta 轴（x）**：分类标签保持
    [`guide_axis_theta()`](https://ggplot2.tidyverse.org/reference/guide_axis_theta.html)
    的样式，树画成**环形树** （叶子在一圈上，每次合并是一条弧 +
    径向短线；`type = "triangle"` 用直线连到
    合并点）。`position = "bottom"`（默认）画在**洞内**——叶子贴内圆、向圆心合并，
    需要 `inner.radius > 0`，无洞的饼图会跳过；`position = "top"`
    画在**圆外**—— 叶子在外圆、向外合并，叶子起点按 `ring_gap` 自动量出
    theta 标签宽度， 面板四周自动插入留白，分面时既不压 strip
    也不串面板。
  - **r 轴（y）**：整圆下 r
    轴只是一列标签，**不画树**；部分弧（`start`/`end`）下 ggplot2 把 r
    标签放在一条径向射线上，树画在**弧末端、无标签的一侧**，是一棵
    **弧形楔状树**——叶子位置映射到半径、合并高度映射到角度，等高的枝变成同心弧，
    叶枝贴紧对应色块向外生长。`height` 控制楔形角宽
    （`min(pi/3, 0.30 * height)` 弧度）。
  - **分面**：每个面板一棵树；`facet_wrap(scales = "free_x")`
    时按该面板自己的 数据重新聚类，所以各面板树形不同。
  - 帮助文档新增「Radial coordinates」小节与 4 段可直接运行的示例（洞内
    x 树、 圆外 x 树、部分弧 y 树、分面），示例热图统一按**样本
    z-score**。

- 新增
  [`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)：与
  [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
  同样按行/列排布面板，但 `scales = "free_x"` / `"free_y"` / `"free"`
  是**逐面板**自由，而不是
  [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
  的按列 / 按行自由。实现上沿用 ggplot2 4.0 的 `SCALE_X` / `SCALE_Y`
  布局协议：`compute_layout()` 把这两列从列号/行号改成 面板号，
  `attach_axes()` 再把自由那一维的坐标轴织进每个面板之间，所以每个格子
  都有自己的范围和自己的轴。`scales = "fixed"` 与
  [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
  完全一致。 另外保留两个和 stock 对齐的取值：`"free_x_bycol"` /
  `"free_y_byrow"`（x 按列、 y 按行），用于在一张图里混搭两种自由度。

- 聚类树占的是**固定高度**，面板行是 `1null`：画布太矮（多行面板 +
  旋转标签、 例 2 行面板塞进 4 英寸）时固定高度会把面板挤成 0
  高，图上只剩树和轴文字。 加大 `fig.height`（每行面板留 2–3 cm）或调小
  `height=` 即可；已写进
  [`guide_axis_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  的帮助与两份 vignette 的限制清单。

- 使用手册新增独立章节「[`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)：逐面板的
  `facet_grid`」（中英各一份，
  代码块逐字一致），把验收报告里的示例搬进文档：连续轴四种模式并排、分类轴
  x、 分类轴 y（各带
  [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
  对照）、双向离散、`space = "free_x"`、 兼容档
  `free_x_bycol`，以及”树跟着 facet 走”的接续说明。

- free 分面现在**逐面板重排标签**：每个面板的分类轴顺序改成该面板自己的
  [`hclust()`](https://rdrr.io/r/stats/hclust.html)
  叶序，因此树是标准的树形、枝线不会交叉，标签顺序也不再是数据的原始顺序。
  实现上把焦点列按面板重新编码（`"<面板>__ggcl__<类别>"`）并按叶序设定因子水平，
  `free_x`/`free_y`
  各取子集时顺序自然正确，前缀在渲染前去掉，用户看不到。
  显式传入矩阵（`data = mat`）时无法重排轴，树退回”只合并相邻簇”的保守形状。

- `free` 不用再手写：`facet_wrap(scales = "free_x")` 已经表达了意图，
  `scale_*_cluster()` 会自动读取 facet 的 `scales`；写 `free = FALSE`
  可覆盖。

- `position = "top"` / `"right"` 改为把树**直接画进 gtable**（strip 下方
  / 面板右侧）， 标签留在原本的底部 /
  左侧。此前用次级轴复现标签，而离散次级轴在 free 分面下
  只能拿到共有类别，会显示成 1/2/3 或整列空白。

- 修复 y 轴树与标签间距过大：`measure_grobs()` 把每个标签 grob
  的宽度累加了， 9 个类别就多留出约 1.5 cm；现在按最宽的一个计算。另外
  free 分面下 y 类别被 重新编码成 `"<面板>__ggcl__<类别>"`，普通 guide
  会按带前缀的长文本测宽， 留下一个前缀宽的空白把注入的 y
  树和标签隔开；现在 scale 的 `labels` 直接剥掉 前缀再交给 guide
  排版，树紧贴标签。

- [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
  现在可用：行的 facet 管 y、列的面板管 x，树分别贴在列条带下和
  行左侧，`scales = "free_x"/"free_y"/"free"`
  各只放开对应的那一维。同时修复了 grid 下 `free_y`/`free` 的 y
  树不画的问题——面板 key 之前按**第一个**分隔符 截断，而 `facet_grid`
  用同一分隔符拼接两个 facet 变量，截断后 key 少一段、
  匹配不到该面板自己的 `hclust`，树退化成空
  grob；改为只截最后一个分隔符。

- [`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  /
  [`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  不再需要传入聚类矩阵：不写 `data` 时，
  会在绘图时**从图自身的数据推导**——焦点轴的行 × 另一轴的列，取映射到
  `fill`/`colour`/`size` 等的数值列作为值（可用 `value =` 指定列）；
  没有数值美学时退化为按另一轴汇总（均值/标准差/中位数/样本数）或共现代次。
  传入矩阵仍然支持，行为不变。

- 新增
  [`guide_axis_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  与配套的
  [`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  /
  [`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)：
  对 x 或 y 的分类轴做层次聚类并画聚类树。

  - `method` 选聚类方法（传给
    [`stats::hclust()`](https://rdrr.io/r/stats/hclust.html)），`height`
    控制树的整体高度（厘米）， `col` / `lwd` 控制树线颜色与线宽；
  - `type = "rectangle"`（直角树）或
    `"triangle"`（三角形树，每个合并节点汇聚到一个顶点）；
  - 配套 scale 用聚类叶子顺序设置
    `limits`，因此轴标签**和图里的数据会一起重排**，
    树与数据严格对齐；[`cluster_order()`](https://junjunlab.github.io/ggutils/reference/cluster_order.md)
    可单独取出聚类后的顺序；
  - `position` 只控制**树**画在哪一侧（x 轴 `"bottom"`/`"top"`，y 轴
    `"left"`/`"right"`）， 分类标签始终留在常规位置（x 在底部、y
    在左侧）；
  - 分面时树会自动贴到 strip 内侧（x 树在 strip 下方、y 树在标签外侧），
    多行分面逐行处理；`free_x` / `free_y`
    下每个面板各自聚类并各自重排标签。

## ggutils 0.0.2

- [`coord_spiral()`](https://junjunlab.github.io/ggutils/reference/coord_spiral.md)
  新增 `turns` 与 `gap`：直接给圈数和圈间白隙， 不必自己换算 `end` /
  `height`；两者同时给时 `gap` 优先。

- 新增
  [`scale_x_spiral_axis()`](https://junjunlab.github.io/ggutils/reference/scale_spiral_axis.md)
  /
  [`scale_y_spiral_axis()`](https://junjunlab.github.io/ggutils/reference/scale_spiral_axis.md)，用来调螺线上的坐标轴：

  - `breaks` / `labels` / `minor_breaks` / `limits`
    等按普通连续标度使用， `discrete = TRUE` 时 x 是因子也能用；
  - `axis_at` 把径向轴放到任意角度（0 = 正东），`side` 选 `"start"` /
    `"end"` / `"both"`；
  - `tick_length`、`label_rot`、`label_size`、`max_labels`、`show = FALSE`
    控制刻度与标签。

- 坐标变换现在成对变换所有位置美学（`xend`、`yend`、`xmin`、`xmax`、`ymin`、`ymax`），
  于是
  [`geom_segment()`](https://ggplot2.tidyverse.org/reference/geom_segment.html)（含
  `arrow =`）、[`geom_rect()`](https://ggplot2.tidyverse.org/reference/geom_tile.html)、[`geom_ribbon()`](https://ggplot2.tidyverse.org/reference/geom_ribbon.html)
  在任意 y 范围
  下都贴着轨道绘制。[`geom_hline()`](https://ggplot2.tidyverse.org/reference/geom_abline.html)
  /
  [`geom_vline()`](https://ggplot2.tidyverse.org/reference/geom_abline.html)
  /
  [`geom_abline()`](https://ggplot2.tidyverse.org/reference/geom_abline.html)
  仍不支持——它们 没有端点可变换。

- 刻度与标签按圈间白隙自适应：刻度长度被白隙约束，标签落在白隙内并与刻度留一条细缝；
  径向标签的数量按轨道厚度与画布实际高度自动决定，薄轨道不会再挤成一团。

- 角度标签改为按绘制路径的真实切线旋转，`clockwise` / `flip`
  都正确：正上正下水平、 正左正右竖直，永不倒置。新增 `minor_breaks`
  次刻度。

- 修复两个问题：多圈螺旋下”标签让位”用角度取模判断，会误删整圈之外的标签、甚至把
  标签向量清空导致 `segmentsGrob()` 报错；给 `grobTree()`
  的子元素改名会静默地 让整棵树不再绘制。

- vignette
  新增「螺旋热图」「径向柱状图与堆叠柱状图」「沿螺线画箭头」「支持哪些图层」
  四节，示例代码取自 ggplot2 官方文档。

## ggutils 0.0.1

- 首个版本。

- 内置数据 `airway_heatmap`：GEO GSE52778 的真实 RNA-seq 表达矩阵（300
  个 变异最大的基因，逐基因
  z-score，按层次聚类排序），同时带上绘图用的长表
  `df`、样本/基因注释以及示例标注 `mark` / `mark_by_set`。文档与示例直接
  `data(airway_heatmap)` 加载后画图，渲染时不再需要 `airway` 和
  `SummarizedExperiment`，两者也已从 `Suggests` 移除。

- [`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md)：ggplot2
  的 `GuideAxis` 子类，用于分类轴标签过多时按需
  显示标签、多行/多列错开、并用引导线把每个标签连回自己的刻度。

  - `which` 支持整数下标、字符标签、逻辑向量、函数四种写法；`n`
    自动等距挑 最多 n 个标签。
  - 轨道数自动：能一行放下一行（沿轴展开），标签挤在集中区域时自动分层；
    `nrow` 可强制轨道数。
  - 引导线默认 `connection_style = "diagonal"`，几何与
    [`ComplexHeatmap::anno_mark()`](https://rdrr.io/pkg/ComplexHeatmap/man/anno_mark.html)
    一致（短横线 → 斜线 → 短横线 → 文字）， `link_length`
    控制连线长度；另有 `"straight"` 与 `"elbow"`。
  - `extend = 0`（默认）保证标签不越出面板被裁切；旋转标签（`angle`）的轨道
    高度按旋转后的包围盒计算。
  - 支持 x 轴、y 轴、顶部/底部/左侧/右侧轴，以及
    `sec.axis`（如热图右侧基因 标注）。与 `facet`、`coord_flip`、`theme`
    协作。

- [`coord_radial()`](https://ggplot2.tidyverse.org/reference/coord_radial.html)（ggplot2
  \>= 3.5 / 本包要求的 ggplot2 4.0 中均可用）：

  - theta 轴（`theta = "x"` 或 `"y"`）只接受认识 `theta` aesthetic 的
    guide，
    [`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md)
    现在就是其中之一：设置
    `available_aes = c("x", "y", "theta")`，在环形坐标里把标签沿圆周排布、随角度旋转（复用
    ggplot2 的 `GuideAxisTheta` 绘制），并继续支持 `which` / `n` 选择与
    `tick = "shown"`；
  - 使用 `guides(theta = guide_axis_smart(...))` 挂载；
  - 环形坐标的标签统一采用 **circlize 风格**（参考 `circos.labels()`
    的实现）： 标签放在 label
    track、文字沿半径朝向圆心、左半边自动翻转避免倒置；连接线是 circlize
    的**三段几何**（径向短线段 → 斜线 → 径向短线段，
    `connection = FALSE` 关闭引导线）；
  - 拥挤标签按簇沿弧向展开时**以刻度簇为中心左右对称**：整簇只做整体平移，孤立
    标签保持原位、引线最短，所以第一个标签就贴在它的刻度旁边，不会被整簇拖到弧的
    一端；
  - 标签落在**匀开角度对应的弧点**上再向外偏 5 mm。刻度所在的环在 npc
    里是
    `x = cx + a·sin(θ)`、`y = cy + b·cos(θ)`（`coord_radial(start =, end =)`
    会把弧拉伸成椭圆，半圆时
    `b > a`、圆心也不在面板正中），这组参数由刻度坐标
    最小二乘拟合得到（`.ggse_theta_frame()`）。这样半圆不会像以前那样整簇朝同侧
    漂移，匀开后的标签也真的沿弧排开，而不是只转过角度、位置仍挤在原刻度上；
  - 标签在弧向上的占位按 **行盒 ×(1 + `padding`)** 计算（默认
    `padding = 0.25`），
    不再只按字形紧包围盒：否则相邻标签的笔画会贴在一起，长基因名互相穿插；
  - 引导线画在文字**下方**（同
    circlize），长标签不会被自己的引线”划掉”；
  - 新增
    `theta_side = c("outside", "inside")`：`"outside"`（默认）把标签放在
    圆外；`"inside"` 把标签贴到 `coord_radial(inner.radius =)`
    的**内圈边界**
    （适合内圈较大的环形热图，标签落在洞内，第一段引线紧贴内圈）；
  - 环形标签与 cartesian 标签一致，字号 / 颜色 / 字体 / 字重继承主题的
    `axis.text.x` / `axis.text.y`（新增测试锁定该行为）；
  - 参考手册示例新增：`theta = "x"` / `"y"`、拥挤标签沿弧匀开、半圆
    （`start`/`end`，按弧长计算环形排布）、环形热图（外侧 / 内侧
    `inner.radius = 0.62`）、环形分面（`facet_wrap`、`free_x`、每个面板一簇
    拥挤标签、分面环形热图 + `scales = "free_x"`）；测试见
    `tests/testthat/test-guide-radial.R`。

- 分面（[`facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html)
  /
  [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)）：

  - 每个面板各自建立 guide：`free_x` / `free_y`
    时只画该面板内存在的标签， `which`
    一次写全所有面板的标签即可，不存在的标签静默跳过（不再逐面板
    警告），详见 `vignettes/ggutils.Rmd` 的“与 facet 配合”一节。
  - 面板内拥挤的标签按该面板宽度自动分层，也可用 `nrow` 强制。
  - `facet_grid` 行分面共享 x 轴时 guide 只画一次；列分面共享 y 轴同理。
  - 热图分面时把 guide 挂在
    `scale_y_discrete(position = "right", guide = ...)`
    上（[`dup_axis()`](https://ggplot2.tidyverse.org/reference/sec_axis.html)
    在分面里不会逐面板绘制）。
  - 新增分面测试 `tests/testthat/test-guide-facets.R`（柱状图 facet_wrap
    / facet_grid、free 刻度逐面板选标签、面板内拥挤分层、分面热图右侧 y
    轴）， 以及示例 `inst/examples/10-facets.R`（4 张图）。

- 内置数据 `airway_heatmap`（GEO GSE52778，来自 Bioconductor
  `airway`）：

  - 一次性预处理成 300 个高变基因 × 8 个样本的行 z-score 矩阵（已按层次
    聚类排序），附带单图标注的 20 个基因 `mark` 与分面用的每组 4 个基因
    `mark_by_set`；
  - vignette 与 `inst/examples/09-heatmap-rnaseq.R` 直接用它，渲染时不再
    依赖 `airway` / `SummarizedExperiment`（两者已从 Suggests 移除），
    CI 也不再需要 Bioconductor 依赖；
  - 数据生成脚本见 `.scratch/make_data.R`（不进包），结构契约测试见
    `tests/testthat/test-data.R`。

- 底层算法（纯 R，无 Rcpp）：

  - [`smart_align()`](https://junjunlab.github.io/ggutils/reference/smart_align.md)：[`circlize::smartAlign`](https://rdrr.io/pkg/circlize/man/smartAlign.html)
    的精确移植，一维标签盒防重叠压紧。
  - [`box_arrange()`](https://junjunlab.github.io/ggutils/reference/box_arrange.md)：`ComplexHeatmap`
    的 `BoxArrange` 纯函数化移植，聚类扁平化 排布（允许乱序输入）。
  - [`smart_stack()`](https://junjunlab.github.io/ggutils/reference/smart_stack.md)：多行标签排布引擎（优先级 +
    负载均衡分行，行内保序压紧， 容量不足时丢弃而不是压扁）。

- 文档：中文 vignette（`vignette("ggutils")`）、英文 vignette
  （`vignette("ggutils-en")`）、英文 README、22 张示例图
  （`inst/examples/07-gallery.R`）。热图标注示例使用真实 GEO RNA-seq
  数据 （`airway`，GEO GSE52778，见
  `inst/examples/09-heatmap-rnaseq.R`）。

- 需要 R \>= 4.1、ggplot2 \>= 4.0.0。
