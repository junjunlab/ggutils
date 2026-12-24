# Embedded plot annotation element

Embeds a plot object inside an
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).
The object can be a `grid` grob, a `ggplot`, a `patchwork` / `cowplot`
composition, a base `recordedplot` (redrawn as a vector grob with
gridGraphics), or a function returning one of these. A list of objects
is recycled across panels.

## Usage

``` r
anno_plot(
  plot = NULL,
  x = 0.5,
  y = 0.5,
  width = 1,
  height = 1,
  inherit = "auto"
)
```

## Arguments

- plot:

  Plot object, list of plot objects, or a function returning one. A
  function is called with `panel = <panel id>`; use `function(...) ...`
  when the panel id is not needed.

- x, y:

  Centre of the embedded plot inside the track cell, in npc coordinates
  (`0.5` = centre).

- width, height:

  Size of the embedded plot as a fraction of the track cell (`1` = fill
  the cell).

- inherit:

  Unused; kept for symmetry with the other elements.

## Value

An annotation element to be passed to
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).

## See also

[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md)

Other annotation tracks:
[`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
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
df <- data.frame(cat = factor(paste0("C", 1:5)), value = 1:5)
p <- ggplot(df, aes(cat, value)) + geom_col()
spark <- ggplot(df, aes(cat, value)) + geom_line() + theme_void()
p + anno_track("top", height = 1.5, anno_plot(spark))
#> `geom_line()`: Each group consists of only one observation.
#> ℹ Do you need to adjust the group aesthetic?
```
