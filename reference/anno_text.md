# Text annotation element

A text label for each category inside an
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).
When no `label` is mapped or supplied, the category names themselves are
drawn.

## Usage

``` r
anno_text(
  mapping = NULL,
  data = NULL,
  x = NULL,
  y = NULL,
  label = NULL,
  size = 3.5,
  colour = NULL,
  rot = 0,
  hjust = 0.5,
  vjust = 0.5,
  family = NULL,
  fontface = NULL,
  alpha = NULL,
  width = 0.8,
  anchor = c("auto", "start", "center", "end"),
  offset = 0.5,
  group = FALSE,
  inherit = "auto"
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

- label:

  Text label, or a mapped column (`aes(label = ...)`).

- size:

  Font size in mm (as in
  [`ggplot2::geom_text()`](https://ggplot2.tidyverse.org/reference/geom_text.html)).

- colour, alpha:

  Text colour and transparency.

- rot:

  Rotation angle in degrees.

- hjust, vjust:

  Horizontal and vertical justification.

- family:

  Font family.

- fontface:

  Font face.

- width:

  Width of the group block the label belongs to (same meaning as in
  [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)).
  Only used for aggregated labels with `anchor = "start"` / `"end"`, so
  a label can start at the left edge of a block drawn by an
  [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)
  /
  [`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
  of the same width.

- anchor:

  Anchor of an aggregated label inside its group block: `"auto"`
  (default) starts at the left edge on `"top"` / `"bottom"` tracks (like
  rotated class labels) and centres on `"left"` / `"right"` tracks;
  `"start"`, `"center"` and `"end"` set it explicitly.

- offset:

  Position across the track thickness: `0` = next to the panel, `0.5`
  (default) = centre of the track, `1` = far edge. Useful for rotated
  labels that should start just above the blocks and grow outwards, e.g.
  `offset = 0.06` on a tall `"top"` track.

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

## Value

An annotation element to be passed to
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).

## See also

[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md)

Other annotation tracks:
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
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
df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1))
p <- ggplot(df, aes(cat, value)) + geom_col()
p + anno_track("top", height = 0.5,
  anno_text(size = 3, rot = 45)
)
```
