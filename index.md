# ggutils

![ggutils logo](reference/figures/logo.png)

[![R-CMD-check](https://github.com/junjunlab/ggutils/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/junjunlab/ggutils/actions/workflows/R-CMD-check.yaml)
[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![License:
MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![R \>=
4.1](https://img.shields.io/badge/R-%3E%3D%204.1-blue.svg)](https://cran.r-project.org/)
[![ggplot2 \>=
4.0](https://img.shields.io/badge/ggplot2-%3E%3D%204.0-blueviolet.svg)](https://ggplot2.tidyverse.org/)
[![Docs](https://img.shields.io/badge/docs-pkgdown-2E7D6B.svg)](https://junjunlab.github.io/ggutils/)

> Small, reusable utilities for `ggplot2`.

Use `ggutils` to label crowded axes, cluster heatmaps, place annotation
tracks beside panels and draw long sequences on a spiral.

## Features

- **[`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md)**
  – readable labels on crowded axes: pick the labels (`which`, `n`),
  spread them over several rows / columns without overlap, and tie every
  label back to its tick with a leader line.
- **[`guide_axis_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  /
  [`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  /
  [`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)**
  – hierarchical clustering on the axes: the axis is ordered by the
  dendrogram and the tree is drawn next to it, one tree per panel with
  free facets. On a
  [`coord_radial()`](https://ggplot2.tidyverse.org/reference/coord_radial.html)
  plot the theta tree becomes a ring dendrogram (inside the hole or
  outside the circle) and a partial arc gets an arc-shaped r-axis tree.
- **[`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)**
  –
  [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
  with scales that are free per panel instead of per row / column.
- **[`coord_spiral()`](https://junjunlab.github.io/ggutils/reference/coord_spiral.md)**
  – an Archimedean spiral coordinate with matching angle and radial
  axes, for long sequences that would otherwise need many rows.
- **Annotation tracks** –
  [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md) +
  [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)
  /
  [`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md)
  /
  [`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md)
  /
  [`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
  /
  [`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md):
  annotate beside the panel (top / bottom / left / right) in a gtable
  row or column of its own. Elements take
  [`aes()`](https://ggplot2.tidyverse.org/reference/aes.html) mappings
  like layers, reuse the plot’s trained scales, aggregate groups, and
  follow facets, free scales, flipped and cluster-reordered axes.
  `place = "inside" / "outside" / "orig"` controls whether a track sits
  before, after or on top of the axis labels.
- **Additional tracks** – compare values with
  [`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
  attach a dendrogram with
  [`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md),
  embed a plot or patchwork composition with
  [`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
  or magnify a region with
  [`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md).
- **In-panel annotations** –
  [`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md),
  [`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md),
  [`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md),
  [`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md)
  and
  [`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md):
  draw points, rectangles (optionally rounded), segments / brackets,
  text and gradient triangles inside the panel at data coordinates,
  following every scale, facet and coordinate of the plot.
- **Data and layout helpers** – the bundled `airway_heatmap`,
  `pbmc3k_markers` and `pbmc3k_dotplot` data, plus the exported layout
  algorithms
  [`smart_align()`](https://junjunlab.github.io/ggutils/reference/smart_align.md),
  [`box_arrange()`](https://junjunlab.github.io/ggutils/reference/box_arrange.md)
  and
  [`smart_stack()`](https://junjunlab.github.io/ggutils/reference/smart_stack.md).

## Installation

Requires R \>= 4.1 and **ggplot2 \>= 4.0.0**.

``` r

# install.packages("remotes")
remotes::install_github("junjunlab/ggutils")
```

## Quick start

The upper track shows each category’s score even when some ticks are
hidden.

``` r

library(ggplot2)
library(ggutils)

d <- data.frame(item = LETTERS[1:5], score = c(5, 3, 7, 4, 8))
ggplot(d, aes(item, score)) +
  geom_point(size = 3) +
  scale_x_discrete(breaks = c("A", "C", "E")) +
  anno_track("top", anno_bar(aes(value = score), fill = "#247B86"))
```

The scripts in `inst/examples` save plots in a temporary directory by
default. Set `ggutils_FIG_DIR` to keep the images in a directory of your
choice.

## Documentation

- **Reference manual**: <https://junjunlab.github.io/ggutils/reference/>
- **Articles**:
  - [Smart axis
    guides](https://junjunlab.github.io/ggutils/articles/smart-axis-guides.html)
  - [Coordinates](https://junjunlab.github.io/ggutils/articles/coord-spiral.html)
  - [Cluster
    trees](https://junjunlab.github.io/ggutils/articles/guide-axis-cluster.html)
  - [Facets
    (facet_gridn)](https://junjunlab.github.io/ggutils/articles/facet-gridn.html)
  - [Annotation
    tracks](https://junjunlab.github.io/ggutils/articles/annotation-tracks.html)

## Credits

The overlap-free label compaction is a port of `smartAlign` from
**circlize**; the box arrangement is a port from **ComplexHeatmap**. The
ggplot2 guide integration is new.
