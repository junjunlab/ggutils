# Gradient triangle annotation element

A gradient-filled triangle spanning a range of the focal axis, inside an
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).
It fills the whole track thickness; choose the track `height` to set its
depth.

## Usage

``` r
anno_triangle(
  mapping = NULL,
  data = NULL,
  x = NULL,
  y = NULL,
  type = c("RD", "LU", "RU", "LD"),
  fill_cols = NULL,
  border = FALSE,
  border_colour = "black",
  linewidth = NULL,
  linetype = NULL,
  alpha = NULL,
  n_bins = 100,
  extend = FALSE,
  inherit = "auto"
)
```

## Arguments

- mapping:

  Optional aesthetic mapping; only the focal axis (`aes(x = )` for
  `"top"` / `"bottom"`, `aes(y = )` for `"left"` / `"right"`) is used
  and evaluated to a numeric or categorical range.

- data:

  Optional data frame for `mapping`.

- x, y:

  Range of the triangle along the focal axis, e.g. `x = c(1, 21)` or
  `x = c("C1", "C6")`. `x` for `"top"` / `"bottom"` tracks, `y` for
  `"left"` / `"right"` tracks.

- type:

  Orientation of the triangle: `"RD"` (right angle at top-left), `"LU"`
  (bottom-right), `"RU"` (bottom-left) or `"LD"` (top-right).

- fill_cols:

  Colours of the gradient (default: a green-blue palette).

- border:

  Draw an outline around the triangle.

- border_colour:

  Outline colour.

- linewidth:

  Outline width.

- linetype:

  Outline line type.

- alpha:

  Fill transparency.

- n_bins:

  Number of gradient steps.

- extend:

  If `TRUE`, ignore the `x` / `y` range and span the whole panel along
  the focal axis, so both ends of the triangle align with the start and
  end of the axis: left / right on `"top"` / `"bottom"` tracks, top /
  bottom on `"left"` / `"right"` tracks. Default `FALSE` uses the
  explicit or mapped range.

- inherit:

  Unused; kept for symmetry with the other elements.

## Value

An annotation element to be passed to
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).

## See also

[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)

Other annotation tracks:
[`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md),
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
  anno_triangle(x = c(1, 6), type = "RD", border = TRUE)
)
```
