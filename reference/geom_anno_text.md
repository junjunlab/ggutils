# In-panel text labels at data positions

`geom_anno_text()` draws text labels inside the panel at data
coordinates, with the same aesthetics as
[`ggplot2::geom_text()`](https://ggplot2.tidyverse.org/reference/geom_text.html).

## Usage

``` r
geom_anno_text(
  mapping = NULL,
  data = NULL,
  x = NULL,
  y = NULL,
  label = NULL,
  size = 3.5,
  colour = NULL,
  angle = 0,
  hjust = 0.5,
  vjust = 0.5,
  family = NULL,
  fontface = NULL,
  alpha = NULL,
  lineheight = NULL,
  ...,
  na.rm = TRUE,
  show.legend = NA
)
```

## Arguments

- mapping:

  Aesthetic mapping created with
  [`ggplot2::aes()`](https://ggplot2.tidyverse.org/reference/aes.html);
  `x`, `y` and `label` are required, `colour`, `size`, `angle`, `hjust`,
  `vjust`, `family`, `fontface`, `alpha`, `lineheight` are understood.

- data:

  Data frame for `mapping`.

- x, y:

  Explicit positions (vectors recycled to a common length).

- label:

  Text label (or a mapped column with `aes(label = )`).

- size:

  Font size in mm.

- colour, alpha, family, fontface:

  Constant text style.

- angle:

  Rotation angle in degrees (as in
  [`ggplot2::geom_text()`](https://ggplot2.tidyverse.org/reference/geom_text.html)).

- hjust, vjust:

  Horizontal and vertical justification.

- lineheight:

  Line height of multi-line text.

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
[`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md)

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
[`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md)

## Examples

``` r
library(ggplot2)
df <- data.frame(x = 1:5, y = 1:5, g = letters[1:5])
p <- ggplot(df, aes(x, y)) + geom_point()

## text at data positions
p + geom_anno_text(x = c(1, 5), y = c(5.4, 5.4), label = c("start", "end"),
                   size = 3.2, angle = 0)
```
