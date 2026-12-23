# Point annotation element

A point for each category inside an
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).

## Usage

``` r
anno_point(
  mapping = NULL,
  data = NULL,
  x = NULL,
  y = NULL,
  size = 2.5,
  shape = NULL,
  colour = NULL,
  fill = NULL,
  alpha = NULL,
  group = FALSE,
  inherit = "auto",
  show.legend = TRUE
)
```

## Arguments

- mapping:

  Optional aesthetic mapping created with
  [`ggplot2::aes()`](https://ggplot2.tidyverse.org/reference/aes.html).
  `fill`, `colour`, `linewidth`, `linetype` and `alpha` are understood.
  The positional key defaults to the plot's own axis mapping, so
  `anno_rect(aes(fill = group))` colours every category by `group`.

- data:

  Optional data frame to take the mapped columns from. Defaults to the
  plot data.

- x, y:

  Explicit positions along the focal axis (data values or category
  names). `x` is used by `"top"` / `"bottom"` tracks, `y` by `"left"` /
  `"right"` tracks. When omitted the plot's axis mapping is used.

- size:

  Point size in mm.

- shape:

  Point shape (ggplot2 shape code), or a mapped column.

- colour, fill, alpha:

  Point colour, fill (shapes 21-25) and transparency.

- group:

  Aggregate categories into one block per group. `TRUE` uses the plot's
  mapped `colour` / `fill` / `group` column; a column name aggregates by
  that column. Aggregation is only applied to rectangles and segments
  (points and text stay one per category).

- inherit:

  Whether to reuse the plot's trained scale for the same mapped column.
  `"auto"` (default) reuses it only when the plot maps the same column
  to the same aesthetic, so annotation colours match the plot; `TRUE`
  always tries the plot scale; `FALSE` always uses the default palette.

- show.legend:

  Whether to show a standard ggplot2 legend for the mapped or manual
  colour aesthetics (colour / fill and, for points, shape / size).
  `TRUE` (default) adds the legend whenever a varying colour aesthetic
  is available, so annotations with mapped colours or per-group colour
  vectors show a legend out of the box; a constant single colour without
  a `group` vector adds nothing (with a `group` vector such as
  `fill = "#F47D2B", group = c("g5", "g5")` it shows one key labelled
  `g5`). When the legend applies, an invisible legend-only layer is
  added to the plot, so the legend follows the usual ggplot2 rules:
  theme placement, merging with existing legends, `guide_*()` settings
  and the plot's trained scales. If the plot does not map the same
  column, the legend layer trains the scale from the annotation data, so
  the annotation adopts that scale and its colours match the legend
  keys. Alternatively, **without
  [`aes()`](https://ggplot2.tidyverse.org/reference/aes.html)**,
  constant colour vectors such as
  `fill = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4")` combined with
  `group = c("g1", "g1", "g2", "g2")` (or one colour per category) also
  get a standard legend: keys are labelled by the unique `group` values
  (or the categories) and take the colours at each group's first
  appearance; the legend title is `"group"` for a `group` vector, the
  column name when `group` names a column, otherwise `"fill"` /
  `"colour"`. Manual/local legends that share a title across tracks are
  combined into one legend at the plot level (a key overlays every
  geometry using that label and lays out in 2 / 3 key columns once it
  has more than 5 / 10 keys), so several annotation tracks still produce
  a single standard legend. `inherit = FALSE` mapped colours use the
  annotation's local palette, and the legend keys are built from that
  same local palette. Set `FALSE` to suppress the legend.

## Value

An annotation element to be passed to
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).

## See also

[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md)

Other annotation tracks:
[`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md),
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md),
[`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md),
[`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md),
[`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md),
[`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md),
[`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md),
[`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md)

## Examples

``` r
library(ggplot2)
df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1),
                 group = rep(c("g1", "g2"), each = 3))
p <- ggplot(df, aes(cat, value)) + geom_col(aes(fill = group))
p + anno_track("bottom", height = 0.5,
  anno_point(aes(colour = group), size = 2.5)
)

## a standard ggplot2 legend for the point colours
p + anno_track("bottom", height = 0.5,
  anno_point(aes(colour = group), size = 2.5, show.legend = TRUE)
)
```
