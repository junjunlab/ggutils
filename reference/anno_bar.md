# Bar annotation element

Draws one bar per category inside an
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
with the bar length controlled by `value` and the track thickness by
`max`. On `"top"` / `"bottom"` tracks bars grow vertically; on `"left"`
/ `"right"` tracks they grow horizontally. `direction` chooses where
each bar starts across the track thickness: `"panel"` (default) starts
next to the panel, `"far"` starts at the far edge, and `"center"`
centres the bar.

## Usage

``` r
anno_bar(
  mapping = NULL,
  data = NULL,
  x = NULL,
  y = NULL,
  value = NULL,
  max = NULL,
  width = 0.8,
  fill = NULL,
  colour = NULL,
  linewidth = NULL,
  linetype = NULL,
  alpha = NULL,
  direction = c("panel", "far", "center"),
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

- value:

  Numeric bar length, or a mapped column (`aes(value = ...)`). Values
  must be non-negative.

- max:

  Maximum value mapped to the full track thickness. `NULL` (default)
  uses the largest `value` in the panel; values above `max` are clipped
  to the full thickness.

- width:

  Width of each block in data units (one category = 1 on a discrete
  axis).

- fill, colour, linewidth, linetype, alpha:

  Bar fill, outline and transparency; these support
  [`aes()`](https://ggplot2.tidyverse.org/reference/aes.html) mappings
  like
  [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md).

- direction:

  Where bars start across the track thickness: `"panel"` (next to the
  panel, growing outwards), `"far"` (far edge, growing towards the
  panel) or `"center"` (centred on the track).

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

  Whether to show a standard ggplot2 legend for the mapped or manual bar
  aesthetics (default `TRUE`), following the same rules as
  [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md).

## Value

An annotation element to be passed to
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).

## See also

[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`ComplexHeatmap::anno_text()`](https://rdrr.io/pkg/ComplexHeatmap/man/anno_text.html)

Other annotation tracks:
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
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
#> Warning: package 'ggplot2' was built under R version 4.5.3
df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1),
                 group = rep(c("g1", "g2"), each = 3))
p <- ggplot(df, aes(cat, value)) + geom_col()
p + anno_track("right", height = 1.2,
  anno_bar(aes(fill = group), value = c(1, 3, 2, 6, 4, 5),
           max = 6, width = 0.7)
)
```
