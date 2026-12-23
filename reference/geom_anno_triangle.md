# In-panel gradient triangles at data positions

`geom_anno_triangle()` fills the bounding box `xmin`..`xmax` x
`ymin`..`ymax` with a gradient triangle clipped to its shape – the
in-panel version of
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md).
The gradient is rendered once as a raster with an analytic triangular
alpha mask, so it is smooth on any background and works with
transparency.

## Usage

``` r
geom_anno_triangle(
  mapping = NULL,
  data = NULL,
  xmin = NULL,
  xmax = NULL,
  ymin = NULL,
  ymax = NULL,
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
  ...,
  na.rm = TRUE,
  show.legend = FALSE
)
```

## Arguments

- mapping:

  Aesthetic mapping created with
  [`ggplot2::aes()`](https://ggplot2.tidyverse.org/reference/aes.html);
  `xmin`, `xmax`, `ymin` and `ymax` are required.

- data:

  Data frame for `mapping`.

- xmin, xmax, ymin, ymax:

  Explicit bounding box (vectors recycled to a common length).

- x, y:

  Length-2 ranges `c(min, max)` as a shorthand for the bounds.

- type:

  Orientation of the triangle: `"RD"`, `"LU"`, `"RU"` or `"LD"`.

- fill_cols:

  Gradient colours (a colour vector, or a list with one colour vector
  per triangle).

- border:

  Draw an outline around the triangle.

- border_colour, linewidth, linetype:

  Outline style.

- alpha:

  Transparency of the gradient.

- n_bins:

  Number of gradient steps.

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
[`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md),
[`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md),
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md)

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
[`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md),
[`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md)

## Examples

``` r
library(ggplot2)
df <- data.frame(x = 1:5, y = 1:5, g = letters[1:5])
p <- ggplot(df, aes(x, y)) + geom_point()

## gradient triangle inside the panel
p + geom_anno_triangle(x = c(2, 5), y = c(2, 5), type = "RD",
                       border = TRUE, alpha = 0.6)
```
