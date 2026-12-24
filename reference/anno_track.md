# Annotation tracks for ggplot2

`anno_track()` adds a row or column of annotations next to the panel:
`"top"` and `"bottom"` tracks align to the horizontal axis, `"left"` and
`"right"` tracks align to the vertical axis. Tracks occupy their own row
or column unless `place = "orig"` overlays the original axis labels.

## Usage

``` r
anno_track(
  side = c("top", "bottom", "left", "right"),
  ...,
  height = 0.8,
  gap = 0.1,
  panel = NULL,
  place = c("inside", "outside", "orig"),
  across = FALSE
)

# S3 method for class 'ggutils_anno_track'
print(x, ...)
```

## Arguments

- side:

  Side of the panel to attach the track to.

- ...:

  Annotation elements created by
  [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
  [`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
  [`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
  [`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
  [`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
  [`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md),
  [`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md),
  [`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
  or
  [`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md).
  They are drawn in the order given.

- height:

  Thickness of the track in cm (perpendicular to the axis).

- gap:

  Distance between the panel and the track in cm.

- panel:

  Facet value(s) to annotate, e.g. `panel = "cell type1"`. An unnamed
  vector matches any facet value. Named conditions such as
  `c(row = "A", col = "B")` must all match. A named list allows several
  values per dimension. `NULL` selects all panels. Ignored without
  facets.

- place:

  Where to place the track relative to the axis labels of that side:
  `"inside"` (default) inserts a new row / column between the panel and
  the labels / facet strip; `"outside"` inserts it beyond the labels
  (between the labels and the axis title); `"orig"` draws the track
  directly on top of the original axis label layer (no new row / column,
  so `height` is ignored and the track uses the label layer's extent).

- across:

  If `TRUE`, resolve elements **across facets**: rows sharing the same
  `group` are connected by one annotation spanning several panels
  instead of being drawn separately in each panel. Requires a facetted
  plot and a `group` on the element (`group = "col"` or
  `aes(group = col)`).

- x:

  An `anno_track()` object.

## Value

An object of class `ggutils_anno_track` to be added to a ggplot with
`+`.

## Details

A data frame containing facet columns is subset by panel before matching
categories. Omit those columns to share the same annotation table across
panels. Give positions in original data units, including on log scales.
Hiding an axis break does not remove the corresponding category.
Cross-panel groups need
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
or
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md)
and a separate track. Radial coordinates do not support side tracks.

## See also

[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md),
[`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md),
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md)

Other annotation tracks:
[`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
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
df <- data.frame(
  cat = factor(paste0("C", 1:6)),
  value = c(3, 6, 2, 8, 5, 1),
  group = rep(c("g1", "g2"), each = 3)
)
p <- ggplot(df, aes(cat, value)) +
  geom_col(aes(fill = group))

p +
  anno_track("top", height = 0.6,
    anno_rect(aes(fill = group), width = 0.85)
  ) +
  anno_track("bottom", height = 0.5,
    anno_point(aes(colour = group), size = 2)
  )


## all four sides: top / bottom follow the x axis, left / right the y axis
df2 <- data.frame(
  gene = factor(rep(paste0("G", 1:4), each = 3)),
  cell = factor(rep(paste0("S", 1:3), times = 4)),
  value = c(3, 6, 2, 8, 5, 1, 4, 7, 2, 5, 3, 6)
)
p2 <- ggplot(df2, aes(gene, cell)) +
  geom_point(aes(size = value, colour = value)) +
  scale_colour_viridis_c()
p2 +
  anno_track("top", height = 0.5,
    anno_rect(aes(fill = gene), width = 0.8)) +
  anno_track("bottom", height = 0.5,
    anno_point(aes(colour = gene), size = 2.5)) +
  anno_track("left", height = 0.5,
    anno_rect(aes(fill = cell), width = 0.8)) +
  anno_track("right", height = 0.5,
    anno_point(aes(colour = cell), size = 2.5))


## place: where the track sits relative to the axis labels
p + anno_track("bottom", height = 0.5, place = "inside",
  anno_point(aes(colour = group), size = 2.5))

p + anno_track("bottom", height = 0.5, place = "outside",
  anno_rect(aes(fill = group), width = 0.85))

p + anno_track("bottom", height = 0.5, place = "orig",
  anno_rect(aes(fill = group), width = 0.85, height = 0.4, alpha = 0.5))
```
