# In-panel rectangles at data positions

`geom_anno_rect()` draws rectangles inside the panel given by data
bounds. It is an ordinary ggplot layer, so mapped aesthetics use the
plot's own scales and legends. `round = TRUE` draws rounded corners with
`radius` as a fraction of the shorter side.

## Usage

``` r
geom_anno_rect(
  mapping = NULL,
  data = NULL,
  xmin = NULL,
  xmax = NULL,
  ymin = NULL,
  ymax = NULL,
  x = NULL,
  y = NULL,
  fill = NULL,
  colour = NULL,
  linewidth = NULL,
  linetype = NULL,
  alpha = NULL,
  round = FALSE,
  radius = 0.2,
  ...,
  na.rm = TRUE,
  show.legend = NA
)
```

## Arguments

- mapping:

  Aesthetic mapping created with
  [`ggplot2::aes()`](https://ggplot2.tidyverse.org/reference/aes.html);
  `xmin`, `xmax`, `ymin` and `ymax` are required, `fill`, `colour`,
  `linewidth`, `linetype`, `alpha` are understood.

- data:

  Data frame for `mapping`.

- xmin, xmax, ymin, ymax:

  Explicit rectangle bounds (vectors recycled to a common length).

- x, y:

  Length-2 ranges `c(min, max)` as a shorthand for the bounds.

- fill, colour, linewidth, linetype, alpha:

  Constant aesthetics; they override mapped values.

- round:

  Draw rounded rectangles.

- radius:

  Corner radius as a fraction of the shorter side of the rectangle.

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
[`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md),
[`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md),
[`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)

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
[`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md),
[`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md),
[`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md)

## Examples

``` r
library(ggplot2)
df <- data.frame(x = 1:5, y = 1:5, g = letters[1:5])
p <- ggplot(df, aes(x, y)) + geom_point()

## a box around a region, optionally with rounded corners
p + geom_anno_rect(x = c(2, 4), y = c(2, 4), fill = NA, colour = "firebrick")

p + geom_anno_rect(x = c(1.5, 4.5), y = c(1.5, 4.5), fill = "gold",
                   alpha = 0.25, round = TRUE, radius = 0.2)
```
