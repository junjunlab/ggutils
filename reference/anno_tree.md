# Tree / dendrogram annotation element

Draws a hierarchical clustering dendrogram inside an
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).
`x` can be an [`stats::hclust()`](https://rdrr.io/r/stats/hclust.html)
object, a [`stats::dist()`](https://rdrr.io/r/stats/dist.html) object, a
matrix / data frame, or a list of `hclust` objects. When a matrix or
data frame is supplied the clustering is computed automatically: rows
are clustered on left / right tracks and columns on top / bottom tracks
(override with `by`). Use `group` to cluster each group separately and
draw a forest.

## Usage

``` r
anno_tree(
  x = NULL,
  data = NULL,
  method = "complete",
  dist_method = "euclidean",
  by = c("auto", "rows", "cols"),
  group = NULL,
  colours = NULL,
  leaf_pos = NULL,
  linewidth = 0.7,
  padding = 0.05,
  reorder = TRUE
)
```

## Arguments

- x:

  An `hclust` object, a `dist` object, a matrix / data frame, or a list
  of `hclust` objects. If `NULL` (and `data` is `NULL`), the clustering
  matrix is derived automatically from the plot's own data and aesthetic
  mapping (same as
  [`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  without `data`).

- data:

  Alias for `x` when supplying a matrix or data frame.

- method:

  Clustering method passed to
  [`stats::hclust()`](https://rdrr.io/r/stats/hclust.html) when `x` is
  not already an `hclust` (default `"complete"`).

- dist_method:

  Distance method passed to
  [`stats::dist()`](https://rdrr.io/r/stats/dist.html) (default
  `"euclidean"`).

- by:

  Which margin of a matrix / data frame to cluster: `"auto"` (default)
  clusters rows on left / right tracks and columns on top / bottom
  tracks; `"rows"` / `"cols"` set it explicitly.

- group:

  Optional grouping vector for a matrix / data frame (or names for a
  list of `hclust` objects). Each group is clustered separately and
  drawn as its own tree. When `x` is `NULL` (matrix derived from the
  plot), `group` can be a single column name in the plot data, looked up
  per focal category automatically.

- colours:

  Tree colour(s): a single colour, one colour per tree, or a named
  vector matched to the group / list names.

- leaf_pos:

  Optional named numeric vector of leaf positions in npc along the focal
  axis. By default leaf labels are matched to the discrete axis
  categories of the panel, including categories without ticks.

- linewidth:

  Line width of the tree branches in points (matching
  [`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)'s
  `lwd`; default `0.7`).

- padding:

  Fraction of the track thickness kept free at the far side (default
  `0.05`).

- reorder:

  If `TRUE` (default), reorder the focal discrete axis to the clustering
  leaf order. The original axis settings are preserved. Extra categories
  follow the ordered leaves and trigger a warning. Use `FALSE` when the
  axis order is already fixed or when `leaf_pos` is used.

## Value

An annotation element to be passed to
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).

## See also

[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)

Other annotation tracks:
[`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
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
p <- ggplot(df, aes(value, cat)) + geom_col(orientation = "y")
p + anno_track("left", height = 1.5,
  anno_tree(matrix(c(3, 6, 2, 8, 5, 1), ncol = 1,
                   dimnames = list(levels(df$cat), "value")),
            method = "ward.D2")
)
```
