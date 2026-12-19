# Annotation tracks

## Overview

[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
adds a row or a column of annotations **beside the panel**: `"top"` /
`"bottom"` tracks align to the horizontal axis, `"left"` / `"right"`
tracks align to the vertical axis. The track is a real gtable row or
column, so it is never clipped and never overlaps the axis labels.

A track is built in two steps:

1.  [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
    creates the track: where it goes, how thick it is, which facets it
    annotates.
2.  Annotation **elements**
    ([`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
    [`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
    [`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
    [`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
    [`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md))
    are passed to
    [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
    and describe what is drawn inside it.

``` r

df <- data.frame(
  cat = factor(paste0("C", 1:6)),
  value = c(3, 6, 2, 8, 5, 1),
  group = rep(c("g1", "g2"), each = 3)
)
p <- ggplot(df, aes(cat, value)) +
  geom_col(aes(fill = group), width = 0.7)

p + anno_track("top", height = 0.6,
  anno_rect(aes(fill = group), width = 0.85)
)
```

![](annotation-tracks_files/figure-html/quick-start-1.png)

Read this plot from the inside out:

- `anno_track("top", height = 0.6, ...)` creates a 0.6 cm thick track
  above the panel;
- `anno_rect(aes(fill = group), width = 0.85)` draws one block per
  category. The positional key (`cat`) is taken from the plot’s own x
  mapping, and `aes(fill = group)` uses the plot’s fill scale, so the
  blocks have exactly the bar colours. `width` is the block width in
  data units (one category is 1 on a discrete axis).

## Track parameters: `anno_track()`

| argument | meaning |
|----|----|
| `side` | `"top"`, `"bottom"`, `"left"` or `"right"` — the side of the panel the track is attached to. |
| `...` | One or more annotation elements (see below), drawn in the order given. |
| `height` | Track thickness in cm, perpendicular to the axis. |
| `gap` | Distance between the panel and the track in cm (default `0.1`). |
| `panel` | Facet value(s) to annotate, e.g. `panel = "P2"`. `NULL` (default) annotates every panel. |
| `place` | Where to insert the track relative to the axis labels: `"inside"` (default) between the panel and the labels, `"outside"` beyond the labels (between the labels and the axis title), `"orig"` on top of the original label layer without adding a row / column. |

### Sides

`"top"` / `"bottom"` tracks align to the horizontal (x) axis and
`"left"` / `"right"` tracks to the vertical (y) axis. The example below
has categories on both axes, so every side shows a meaningful track:

``` r

df_sides <- data.frame(
  cat = factor(rep(paste0("C", 1:6), each = 3)),
  cell = factor(rep(paste0("S", 1:3), times = 6)),
  value = c(3, 6, 2, 8, 5, 1, 4, 7, 2, 5, 3, 6, 8, 1, 4, 2, 7, 5)
)
p_sides <- ggplot(df_sides, aes(cat, cell)) +
  geom_point(aes(size = value, colour = value)) +
  scale_colour_viridis_c()

p_sides +
  anno_track("top", height = 0.5,
    anno_point(aes(colour = cat), size = 2.5)) +
  anno_track("bottom", height = 0.5,
    anno_rect(aes(fill = cat), width = 0.8)) +
  anno_track("left", height = 0.5,
    anno_rect(aes(fill = cell), width = 0.8)) +
  anno_track("right", height = 0.5,
    anno_point(aes(colour = cell), size = 2.5))
```

![](annotation-tracks_files/figure-html/sides-1.png)

### Stacking, `height` and `gap`

Several tracks on the same side stack in the order they are added: on
`"top"` and `"left"` the first listed track is the outermost one; on
`"bottom"` and `"right"` the first listed track sits closest to the
panel.

``` r

p +
  anno_track("top", height = 0.5,
    anno_rect(aes(fill = group), width = 0.85)) +
  anno_track("top", height = 0.5,
    anno_point(aes(colour = group), size = 3)) +
  anno_track("bottom", height = 0.5, gap = 0.25,
    anno_text(size = 3.2))
```

![](annotation-tracks_files/figure-html/stacking-1.png)

Here the top blocks are 0.5 cm thick, the point track above them is
another 0.5 cm, and the bottom text track is separated from the panel by
a larger `gap = 0.25` cm.

### `place`: inside, outside or on the label layer

`place` controls where the track is inserted relative to the axis
labels. The three values on the same bar chart:

``` r

p + anno_track("bottom", height = 0.45, place = "inside",
  anno_point(aes(colour = group), size = 3))
```

![](annotation-tracks_files/figure-html/place-inside-1.png)

`"inside"` (default) inserts a new row between the panel and the
category labels.

``` r

p + anno_track("bottom", height = 0.45, place = "outside",
  anno_rect(aes(fill = group), width = 0.8))
```

![](annotation-tracks_files/figure-html/place-outside-1.png)

`"outside"` inserts the track beyond the labels (between the labels and
the axis title).

``` r

p + anno_track("bottom", height = 0.45, place = "orig",
  anno_rect(aes(fill = group), width = 0.85, height = 0.35, alpha = 0.5))
```

![](annotation-tracks_files/figure-html/place-orig-1.png)

`"orig"` draws directly on the original axis label layer: no row is
added (`height` of the track is ignored); the element `height` / `alpha`
control the overlay.

All three together:

``` r

p +
  anno_track("bottom", height = 0.45, place = "inside",
    anno_point(aes(colour = group), size = 3)) +
  anno_track("bottom", height = 0.45, place = "outside",
    anno_rect(aes(fill = group), width = 0.8)) +
  anno_track("bottom", height = 0.45, place = "orig",
    anno_rect(aes(fill = group), width = 0.85, height = 0.35, alpha = 0.5))
```

![](annotation-tracks_files/figure-html/place-1.png)

From the panel downwards: the points (`"inside"`) sit between the panel
and the category labels, the translucent blocks (`"orig"`) are drawn
directly on the label row, and the solid blocks (`"outside"`) sit below
the labels.

## Common interface of all elements

Every element
([`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md))
shares the same first arguments:

| argument | meaning |
|----|----|
| `mapping` | Aesthetic mapping created with [`aes()`](https://ggplot2.tidyverse.org/reference/aes.html), evaluated like a layer. The positional key defaults to the plot’s x mapping on `"top"` / `"bottom"` tracks and to the plot’s y mapping on `"left"` / `"right"` tracks. |
| `data` | Optional data frame for the mapping. Defaults to the plot data. |
| `x`, `y` | Explicit positions along the focal axis (data values or category names). `x` for horizontal tracks, `y` for vertical tracks. |
| `group` | Aggregate categories into one block per group: `TRUE` uses the plot’s mapped colour / fill / group column, a column name (e.g. `"grp"`) aggregates by that column. Also `aes(group = grp)`. |
| `inherit` | Scale inheritance: `"auto"` (default) reuses the plot’s trained scale only when the plot maps the same column to the same aesthetic; `TRUE` always tries the plot scale; `FALSE` always uses the default palette. |
| constant aesthetics | e.g. `fill = "black"`, `colour = ...`. Constants override mapped values. |

## Mapping and scale inheritance

``` r

dfm <- data.frame(
  cat = factor(paste0("C", 1:6)),
  value = c(3, 6, 2, 8, 5, 1),
  group = rep(c("g1", "g2"), each = 3),
  score = c(1, 3, 2, 5, 4, 6)
)

## 1. same column, same aesthetic -> the plot's discrete fill scale is reused
pm <- ggplot(dfm, aes(cat, value)) +
  geom_col(aes(fill = group), width = 0.7)
pm + anno_track("top", height = 0.5,
  anno_rect(aes(fill = group), width = 0.85))
```

![](annotation-tracks_files/figure-html/mapping-1.png)

``` r


## 2. a continuous column -> the plot's continuous fill scale is reused
pm2 <- ggplot(dfm, aes(cat, value)) +
  geom_col(aes(fill = score), width = 0.7) +
  scale_fill_viridis_c()
pm2 + anno_track("top", height = 0.5,
  anno_rect(aes(fill = score), width = 0.85))
```

![](annotation-tracks_files/figure-html/mapping-2.png)

In the first plot the blocks use the same red / cyan as the bars. In the
second plot the blocks follow the viridis gradient of the bars. When the
annotation maps a **different** column than the plot, `inherit = "auto"`
falls back to the default discrete palette; `inherit = TRUE` still tries
the plot scale, and `inherit = FALSE` always uses the default palette.

Annotation data can also come from a separate table keyed by the
category:

``` r

meta <- data.frame(
  cat = levels(dfm$cat),
  pathway = c("A", "A", "B", "B", "C", "C")
)
p + anno_track("top", height = 0.5,
  anno_rect(data = meta, aes(x = cat, fill = pathway), width = 0.85)
)
```

![](annotation-tracks_files/figure-html/meta-1.png)

## Elements

### `anno_rect()`: blocks

Draws one block per category (or per group). Parameters:

| argument | meaning |
|----|----|
| `width` | Block width in data units. |
| `height` | Fraction (0–1) of the track thickness the block occupies; default `1`. |
| `fill`, `colour`, `linewidth`, `linetype`, `alpha` | Block aesthetics (constant or mapped). |
| `round`, `radius` | Rounded corners; `radius` is a fraction of the shorter side. |
| `gradient`, `gradient_cols`, `gradient_n`, `rev` | Gradient fill along the focal axis: `gradient_cols` is a colour vector or a list with one ramp per block, `gradient_n` the number of steps, `rev = TRUE` reverses the direction. |
| `border`, `border_colour` | Outline around a gradient block. |
| `rotate`, `shift` | Shear the block into a parallelogram following rotated axis labels (`rotate` in degrees); `shift` adds an extra offset in npc. |

``` r

p +
  anno_track("top", height = 0.5,
    anno_rect(aes(fill = group), group = "group", width = 0.9,
              round = TRUE, radius = 0.4)) +
  anno_track("bottom", height = 0.5,
    anno_rect(aes(fill = group), group = "group", width = 0.9,
              gradient = TRUE, gradient_n = 30, border = TRUE))
```

![](annotation-tracks_files/figure-html/rect-1.png)

With rotated axis labels, `rotate` shears the blocks so they follow the
label direction:

``` r

p_rot <- p + theme(axis.text.x = element_text(angle = 45, hjust = 1))
p_rot + anno_track("bottom", height = 0.6,
  anno_rect(aes(fill = group), width = 0.9, rotate = 45, alpha = 0.6)
)
```

![](annotation-tracks_files/figure-html/rotated-1.png)

### `anno_point()`: points

| argument | meaning |
|----|----|
| `size` | Point size in mm. |
| `shape` | ggplot2 shape code (or a mapped column). |
| `colour`, `fill`, `alpha` | Point aesthetics. Shapes 21–25 use `fill` for the inside and `colour` for the border. |

``` r

p +
  anno_track("top", height = 0.5,
    anno_point(aes(colour = group, shape = group), size = 2.8)) +
  anno_track("bottom", height = 0.5,
    anno_point(aes(shape = group), size = 2.8, colour = "grey20"))
```

![](annotation-tracks_files/figure-html/point-1.png)

Shape mappings with more than six groups still get visible symbols (the
local palette has 25 shapes).

### `anno_text()`: labels

| argument | meaning |
|----|----|
| `label` | Text, or a mapped column (`aes(label = ...)`). When omitted, the category names are drawn. |
| `size` | Font size in mm. |
| `colour`, `alpha`, `family`, `fontface` | Text style. |
| `rot`, `hjust`, `vjust` | Rotation angle and justification. |
| `width` | Width of the group block the label belongs to (same meaning as in [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)), used to anchor aggregated labels at the block edge. |
| `anchor` | Anchor of an aggregated label inside its group block: `"auto"` starts at the block edge on horizontal tracks and centres on vertical tracks; `"start"`, `"center"`, `"end"` set it explicitly. |
| `offset` | Position across the track thickness: `0` next to the panel, `0.5` centre, `1` far edge. |

``` r

p +
  anno_track("top", height = 1.6,
    anno_text(aes(label = cat, colour = group), rot = 45, hjust = 0,
              anchor = "center", offset = 0.08, fontface = "bold",
              size = 3.4)) +
  anno_track("top", height = 0.5,
    anno_point(aes(colour = group, shape = group), size = 2.6))
```

![](annotation-tracks_files/figure-html/point-text-1.png)

The labels start at the centre of each block (`anchor = "center"`,
`hjust = 0`), sit just above the blocks (`offset = 0.08`), are coloured
by group and rotate 45°. The label track is 1.6 cm thick to leave room
for the rotated text.

### `anno_segment()`: segments and brackets

| argument | meaning |
|----|----|
| `width` | Segment length in data units. |
| `colour`, `linewidth`, `linetype`, `alpha` | Line style. |
| `branch` | Draw a bracket: a horizontal bar with a tick at both ends. |
| `branch_dir` | Direction of the ticks: `1` up / right, `-1` down / left. |
| `branch_len` | Tick length as a fraction of the track thickness. |
| `arrow`, `branch_arrow` | Optional [`grid::arrow()`](https://rdrr.io/r/grid/arrow.html) heads on the segment / on the bracket ticks. |

``` r

p +
  anno_track("top", height = 0.8,
    anno_segment(aes(colour = group), group = "group", width = 0.9,
                 linewidth = 2, branch = TRUE, branch_dir = 1)) +
  anno_track("bottom", height = 0.5,
    anno_segment(width = 0.7, linewidth = 2,
                 arrow = arrow(ends = "both", length = unit(0.1, "cm"))))
```

![](annotation-tracks_files/figure-html/segment-1.png)

The top track draws one bracket per group (`group = "group"`), the
bottom track draws an arrow-ended segment per category. A bracket is a
single path with mitred corners, so the joints are clean.

### `anno_triangle()`: gradient triangle

| argument | meaning |
|----|----|
| `x`, `y` | Range along the focal axis, e.g. `x = c(1, 10)` or `x = c("C1", "C10")`. |
| `type` | Orientation: `"RD"`, `"LU"`, `"RU"` or `"LD"`. |
| `fill_cols` | Gradient colours. |
| `border`, `border_colour`, `linewidth`, `linetype` | Outline. |
| `alpha`, `n_bins` | Transparency and number of gradient steps. |
| `extend` | If `TRUE`, span the whole panel along the focal axis so both ends align with the start / end of the axis (left / right on top / bottom tracks, top / bottom on left / right tracks); ignores the explicit range. |

``` r

df2 <- data.frame(
  cat = factor(paste0("C", 1:10)),
  value = 1:10,
  group = rep(c("g1", "g2"), each = 5)
)
p2 <- ggplot(df2, aes(cat, value)) + geom_col(aes(fill = group), width = 0.7)
p2 +
  anno_track("top", height = 0.5,
    anno_triangle(x = c(1, 10), type = "RD", border = TRUE)) +
  anno_track("bottom", height = 0.5,
    anno_triangle(x = c(1, 10), type = "LU",
                  fill_cols = c("steelblue", "white", "firebrick")))
```

![](annotation-tracks_files/figure-html/triangle-1.png)

## Grouping categories

`group` collapses several categories into one block. `group = "grp"` (or
`aes(group = grp)`) aggregates by that column; `group = TRUE` uses the
plot’s mapped colour / fill / group column. Positions are taken from the
panel’s actual category order, so reordered and free-facet axes stay
aligned; a warning is issued when a group is not contiguous on the axis.

``` r

p +
  anno_track("bottom", height = 0.55,
    anno_rect(aes(fill = group), group = "group", width = 0.9)) +
  anno_track("top", height = 1.2,
    anno_text(aes(label = group, group = group), anchor = "center",
              rot = 45, hjust = 0, offset = 0.08))
```

![](annotation-tracks_files/figure-html/group-1.png)

The rectangles span the three categories of each group; the text labels
are aggregated the same way and take the group name as their default
label.

## Coordinates

### Continuous axes

Numeric keys are placed at their data values:

``` r

dfc <- data.frame(x = c(1, 2, 3, 4, 5), y = c(2, 5, 3, 6, 4))
ggplot(dfc, aes(x, y)) +
  geom_point(size = 3) +
  anno_track("top", height = 0.45,
    anno_point(x = c(1, 3, 5), colour = "steelblue", size = 3)) +
  anno_track("bottom", height = 0.4,
    anno_text(x = c(1, 5), label = c("min", "max"), size = 3))
```

![](annotation-tracks_files/figure-html/continuous-1.png)

### `coord_flip()`

On a flipped plot the track follows the panel’s horizontal / vertical
axis:

``` r

p + coord_flip() +
  anno_track("left", height = 0.5,
    anno_rect(aes(fill = group), width = 0.85)) +
  anno_track("right", height = 0.5,
    anno_point(aes(colour = group), size = 2.6))
```

![](annotation-tracks_files/figure-html/flip-1.png)

### Cluster-reordered axes

When
[`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
/
[`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
reorder the axis by dendrogram leaf order, the track follows the new
order because positions come from the panel breaks:

``` r

set.seed(1)
genes <- paste0("g", 1:8)
dfh <- expand.grid(gene = factor(genes, levels = genes),
                   sample = paste0("s", 1:4))
dfh$z <- round(rnorm(nrow(dfh)), 2)
mat <- matrix(dfh$z, nrow = 8,
              dimnames = list(genes, paste0("s", 1:4)))
gene_meta <- data.frame(gene = genes, grp = rep(c("A", "B"), each = 4))

ggplot(dfh, aes(gene, sample, fill = z)) +
  geom_tile() +
  scale_fill_gradient2(low = "#2166AC", mid = "white", high = "#B2182B") +
  scale_x_cluster(mat, position = "bottom") +
  anno_track("top", height = 0.5,
    anno_rect(data = gene_meta, aes(x = gene, fill = grp),
              width = 0.9, colour = "white"))
```

![](annotation-tracks_files/figure-html/cluster-1.png)

## In-panel annotations

Annotations that belong *inside* the panel at data coordinates are
ordinary ggplot layers. They follow every scale, facet and coordinate of
the plot and their mapped aesthetics use the plot’s own scales and
legends.

| geom | draws | required positions |
|----|----|----|
| [`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md) | points | `x`, `y` |
| [`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md) | rectangles, optional rounded corners | `xmin`, `xmax`, `ymin`, `ymax` |
| [`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md) | segments and brackets | `x`, `y`, `xend`, `yend` |
| [`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md) | text labels | `x`, `y`, `label` |
| [`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md) | gradient triangle | `xmin`, `xmax`, `ymin`, `ymax` |

All of them accept `mapping` and `data` like any layer. Positions can
also be given directly as vectors (recycled to a common length);
rectangles and triangles also accept the ranges `x = c(xmin, xmax)` and
`y = c(ymin, ymax)`. Constant aesthetics (`colour`, `fill`, `alpha`, …)
override mapped values.

### Points: `geom_anno_point()`

| argument | meaning |
|----|----|
| `mapping`, `data` | Like any layer: `aes(x = ..., y = ..., colour = ...)`. |
| `x`, `y` | Explicit positions (vectors recycled to a common length). |
| `size`, `shape`, `colour`, `fill`, `alpha` | Point aesthetics. When `colour` is omitted and not mapped, points take the default discrete palette in row order. |

``` r

ggplot(dfm, aes(cat, value)) +
  geom_col(aes(fill = group), width = 0.7) +
  geom_anno_point(x = 1:6, y = c(4, 7, 3, 9, 6, 2), size = 3) +
  geom_anno_point(x = c(0.4, 6.6), y = c(1, 8), size = 3,
                  colour = "firebrick") +
  coord_cartesian(clip = "off")
```

![](annotation-tracks_files/figure-html/inpanel-1.png)

The first layer places one point per category inside the panel; the
second places two points just outside the panel (`x = 0.4` / `6.6`),
visible thanks to `clip = "off"`. Mapped aesthetics work like any layer:

``` r

ggplot(dfm, aes(cat, value)) +
  geom_col(aes(fill = group), width = 0.7) +
  geom_anno_point(data = dfm, aes(x = cat, y = score * 1.5, colour = group),
                  size = 3.2)
```

![](annotation-tracks_files/figure-html/inpanel-mapped-1.png)

### Rectangles: `geom_anno_rect()`

| argument | meaning |
|----|----|
| `xmin`, `xmax`, `ymin`, `ymax` | Rectangle bounds; `x = c(xmin, xmax)` and `y = c(ymin, ymax)` are accepted as ranges. |
| `fill`, `colour`, `linewidth`, `linetype`, `alpha` | Block aesthetics (constant or mapped; a mapped `fill` gets a legend). |
| `round`, `radius` | Rounded corners; `radius` is a fraction of the shorter side. |

``` r

ggplot(dfm, aes(cat, value)) +
  geom_col(aes(fill = group), width = 0.7) +
  geom_anno_rect(x = c(1, 3), y = c(2, 8), fill = "gold", alpha = 0.25,
                 round = TRUE, radius = 0.2) +
  geom_anno_rect(xmin = 4, xmax = 6, ymin = 0, ymax = 6,
                 fill = NA, colour = "firebrick", linewidth = 0.8) +
  geom_anno_text(x = c(2, 5), y = c(8.6, 6.6),
                 label = c("group 1", "group 2"), size = 3.2)
```

![](annotation-tracks_files/figure-html/inpanel-rect-1.png)

### Segments and brackets: `geom_anno_segment()`

| argument | meaning |
|----|----|
| `x`, `y`, `xend`, `yend` | Segment end points. |
| `colour`, `linewidth`, `linetype`, `alpha` | Line style. |
| `arrow` | Optional [`grid::arrow()`](https://rdrr.io/r/grid/arrow.html) heads on the segment. |
| `branch` | Draw a bracket: ticks at both ends joined by the segment (for horizontal / vertical segments). |
| `branch_dir` | Direction of the ticks: `1` up / right, `-1` down / left. |
| `branch_len` | Tick length in cm. |
| `branch_arrow` | Optional [`grid::arrow()`](https://rdrr.io/r/grid/arrow.html) heads on the bracket ticks. |

``` r

ggplot(dfm, aes(cat, value)) +
  geom_col(aes(fill = group), width = 0.7) +
  geom_anno_segment(x = c(1, 4), xend = c(3, 6), y = 9, yend = 9,
                    branch = TRUE, branch_dir = -1, branch_len = 0.2,
                    colour = "grey20", linewidth = 1) +
  geom_anno_text(x = c(2, 5), y = c(9.5, 9.5), label = c("g1", "g2"),
                 size = 3.2)
```

![](annotation-tracks_files/figure-html/inpanel-segment-1.png)

### Text: `geom_anno_text()`

| argument | meaning |
|----|----|
| `label` | Text, or a mapped column (`aes(label = ...)`). |
| `size` | Font size in mm. |
| `colour`, `alpha`, `family`, `fontface` | Text style. |
| `angle`, `hjust`, `vjust` | Rotation (degrees) and justification. |
| `lineheight` | Line height of multi-line text. |

``` r

ggplot(dfm, aes(cat, value)) +
  geom_col(aes(fill = group), width = 0.7) +
  geom_anno_text(x = 1:6, y = c(4, 7, 3, 9, 6, 2) + 0.7,
                 label = c("4", "7", "3", "9", "6", "2"), size = 3,
                 colour = "grey20")
```

![](annotation-tracks_files/figure-html/inpanel-text-1.png)

### Gradient triangle: `geom_anno_triangle()`

| argument | meaning |
|----|----|
| `xmin`, `xmax`, `ymin`, `ymax` | Bounding box of the triangle; `x = c(xmin, xmax)` and `y = c(ymin, ymax)` are accepted as ranges. |
| `type` | Orientation: `"RD"`, `"LU"`, `"RU"` or `"LD"`. |
| `fill_cols` | Gradient colours (one colour vector, or a list with one per triangle). |
| `border`, `border_colour`, `linewidth`, `linetype` | Outline. |
| `alpha`, `n_bins` | Transparency and number of gradient steps. |

``` r

ggplot(dfm, aes(cat, value)) +
  geom_col(aes(fill = group), width = 0.7) +
  geom_anno_triangle(x = c(1, 6), y = c(8.5, 10.5), type = "RD",
                     fill_cols = c("steelblue", "white", "firebrick"),
                     border = TRUE, alpha = 0.8)
```

![](annotation-tracks_files/figure-html/inpanel-triangle-1.png)

## Worked example: a marker dot plot

The examples in this section annotate a real dot plot shipped with the
package, `pbmc3k_dotplot`: marker genes measured in 9 PBMC cell types
with `avg_expression` (colour) and `pct_expressed` (size). To keep the
figures readable we keep the two strongest marker genes of every cell
type (18 genes), give each gene the cell type it marks as its `class`,
and group the cell types into three lineages (`cellGroup`).

### Data and basic plot

``` r

data(pbmc3k_dotplot)
dot <- pbmc3k_dotplot

## two strongest marker genes per cell type -> 18 genes, 9 classes
top_genes <- do.call(rbind, lapply(split(dot, dot$celltype), function(d) {
  d <- d[order(-d$avg_exp_scaled), ]
  data.frame(gene = d$gene[1:2], class = as.character(d$celltype[1]),
             stringsAsFactors = FALSE)
}))
ct_levels <- c("Naive CD4 T", "Memory CD4 T", "CD8 T",
               "CD14+ Mono", "FCGR3A+ Mono", "DC",
               "B", "NK", "Platelet")
top_genes$class <- factor(top_genes$class, levels = ct_levels)
top_genes <- top_genes[order(top_genes$class), ]

## three lineages, contiguous on the y axis
lineage <- c(
  "Naive CD4 T" = "T cells", "Memory CD4 T" = "T cells", "CD8 T" = "T cells",
  "CD14+ Mono" = "Myeloid", "FCGR3A+ Mono" = "Myeloid", "DC" = "Myeloid",
  "B" = "Other", "NK" = "Other", "Platelet" = "Other"
)
dot <- dot[dot$gene %in% top_genes$gene, ]
dot$celltype <- factor(as.character(dot$celltype), levels = ct_levels)
dot$cellGroup <- factor(lineage[as.character(dot$celltype)],
                        levels = c("T cells", "Myeloid", "Other"))
dot$gene <- factor(as.character(dot$gene), levels = top_genes$gene)
dot$class <- factor(top_genes$class[match(as.character(dot$gene), top_genes$gene)],
                    levels = ct_levels)

p_dot <- ggplot(dot, aes(gene, celltype)) +
  geom_point(aes(colour = avg_expression, size = pct_expressed), shape = 16) +
  scale_colour_gradient2(low = "white", mid = "#EB1D36", high = "#990000",
                         midpoint = 5, name = "Mean expression") +
  scale_size(range = c(1, 8), name = "Percent expressed") +
  labs(x = NULL, y = NULL) +
  theme_bw(base_size = 13) +
  theme(panel.grid = element_blank(),
        aspect.ratio = 0.55,
        axis.text = element_text(colour = "black"),
        axis.text.x = element_text(angle = 90, hjust = 1, vjust = 0.5,
                                   face = "italic"),
        plot.margin = margin(t = 0.6, r = 0.6, b = 0.4, l = 0.4, unit = "cm"))
p_dot
```

![](annotation-tracks_files/figure-html/dot-data-1.png)

`p_dot` maps `gene` on x and `celltype` on y. Annotation tracks take
their positional key from these mappings, so a `"top"` / `"bottom"`
track is aligned to the genes and a `"left"` / `"right"` track to the
cell types. The `class` and `cellGroup` columns are the grouping
variables used below; the main plot maps `avg_expression` to `colour`,
so an annotation mapping `class` to `fill` or `colour` uses the default
discrete palette (`inherit = "auto"` only reuses a plot scale for the
same column and aesthetic).

### Annotating with segments

[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
draws one segment per category. With `group = "class"` the categories of
one class are merged into a single bracket spanning the class,
`branch = TRUE` adds a tick at both ends (`branch_dir = -1` points the
ticks towards the panel), and `aes(colour = class)` colours the brackets
by class.

``` r

p_dot +
  anno_track("top", height = 2.6,
    anno_text(aes(label = class, colour = class, group = class),
              rot = 45, hjust = 0, anchor = "center", offset = 0.06,
              size = 3.4, fontface = "bold", width = 0.5)) +
  anno_track("top", height = 0.45,
    anno_segment(aes(colour = class), group = "class", width = 0.5,
                 linewidth = 2, branch = TRUE, branch_dir = -1))
```

![](annotation-tracks_files/figure-html/dot-segment-top-1.png)

The text track is added first so it sits above the segment track (on
`"top"` the first track is the outermost one). The text `width` matches
the segment `width`; `anchor = "center"` puts the anchor at the middle
of the bracket, `hjust = 0` starts the rotated label there,
`offset = 0.06` places it just above the segments, and `height = 2.6`
leaves room for the 45° rotation.

The same idea on the vertical axis annotates the cell types:

``` r

p_dot +
  anno_track("left", height = 0.45,
    anno_segment(aes(colour = cellGroup), group = "cellGroup", width = 0.5,
                 linewidth = 2)) +
  anno_track("left", height = 1.3,
    anno_text(aes(label = cellGroup, group = cellGroup), rot = 90,
              size = 3.2))
```

![](annotation-tracks_files/figure-html/dot-segment-left-1.png)

On a `"left"` track the default `anchor = "auto"` centres an aggregated
label along its block, so the rotated lineage names sit in the middle of
each bracket.

### Annotating with blocks

[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)
with `group = "class"` draws one block per class. Useful options are
`round = TRUE` / `radius` for rounded corners, `alpha` for transparency
and `colour` / `linewidth` for the border.

``` r

p_dot +
  anno_track("top", height = 2.6,
    anno_text(aes(label = class, colour = class, group = class),
              rot = 45, hjust = 0, anchor = "center", offset = 0.06,
              size = 3.4, fontface = "bold")) +
  anno_track("top", height = 0.5,
    anno_rect(aes(fill = class), group = "class", width = 0.8))
```

![](annotation-tracks_files/figure-html/dot-rect-top-1.png)

``` r

p_dot +
  anno_track("top", height = 0.5,
    anno_rect(aes(fill = class), group = "class", width = 0.8,
              round = TRUE, radius = 0.5)) +
  anno_track("bottom", height = 0.5,
    anno_rect(aes(fill = class), group = "class", width = 0.8, alpha = 0.35))
```

![](annotation-tracks_files/figure-html/dot-rect-round-1.png)

``` r

p_dot +
  anno_track("left", height = 0.6,
    anno_rect(aes(fill = cellGroup), group = "cellGroup", width = 0.8,
              alpha = 0.3)) +
  anno_track("left", height = 1.3,
    anno_text(aes(label = cellGroup, group = cellGroup), rot = 90, size = 3.2))
```

![](annotation-tracks_files/figure-html/dot-rect-left-1.png)

### Gradient blocks

A gradient block fills a grouped block with a gradient along the focal
axis (the `gradient` arguments of
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)).
`gradient = TRUE` uses a ramp from white to the block colour,
`rev = TRUE` reverses it, `border = TRUE` adds an outline, and
`gradient_cols` accepts either one colour ramp (used for every block) or
a list with one ramp per block.

``` r

p_dot +
  anno_track("bottom", height = 0.5,
    anno_rect(aes(fill = class), group = "class", width = 0.8,
              gradient = TRUE, border = TRUE))
```

![](annotation-tracks_files/figure-html/gradient-blocks-1.png)

``` r

p_dot +
  anno_track("left", height = 0.6,
    anno_rect(aes(fill = cellGroup), group = "cellGroup", width = 0.8,
              gradient = TRUE, border = TRUE, rev = TRUE,
              gradient_cols = list(
                colorRampPalette(c("#FFFFFF", "#A6CDE2", "#1E78B4"))(9),
                colorRampPalette(c("#FFFFFF", "#74C476", "#34A047"))(9),
                colorRampPalette(c("#FFFFFF", "#F59899", "#E11E26"))(9))))
```

![](annotation-tracks_files/figure-html/gradient-left-1.png)

### Rotated blocks

When the axis labels are rotated, `rotate` shears each block into a
parallelogram with the same angle so it follows the labels. On a `"top"`
track the edge next to the panel stays on the category and the far edge
leans right; on a `"bottom"` track the far edge leans left. The shear is
computed at draw time from the physical size of the track cell, so the
angle stays right whatever the figure size; `shift` adds an extra offset
in npc if needed.

``` r

p_dot_top <- p_dot + scale_x_discrete(position = "top") +
  theme(axis.text.x = element_text(angle = 60, hjust = 0))
p_dot_top +
  anno_track("top", height = 0.8,
    anno_rect(aes(fill = class), group = "class", width = 0.8,
              rotate = 60, alpha = 0.5))
```

![](annotation-tracks_files/figure-html/dot-rot-top-1.png)

``` r

p_dot_bot <- p_dot +
  theme(axis.text.x = element_text(angle = 45, hjust = 1, vjust = 1))
p_dot_bot +
  anno_track("bottom", height = 0.8,
    anno_rect(aes(fill = class), group = "class", width = 0.8,
              rotate = 45, alpha = 0.5))
```

![](annotation-tracks_files/figure-html/dot-rot-bottom-1.png)

### Annotating with points

[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md)
draws one point per category. Mapping `shape` and `colour` to the group
shows the class of each gene by colour and by symbol; the local shape
palette has 25 shapes, so more than six groups still get distinct
symbols.

``` r

p_dot +
  anno_track("top", height = 2.6,
    anno_text(aes(label = class, colour = class, group = class),
              rot = 45, hjust = 0, anchor = "center", offset = 0.06,
              size = 3.4, fontface = "bold")) +
  anno_track("top", height = 0.45,
    anno_point(aes(colour = class, shape = class), size = 2.2))
```

![](annotation-tracks_files/figure-html/dot-point-top-1.png)

``` r

p_dot +
  anno_track("left", height = 0.45,
    anno_point(aes(colour = cellGroup, shape = cellGroup), size = 2.4))
```

![](annotation-tracks_files/figure-html/dot-point-left-1.png)

### Annotating with a gradient triangle

[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md)
spans a range of the focal axis and fills it with a gradient clipped to
the triangle. `type` picks the orientation (`"RD"`, `"LU"`, `"RU"`,
`"LD"`), `fill_cols` the gradient colours, `border = TRUE` adds an
outline and `n_bins` controls the number of gradient steps.

``` r

ramp <- colorRampPalette(c("steelblue", "white", "firebrick"))(10)
p_dot +
  anno_track("top", height = 0.5,
    anno_triangle(x = c(1, 18), type = "RD")) +
  anno_track("top", height = 0.5,
    anno_triangle(x = c(1, 18), type = "LD", border = TRUE, linewidth = 0.3,
                  fill_cols = ramp))
```

![](annotation-tracks_files/figure-html/dot-triangle-top-1.png)

``` r

p_dot +
  anno_track("bottom", height = 0.5,
    anno_triangle(extend = TRUE, type = "RU", border = TRUE, linewidth = 0.3,
                  fill_cols = ramp))
```

![](annotation-tracks_files/figure-html/dot-triangle-bottom-1.png)

With `extend = TRUE` the triangle spans the whole panel along the focal
axis, so its two ends line up with the start and end of the x axis
instead of the first / last category centre (the top example above uses
the explicit range `x = c(1, 18)` for comparison). The range can also be
given as category names, e.g. `x = c("CCR7", "RP11-879F14.2")` for the
first and last gene.

### In-panel points: a correlation matrix

Points that belong inside the panel are added with
[`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md),
an ordinary layer that takes data coordinates. The example below draws
the upper triangle of the `mtcars` correlation matrix and marks two
diagonals with
[`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md);
the second call places points just outside the panel, visible because
the plot has `clip = "off"`.

``` r

data(mtcars)
m <- cor(mtcars)
rn <- rownames(m); cn <- colnames(m)
grid_m <- expand.grid(variable = cn, y = rn, stringsAsFactors = FALSE)
i_row <- match(grid_m$y, rn); i_col <- match(grid_m$variable, cn)
grid_m$value <- m[cbind(i_row, i_col)]
grid_m <- grid_m[i_row >= i_col, ]
grid_m$variable <- factor(grid_m$variable, levels = cn)
grid_m$y <- factor(grid_m$y, levels = rev(rn))

ggplot(grid_m) +
  geom_tile(aes(x = variable, y = y), fill = "white", colour = "black") +
  geom_point(aes(x = variable, y = y, fill = value, size = value),
             shape = 21, colour = "black") +
  scale_fill_gradientn(colours = colorRampPalette(c("#F6E3C5", "#A0D995", "#4CACBC"))(10)) +
  scale_size(range = c(7, 14)) +
  labs(x = NULL, y = NULL) +
  theme_minimal(base_size = 15) +
  theme(panel.grid = element_blank(), aspect.ratio = 1,
        axis.text.x = element_text(angle = 45, hjust = 1),
        plot.margin = margin(t = 1.5, unit = "cm")) +
  coord_cartesian(clip = "off") +
  geom_anno_point(x = 1:11, y = 12:2, size = 5.5) +
  geom_anno_point(x = -0.8, y = 1:11, size = 5.5)
```

![](annotation-tracks_files/figure-html/dot-mtcars-1.png)

`x = 1:11, y = 12:2` marks the diagonal just above the diagonal line
(the variables are discrete, numbered from 1); `x = -0.8` sits left of
the first column. Without a `colour` mapping the points take the default
discrete palette in row order; mapped aesthetics work as in any layer,
e.g. `geom_anno_point(data = df, aes(x = x, y = y, colour = g))`.

## Facets

Every track is resolved panel by panel, so
[`facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html)
/
[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
with free scales work directly. `panel =` restricts a track to one facet
value.

``` r

df3 <- data.frame(
  cat = factor(c(paste0("A", 1:5), paste0("B", 1:5))),
  value = c(3, 5, 2, 6, 4, 7, 1, 4, 8, 2),
  panel = rep(c("P1", "P2"), each = 5),
  grp = rep(c("g1", "g1", "g2", "g2", "g2"), 2)
)
pf <- ggplot(df3, aes(cat, value)) +
  geom_col(aes(fill = grp), width = 0.7) +
  facet_wrap(~ panel, scales = "free_x")

pf +
  anno_track("top", height = 0.5,
    anno_rect(aes(fill = grp), group = "grp", width = 0.9)) +
  anno_track("top", height = 0.45, panel = "P2",
    anno_text(size = 2.8))
```

![](annotation-tracks_files/figure-html/facets-1.png)

The block track is drawn on both panels (each with its own categories),
while the text track only appears on panel `"P2"`.

### Worked facet examples: the marker dot plot

When a plot is facetted, every track is resolved panel by panel. The
first facet below splits the cell types into the three lineages
(`facet_wrap(~ cellGroup, ncol = 1, scales = "free_y")`), the second
splits the genes by class
(`facet_wrap(~ class, nrow = 1, scales = "free_x")`). `panel =`
restricts a track to one facet value; a track without `panel` is drawn
on every panel using that panel’s own categories.

#### Basic faceted plot

``` r

p_facet <- p_dot + theme(aspect.ratio = NULL) +
  facet_wrap(~ cellGroup, ncol = 1, scales = "free_y", strip.position = "right")
p_facet
```

![](annotation-tracks_files/figure-html/facet-dot-basic-1.png)

#### Annotating with points

``` r

p_facet +
  anno_track("top", height = 0.45, panel = "T cells",
    anno_point(aes(colour = class), size = 2)) +
  anno_track("bottom", height = 0.45, panel = "Other",
    anno_point(aes(colour = class), size = 2))
```

![](annotation-tracks_files/figure-html/facet-dot-point-1.png)

The top track is drawn only on the `"T cells"` panel and the bottom
track only on the `"Other"` panel. With `scales = "free_y"` each panel
has its own three cell types, and the left / right tracks are resolved
per panel.

Facetting the other way, by gene class, gives one panel per class:

``` r

p_facet_class <- p_dot + theme(aspect.ratio = NULL) +
  facet_wrap(~ class, nrow = 1, scales = "free_x",
             labeller = label_wrap_gen(width = 8)) +
  theme(strip.text = element_text(size = 6.5))
p_facet_class +
  anno_track("left", height = 0.5, panel = "Naive CD4 T",
    anno_point(aes(colour = cellGroup, shape = cellGroup), size = 2))
```

![](annotation-tracks_files/figure-html/facet-dot-point-class-1.png)

#### Annotating with segments

``` r

p_facet +
  anno_track("top", height = 2.6, panel = "T cells",
    anno_text(aes(label = class, colour = class, group = class),
              rot = 45, hjust = 0, anchor = "center", offset = 0.06,
              size = 3.2, fontface = "bold")) +
  anno_track("top", height = 0.5, panel = "T cells",
    anno_segment(aes(colour = class), group = "class", width = 0.8,
                 linewidth = 2,
                 arrow = arrow(ends = "both", length = unit(0.12, "cm"))))
```

![](annotation-tracks_files/figure-html/facet-dot-segment-1.png)

``` r

p_facet_class +
  anno_track("left", height = 0.5, panel = "Naive CD4 T",
    anno_segment(aes(colour = cellGroup), group = "cellGroup", width = 0.8,
                 linewidth = 2, branch = TRUE, branch_len = 0.45,
                 branch_arrow = arrow(length = unit(0.12, "cm"))))
```

![](annotation-tracks_files/figure-html/facet-dot-segment-left-1.png)

#### Annotating with blocks

``` r

p_facet +
  anno_track("top", height = 2.6, panel = "T cells",
    anno_text(aes(label = class, colour = class, group = class),
              rot = 45, hjust = 0, anchor = "center", offset = 0.06,
              size = 3.2, fontface = "bold")) +
  anno_track("top", height = 0.5, panel = "T cells",
    anno_rect(aes(fill = class), group = "class", width = 0.8)) +
  anno_track("bottom", height = 0.5, panel = "Other",
    anno_rect(aes(fill = class), group = "class", width = 0.9, alpha = 0.5))
```

![](annotation-tracks_files/figure-html/facet-dot-rect-1.png)

``` r

p_facet_class +
  anno_track("left", height = 0.6, panel = "Naive CD4 T",
    anno_rect(aes(fill = cellGroup), group = "cellGroup", width = 0.9,
              alpha = 0.3))
```

![](annotation-tracks_files/figure-html/facet-dot-rect-left-1.png)

A gradient block on a faceted plot (only the first panel is annotated):

``` r

p_facet_class +
  anno_track("left", height = 0.6, panel = "Naive CD4 T",
    anno_rect(aes(fill = cellGroup), group = "cellGroup", width = 0.9,
              gradient = TRUE, border = TRUE, rev = TRUE))
```

![](annotation-tracks_files/figure-html/gradient-facet-1.png)

#### Annotating with a gradient triangle

``` r

p_facet +
  anno_track("top", height = 0.5, panel = "T cells",
    anno_triangle(x = c(1, 18), type = "RD", border = TRUE,
                  fill_cols = c("steelblue", "white", "firebrick")))
```

![](annotation-tracks_files/figure-html/facet-dot-triangle-1.png)

### `facet_grid()` scales

[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
frees scales per row / column (`"free_x"`, `"free_y"`) or per panel
(`"free"`). Every track is resolved against the panel it is drawn on, so
annotations follow each panel’s own axis range and categories.

``` r

grid_df <- expand.grid(
  cat = factor(paste0("C", 1:5)),
  row = factor(c("R1", "R2")),
  col = factor(c("K1", "K2"))
)
grid_df$value <- round(
  as.numeric(grid_df$cat) * ifelse(grid_df$row == "R1", 2, 6) +
    ifelse(grid_df$col == "K1", 0.5, 1.5) * as.numeric(grid_df$row == "R2"), 1
)
p_grid <- ggplot(grid_df, aes(cat, value)) +
  geom_col(aes(fill = row), width = 0.7) +
  theme(legend.position = "none")
```

#### `scales = "fixed"`

All panels share the x and y ranges; the top blocks align to the same
categories in every panel.

``` r

p_grid + facet_grid(row ~ col, scales = "fixed") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = cat), width = 0.8))
```

![](annotation-tracks_files/figure-html/facet-grid-bar-fixed-1.png)

#### `scales = "free_y"`

The y range is free per row while the x axis stays shared; the top track
still aligns to the categories.

``` r

p_grid + facet_grid(row ~ col, scales = "free_y") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = cat), width = 0.8))
```

![](annotation-tracks_files/figure-html/facet-grid-bar-free-y-1.png)

#### `scales = "free_x"`

Here the columns hold different categories, so the x range is free per
column and each panel’s top track uses its own categories.

``` r

grid_df2 <- grid_df[
  (grid_df$col == "K1" & grid_df$cat %in% c("C1", "C2", "C3")) |
  (grid_df$col == "K2" & grid_df$cat %in% c("C3", "C4", "C5")), ]
p_grid2 <- ggplot(grid_df2, aes(cat, value)) +
  geom_col(aes(fill = row), width = 0.7) +
  theme(legend.position = "none")
p_grid2 + facet_grid(row ~ col, scales = "free_x") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = cat), width = 0.8)) +
  anno_track("top", height = 0.4,
    anno_point(aes(colour = cat), size = 2.2))
```

![](annotation-tracks_files/figure-html/facet-grid-bar-free-x-1.png)

#### `scales = "free"`

Both x and y are free per panel; each panel gets its own tracks.

``` r

p_grid2 + facet_grid(row ~ col, scales = "free") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = cat), width = 0.8)) +
  anno_track("top", height = 0.4,
    anno_point(aes(colour = cat), size = 2.2))
```

![](annotation-tracks_files/figure-html/facet-grid-bar-free-1.png)

### `facet_grid()` with the dot plot data

[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
lays panels out in rows and columns and can free scales per row / column
(`"free_x"`, `"free_y"`) or per panel (`"free"`). Using the marker dot
plot above, we classify the cell types into three lineages (`cellGroup`)
and the genes into three groups by the lineage of the cell type they
mark (`gene_group`).

``` r

dot_grid <- dot
dot_grid$gene_group <- factor(
  lineage[as.character(dot_grid$class)],
  levels = c("T cells", "Myeloid", "Other"),
  labels = c("T-cell markers", "Myeloid markers", "Other markers")
)
p_dot_grid <- ggplot(dot_grid, aes(gene, celltype)) +
  geom_point(aes(colour = avg_expression, size = pct_expressed), shape = 16) +
  scale_colour_gradient2(low = "white", mid = "#EB1D36", high = "#990000",
                         midpoint = 5, name = "Mean expression") +
  scale_size(range = c(1, 5), name = "Percent expressed") +
  labs(x = NULL, y = NULL) +
  theme_bw(base_size = 11) +
  theme(panel.grid = element_blank(),
        axis.text = element_text(colour = "black"),
        axis.text.x = element_text(angle = 90, hjust = 1, vjust = 0.5,
                                   face = "italic", size = 7),
        strip.text = element_text(size = 8))
```

#### `scales = "fixed"`

Every panel keeps the full shared axes (all 18 genes and 9 cell types);
the top track spans all 9 gene classes in every panel.

``` r

p_dot_grid + facet_grid(cellGroup ~ gene_group, scales = "fixed") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = class), group = "class", width = 0.9))
```

![](annotation-tracks_files/figure-html/facet-grid-fixed-1.png)

#### `scales = "free_x"`

x is free per column: each column shows only its 6 genes, and the top
track only the 3 classes of that column.

``` r

p_dot_grid + facet_grid(cellGroup ~ gene_group, scales = "free_x") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = class), group = "class", width = 0.9))
```

![](annotation-tracks_files/figure-html/facet-grid-free-x-1.png)

#### `scales = "free_y"`

y is free per row: each row shows only its 3 cell types while x stays
shared.

``` r

p_dot_grid + facet_grid(cellGroup ~ gene_group, scales = "free_y") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = class), group = "class", width = 0.9))
```

![](annotation-tracks_files/figure-html/facet-grid-free-y-1.png)

#### `scales = "free"`

Both axes are free per panel: each panel shows only its 6 genes x 3 cell
types, and its top track only its own 3 classes.

``` r

p_dot_grid + facet_grid(cellGroup ~ gene_group, scales = "free") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = class), group = "class", width = 0.9))
```

![](annotation-tracks_files/figure-html/facet-grid-free-1.png)

#### Annotating the x axis, the y axis or both

With a discrete axis on both sides of
[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html),
a track can annotate the genes on the x axis (`"top"` / `"bottom"`), the
cell types on the y axis (`"left"` / `"right"`), or both at once.

**x axis only** — `facet_grid(. ~ gene_group)` puts the gene groups in
columns; the top track follows each column’s own 6 genes:

``` r

p_dot_grid + facet_grid(. ~ gene_group, scales = "free_x") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = class), group = "class", width = 0.9))
```

![](annotation-tracks_files/figure-html/facet-grid-xy-x-1.png)

**y axis only** — `facet_grid(cellGroup ~ .)` puts the cell lineages in
rows; the left track follows each row’s 3 cell types:

``` r

p_dot_grid + facet_grid(cellGroup ~ ., scales = "free_y") +
  anno_track("left", height = 0.5,
    anno_rect(aes(fill = cellGroup), group = "cellGroup", width = 0.9))
```

![](annotation-tracks_files/figure-html/facet-grid-xy-y-1.png)

**both sides** — combine a top track for the genes with a left track for
the cell types. A left track is inserted for every panel by default, so
in a grid with several columns restrict it to the leftmost column with
`panel =`; then the y annotation appears once per row at the left edge,
aligned with that row’s cell types:

``` r

p_dot_grid + facet_grid(cellGroup ~ gene_group, scales = "free") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = class), group = "class", width = 0.9)) +
  anno_track("left", height = 0.5, panel = "T-cell markers",
    anno_rect(aes(fill = cellGroup), group = "cellGroup", width = 0.9))
```

![](annotation-tracks_files/figure-html/facet-grid-xy-both-1.png)

## Notes

- [`coord_radial()`](https://ggplot2.tidyverse.org/reference/coord_radial.html)
  is not supported by annotation tracks yet (a clear error is raised).
- A gradient block or triangle is drawn along the focal axis; the track
  `height` sets its thickness.
- `place = "orig"` draws on the label layer of that side; if the side
  has no axis labels (for example `"top"` while the x labels are at the
  bottom), the overlay lands in the empty label cell.
