# Annotation tracks

## Overview

| Task | Start here |
|----|----|
| Position and stack tracks | [Track parameters](#track-options) |
| Show values or a tree | [Bars](#bar-track) and [dendrograms](#tree-track) |
| Add a plot or enlarge a region | [Embedded plots](#embedded-plots) and [zoomed insets](#zoomed-insets) |
| Draw inside the data panel | [In-panel annotations](#in-panel-annotations) |
| Select or connect panels | [Facets](#facets) |

[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
adds a row or a column of annotations **beside the panel**: `"top"` /
`"bottom"` tracks align to the horizontal axis, `"left"` / `"right"`
tracks align to the vertical axis. Each track gets a gtable row or
column unless `place = "orig"` draws the annotation over the axis
labels.

A track is built in two steps:

1.  [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
    creates the track: where it goes, how thick it is, which facets it
    annotates.
2.  Annotation **elements**
    ([`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
    [`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
    [`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
    [`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
    [`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md),
    [`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
    [`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md),
    [`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
    and
    [`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md))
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
| `panel` | Facet value(s) to annotate, e.g. `panel = "P2"`. `NULL` (default) annotates every panel. In a two-dimensional [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html) use one facet value to anchor a track to a row or column (e.g. `panel = "T-cell markers"`); with `place = "inside"` on a panel without labels on that side, the track is inserted between two panels. |
| `place` | Where to insert the track relative to the axis labels: `"inside"` (default) between the panel and the labels, `"outside"` beyond the labels (between the labels and the axis title), `"orig"` on top of the original label layer without adding a row / column. |
| `across` | If `TRUE`, rows sharing the same `group` are connected into one cross-facet annotation spanning several panels; works with [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md), [`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md) and [`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md). `FALSE` (default) resolves every panel independently. |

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
    anno_point(aes(colour = cell), size = 2.5)) +
  ## four annotation legends plus the plot's own legends: lay the legend box
  ## out in columns so every legend stays complete
  theme(legend.box = "horizontal")
```

![](annotation-tracks_files/figure-html/sides-1.png)

Each colour track adds its own standard legend by default. With four
tracks plus the plot’s `value` legends there are several legends at
once, so here the legend box is laid out horizontally
(`theme(legend.box = "horizontal")`) as multiple columns instead of one
tall stack; otherwise a tall stack can be clipped by the figure height.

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

Every element except
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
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

[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
is the exception: it embeds an existing plot object into the track cell,
so it needs no positional key, data or mapping.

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
| `show.legend` | Draw a standard ggplot2 legend for the mapped or manual colour / fill aesthetics (default `TRUE`); see “Legends” below. |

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

### `anno_bar()`: bars

Use `anno_bar(aes(value = score))` to draw a non-negative numeric
column. Set a common `max` when comparing lengths across panels.

Draws one variable-length bar per category inside a track. On `"left"` /
`"right"` tracks bars grow horizontally; on `"top"` / `"bottom"` tracks
they grow vertically.

| argument | meaning |
|----|----|
| `value` | Numeric bar length, or a mapped column (`aes(value = ...)`). |
| `max` | Maximum value mapped to the full track thickness; `NULL` (default) uses the largest `value` in the panel. |
| `direction` | Where bars start across the track thickness: `"panel"` (default, next to the panel), `"far"` (far edge) or `"center"`. |
| `width` | Bar thickness along the focal axis (same meaning as in [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)). |
| `fill`, `colour`, `linewidth`, `linetype`, `alpha` | Bar aesthetics (constant or mapped). |
| `show.legend` | Draw a standard ggplot2 legend for the mapped or manual aesthetics (default `TRUE`). |

``` r

p +
  anno_track("right", height = 1.2,
    anno_bar(aes(fill = group), value = c(1, 3, 2, 6, 4, 5),
             max = 6, width = 0.7)) +
  anno_track("left", height = 1.2,
    anno_bar(value = c(6, 5, 4, 3, 2, 1), max = 6, width = 0.7,
             direction = "far", fill = "#4C78A8"))
```

![](annotation-tracks_files/figure-html/bar-1.png)

### `anno_tree()`: dendrograms

Draws a hierarchical clustering dendrogram inside a track. Unlike
[`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
/
[`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md),
the tree is a **track element**: it can sit at any depth among other
tracks, be combined with blocks / labels / bars, and be drawn per group.
The tree is built directly in the track cell, no embedded ggplot needed.

| argument | meaning |
|----|----|
| `x`, `data` | An `hclust`, `dist`, matrix / data frame, or list of `hclust` objects. If both are `NULL`, the clustering matrix is derived automatically from the plot’s own data and aesthetic mapping (same as `scale_x/y_cluster()` without `data`). |
| `method`, `dist_method` | Linkage method for [`hclust()`](https://rdrr.io/r/stats/hclust.html) (default `"complete"`) and distance for [`dist()`](https://rdrr.io/r/stats/dist.html) (default `"euclidean"`), used when `x` is not already an `hclust`. |
| `by` | Which margin of a matrix to cluster: `"auto"` (default) clusters rows on `"left"` / `"right"` tracks and columns on `"top"` / `"bottom"` tracks; `"rows"` / `"cols"` override. |
| `group` | Split into groups and draw one tree per group. A vector for a matrix, group names for an `hclust` list, or a **column name** in the plot data when `x` is derived from the plot. |
| `colours` | One colour, one per tree, or a named vector matched to `group` names. |
| `leaf_pos` | Optional named numeric vector of leaf positions in npc along the focal axis; by default leaf labels are matched to the panel’s discrete breaks. |
| `linewidth` | Branch line width in points (matching [`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)’s `lwd`; default `0.7`). |
| `padding` | Fraction of track thickness kept free at the far side (default `0.05`). |
| `reorder` | If `TRUE` (default), reorder the focal discrete axis to the clustering leaf order; `FALSE` keeps the current axis order (or `leaf_pos`). |

The tree clusters the categories of the **focal axis** of its track:
left / right tracks cluster the y categories (rows), top / bottom tracks
cluster the x categories (columns). With
[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html)
the axes swap accordingly. Use `by` to force the other margin when
passing a matrix.

``` r

set.seed(1)
genes <- paste0("g", 1:8)
dfh <- expand.grid(gene = factor(genes, levels = genes),
                   sample = paste0("s", 1:4))
dfh$z <- round(rnorm(nrow(dfh)), 2)
dfh$grp <- rep(c("A", "B"), each = 4)

ph <- ggplot(dfh, aes(sample, gene, fill = z)) +
  geom_tile() +
  scale_fill_gradient2(low = "#2166AC", mid = "white", high = "#B2182B") +
  labs(x = NULL, y = NULL)

## no matrix passed: derived from ph's data + mapping, axis reordered automatically
ph +
  anno_track("left", height = 1.1,
    anno_tree(method = "complete", reorder = TRUE)) +
  anno_track("bottom", height = 0.8,
    anno_tree(method = "complete", reorder = TRUE))
```

![](annotation-tracks_files/figure-html/tree-basic-1.png)

Pass `group` (here a column name in `ph$data`) to cluster each group
separately and colour the trees by group. `reorder = TRUE` groups the
axis by the same order.

``` r

ph +
  anno_track("left", height = 1.1,
    anno_tree(group = "grp", method = "complete", reorder = TRUE,
              colours = c(A = "#2166AC", B = "#B2182B")))
```

![](annotation-tracks_files/figure-html/tree-group-1.png)

#### `anno_tree()` vs `scale_x/y_cluster()`

Both draw a dendrogram from the same `hclust`, but they differ in where
the tree lives and how much control you get:

|  | [`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md) / [`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md) | [`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md) |
|----|----|----|
| Tree location | Attached to the axis, next to the panel | Any track (inside / outside / label layer) |
| Combine with other tracks | Limited by the axis position | Freely composable with [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md) / [`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md) / [`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md) … |
| Per-group trees | Not directly | `group =` draws a forest, coloured by group |
| Axis order | Automatically reordered by leaf order | Reordered when `reorder = TRUE`, otherwise kept |
| Input | Plot data (auto) or an explicit `data` matrix | `hclust` / `dist` / matrix / `hclust` list, or auto from plot data |
| Code | Shortest for a plain heatmap | A few lines, more flexible |

For a plain clustered heatmap, `scale_x/y_cluster()` is the shortest.
Reach for
[`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md)
when you need the tree as a real track — e.g. to place group blocks or
labels between the tree and the panel, or to colour separate trees per
group (see the Gallery below).

### `anno_point()`: points

| argument | meaning |
|----|----|
| `size` | Point size in mm. |
| `shape` | ggplot2 shape code (or a mapped column). |
| `colour`, `fill`, `alpha` | Point aesthetics. Shapes 21–25 use `fill` for the inside and `colour` for the border. |
| `show.legend` | Draw a standard ggplot2 legend for the mapped colour / fill (and shape / size) aesthetics (default `TRUE`); see “Legends” below. |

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

### Legends: `show.legend`

[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md)
and
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
show a **standard ggplot2 legend by default** (`show.legend = TRUE`).
The legend appears whenever the element carries a varying colour
aesthetic: a mapped `colour` / `fill` (plus `shape` / `size` for
points), or a manual colour vector. A single constant colour aesthetic
has nothing to legend and adds none; with a `group` vector such as
`fill = "#F47D2B", group = c("g5", "g5")` it yields one key labelled
`g5`. Set `show.legend = FALSE` to suppress the legend explicitly.

The legend is a real ggplot2 legend: it lives in the plot’s legend box,
follows `theme(legend.position = ...)`,
[`guides()`](https://ggplot2.tidyverse.org/reference/guides.html) and
`guide_*()`, honours `theme(legend.position = "none")`, and merges with
the plot’s own legends when they describe the same scale. The key glyphs
use the annotation’s own shapes: rect keys for
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
point keys for
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md)
and horizontal line keys for
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md).

Colour matching follows the usual scale-inheritance rules:

- when the plot maps the **same column to the same aesthetic**, the
  annotation shares the plot’s scale and the legend merges with the
  plot’s legend, so the keys show the plot colours;
- when the annotation uses the local palette (`inherit = "auto"` without
  a matching plot mapping, or `inherit = FALSE`), the annotation keeps
  the local palette and the legend keys are built from that same local
  palette;
- `inherit = TRUE` shares the plot scale even for a different column;
- manual / local legends that share the same title across tracks are
  **combined into one legend** at plot level: a key labelled `g5`
  overlays the block, bracket and point styles recorded for `g5`, and
  larger legends flow into 2 or 3 key columns (\> 5 / \> 10 keys)
  automatically;
- `show.legend = FALSE` removes that element from the legend, and
  `theme(legend.box = "horizontal")` lays several legends side by side
  as columns when a figure still has to carry many.

``` r

p + anno_track("top", height = 0.5,
  anno_rect(aes(fill = group), width = 0.85))
```

![](annotation-tracks_files/figure-html/legend-1.png)

``` r


pm + anno_track("bottom", height = 0.6,
  anno_point(aes(colour = group), size = 2.8))
```

![](annotation-tracks_files/figure-html/legend-2.png)

``` r


## opt out
p + anno_track("bottom", height = 0.6,
  anno_point(aes(colour = group), size = 2.8, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/legend-3.png)

Several annotation layers can carry different groupings at once; each
mapped aesthetic gets its own standard legend (rect keys for `fill`,
point keys for `colour` and `shape`), and the keys only show the glyph
of the layer they belong to:

``` r

dfl <- data.frame(
  cat = factor(paste0("C", 1:12)),
  value = c(4.2, 5.1, 4.8, 6.3, 3.9, 4.4, 5.6, 6.0, 2.8, 3.4, 4.1, 5.2),
  pathway = rep(c("Pathway A", "Pathway B", "Pathway C"), each = 4),
  stage = rep(c("Early", "Late"), times = 6),
  response = rep(c("High", "Low"), each = 6)
)
pl <- ggplot(dfl, aes(cat, value)) + geom_col(width = 0.72, fill = "grey75")
pl +
  anno_track("top", height = 0.7,
    anno_rect(aes(fill = pathway), width = 0.86)) +
  anno_track("top", height = 0.8,
    anno_point(aes(shape = stage), size = 3, colour = "grey20")) +
  anno_track("bottom", height = 0.7,
    anno_point(aes(colour = response), size = 3))
```

![](annotation-tracks_files/figure-html/legend-layers-1.png)

Manual colour vectors work as well without
[`aes()`](https://ggplot2.tidyverse.org/reference/aes.html): `group`
labels the keys and the colour at each group’s first position becomes
its key colour.

``` r

dm <- data.frame(cat = factor(paste0("C", 1:4)), value = c(3, 5, 2, 4))
pm0 <- ggplot(dm, aes(cat, value)) + geom_col(width = 0.7, fill = "grey75")
pm0 + anno_track("bottom", height = 0.6,
  anno_rect(x = c("C1", "C2", "C3", "C4"),
            group = c("g1", "g1", "g2", "g2"),
            fill = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
            colour = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
            linewidth = 0.7, width = 0.8))
```

![](annotation-tracks_files/figure-html/legend-manual-1.png)

[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
supports the same two ways, with line keys:

``` r

pm0 + anno_track("bottom", height = 0.8,
  anno_segment(x = c("C1", "C2", "C3", "C4"),
               group = c("g1", "g1", "g2", "g2"),
               colour = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
               linewidth = 1.2, width = 0.9))
```

![](annotation-tracks_files/figure-html/legend-segment-1.png)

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

#### Several labels per category and wrapping

`label` can also be a list with one character vector per position. The
values for one position are joined with `sep` (default `" "`) and can be
wrapped to `wrap_width` cm with `wrap = TRUE`. With `wrap = FALSE` a
left / right track is automatically widened to the longest single-line
text block.

| argument | meaning |
|----|----|
| `label` | Character vector, or list of character vectors (one per position). |
| `sep` | Separator joining the labels of one position (default `" "`; `"\n"` puts each on its own line). |
| `wrap`, `wrap_width` | Auto-wrap each block; `wrap_width` is the maximum line width in cm (`NULL` = track-cell width minus `padding`). |
| `lineheight` | Line-height multiplier. |
| `padding` | Padding kept on both sides when `wrap_width = NULL`. |

Here a flipped bar chart lists a different number of gene names on the
right of each pathway:

``` r

gene_sets <- list(
  "Cell cycle" = c("CDK1", "CDK2", "CDK4", "CCNA2", "CCNB1", "CCND1",
                   "CCNE1", "MCM2", "MCM3", "MCM4", "PCNA", "RB1"),
  "MAPK signaling" = c("EGFR", "ERBB2", "KRAS", "NRAS", "HRAS", "BRAF",
                       "RAF1", "MAP2K1", "MAP2K2", "MAPK1", "MAPK3",
                       "MAPK8", "MAPK14", "JUN", "FOS", "MYC"),
  "Apoptosis" = c("TP53", "BAX", "BAK1", "BCL2", "BCL2L1", "MCL1",
                  "CASP3", "CASP6", "CASP7", "CASP8", "CASP9", "FAS",
                  "FADD", "BID", "BIM", "PUMA", "NOXA", "APAF1"),
  "Immune response" = c("CD4", "CD8A", "CD8B", "IFNG", "IFNA1", "IL2",
                        "IL4", "IL6", "IL10", "TNF", "NFKB1", "NFKB2",
                        "STAT1", "STAT2", "STAT3", "JAK1", "JAK2", "IRF1",
                        "IRF3", "IRF7", "TLR4", "MYD88"),
  "Metabolism" = c("HK1", "HK2", "GPI", "PFKM", "ALDOA", "GAPDH",
                   "PGK1", "PKM", "LDHA", "LDHB", "G6PD", "TKT"),
  "DNA repair" = c("BRCA1", "BRCA2", "ATM", "ATR", "CHEK1", "CHEK2",
                   "RAD51", "RAD52", "XRCC1", "PARP1", "MLH1", "MSH2",
                   "MSH6", "PCNA", "FANCD2", "FANCA")
)
dfg <- data.frame(
  pathway = factor(names(gene_sets), levels = rev(names(gene_sets))),
  score = c(7.2, 5.8, 6.4, 8.1, 4.6, 5.1)
)
ggplot(dfg, aes(pathway, score)) +
  geom_col(fill = "#4C78A8", width = 0.7) +
  coord_flip() +
  labs(x = NULL, y = "pathway score") +
  anno_track("right", height = 5.8, gap = 0.18, place = "outside",
    anno_text(x = levels(dfg$pathway),
              label = gene_sets[levels(dfg$pathway)],
              wrap = TRUE, wrap_width = 3.6, size = 2.7,
              colour = "#222222", hjust = 0, offset = 0.04))
```

![](annotation-tracks_files/figure-html/anno-text-genes-1.png)

### `anno_segment()`: segments and brackets

| argument | meaning |
|----|----|
| `width` | Segment length in data units. |
| `colour`, `linewidth`, `linetype`, `alpha` | Line style. |
| `branch` | Draw a bracket: a horizontal bar with a tick at both ends. |
| `branch_dir` | Direction of the ticks: `1` up / right, `-1` down / left. |
| `branch_len` | Tick length as a fraction of the track thickness. |
| `arrow`, `branch_arrow` | Optional [`grid::arrow()`](https://rdrr.io/r/grid/arrow.html) heads on the segment / on the bracket ticks. |
| `show.legend` | Draw a standard ggplot2 legend for the mapped or manual line aesthetics, with horizontal line keys (default `TRUE`); see “Legends” above. |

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

### `anno_plot()`: embedded plots

[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
embeds an existing plot object into the track cell. The object keeps its
own theme, axes, background and labels; `anno_track(height = ...)` sets
the size of the cell and `width` / `height` in
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
place the object inside it.

| argument | meaning |
|----|----|
| `plot` | A `grid` grob, `ggplot`, `patchwork` / `cowplot` composition, base `recordedplot`, a list of objects (recycled per panel), or a function called with `panel = <panel id>`. |
| `x`, `y` | Centre of the embedded plot inside the track cell, in npc (`0.5` = centre). |
| `width`, `height` | Size of the embedded plot as a fraction of the track cell (`1` = fill). |

A base `recordedplot` is redrawn as a vector grob with `gridGraphics`,
so it stays inside the track and remains editable. Because
`gridGraphics` replays the display list at the actual track-cell size,
record base plots with compact margins,
e.g. `par(mar = c(1.8, 1.8, 1.0, 0.4))`, before calling
[`grDevices::recordPlot()`](https://rdrr.io/r/grDevices/recordplot.html).
`across = TRUE` is not meaningful for embedded plots and is ignored.

``` r

spark <- ggplot(df2, aes(cat, value, group = 1)) +
  geom_line(colour = "#E31A1C", linewidth = 1) +
  geom_point(colour = "#E31A1C", size = 2) +
  labs(x = NULL, y = NULL) +
  theme(axis.text = element_text(size = 6),
        axis.title = element_text(size = 7))

p2 +
  anno_track("top", height = 2.0, gap = 0.12,
    anno_plot(spark, width = 0.96, height = 0.92)
  )
```

![](annotation-tracks_files/figure-html/embed-plot-basic-1.png)

Composed plots work too. Here a two-panel `patchwork` object is embedded
in one track:

``` r

suppressPackageStartupMessages(library(patchwork))
#> Warning: package 'patchwork' was built under R version 4.5.3
spark_col <- ggplot(df2, aes(cat, value)) +
  geom_col(fill = "#3BBCA8", width = 0.7) +
  labs(x = NULL, y = NULL) +
  theme(axis.text = element_text(size = 6),
        axis.title = element_text(size = 7))
pw <- spark / spark_col

p2 +
  anno_track("top", height = 2.8, gap = 0.12,
    anno_plot(pw, width = 0.96, height = 0.95)
  )
```

![](annotation-tracks_files/figure-html/embed-plot-patchwork-1.png)

### `anno_zoom()`: zoomed insets

[`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md)
is an annotation element for
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md):
it magnifies a data rectangle (`xlim` / `ylim`) of the main plot inside
the track cell and draws a highlight rectangle around the source region
on the panel. The inset is rebuilt from the main plot with
[`coord_cartesian()`](https://ggplot2.tidyverse.org/reference/coord_cartesian.html)
(vector output, same layers / scales / theme), with the main title and
duplicate legend removed by default. `x` / `y` / `width` / `height`
position the inset inside the track cell with the same npc convention as
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md);
`label` adds a small title strip, `rect*` styles the source rectangle,
and `zoom_plot` can supply a custom plot instead of the automatic clone.

``` r

set.seed(1)
dz <- data.frame(x = seq(0, 10, length.out = 60))
dz$y <- sin(dz$x) + rnorm(nrow(dz), 0, 0.16)
pz <- ggplot(dz, aes(x, y)) + geom_line(colour = "grey45") +
  geom_point(size = 1.5) + theme_bw(base_size = 11)
pz + anno_track("right", height = 4.2, gap = 0.3,
  anno_zoom(xlim = c(4, 6), ylim = c(-1, 1),
            y = 0.7, height = 0.46,
            rect_colour = "#E31A1C", rect_fill = "#E31A1C", rect_alpha = 0.12,
            label = "zoom x 4-6"))
```

![](annotation-tracks_files/figure-html/zoom-basic-1.png)

Either axis may be left `NULL` (full range on that axis), discrete axes
accept category names or level indices, and flipped / log-scaled axes
are followed automatically.

On a top track, leaving `ylim = NULL` keeps the full y range:

``` r

pz + anno_track("top", height = 3.2, gap = 0.25,
  anno_zoom(xlim = c(6, 8.5), label = "x 6-8.5"))
```

![](annotation-tracks_files/figure-html/zoom-top-1.png)

With both `xlim` and `ylim` left `NULL`, the inset shows the whole panel
as an overview thumbnail:

``` r

pz + anno_track("right", height = 4.2, gap = 0.3,
  anno_zoom(label = "overview"))
```

![](annotation-tracks_files/figure-html/zoom-overview-1.png)

A discrete axis takes category names (or level indices) for `xlim` /
`ylim`:

``` r

set.seed(4)
dd <- data.frame(
  category = factor(paste0("C", rep(1:8, each = 6)),
                    levels = paste0("C", 1:8)),
  value = as.vector(replicate(8, cumsum(rnorm(6, 0, 0.3))))
)
pd <- ggplot(dd, aes(category, value)) +
  geom_line(aes(group = 1), colour = "grey55") +
  geom_point(size = 1.5, colour = "grey25") +
  theme_bw(base_size = 11)
pd + anno_track("right", height = 4.0, gap = 0.3,
  anno_zoom(xlim = c("C2", "C5"), label = "C2-C5"))
```

![](annotation-tracks_files/figure-html/zoom-discrete-1.png)

The inset follows
[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html)
and log-scaled axes automatically:

``` r

pz + coord_flip() + anno_track("top", height = 3.4, gap = 0.28,
  anno_zoom(xlim = c(4, 6), ylim = c(-1, 1), label = "flipped"))
```

![](annotation-tracks_files/figure-html/zoom-flip-1.png)

Several
[`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md)
elements can also share one track, each with its own source rectangle,
label and styling:

``` r

pz + anno_track("right", height = 4.2, gap = 0.3,
  anno_zoom(xlim = c(1, 3), ylim = c(-1, 1), y = 0.72, height = 0.42,
            rect_colour = "#1E78B4", border_colour = "#1E78B4", label = "A"),
  anno_zoom(xlim = c(7, 9), ylim = c(-0.5, 1.1), y = 0.24, height = 0.42,
            rect_colour = "#B2182B", border_colour = "#B2182B", label = "B"))
```

![](annotation-tracks_files/figure-html/zoom-multi-1.png)

Zoom insets can be placed on all four sides of the main panel at once:

``` r

pz +
  anno_track("top", height = 2.2, gap = 0.2,
    anno_zoom(xlim = c(1, 3), ylim = c(-1, 1), label = "top")) +
  anno_track("right", height = 2.4, gap = 0.2,
    anno_zoom(xlim = c(7, 9), ylim = c(-0.5, 1.1), label = "right")) +
  anno_track("bottom", height = 2.2, gap = 0.2,
    anno_zoom(xlim = c(4, 6), ylim = c(-1, 1), label = "bottom")) +
  anno_track("left", height = 2.4, gap = 0.2, place = "outside",
    anno_zoom(xlim = c(1, 4), ylim = c(-1.2, 0.5), label = "left"))
```

![](annotation-tracks_files/figure-html/zoom-four-1.png)

Passing `zoom_plot` renders a custom ggplot instead of the automatic
clone (here with a different geom, colour scheme and theme for the
inset):

``` r

spark <- ggplot(dz[dz$x >= 4 & dz$x <= 6, ], aes(x, y)) +
  geom_area(fill = "#E6C2DC", alpha = 0.7) +
  geom_line(colour = "#89288F") +
  geom_point(size = 1.3, colour = "#89288F") +
  theme_minimal(base_size = 7)
pz + anno_track("right", height = 3.8, gap = 0.28,
  anno_zoom(xlim = c(4, 6), ylim = c(-1, 1), zoom_plot = spark,
            border_colour = "#89288F", label = "custom zoom_plot"))
```

![](annotation-tracks_files/figure-html/zoom-custom-1.png)

With `align_panel = TRUE`, the default `axes = TRUE` redraws the inset’s
coordinates just OUTSIDE the inset box: x ticks / labels below the box
and y ticks / labels to its left, like the main plot’s axes. Their font
size, colour, family, face, angle and margins, plus tick length, colour,
line width and line type, are all copied from the main plot’s axis
theme. The enclosing track automatically reserves the needed clearance:
a wider gap on right / top tracks, a padding row below a bottom track, a
padding column on a left track (use `place = "outside"` so the inset’s y
labels do not collide with the main y labels), and padding rows below
upper facet rows only, so the main plot’s own x axis stays attached to
its panel. `axes_size` overrides the tick label size in mm (`NULL`
follows the theme); `axes = FALSE` removes the outside axes;
`align_panel = FALSE` keeps the native ggplot axes and ignores `axes`; a
custom `zoom_plot` keeps its own axes.

``` r

pz + anno_track("right", height = 4.2, gap = 0.30,
  anno_zoom(xlim = c(4, 6), ylim = c(-1, 1), axes = TRUE,
            rect_colour = "#E31A1C", rect_fill = "#E31A1C", rect_alpha = 0.12,
            label = "axes outside"))
```

![](annotation-tracks_files/figure-html/zoom-axes-1.png)

The outside axes follow a customised main theme too:

``` r

pz + theme(
  axis.text.x = element_text(colour = "#E31A1C", face = "bold", size = 11),
  axis.text.y = element_text(colour = "#1E78B4", face = "italic", size = 9),
  axis.ticks = element_line(colour = "#208A42", linewidth = 0.8,
                            linetype = 2),
  axis.ticks.length = grid::unit(4, "pt")
) +
  anno_track("right", height = 4.2, gap = 0.30,
    anno_zoom(xlim = c(4, 6), ylim = c(-1, 1), axes = TRUE,
              label = "theme style"))
```

![](annotation-tracks_files/figure-html/zoom-axes-theme-1.png)

On faceted plots the enclosing track’s `panel =` selects the facet panel
whose data is magnified (the inset data is subset to that panel and the
facet is dropped). Several `anno_zoom(panel = ...)` elements can share
one track so different sub-panels get different regions; on a two-way
[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html),
a named vector such as `panel = c(grp = "G1", treat = "T1")` targets one
exact panel combination. `align_panel = TRUE` (default) suppresses the
inset’s native ggplot axes / margins so its data panel fills the track
cell and lines up with the main panel; `axes = TRUE` (default) then
redraws tick marks and tick labels outside the inset box in the main
plot’s axis style (see below). `connect = TRUE` (default) draws two
dashed connectors from the source rectangle corners to the panel border
at positions aligned with the zoom box edges (staying inside the main
panel):

``` r

set.seed(2)
dfz <- data.frame(
  x = rep(seq(0, 10, length.out = 45), times = 2),
  facet = rep(c("Panel A", "Panel B"), each = 45)
)
dfz$y <- sin(dfz$x) + ifelse(dfz$facet == "Panel A", 0, 3) +
  rnorm(nrow(dfz), 0, 0.15)
pfz <- ggplot(dfz, aes(x, y)) + geom_line(colour = "grey45") +
  geom_point(size = 1.5) + facet_wrap(~facet, ncol = 1, scales = "free_y") +
  theme_bw(base_size = 11)
pfz + anno_track("right", height = 4.2, gap = 0.3, panel = "Panel A",
  anno_zoom(xlim = c(3, 5), ylim = c(-1, 1), y = 0.7, height = 0.5,
            rect_colour = "#208A42", rect_fill = "#208A42", rect_alpha = 0.12))
```

![](annotation-tracks_files/figure-html/zoom-facet-1.png)

On a two-way
[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html),
a named vector `panel = c(grp = ..., treat = ...)` picks one exact row /
column combination, so every sub-panel can get its own magnified region
in the same track:

``` r

set.seed(5)
dfg <- expand.grid(
  x = seq(0, 10, length.out = 32),
  grp = c("G1", "G2"), treat = c("T1", "T2"),
  KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
)
dfg$y <- cos(dfg$x) + ifelse(dfg$grp == "G2", 4, 0) +
  ifelse(dfg$treat == "T2", 2, 0) + rnorm(nrow(dfg), 0, 0.12)
pfg <- ggplot(dfg, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.55) +
  geom_point(size = 1.1) +
  facet_grid(grp ~ treat, scales = "free_y") +
  theme_bw(base_size = 10)
pfg + anno_track("right", height = 3.4, gap = 0.22,
  anno_zoom(panel = c(grp = "G1", treat = "T1"),
            xlim = c(0, 2.5), ylim = c(-1, 1), label = "G1 / T1"),
  anno_zoom(panel = c(grp = "G1", treat = "T2"),
            xlim = c(6, 8.5), ylim = c(1, 3), label = "G1 / T2"),
  anno_zoom(panel = c(grp = "G2", treat = "T1"),
            xlim = c(3, 5.5), ylim = c(3, 5), label = "G2 / T1"),
  anno_zoom(panel = c(grp = "G2", treat = "T2"),
            xlim = c(7.5, 10), ylim = c(5, 7), label = "G2 / T2"))
```

![](annotation-tracks_files/figure-html/zoom-facet-grid-1.png)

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

Use original data values on transformed axes. For example, on
[`scale_y_log10()`](https://ggplot2.tidyverse.org/reference/scale_continuous.html)
pass `y = c(1, 10, 100)`. Tick labels can be hidden with `breaks = NULL`
without removing categories from a track.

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
order because positions come from the panel breaks. For a tree drawn as
its own track (with per-group trees or free placement among other
tracks), see
[`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md)
above:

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

#### RNA-seq heatmap: sample and gene annotations

The bundled `airway_heatmap` is a 300-gene x 8-sample matrix. Below we
take the 18 strongest genes of each gene set, standardise each sample
across all genes (`z_sample`), and facet by `gene_set`. The sample axis
gets one x tree and each facet gets its own y tree. Annotation tracks
follow the cluster-reordered sample / gene positions, and gene
annotations use `panel =` so each facet is annotated separately.

``` r

data(airway_heatmap, package = "ggutils")

airway_sample_z <- local({
  m <- tapply(airway_heatmap$df$z,
              list(airway_heatmap$df$gene, airway_heatmap$df$sample), mean)
  m <- scale(m)                                 # per sample (column-wise)
  out <- as.data.frame(as.table(m))
  names(out) <- c("gene", "sample", "z_sample")
  out <- merge(out, airway_heatmap$genes[c("gene", "gene_set")], by = "gene")
  out$gene <- factor(out$gene, levels = rev(airway_heatmap$genes$gene))
  out$sample <- factor(out$sample, levels = airway_heatmap$samples$sample)
  out$gene_set <- factor(out$gene_set, levels = levels(airway_heatmap$df$gene_set))
  out
})

gs <- airway_heatmap$genes
top_set <- do.call(rbind, lapply(split(gs, gs$gene_set), function(d) {
  head(d[order(-abs(d$delta)), ], 18)
}))
d_hm <- droplevels(airway_sample_z[airway_sample_z$gene %in% top_set$gene, ])

sample_levels <- levels(d_hm$sample)
sample_meta <- airway_heatmap$samples[match(sample_levels, airway_heatmap$samples$sample), ]
sample_dex <- as.character(sample_meta$dex)
sample_cell <- as.character(sample_meta$cell)
dex_cols <- ifelse(sample_dex == "trt", "#E31A1C", "#1E78B4")
cell_pal <- c("#E31A1C", "#208A42", "#1E78B4", "#6E4B9E")
cell_cols <- cell_pal[match(sample_cell, levels(sample_meta$cell))]

gene_levels <- levels(d_hm$gene)
gene_set_levels <- as.character(d_hm$gene_set[match(gene_levels, d_hm$gene)])
set_cols <- ifelse(gene_set_levels == levels(d_hm$gene_set)[1],
                   "#D24B27", "#3BBCA8")
mark_genes <- intersect(unlist(airway_heatmap$mark_by_set, use.names = FALSE),
                        gene_levels)
mark_cols <- set_cols[match(mark_genes, gene_levels)]
```

The top sample annotations use `place = "outside"` for the blocks above
the strip and `place = "inside"` for the points below the strip’s tree.
Gene annotations are added per facet; the right text track is made wide
enough (`height = 1.8`) to hold the gene labels inside its own gtable
column.

``` r

p_hm <- ggplot(d_hm, aes(sample, gene, fill = z_sample)) +
  geom_tile() +
  facet_wrap(~ gene_set, scales = "free_y", nrow = 1) +
  scale_x_cluster(position = "top", height = 0.8, col = "grey25") +
  scale_y_cluster(position = "left", height = 1.2, col = "grey25") +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)") +
  theme_bw(base_size = 9) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        panel.grid = element_blank())

sample_notes <- function(p) {
  p +
    anno_track(
      "top", height = 0.34, gap = 0.06, place = "outside",
      anno_rect(
        x = sample_levels, group = sample_dex,
        fill = dex_cols, colour = dex_cols,
        linewidth = 0.4, width = 0.9, show.legend = FALSE
      )
    ) +
    anno_track(
      "top", height = 0.28, gap = 0.04, place = "inside",
      anno_point(
        x = sample_levels, colour = cell_cols,
        size = 1.8, shape = 16, show.legend = FALSE
      )
    ) +
    anno_track(
      "bottom", height = 0.26, gap = 0.05, place = "inside",
      anno_text(
        x = sample_levels, group = sample_dex,
        size = 2.4, colour = "#222222", anchor = "center"
      )
    )
}

gene_notes <- function(p, set) {
  p +
    anno_track(
      "left", height = 0.34, gap = 0.05, place = "outside",
      panel = set,
      anno_rect(
        y = gene_levels, group = gene_set_levels,
        fill = set_cols, colour = set_cols,
        linewidth = 0.5, alpha = 0.8, width = 0.7, show.legend = FALSE
      )
    ) +
    anno_track(
      "left", height = 0.28, gap = 0.04, place = "outside",
      panel = set,
      anno_point(
        y = mark_genes, colour = mark_cols,
        size = 1.8, shape = 18, show.legend = FALSE
      )
    ) +
    anno_track(
      "right", height = 1.8, gap = 0.10, place = "outside",
      panel = set,
      anno_text(
        y = mark_genes, label = mark_genes,
        colour = mark_cols, size = 1.9, hjust = 0, offset = 0.05
      )
    )
}

gene_notes(
  gene_notes(sample_notes(p_hm), "up in dexamethasone"),
  "down in dexamethasone"
)
```

![](annotation-tracks_files/figure-html/cluster-heatmap-notes-1.png)

#### Embedded plots in the heatmap

[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
turns a summary plot into a track. The embedded object keeps its own
theme, axes, background and labels; only the cell size is set by
`anno_track(height = ...)`. Here the top track shows the mean z-score
per sample and the bottom track a base density comparison of treated
versus untreated samples.

``` r

sample_meta$z_mean <- vapply(sample_meta$sample, function(s) {
  mean(d_hm$z_sample[d_hm$sample == s], na.rm = TRUE)
}, numeric(1))

sample_bar <- ggplot(sample_meta, aes(sample, z_mean, fill = dex)) +
  geom_col(width = 0.7) +
  scale_fill_manual(values = c(trt = "#E31A1C", untrt = "#1E78B4"),
                    guide = "none") +
  labs(x = "sample", y = "mean z") +
  theme(axis.text = element_text(size = 6),
        axis.title = element_text(size = 7))

z_trt <- d_hm$z_sample[
  d_hm$sample %in% sample_meta$sample[sample_meta$dex == "trt"]
]
z_untrt <- d_hm$z_sample[
  d_hm$sample %in% sample_meta$sample[sample_meta$dex == "untrt"]
]
grDevices::pdf(NULL)
grDevices::dev.control(displaylist = "enable")
op <- par(mar = c(1.8, 1.8, 0.8, 0.4), cex = 0.7)
plot(density(z_trt), col = "#E31A1C", lwd = 2, main = "",
     xlab = "z-score", ylab = "density", xlim = range(d_hm$z_sample))
lines(density(z_untrt), col = "#1E78B4", lwd = 2)
legend("topright", legend = c("trt", "untrt"),
       col = c("#E31A1C", "#1E78B4"), lwd = 2, bty = "n", cex = 0.7)
base_density <- grDevices::recordPlot()
par(op)
grDevices::dev.off()
#> agg_png 
#>       2

p_hm +
  anno_track("top", height = 3.2, gap = 0.12, place = "outside",
    anno_plot(sample_bar, width = 0.96, height = 0.92)
  ) +
  anno_track("bottom", height = 2.0, gap = 0.12, place = "outside",
    anno_plot(base_density, width = 0.9, height = 0.9)
  )
```

![](annotation-tracks_files/figure-html/cluster-heatmap-embed-top-base-1.png)

Gene-level and cell-level summaries can be placed on the side tracks.
Note that a left / right track is narrow, so the embedded plot may need
a larger `height` to keep its labels readable.

``` r

gene_delta_box <- ggplot(gs, aes(x = gene_set, y = delta, fill = gene_set)) +
  geom_boxplot(width = 0.5, outlier.size = 0.8) +
  scale_fill_manual(values = c("#D24B27", "#3BBCA8"), guide = "none") +
  coord_flip() +
  labs(x = "gene set", y = "gene delta") +
  theme(axis.text = element_text(size = 6),
        axis.title = element_text(size = 7))

cell_z <- aggregate(z_mean ~ cell, sample_meta, mean)
sample_cell_bar <- ggplot(cell_z, aes(x = z_mean, y = reorder(cell, z_mean))) +
  geom_col(fill = "#3BBCA8", width = 0.6) +
  labs(x = "mean z", y = "cell line") +
  theme(axis.text = element_text(size = 6),
        axis.title = element_text(size = 7))

p_hm +
  anno_track("left", height = 3.0, gap = 0.12, place = "outside",
    anno_plot(gene_delta_box, width = 0.95, height = 0.92)
  ) +
  anno_track("right", height = 3.8, gap = 0.12, place = "outside",
    anno_plot(sample_cell_bar, width = 0.95, height = 0.92)
  )
```

![](annotation-tracks_files/figure-html/cluster-heatmap-embed-sides-1.png)

A composed plot can be embedded as one object. Here
[`cowplot::plot_grid()`](https://wilkelab.org/cowplot/reference/plot_grid.html)
combines the sample and cell-line z-score plots into a single top track.

``` r

suppressPackageStartupMessages(library(cowplot))
#> Warning: package 'cowplot' was built under R version 4.5.3
p_sample <- ggplot(sample_meta, aes(sample, z_mean)) +
  geom_col(fill = "#E31A1C", width = 0.7) +
  labs(x = "sample", y = "mean z", title = "sample z") +
  theme(axis.text = element_text(size = 6),
        axis.title = element_text(size = 7),
        plot.title = element_text(size = 8, hjust = 0.5))
p_cell <- ggplot(cell_z, aes(cell, z_mean)) +
  geom_col(fill = "#3BBCA8", width = 0.6) +
  labs(x = "cell line", y = "mean z", title = "cell-line z") +
  theme(axis.text = element_text(size = 6),
        axis.title = element_text(size = 7),
        plot.title = element_text(size = 8, hjust = 0.5))
cw_top <- cowplot::plot_grid(p_sample, p_cell, nrow = 1)

p_hm +
  anno_track("top", height = 3.6, gap = 0.12, place = "outside",
    anno_plot(cw_top, width = 0.96, height = 0.95)
  )
```

![](annotation-tracks_files/figure-html/cluster-heatmap-embed-composed-1.png)

`plot` may also be a function called with the panel id, which is useful
when each facet needs its own summary. Here the top track shows the
`delta` distribution of the genes in the corresponding `gene_set` panel.

``` r

gs_levels <- levels(d_hm$gene_set)
make_gene_plot <- function(panel) {
  set <- gs_levels[panel]
  d <- gs[gs$gene_set == set, ]
  cols <- if (set == gs_levels[1]) "#D24B27" else "#3BBCA8"
  ggplot(d, aes(delta)) +
    geom_density(fill = cols, colour = cols, alpha = 0.5) +
    geom_rug(colour = cols, alpha = 0.6) +
    labs(x = "gene delta", y = "density") +
    theme(axis.text = element_text(size = 6),
          axis.title = element_text(size = 7))
}

p_hm +
  anno_track("top", height = 3.2, gap = 0.12, place = "outside",
    anno_plot(make_gene_plot, width = 0.96, height = 0.92)
  )
```

![](annotation-tracks_files/figure-html/cluster-heatmap-embed-panels-1.png)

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
                 linewidth = 2, branch = TRUE, branch_dir = -1, show.legend = FALSE))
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
                 linewidth = 2, show.legend = FALSE)) +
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
    anno_rect(aes(fill = class), group = "class", width = 0.8, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/dot-rect-top-1.png)

``` r

p_dot +
  anno_track("top", height = 0.5,
    anno_rect(aes(fill = class), group = "class", width = 0.8,
              round = TRUE, radius = 0.5, show.legend = FALSE)) +
  anno_track("bottom", height = 0.5,
    anno_rect(aes(fill = class), group = "class", width = 0.8, alpha = 0.35, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/dot-rect-round-1.png)

``` r

p_dot +
  anno_track("left", height = 0.6,
    anno_rect(aes(fill = cellGroup), group = "cellGroup", width = 0.8,
              alpha = 0.3, show.legend = FALSE)) +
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
              gradient = TRUE, border = TRUE, show.legend = FALSE))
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
                colorRampPalette(c("#FFFFFF", "#F59899", "#E11E26"))(9)), show.legend = FALSE))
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
              rotate = 60, alpha = 0.5, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/dot-rot-top-1.png)

``` r

p_dot_bot <- p_dot +
  theme(axis.text.x = element_text(angle = 45, hjust = 1, vjust = 1))
p_dot_bot +
  anno_track("bottom", height = 0.8,
    anno_rect(aes(fill = class), group = "class", width = 0.8,
              rotate = 45, alpha = 0.5, show.legend = FALSE))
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
    anno_point(aes(colour = class, shape = class), size = 2.2, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/dot-point-top-1.png)

``` r

p_dot +
  anno_track("left", height = 0.45,
    anno_point(aes(colour = cellGroup, shape = cellGroup), size = 2.4, show.legend = FALSE))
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

A named selector such as `panel = c(grp = "G1", treat = "T1")` matches
both conditions. An unnamed vector matches any supplied value. Include
facet columns in the annotation data when the same category needs a
different label in each panel. A table without those columns is shared
across panels.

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
    anno_rect(aes(fill = grp), group = "grp", width = 0.9, show.legend = FALSE)) +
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
    anno_point(aes(colour = class), size = 2, show.legend = FALSE)) +
  anno_track("bottom", height = 0.45, panel = "Other",
    anno_point(aes(colour = class), size = 2, show.legend = FALSE))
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
    anno_point(aes(colour = cellGroup, shape = cellGroup), size = 2, show.legend = FALSE))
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
                 arrow = arrow(ends = "both", length = unit(0.12, "cm")), show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/facet-dot-segment-1.png)

``` r

p_facet_class +
  anno_track("left", height = 0.5, panel = "Naive CD4 T",
    anno_segment(aes(colour = cellGroup), group = "cellGroup", width = 0.8,
                 linewidth = 2, branch = TRUE, branch_len = 0.45,
                 branch_arrow = arrow(length = unit(0.12, "cm")), show.legend = FALSE))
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
    anno_rect(aes(fill = class), group = "class", width = 0.8, show.legend = FALSE)) +
  anno_track("bottom", height = 0.5, panel = "Other",
    anno_rect(aes(fill = class), group = "class", width = 0.9, alpha = 0.5, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/facet-dot-rect-1.png)

``` r

p_facet_class +
  anno_track("left", height = 0.6, panel = "Naive CD4 T",
    anno_rect(aes(fill = cellGroup), group = "cellGroup", width = 0.9,
              alpha = 0.3, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/facet-dot-rect-left-1.png)

A gradient block on a faceted plot (only the first panel is annotated):

``` r

p_facet_class +
  anno_track("left", height = 0.6, panel = "Naive CD4 T",
    anno_rect(aes(fill = cellGroup), group = "cellGroup", width = 0.9,
              gradient = TRUE, border = TRUE, rev = TRUE, show.legend = FALSE))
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
    anno_rect(aes(fill = cat), width = 0.8, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/facet-grid-bar-fixed-1.png)

#### `scales = "free_y"`

The y range is free per row while the x axis stays shared; the top track
still aligns to the categories.

``` r

p_grid + facet_grid(row ~ col, scales = "free_y") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = cat), width = 0.8, show.legend = FALSE))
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
    anno_rect(aes(fill = cat), width = 0.8, show.legend = FALSE)) +
  anno_track("top", height = 0.4,
    anno_point(aes(colour = cat), size = 2.2, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/facet-grid-bar-free-x-1.png)

#### `scales = "free"`

Both x and y are free per panel; each panel gets its own tracks.

``` r

p_grid2 + facet_grid(row ~ col, scales = "free") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = cat), width = 0.8, show.legend = FALSE)) +
  anno_track("top", height = 0.4,
    anno_point(aes(colour = cat), size = 2.2, show.legend = FALSE))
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
    anno_rect(aes(fill = class), group = "class", width = 0.9, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/facet-grid-fixed-1.png)

#### `scales = "free_x"`

x is free per column: each column shows only its 6 genes, and the top
track only the 3 classes of that column.

``` r

p_dot_grid + facet_grid(cellGroup ~ gene_group, scales = "free_x") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = class), group = "class", width = 0.9, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/facet-grid-free-x-1.png)

#### `scales = "free_y"`

y is free per row: each row shows only its 3 cell types while x stays
shared.

``` r

p_dot_grid + facet_grid(cellGroup ~ gene_group, scales = "free_y") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = class), group = "class", width = 0.9, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/facet-grid-free-y-1.png)

#### `scales = "free"`

Both axes are free per panel: each panel shows only its 6 genes x 3 cell
types, and its top track only its own 3 classes.

``` r

p_dot_grid + facet_grid(cellGroup ~ gene_group, scales = "free") +
  anno_track("top", height = 0.45,
    anno_rect(aes(fill = class), group = "class", width = 0.9, show.legend = FALSE))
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
    anno_rect(aes(fill = class), group = "class", width = 0.9, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/facet-grid-xy-x-1.png)

**y axis only** — `facet_grid(cellGroup ~ .)` puts the cell lineages in
rows; the left track follows each row’s 3 cell types:

``` r

p_dot_grid + facet_grid(cellGroup ~ ., scales = "free_y") +
  anno_track("left", height = 0.5,
    anno_rect(aes(fill = cellGroup), group = "cellGroup", width = 0.9, show.legend = FALSE))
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
    anno_rect(aes(fill = class), group = "class", width = 0.9, show.legend = FALSE)) +
  anno_track("left", height = 0.5, panel = "T-cell markers",
    anno_rect(aes(fill = cellGroup), group = "cellGroup", width = 0.9, show.legend = FALSE))
```

![](annotation-tracks_files/figure-html/facet-grid-xy-both-1.png)

### Cross-facet annotations

The tracks above are resolved independently in every panel: a key is
drawn only where that panel contains the category. `across = TRUE`
changes this: rows that share the same `group` are connected into
**one** annotation spanning several panels. This is how a category in
one facet can be linked to a category in another facet,
e.g. `Naive CD4 T` in the T-cell panel and `DC` in the Myeloid panel.

#### Linking categories across facets

The dot plot below splits cell types into three lineages
(`facet_wrap(~ cellGroup, ncol = 1, scales = "free_y")`). With
`across = TRUE`, `Naive CD4 T` is connected to `DC` and `CD14+ Mono` to
`Platelet`:

``` r

p_cross <- p_dot +
  theme(aspect.ratio = 0.32) +
  facet_wrap(~ cellGroup, ncol = 1, scales = "free_y",
             strip.position = "right")

p_cross +
  anno_track(
    "left", height = 0.42, gap = 0.10, place = "outside",
    across = TRUE,
    anno_rect(
      y = c("Naive CD4 T", "DC", "CD14+ Mono", "Platelet"),
      group = c("g1", "g1", "g2", "g2"),
      fill = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
      colour = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
      linewidth = 0.7, width = 0.8, show.legend = FALSE
    )
  )
```

![](annotation-tracks_files/figure-html/cross-facet-basic-1.png)

Only one
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
call is needed: the `y` keys that do not exist in a panel are ignored
there, and the two keys of each `group` are joined across the panel gap.
`group` can be a vector (as above), a column name, or
`aes(group = ...)`.

#### Mixing elements and layers

`across = TRUE` works for
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
and
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md).
Use blocks for a filled span, a bracket (`branch = TRUE`) for a line
span, and points to mark the two endpoints. Several tracks on the same
side stack in the order they are added:

``` r

p_cross +
  anno_track(
    "left", height = 0.42, gap = 0.10, place = "outside",
    across = TRUE,
    anno_rect(
      y = c("Naive CD4 T", "DC", "CD14+ Mono", "Platelet"),
      group = c("g1", "g1", "g2", "g2"),
      fill = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
      colour = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
      linewidth = 0.7, width = 0.8, show.legend = FALSE
    )
  ) +
  anno_track(
    "left", height = 0.30, gap = 0.08, place = "inside",
    across = TRUE,
    anno_segment(
      y = c("Memory CD4 T", "FCGR3A+ Mono"),
      group = c("g3", "g3"),
      colour = "#208A42", linewidth = 0.8,
      branch = TRUE, branch_dir = 1, branch_len = 0.4, show.legend = FALSE
    )
  ) +
  anno_track(
    "left", height = 0.30, gap = 0.06, place = "inside",
    across = TRUE,
    anno_segment(
      y = c("CD8 T", "B"),
      group = c("g4", "g4"),
      colour = "#89288F", linewidth = 0.8,
      branch = TRUE, branch_dir = 1, branch_len = 0.4, show.legend = FALSE
    )
  ) +
  anno_track(
    "left", height = 0.28, gap = 0.05, place = "inside",
    across = TRUE,
    anno_rect(
      y = c("CD14+ Mono", "NK"),
      group = c("g5", "g5"),
      fill = "#F47D2B", colour = "#F47D2B",
      linewidth = 0.5, alpha = 0.75, width = 0.7, show.legend = FALSE
    )
  )
```

![](annotation-tracks_files/figure-html/cross-facet-layers-1.png)

The first top / left track is the outermost one, so the outside blocks
stay outside the labels while the later `place = "inside"` tracks sit
closer to the panel.

#### Two-dimensional `facet_grid()`

In `facet_grid(cellGroup ~ gene_group, scales = "free")` the same cell
type appears in several columns. For a `"left"` or `"right"` cross-facet
track, use `panel = "T-cell markers"` to anchor the y positions to the
left-most column; the track itself is still inserted outside the whole
grid. For a `"top"` or `"bottom"` x-axis track, anchor to one row with
`panel = "T cells"` (top) or `panel = "Other"` (bottom). The example
combines a left block, a right block with endpoint points, a bottom
block with points and a top bracket:

``` r

p_cross_grid <- p_dot_grid +
  theme(aspect.ratio = 0.32) +
  facet_grid(cellGroup ~ gene_group, scales = "free")

p_cross_grid +
  ## y axis, left: blocks across rows
  anno_track(
    "left", height = 0.40, gap = 0.08, place = "outside",
    across = TRUE, panel = "T-cell markers",
    anno_rect(
      y = c("Naive CD4 T", "DC", "CD14+ Mono", "Platelet"),
      group = c("g1", "g1", "g2", "g2"),
      fill = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
      colour = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
      linewidth = 0.6, width = 0.8
    )
  ) +
  ## y axis, right: block + endpoint points
  anno_track(
    "right", height = 0.30, gap = 0.05, place = "outside",
    across = TRUE, panel = "T-cell markers",
    anno_rect(
      y = c("DC", "B"), group = c("r4", "r4"),
      fill = "#90D5E4", colour = "#90D5E4",
      linewidth = 0.5, alpha = 0.65, width = 0.7
    ),
    anno_point(
      y = c("DC", "B"), group = c("r4", "r4"),
      colour = "#0C727C", size = 2.0, shape = 16
    )
  ) +
  ## x axis, bottom: block + endpoint points across columns
  anno_track(
    "bottom", height = 0.26, gap = 0.05, place = "outside",
    across = TRUE, panel = "Other",
    anno_rect(
      x = c("CCR7", "FOLR3"), group = c("x1", "x1"),
      fill = "#3BBCA8", colour = "#3BBCA8",
      linewidth = 0.6, alpha = 0.8, width = 0.7
    ),
    anno_point(
      x = c("CCR7", "FOLR3"), group = c("x1", "x1"),
      colour = "#0C727C", size = 2.0, shape = 16
    )
  ) +
  ## x axis, top: bracket across columns
  anno_track(
    "top", height = 0.26, gap = 0.05, place = "inside",
    across = TRUE, panel = "T cells",
    anno_segment(
      x = c("LEF1", "S100A12"), group = c("x4", "x4"),
      colour = "#9983BD", linewidth = 0.8,
      branch = TRUE, branch_dir = -1, branch_len = 0.4
    )
  )
```

![](annotation-tracks_files/figure-html/cross-facet-grid-xy-1.png)

#### Overlapping spans need separate tracks

All blocks in one
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
share the same track thickness. If two cross-facet spans overlap along
the focal axis, they are drawn at the same height and cover each other.
Give each overlapping group its own track and a different `height`; on
`"bottom"` / `"right"` the first listed track sits closest to the panel,
on `"top"` / `"left"` it is the outermost one:

``` r

p_cross_grid +
  anno_track(
    "bottom", height = 0.22, gap = 0.05, place = "outside",
    across = TRUE, panel = "Other",
    anno_rect(
      x = c("CCR7", "FOLR3"), group = c("x1", "x1"),
      fill = "#3BBCA8", colour = "#3BBCA8",
      linewidth = 0.6, alpha = 0.8, width = 0.7
    )
  ) +
  anno_track(
    "bottom", height = 0.26, gap = 0.05, place = "outside",
    across = TRUE, panel = "Other",
    anno_rect(
      x = c("GZMK", "LINC00926"), group = c("x2", "x2"),
      fill = "#D24B27", colour = "#D24B27",
      linewidth = 0.6, alpha = 0.8, width = 0.7
    )
  ) +
  anno_track(
    "bottom", height = 0.30, gap = 0.05, place = "outside",
    across = TRUE, panel = "Other",
    anno_rect(
      x = c("FCER1A", "RP11-879F14.2"), group = c("x3", "x3"),
      fill = "#6E4B9E", colour = "#6E4B9E",
      linewidth = 0.6, alpha = 0.8, width = 0.7
    )
  )
```

![](annotation-tracks_files/figure-html/cross-facet-overlap-1.png)

The same rule applies to overlapping brackets on the `"right"` or
`"top"` side: split them into several
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
calls with different `height` values instead of putting all groups in
one track.

#### Full four-side layout

The complete example below combines all layers on the four sides of the
same two-dimensional grid:

- **left**: two block groups, two bracket groups and a second block
  group;
- **bottom / top**: three block layers with endpoint points plus three
  bracket layers, each group on its own height;
- **right**: three bracket layers plus a block with endpoint points.

``` r

p_cross_grid +
  ## left: blocks across rows
  anno_track(
    "left", height = 0.40, gap = 0.08, place = "outside", across = TRUE,
    panel = "T-cell markers",
    anno_rect(
      y = c("Naive CD4 T", "DC", "CD14+ Mono", "Platelet"),
      group = c("g1", "g1", "g2", "g2"),
      fill = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
      colour = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
      linewidth = 0.6, width = 0.8
    )
  ) +
  anno_track(
    "left", height = 0.28, gap = 0.06, place = "inside", across = TRUE,
    panel = "T-cell markers",
    anno_segment(
      y = c("Memory CD4 T", "FCGR3A+ Mono"), group = c("g3", "g3"),
      colour = "#208A42", linewidth = 0.8,
      branch = TRUE, branch_dir = 1, branch_len = 0.4
    )
  ) +
  anno_track(
    "left", height = 0.28, gap = 0.05, place = "inside", across = TRUE,
    panel = "T-cell markers",
    anno_segment(
      y = c("CD8 T", "B"), group = c("g4", "g4"),
      colour = "#89288F", linewidth = 0.8,
      branch = TRUE, branch_dir = 1, branch_len = 0.4
    )
  ) +
  anno_track(
    "left", height = 0.26, gap = 0.04, place = "inside", across = TRUE,
    panel = "T-cell markers",
    anno_rect(
      y = c("CD14+ Mono", "NK"), group = c("g5", "g5"),
      fill = "#F47D2B", colour = "#F47D2B",
      linewidth = 0.5, alpha = 0.75, width = 0.7
    )
  ) +
  ## bottom: three block layers with endpoint points
  anno_track(
    "bottom", height = 0.22, gap = 0.05, place = "outside", across = TRUE,
    panel = "Other",
    anno_rect(
      x = c("CCR7", "FOLR3"), group = c("x1", "x1"),
      fill = "#3BBCA8", colour = "#3BBCA8",
      linewidth = 0.6, alpha = 0.8, width = 0.7
    ),
    anno_point(
      x = c("CCR7", "FOLR3"), group = c("x1", "x1"),
      colour = "#0C727C", size = 2.0, shape = 16
    )
  ) +
  anno_track(
    "bottom", height = 0.26, gap = 0.05, place = "outside", across = TRUE,
    panel = "Other",
    anno_rect(
      x = c("GZMK", "LINC00926"), group = c("x2", "x2"),
      fill = "#D24B27", colour = "#D24B27",
      linewidth = 0.6, alpha = 0.8, width = 0.7
    ),
    anno_point(
      x = c("GZMK", "LINC00926"), group = c("x2", "x2"),
      colour = "#7E1416", size = 2.0, shape = 16
    )
  ) +
  anno_track(
    "bottom", height = 0.30, gap = 0.05, place = "outside", across = TRUE,
    panel = "Other",
    anno_rect(
      x = c("FCER1A", "RP11-879F14.2"), group = c("x3", "x3"),
      fill = "#6E4B9E", colour = "#6E4B9E",
      linewidth = 0.6, alpha = 0.8, width = 0.7
    ),
    anno_point(
      x = c("FCER1A", "RP11-879F14.2"), group = c("x3", "x3"),
      colour = "#3D3D3D", size = 2.0, shape = 16
    )
  ) +
  ## bottom: three bracket layers
  anno_track(
    "bottom", height = 0.18, gap = 0.04, place = "inside", across = TRUE,
    panel = "Other",
    anno_segment(
      x = c("CCR7", "FOLR3"), group = c("x1", "x1"),
      colour = "#0C727C", linewidth = 0.8,
      branch = TRUE, branch_dir = 1, branch_len = 0.4
    )
  ) +
  anno_track(
    "bottom", height = 0.22, gap = 0.04, place = "inside", across = TRUE,
    panel = "Other",
    anno_segment(
      x = c("GZMK", "LINC00926"), group = c("x2", "x2"),
      colour = "#7E1416", linewidth = 0.8,
      branch = TRUE, branch_dir = 1, branch_len = 0.4
    )
  ) +
  anno_track(
    "bottom", height = 0.26, gap = 0.04, place = "inside", across = TRUE,
    panel = "Other",
    anno_segment(
      x = c("FCER1A", "RP11-879F14.2"), group = c("x3", "x3"),
      colour = "#3D3D3D", linewidth = 0.8,
      branch = TRUE, branch_dir = 1, branch_len = 0.4
    )
  ) +
  ## top: three block layers with endpoint points
  anno_track(
    "top", height = 0.22, gap = 0.05, place = "outside", across = TRUE,
    panel = "T cells",
    anno_rect(
      x = c("LEF1", "S100A12"), group = c("x4", "x4"),
      fill = "#FEE500", colour = "#FEE500",
      linewidth = 0.6, alpha = 0.85, width = 0.7
    ),
    anno_point(
      x = c("LEF1", "S100A12"), group = c("x4", "x4"),
      colour = "#9983BD", size = 2.0, shape = 16
    )
  ) +
  anno_track(
    "top", height = 0.26, gap = 0.05, place = "outside", across = TRUE,
    panel = "T cells",
    anno_rect(
      x = c("AQP3", "VPREB3"), group = c("x5", "x5"),
      fill = "#8A9FD1", colour = "#8A9FD1",
      linewidth = 0.6, alpha = 0.85, width = 0.7
    ),
    anno_point(
      x = c("AQP3", "VPREB3"), group = c("x5", "x5"),
      colour = "#3BBCA8", size = 2.0, shape = 16
    )
  ) +
  anno_track(
    "top", height = 0.30, gap = 0.05, place = "outside", across = TRUE,
    panel = "T cells",
    anno_rect(
      x = c("CDKN1C", "SH2D1B"), group = c("x6", "x6"),
      fill = "#F37B7D", colour = "#F37B7D",
      linewidth = 0.6, alpha = 0.85, width = 0.7
    ),
    anno_point(
      x = c("CDKN1C", "SH2D1B"), group = c("x6", "x6"),
      colour = "#D24B27", size = 2.0, shape = 16
    )
  ) +
  ## top: three bracket layers
  anno_track(
    "top", height = 0.18, gap = 0.04, place = "inside", across = TRUE,
    panel = "T cells",
    anno_segment(
      x = c("LEF1", "S100A12"), group = c("x4", "x4"),
      colour = "#9983BD", linewidth = 0.8,
      branch = TRUE, branch_dir = -1, branch_len = 0.4
    )
  ) +
  anno_track(
    "top", height = 0.22, gap = 0.04, place = "inside", across = TRUE,
    panel = "T cells",
    anno_segment(
      x = c("AQP3", "VPREB3"), group = c("x5", "x5"),
      colour = "#3BBCA8", linewidth = 0.8,
      branch = TRUE, branch_dir = -1, branch_len = 0.4
    )
  ) +
  anno_track(
    "top", height = 0.26, gap = 0.04, place = "inside", across = TRUE,
    panel = "T cells",
    anno_segment(
      x = c("CDKN1C", "SH2D1B"), group = c("x6", "x6"),
      colour = "#D24B27", linewidth = 0.8,
      branch = TRUE, branch_dir = -1, branch_len = 0.4
    )
  ) +
  ## right: three bracket layers
  anno_track(
    "right", height = 0.22, gap = 0.05, place = "outside", across = TRUE,
    panel = "T-cell markers",
    anno_segment(
      y = c("Naive CD4 T", "CD14+ Mono"), group = c("r1", "r1"),
      colour = "#0C727C", linewidth = 0.8,
      branch = TRUE, branch_dir = -1, branch_len = 0.4
    )
  ) +
  anno_track(
    "right", height = 0.26, gap = 0.05, place = "outside", across = TRUE,
    panel = "T-cell markers",
    anno_segment(
      y = c("Memory CD4 T", "NK"), group = c("r2", "r2"),
      colour = "#D24B27", linewidth = 0.8,
      branch = TRUE, branch_dir = -1, branch_len = 0.4
    )
  ) +
  anno_track(
    "right", height = 0.30, gap = 0.05, place = "outside", across = TRUE,
    panel = "T-cell markers",
    anno_segment(
      y = c("CD8 T", "Platelet"), group = c("r3", "r3"),
      colour = "#6E4B9E", linewidth = 0.8,
      branch = TRUE, branch_dir = -1, branch_len = 0.4
    )
  ) +
  ## right: block + endpoint points
  anno_track(
    "right", height = 0.30, gap = 0.05, place = "outside", across = TRUE,
    panel = "T-cell markers",
    anno_rect(
      y = c("DC", "B"), group = c("r4", "r4"),
      fill = "#90D5E4", colour = "#90D5E4",
      linewidth = 0.5, alpha = 0.65, width = 0.7
    ),
    anno_point(
      y = c("DC", "B"), group = c("r4", "r4"),
      colour = "#0C727C", size = 2.0, shape = 16
    )
  )
```

![](annotation-tracks_files/figure-html/cross-facet-full-1.png)

### Annotations between panels

`place = "inside"` inserts a track between the panel and the axis labels
/ strip on that side. When the selected panel has no labels on that side
(for example the bottom of the first row in a multi-row facet), the
track lands **between two panels**. This makes the panel gap itself
annotatable: choose the panel above / left of the gap with `panel =` and
the side facing the gap.

#### Row gaps in `facet_wrap()`: different gene groupings

The two gaps between three row panels do not have to share one grouping.
Here the upper gap groups the 18 genes into three lineage gene groups
(`gene_group`), while the lower gap groups them into the nine cell-type
marker classes (`class`, two genes each):

``` r

p_gap_wrap <- p_dot +
  theme(aspect.ratio = 0.32) +
  facet_wrap(~ cellGroup, ncol = 1, scales = "free_y",
             strip.position = "right")

gene_levels <- levels(dot_grid$gene)
gene_groups <- as.character(dot_grid$gene_group[match(gene_levels, dot_grid$gene)])
gene_classes <- as.character(dot_grid$class[match(gene_levels, dot_grid$gene)])

gene_cols <- c(rep("#E31A1C", 6), rep("#208A42", 6), rep("#1E78B4", 6))
class_pal <- c("#E31A1C", "#F47D2B", "#FEE500", "#208A42", "#3BBCA8",
               "#1E78B4", "#6E4B9E", "#C06CAB", "#3D3D3D")
class_cols <- rep(class_pal, each = 2)

p_gap_wrap +
  anno_track(
    "bottom", height = 0.42, gap = 0.08, place = "inside",
    panel = "T cells",
    anno_rect(
      x = gene_levels, group = gene_groups,
      fill = gene_cols, colour = gene_cols,
      linewidth = 0.6, alpha = 0.8, width = 0.7, show.legend = FALSE
    )
  ) +
  anno_track(
    "bottom", height = 0.38, gap = 0.08, place = "inside",
    panel = "Myeloid",
    anno_segment(
      x = gene_levels, group = gene_classes,
      colour = class_cols, linewidth = 0.8,
      branch = TRUE, branch_dir = 1, branch_len = 0.4, show.legend = FALSE
    )
  )
```

![](annotation-tracks_files/figure-html/gap-wrap-gene-groups-1.png)

#### Multi-layer gap annotations with different shapes

Several tracks can share one gap. The upper gap combines blocks, group
labels and centre points; the lower gap combines translucent blocks,
brackets and points. Each
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
adds one row in the gap; on `"bottom"` / `"right"` the first listed
track is closest to the panel.

``` r

row_gap_layers <- function(p) {
  p +
    ## upper gap: blocks + text + centre points
    anno_track(
      "bottom", height = 0.34, gap = 0.05, place = "inside",
      panel = "T cells",
      anno_rect(
        x = gene_levels, group = gene_groups,
        fill = gene_cols, colour = gene_cols,
        linewidth = 0.6, alpha = 0.85, width = 0.7, show.legend = FALSE
      )
    ) +
    anno_track(
      "bottom", height = 0.26, gap = 0.04, place = "inside",
      panel = "T cells",
      anno_text(
        x = gene_levels, group = gene_groups,
        size = 2.3, colour = "#222222", anchor = "center"
      )
    ) +
    anno_track(
      "bottom", height = 0.22, gap = 0.04, place = "inside",
      panel = "T cells",
      anno_point(
        x = c("AQP3", "FCER1A", "SH2D1B"),
        group = c("p1", "p2", "p3"),
        colour = c("#E31A1C", "#208A42", "#1E78B4"),
        size = 1.8, shape = 16, show.legend = FALSE
      )
    ) +
    ## lower gap: translucent blocks + brackets + points
    anno_track(
      "bottom", height = 0.22, gap = 0.05, place = "inside",
      panel = "Myeloid",
      anno_rect(
        x = gene_levels, group = gene_classes,
        fill = class_cols, colour = NA,
        linewidth = 0, alpha = 0.25, width = 0.6, show.legend = FALSE
      )
    ) +
    anno_track(
      "bottom", height = 0.30, gap = 0.04, place = "inside",
      panel = "Myeloid",
      anno_segment(
        x = gene_levels, group = gene_classes,
        colour = class_cols, linewidth = 0.8,
        branch = TRUE, branch_dir = 1, branch_len = 0.4, show.legend = FALSE
      )
    ) +
    anno_track(
      "bottom", height = 0.20, gap = 0.04, place = "inside",
      panel = "Myeloid",
      anno_point(
        x = gene_levels, colour = class_cols,
        size = 1.6, shape = 16, show.legend = FALSE
      )
    )
}

row_gap_layers(p_gap_wrap)
```

![](annotation-tracks_files/figure-html/gap-wrap-multilayer-1.png)

#### Row and column gaps in `facet_grid()`

In a two-dimensional grid the same trick works in both directions. Row
gaps use `"bottom"` + `panel =` the row above the gap; column gaps use
`"right"` + `panel =` the column to the left of the gap and
`place = "inside"`. The column-gap tracks are inserted as columns in the
gap; without `across = TRUE` each row panel resolves its own cell types,
so each column gap contains one piece per row group. `row_gap_layers()`
(defined in the previous subsection) supplies the bottom-gap tracks,
including the bottom
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md);
the helper below defines the grid and `col_gap_layers()`, including the
right `anno_text(rot = 90)`. The two text tracks are shown side by side
here for reference:

``` r

## bottom text track: inside row_gap_layers()
anno_track(
  "bottom", height = 0.26, gap = 0.04, place = "inside",
  panel = "T cells",
  anno_text(
    x = gene_levels, group = gene_groups,
    size = 2.3, colour = "#222222", anchor = "center"
  )
)

## right text track: inside col_gap_layers()
anno_track(
  "right", height = 0.22, gap = 0.04, place = "inside",
  panel = "T-cell markers",
  anno_text(
    y = cell_levels, group = cell_group_levels,
    rot = 90, size = 2.2, colour = "#222222", anchor = "center"
  )
)
```

``` r

p_gap_grid <- p_dot_grid +
  theme(aspect.ratio = 0.32) +
  facet_grid(cellGroup ~ gene_group, scales = "free")

cell_levels <- levels(dot_grid$celltype)
cell_group_levels <- as.character(dot_grid$cellGroup[match(cell_levels, dot_grid$celltype)])
row_cols <- c(rep("#E31A1C", 3), rep("#208A42", 3), rep("#1E78B4", 3))

col_gap_layers <- function(p) {
  p +
    ## column gap 1: blocks + rotated labels + centre points
    anno_track(
      "right", height = 0.26, gap = 0.05, place = "inside",
      panel = "T-cell markers",
      anno_rect(
        y = cell_levels, group = cell_group_levels,
        fill = row_cols, colour = row_cols,
        linewidth = 0.6, alpha = 0.85, width = 0.7, show.legend = FALSE
      )
    ) +
    anno_track(
      "right", height = 0.22, gap = 0.04, place = "inside",
      panel = "T-cell markers",
      anno_text(
        y = cell_levels, group = cell_group_levels,
        rot = 90, size = 2.2, colour = "#222222", anchor = "center"
      )
    ) +
    anno_track(
      "right", height = 0.18, gap = 0.04, place = "inside",
      panel = "T-cell markers",
      anno_point(
        y = c("Memory CD4 T", "FCGR3A+ Mono", "NK"),
        group = c("q1", "q2", "q3"),
        colour = c("#E31A1C", "#208A42", "#1E78B4"),
        size = 1.8, shape = 16, show.legend = FALSE
      )
    ) +
    ## column gap 2: translucent blocks + brackets + points
    anno_track(
      "right", height = 0.22, gap = 0.05, place = "inside",
      panel = "Myeloid markers",
      anno_rect(
        y = cell_levels, group = cell_group_levels,
        fill = row_cols, colour = NA,
        linewidth = 0, alpha = 0.25, width = 0.6, show.legend = FALSE
      )
    ) +
    anno_track(
      "right", height = 0.26, gap = 0.04, place = "inside",
      panel = "Myeloid markers",
      anno_segment(
        y = cell_levels, group = cell_group_levels,
        colour = row_cols, linewidth = 0.8,
        branch = TRUE, branch_dir = -1, branch_len = 0.4, show.legend = FALSE
      )
    ) +
    anno_track(
      "right", height = 0.18, gap = 0.04, place = "inside",
      panel = "Myeloid markers",
      anno_point(
        y = cell_levels, colour = row_cols,
        size = 1.5, shape = 16, show.legend = FALSE
      )
    )
}
```

The two helpers compose: the row gaps carry the gene-direction
annotations and the column gaps carry the cell-type-direction
annotations.

``` r

col_gap_layers(row_gap_layers(p_gap_grid))
```

![](annotation-tracks_files/figure-html/gap-grid-xy-1.png)

#### Cross-facet layers inside a 2D grid

`across = TRUE` also works for tracks inserted in the gaps themselves.
The example below combines both directions: the horizontal gaps carry
x-direction cross-facet blocks and brackets, while the vertical gaps
carry y-direction cross-facet blocks and brackets, each with endpoint
points.

``` r

p_gap_grid +
  ## x direction, horizontal gap below the T cells row: block + points
  anno_track(
    "bottom", height = 0.30, gap = 0.05, place = "inside",
    across = TRUE, panel = "T cells",
    anno_rect(
      x = c("CCR7", "FOLR3"), group = c("x1", "x1"),
      fill = "#E31A1C", colour = "#E31A1C",
      linewidth = 0.6, alpha = 0.8, width = 0.7
    ),
    anno_point(
      x = c("CCR7", "FOLR3"), group = c("x1", "x1"),
      colour = "#0C727C", size = 1.8, shape = 16
    )
  ) +
  anno_track(
    "bottom", height = 0.26, gap = 0.04, place = "inside",
    across = TRUE, panel = "T cells",
    anno_segment(
      x = c("GZMK", "LINC00926"), group = c("x2", "x2"),
      colour = "#208A42", linewidth = 0.8,
      branch = TRUE, branch_dir = 1, branch_len = 0.4
    ),
    anno_point(
      x = c("GZMK", "LINC00926"), group = c("x2", "x2"),
      colour = "#208A42", size = 1.8, shape = 16
    )
  ) +
  ## x direction, horizontal gap below the Myeloid row
  anno_track(
    "bottom", height = 0.30, gap = 0.05, place = "inside",
    across = TRUE, panel = "Myeloid",
    anno_rect(
      x = c("FCER1A", "RP11-879F14.2"), group = c("x3", "x3"),
      fill = "#6E4B9E", colour = "#6E4B9E",
      linewidth = 0.6, alpha = 0.8, width = 0.7
    ),
    anno_point(
      x = c("FCER1A", "RP11-879F14.2"), group = c("x3", "x3"),
      colour = "#6E4B9E", size = 1.8, shape = 16
    )
  ) +
  ## y direction, vertical gap right of the T-cell markers column
  anno_track(
    "right", height = 0.30, gap = 0.05, place = "inside",
    across = TRUE, panel = "T-cell markers",
    anno_rect(
      y = c("CD8 T", "B"), group = c("y1", "y1"),
      fill = "#1E78B4", colour = "#1E78B4",
      linewidth = 0.6, alpha = 0.8, width = 0.7
    ),
    anno_point(
      y = c("CD8 T", "B"), group = c("y1", "y1"),
      colour = "#0C727C", size = 1.8, shape = 16
    )
  ) +
  anno_track(
    "right", height = 0.26, gap = 0.04, place = "inside",
    across = TRUE, panel = "T-cell markers",
    anno_segment(
      y = c("Memory CD4 T", "NK"), group = c("y2", "y2"),
      colour = "#89288F", linewidth = 0.8,
      branch = TRUE, branch_dir = -1, branch_len = 0.4
    ),
    anno_point(
      y = c("Memory CD4 T", "NK"), group = c("y2", "y2"),
      colour = "#89288F", size = 1.8, shape = 16
    )
  ) +
  ## y direction, vertical gap right of the Myeloid markers column
  anno_track(
    "right", height = 0.30, gap = 0.05, place = "inside",
    across = TRUE, panel = "Myeloid markers",
    anno_rect(
      y = c("Naive CD4 T", "Platelet"), group = c("y3", "y3"),
      fill = "#F47D2B", colour = "#F47D2B",
      linewidth = 0.6, alpha = 0.8, width = 0.7
    ),
    anno_point(
      y = c("Naive CD4 T", "Platelet"), group = c("y3", "y3"),
      colour = "#D24B27", size = 1.8, shape = 16
    )
  )
```

![](annotation-tracks_files/figure-html/gap-grid-cross-1.png)

## Gallery

Two complete reproductions of charts from the Marsilea gallery, built
with annotation tracks. Both use
[`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md)
for the dendrograms, together with
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md)
and
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md).
In both examples the dendrograms are derived automatically from the
plot’s own data (no matrix passed), with `reorder = TRUE` handling the
axis order.

### Fat in Cooking Oils

This example combines a horizontal stacked bar chart, a per-group
dendrogram, group blocks, Trans Fat bars, flavour icons, oil names and
Omega 3 / Omega 6 bars. Because the plot is a stacked bar chart (a
discrete `oil` axis, a discrete `fat_type` fill and a numeric `pct`),
[`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md)
reshapes the plot data into an `oil x fat_type` matrix automatically.
With `group = "condition"` it clusters each cooking-condition group
separately and colours the trees by group, while `reorder = TRUE` orders
the axis to match the dendrogram — no factor pre-sorting needed.

``` r

oils <- read.csv(
  system.file("extdata", "cooking_oils.csv", package = "ggutils"),
  check.names = FALSE
)
names(oils) <- c("oil", "saturated", "polyunsat", "monounsat", "trans_fat",
                 "other_fat", "omega3", "omega6", "yield", "smoke_point",
                 "flavour", "condition")
oils$oil <- trimws(oils$oil)
oils$oil_label <- paste0(toupper(substr(oils$oil, 1, 1)), substring(oils$oil, 2))

## recode the temperature strings by prefix to avoid encoding issues
oils$condition <- as.character(oils$condition)
oils$condition <- ifelse(grepl("^Control", oils$condition), "Control",
  ifelse(grepl("^>230", oils$condition), "Deep-frying",
  ifelse(grepl("^200-229", oils$condition), "Stir-frying",
  ifelse(grepl("^150-199", oils$condition), "Light saute", "Dressings"))))

cond_order <- c("Control", "Deep-frying", "Stir-frying", "Light saute", "Dressings")
cond_labels <- c(
  "Control",
  ">230 \u00b0C\nDeep-frying",
  "200-229 \u00b0C\nStir-frying",
  "150-199 \u00b0C\nLight saute",
  "<150 \u00b0C\nDressings"
)
cond_cols <- c("#e5e7eb", "#c2410c", "#fb923c", "#fca5a5", "#fecaca")
names(cond_cols) <- cond_order
names(cond_labels) <- cond_order
fat_cols <- c("saturated", "polyunsat", "monounsat", "other_fat")

df_long <- do.call(rbind, lapply(fat_cols, function(f) {
  data.frame(oil = oils$oil, condition = oils$condition,
             fat_type = f, pct = oils[[f]] * 100)
}))

meta <- data.frame(
  oil = oils$oil,
  oil_label = as.character(oils$oil_label),
  group = oils$condition,
  group_col = cond_cols[oils$condition],
  group_label = cond_labels[oils$condition],
  trans = oils$trans_fat * 100,
  omega3 = oils$omega3 * 100,
  omega6 = oils$omega6 * 100,
  flavour_col = c("#609966", "#DC8449", "#F16767")[oils$flavour + 1],
  shape = c(16, 17, 18)[oils$flavour + 1],
  group_text_col = ifelse(oils$condition == "Deep-frying", "white", "black")
)

p_oils <- ggplot(df_long, aes(x = pct, y = oil, fill = fat_type)) +
  geom_col(orientation = "y", width = 0.8, position = "stack") +
  scale_fill_manual(
    values = c(saturated = "#cd442a", polyunsat = "#f0bd00",
               monounsat = "#7e9437", other_fat = "#eeeeee"),
    name = "Fat Content (%)",
    guide = guide_legend(ncol = 2)
  ) +
  scale_x_continuous(limits = c(0, 100), breaks = seq(0, 100, 20),
                     expand = expansion(mult = c(0, 0))) +
  scale_y_discrete(expand = expansion(add = 0.5)) +
  labs(x = "Fat Content (%)", y = NULL, title = "Fat in Cooking Oils") +
  theme_bw(base_size = 10) +
  theme(plot.title = element_text(hjust = 0.5, size = 15),
        legend.position = "bottom",
        panel.grid = element_blank(),
        axis.text.y = element_blank(),
        axis.ticks.y = element_blank())

p_oils +
  ## per-group dendrogram, derived from p_oils' data; axis ordered automatically
  anno_track("left", height = 3.2, gap = 0.1,
    anno_tree(group = "condition", method = "ward.D2",
              colours = cond_cols, linewidth = 0.8, reorder = TRUE)) +
  anno_track("left", height = 3.0, gap = 0.1,
    anno_rect(data = meta, y = meta$oil, group = "group", width = 0.95,
              fill = meta$group_col, colour = NA, height = 1,
              show.legend = FALSE),
    anno_text(data = meta, y = meta$oil, group = "group", width = 0.95,
              label = meta$group_label, size = 2.5, fontface = "bold",
              colour = meta$group_text_col, hjust = 0.5, offset = 0.5)) +
  anno_track("left", height = 1.6, gap = 0.1,
    anno_bar(data = meta, y = meta$oil, value = meta$trans, max = 4.2,
             width = 0.7, direction = "panel", fill = "#3A98B9", colour = NA)) +
  anno_track("right", height = 0.8, gap = 0.1,
    anno_point(data = meta, y = meta$oil, shape = meta$shape,
               colour = meta$flavour_col, size = 3, show.legend = FALSE)) +
  anno_track("right", height = 3.0, gap = 0.1,
    anno_text(data = meta, y = meta$oil, label = meta$oil_label,
              size = 2.7, hjust = 0, offset = 0.02)) +
  anno_track("right", height = 1.5, gap = 0.1,
    anno_bar(data = meta, y = meta$oil, value = meta$omega3, max = 50,
             width = 0.7, direction = "far", fill = "#F5E9CF", colour = NA)) +
  anno_track("right", height = 1.5, gap = 0.1,
    anno_bar(data = meta, y = meta$oil, value = meta$omega6, max = 50,
             width = 0.7, direction = "panel", fill = "#7DB9B6", colour = NA))
```

![](annotation-tracks_files/figure-html/gallery-cooking-oils-1.png)

### PBMC3k single-cell heatmap

A gene x cell-type heatmap layered with sized dots (`pct_cells`),
high-expression stars, top violins, a per-lineage row dendrogram, a gene
dendrogram, and cell count bars. The two dendrograms are
[`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md)
calls on the left and bottom tracks (the row tree uses `group` to draw
separate Lymphoid / Myeloid trees).

``` r

pbmc_dir <- system.file("extdata", "pbmc3k", package = "ggutils")
exp <- read.csv(file.path(pbmc_dir, "exp.csv"), row.names = 1, check.names = FALSE)
pct <- read.csv(file.path(pbmc_dir, "pct_cells.csv"), row.names = 1, check.names = FALSE)
count <- read.csv(file.path(pbmc_dir, "count.csv"), check.names = FALSE)
mat <- as.matrix(exp)
norm <- apply(mat, 2, function(x) x / sqrt(sum(x^2)))  # L2-normalize each gene
pct_mat <- as.matrix(pct)
count_val <- setNames(count$Value, count[["Cell Type"]])

group_of <- c(
  "CD4 T" = "Lymphoid", "B" = "Lymphoid", "CD8 T" = "Lymphoid", "NK" = "Lymphoid",
  "CD14 Monocytes" = "Myeloid", "FCGR3A Monocytes" = "Myeloid",
  "Dendritic" = "Myeloid", "Megakaryocytes" = "Myeloid"
)
row_top <- character()
for (g in c("Lymphoid", "Myeloid")) {
  cells <- names(group_of)[group_of == g]
  hc <- hclust(dist(norm[cells, , drop = FALSE]), method = "ward.D2")
  row_top <- c(row_top, cells[hc$order])
}
row_levels <- rev(row_top)
cell_labels <- c(
  "B" = "B", "NK" = "NK", "CD4 T" = "CD4 T", "CD8 T" = "CD8 T",
  "FCGR3A Monocytes" = "FCGR3A\nMonocytes",
  "CD14 Monocytes" = "CD14\nMonocytes",
  "Dendritic" = "Dendritic", "Megakaryocytes" = "Megakaryocytes"
)
col_order <- colnames(norm)[hclust(dist(t(norm)), method = "single")$order]

dfp <- data.frame(
  cell = factor(rep(rownames(norm), times = ncol(norm)), levels = row_levels),
  gene = factor(rep(colnames(norm), each = nrow(norm)), levels = col_order),
  grp = rep(unname(group_of[rownames(norm)]), times = ncol(norm)),
  expr = as.vector(norm),
  pct = as.vector(pct_mat)
)
high <- dfp[dfp$expr > 0.7, , drop = FALSE]
df_exp <- data.frame(
  gene = factor(rep(colnames(norm), each = nrow(norm)), levels = col_order),
  expr = as.vector(mat)
)
p_violin <- ggplot(df_exp, aes(x = gene, y = expr)) +
  geom_violin(fill = "#ee6666", colour = NA, scale = "count", width = 0.85) +
  scale_x_discrete(limits = col_order, expand = expansion(add = 0.5)) +
  scale_y_continuous(limits = c(-1, 10.5), expand = c(0, 0)) +
  theme_void() + theme(plot.margin = margin(0, 0, 0, 0))

row_cols <- c(Lymphoid = "#33A6B8", Myeloid = "#B481BB")
meta <- data.frame(
  cell = factor(row_levels, levels = row_levels),
  cell_label = unname(cell_labels[row_levels]),
  group = unname(group_of[row_levels]),
  group_col = unname(row_cols[group_of[row_levels]]),
  count = unname(count_val[row_levels])
)

p_pbmc <- ggplot(dfp, aes(x = gene, y = cell)) +
  geom_tile(aes(fill = expr), colour = NA) +
  geom_point(aes(size = pct), shape = 21, fill = NA,
             colour = "#6E75A4", stroke = 0.8) +
  geom_point(data = high, aes(x = gene, y = cell, colour = "High"),
             shape = 8, size = 2.2) +
  scale_fill_gradientn(
    colours = c("#f7fcf5", "#c7e9c0", "#74c476", "#238b45", "#00441b"),
    limits = c(0, max(norm)), oob = scales::squish, breaks = c(0, 0.5, 1),
    name = "Normalized\nExpression"
  ) +
  scale_size_area(max_size = 8, limits = c(0, 100),
                  breaks = c(13.3125, 22.1875, 35.5, 44.375),
                  labels = c("13.3125", "22.1875", "35.5", "44.375"),
                  name = "% of cells") +
  scale_colour_manual(values = c(High = "#DB4D6D"), name = NULL) +
  scale_x_discrete(limits = col_order, expand = expansion(add = 0.5)) +
  scale_y_discrete(limits = row_levels, expand = expansion(add = 0.5)) +
  theme_minimal(base_size = 10) +
  theme(panel.grid = element_blank(), axis.title = element_blank(),
        axis.text.x = element_text(angle = 90, hjust = 1, vjust = 0.5, size = 8),
        axis.text.y = element_blank(), axis.ticks = element_blank(),
        legend.position = "right")

p_pbmc +
  anno_track("top", height = 2.2, gap = 0.05,
    anno_plot(p_violin, width = 1, height = 1)) +
  anno_track("bottom", height = 1.1, gap = 0.05,
    anno_tree(method = "single", linewidth = 0.7, reorder = FALSE)) +
  anno_track("left", height = 1.6, gap = 0.05,
    anno_tree(group = "grp", method = "ward.D2",
              colours = row_cols, linewidth = 0.8, reorder = FALSE)) +
  anno_track("left", height = 1.4, gap = 0.05,
    anno_rect(data = meta, y = meta$cell, group = "group", width = 0.95,
              fill = meta$group_col, colour = NA, show.legend = FALSE),
    anno_text(data = meta, y = meta$cell, group = "group", width = 0.95,
              label = meta$group, rot = 90, colour = "white",
              fontface = "bold", size = 3, hjust = 0.5, offset = 0.5)) +
  anno_track("left", height = 1.8, gap = 0.05,
    anno_text(data = meta, y = meta$cell, label = meta$cell_label,
              size = 3, hjust = 1, offset = 0.04)) +
  anno_track("right", height = 1.2, gap = 0.08,
    anno_bar(data = meta, y = meta$cell, value = meta$count,
             max = max(meta$count), width = 0.7, direction = "panel",
             fill = "#fac858", colour = NA)) +
  anno_track("right", height = 1.0, gap = 0.05,
    anno_text(data = meta, y = meta$cell, label = meta$count,
              size = 2.8, hjust = 0, offset = 0.05))
```

![](annotation-tracks_files/figure-html/gallery-pbmc3k-1.png)

## Notes

- [`coord_radial()`](https://ggplot2.tidyverse.org/reference/coord_radial.html)
  is not supported by annotation tracks yet (a clear error is raised).
- A gradient block or triangle is drawn along the focal axis; the track
  `height` sets its thickness.
- `place = "orig"` draws on the label layer of that side; if the side
  has no axis labels (for example `"top"` while the x labels are at the
  bottom), the overlay lands in the empty label cell.
