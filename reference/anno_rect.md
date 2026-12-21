# Rectangle annotation element

A coloured block for each category (or each group of categories when
`group` is used) inside an
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).

## Usage

``` r
anno_rect(
  mapping = NULL,
  data = NULL,
  x = NULL,
  y = NULL,
  width = 0.8,
  height = 1,
  fill = NULL,
  colour = NULL,
  linewidth = NULL,
  linetype = NULL,
  alpha = NULL,
  round = FALSE,
  radius = 0.1,
  group = FALSE,
  inherit = "auto",
  gradient = FALSE,
  gradient_cols = NULL,
  gradient_n = 50,
  rev = FALSE,
  border = FALSE,
  border_colour = NULL,
  rotate = 0,
  shift = 0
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

- height:

  Fraction (0-1) of the track thickness the block occupies.

- fill, colour, linewidth, linetype, alpha:

  Constant aesthetics. Constants override mapped values.

- round:

  Draw rounded rectangles.

- radius:

  Corner radius for rounded rectangles (fraction of the shorter side).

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

- gradient:

  Fill each block with a colour gradient along the focal axis instead of
  a flat colour. With `gradient_cols = NULL` the gradient runs from
  white to the block's `fill` colour; a colour vector gives one ramp for
  all blocks; a list of colour vectors gives one ramp per block
  (recycled).

- gradient_cols:

  Colours for the gradient (see `gradient`).

- gradient_n:

  Number of gradient steps.

- rev:

  Reverse the gradient direction.

- border:

  Draw an outline around a gradient block.

- border_colour:

  Outline colour for `border = TRUE` (defaults to `colour`, or black
  when that is `NULL`).

- rotate:

  Shear the block into a parallelogram, following rotated axis labels.
  Angle in degrees (e.g. `45` for labels rotated by 45 degrees).

- shift:

  Extra shift of the sheared block along the focal axis, as a fraction
  of the track thickness (positive = right / up).

## Value

An annotation element to be passed to
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).

## See also

[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md)

Other annotation tracks:
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md),
[`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md),
[`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md),
[`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md),
[`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md),
[`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md)

## Examples

``` r
library(ggplot2)
df <- data.frame(
  cat = factor(paste0("C", 1:6)),
  value = c(3, 6, 2, 8, 5, 1),
  group = rep(c("g1", "g2"), each = 3)
)
p <- ggplot(df, aes(cat, value)) + geom_col(aes(fill = group))

p + anno_track("top", height = 0.6,
  anno_rect(aes(fill = group), width = 0.85)
)

p + anno_track("top", height = 0.6,
  anno_rect(aes(fill = group), group = TRUE)
)

p + anno_track("bottom", height = 0.6,
  anno_rect(aes(fill = group), gradient = TRUE, border = TRUE)
)
```
