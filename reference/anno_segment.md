# Segment annotation element

A thick segment for each category inside an
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
optionally with branch ticks at both ends (as in a bracket / dendrogram
annotation).

## Usage

``` r
anno_segment(
  mapping = NULL,
  data = NULL,
  x = NULL,
  y = NULL,
  width = 0.8,
  colour = NULL,
  linewidth = NULL,
  linetype = NULL,
  alpha = NULL,
  branch = FALSE,
  branch_dir = 1,
  branch_len = 0.3,
  arrow = NULL,
  branch_arrow = NULL,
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

- width:

  Width of each block in data units (one category = 1 on a discrete
  axis).

- colour, linewidth, linetype, alpha:

  Line colour, width, type and transparency.

- branch:

  Draw branch ticks at both ends of each segment.

- branch_dir:

  Direction of the branch ticks: `1` (up / right) or `-1` (down / left).

- branch_len:

  Length of the branch ticks as a fraction of the track thickness.

- arrow:

  Optional [`grid::arrow()`](https://rdrr.io/r/grid/arrow.html) drawn at
  the ends of the segments.

- branch_arrow:

  Optional [`grid::arrow()`](https://rdrr.io/r/grid/arrow.html) drawn at
  the ends of the branch ticks.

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
  line aesthetics (`colour`, `linewidth`, `linetype`, `alpha`). `TRUE`
  (default) shows it whenever a varying colour / line aesthetic is
  available; a constant single colour without a `group` vector adds
  nothing (with `group` labels it gets one key for its group). As with
  [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
  constant colour vectors (e.g. `colour = c("#E31A1C", "#1E78B4")`)
  combined with a `group` vector also produce a standard legend with
  line keys labelled by `group`, and mapped colours with
  `inherit = FALSE` get keys from the local palette. The key glyph is a
  horizontal line segment regardless of `branch`. Set `FALSE` to
  suppress the legend.

## Value

An annotation element to be passed to
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).

## See also

[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md)

Other annotation tracks:
[`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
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
p <- ggplot(df, aes(cat, value)) + geom_col()
p + anno_track("top", height = 0.8,
  anno_segment(aes(colour = group), width = 0.9, branch = TRUE, branch_dir = 1)
)

## a standard ggplot2 legend for the segment colours
p + anno_track("top", height = 0.8,
  anno_segment(aes(colour = group), width = 0.9, branch = TRUE,
               show.legend = TRUE)
)
```
