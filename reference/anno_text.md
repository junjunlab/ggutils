# Text annotation element

A text label for each category inside an
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).
When no `label` is mapped or supplied, the category names themselves are
drawn. `label` can also be a list with one character vector per
position, so one category can show several text annotations; those
values are joined with `sep` and can be wrapped to `wrap_width` with
`wrap = TRUE`.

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
  sep = " ",
  wrap = FALSE,
  wrap_width = NULL,
  lineheight = 1.2,
  padding = 0.1,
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

  Text label, a mapped column (`aes(label = ...)`), or a list of
  character vectors (one vector per position, for several labels in one
  category). Values for one position are joined with `sep`.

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
  of the same width. This is **not** the text-wrapping width; use
  `wrap_width` for that.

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

- sep:

  Separator used to join several labels of one position (default `" "`);
  `sep = "\n"` puts each value on its own line.

- wrap:

  If `TRUE`, wrap each label block to `wrap_width` (in cm) or to the
  track-cell width minus `padding` when `wrap_width = NULL`.

- wrap_width:

  Maximum line width in cm when `wrap = TRUE`; `NULL` (default) uses the
  width of the track cell minus `padding`.

- lineheight:

  Line-height multiplier (passed to
  [`grid::gpar()`](https://rdrr.io/r/grid/gpar.html)).

- padding:

  Padding in cm kept on both sides when `wrap_width = NULL` and
  `wrap = TRUE`.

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
[`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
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
df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1))
p <- ggplot(df, aes(cat, value)) + geom_col()
p + anno_track("top", height = 0.5,
  anno_text(size = 3, rot = 45)
)


## several labels per category, wrapped to a fixed width
p + anno_track("top", height = 1.2,
  anno_text(x = levels(df$cat),
            label = list(c("a", "b"), c("a", "b", "c"), "a",
                         c("a", "b", "c", "d"), c("a", "b"), "a"),
            wrap = TRUE, wrap_width = 1.8, size = 2.6)
)
```
