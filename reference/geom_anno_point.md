# In-panel points at data positions

`geom_anno_point()` draws points inside the panel at data coordinates.
It is the counterpart of
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
for annotations that belong to the data area rather than to a side track
– for example marking cells of a correlation matrix, or points placed by
position (`x = -0.8` just left of the panel when the coordinate has
`clip = "off"`). Being an ordinary ggplot layer it follows every scale,
facet and coordinate of the plot.

## Usage

``` r
geom_anno_point(
  mapping = NULL,
  data = NULL,
  x = NULL,
  y = NULL,
  size = 2.5,
  shape = 19,
  colour = NULL,
  fill = NULL,
  alpha = NULL,
  ...,
  na.rm = TRUE,
  show.legend = FALSE
)
```

## Arguments

- mapping:

  Aesthetic mapping created with
  [`ggplot2::aes()`](https://ggplot2.tidyverse.org/reference/aes.html);
  `x` and `y` are required, `colour`, `fill`, `shape`, `size`, `alpha`
  are understood.

- data:

  Data frame for `mapping`.

- x, y:

  Explicit positions (vectors recycled to a common length). When given
  they are used as data columns and mapped to `x` / `y`.

- size:

  Point size in mm. An explicit constant overrides a mapped size.

- shape:

  Point shape code. Omit it to use a mapped shape.

- colour, fill, alpha:

  Constant aesthetics. When `colour` is omitted and not mapped, points
  take the default discrete palette in row order.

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

[`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md),
[`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md),
[`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md),
[`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md),
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md)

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
[`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md),
[`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md),
[`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md),
[`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md)

## Examples

``` r
library(ggplot2)
df <- data.frame(x = 1:5, y = 1:5, g = letters[1:5])
p <- ggplot(df, aes(x, y)) + geom_point()

## points at arbitrary data positions
p + geom_anno_point(x = c(1.5, 3.5), y = c(4, 2), size = 3)


## mapped aesthetics
p + geom_anno_point(data = df, aes(x = x, y = y, colour = g), size = 3)
```
