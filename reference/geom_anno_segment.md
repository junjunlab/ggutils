# In-panel segments and brackets at data positions

`geom_anno_segment()` draws segments inside the panel between data
coordinates. With `branch = TRUE` each segment becomes a bracket with
ticks at both ends joined by the segment (for horizontal or vertical
segments), like the brackets of
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
but in data space.

## Usage

``` r
geom_anno_segment(
  mapping = NULL,
  data = NULL,
  x = NULL,
  y = NULL,
  xend = NULL,
  yend = NULL,
  colour = NULL,
  linewidth = NULL,
  linetype = NULL,
  alpha = NULL,
  arrow = NULL,
  branch = FALSE,
  branch_dir = 1,
  branch_len = 0.2,
  branch_arrow = NULL,
  ...,
  na.rm = TRUE,
  show.legend = NA
)
```

## Arguments

- mapping:

  Aesthetic mapping created with
  [`ggplot2::aes()`](https://ggplot2.tidyverse.org/reference/aes.html);
  `x`, `y`, `xend` and `yend` are required, `colour`, `linewidth`,
  `linetype`, `alpha` are understood.

- data:

  Data frame for `mapping`.

- x, y, xend, yend:

  Explicit segment end points (vectors recycled to a common length).

- colour, linewidth, linetype, alpha:

  Constant line aesthetics.

- arrow:

  Optional [`grid::arrow()`](https://rdrr.io/r/grid/arrow.html) heads on
  the segments.

- branch:

  Draw a bracket instead of a plain segment: ticks at both ends joined
  by the segment (for horizontal / vertical segments).

- branch_dir:

  Direction of the bracket ticks: `1` up (horizontal segments) / right
  (vertical segments), `-1` down / left.

- branch_len:

  Tick length in cm.

- branch_arrow:

  Optional [`grid::arrow()`](https://rdrr.io/r/grid/arrow.html) heads on
  the bracket ticks.

- ...:

  Passed on to
  [`ggplot2::layer()`](https://ggplot2.tidyverse.org/reference/layer.html).

- na.rm:

  Remove missing values silently.

- show.legend:

  Whether to show a legend for mapped aesthetics.

## Value

A ggplot layer to be added to a plot with `+`.

## See also

[`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md),
[`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md),
[`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md),
[`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md),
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
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md),
[`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md),
[`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md),
[`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md),
[`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md),
[`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md)

## Examples

``` r
library(ggplot2)
df <- data.frame(x = 1:5, y = 1:5, g = letters[1:5])
p <- ggplot(df, aes(x, y)) + geom_point()

## segments and brackets between data positions
p + geom_anno_segment(x = c(1, 3), xend = c(2, 5), y = 5.5, yend = 5.5)

p + geom_anno_segment(x = c(1, 3), xend = c(2, 5), y = 5.6, yend = 5.6,
                      branch = TRUE, branch_dir = 1, branch_len = 0.15)
```
