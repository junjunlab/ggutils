# ggutils: Utilities for ggplot2

Extend ggplot2 plots with guides, annotations and additional layouts.

## Main functions

- [`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md)
  – readable labels on crowded discrete axes: pick the labels, spread
  them over rows / columns without overlap and tie every label back to
  its tick with a leader line.

- [`guide_axis_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md),
  [`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md),
  [`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md),
  [`strip_cluster()`](https://junjunlab.github.io/ggutils/reference/strip_cluster.md),
  [`cluster_order()`](https://junjunlab.github.io/ggutils/reference/cluster_order.md)
  – hierarchical clustering on a discrete axis: the axis is ordered by
  the dendrogram and the tree is drawn next to it (also on
  [`coord_radial()`](https://ggplot2.tidyverse.org/reference/coord_radial.html)
  plots and per free facet).

- [`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)
  –
  [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
  with scales that are free per panel.

- [`coord_spiral()`](https://junjunlab.github.io/ggutils/reference/coord_spiral.md),
  [`scale_x_spiral_axis()`](https://junjunlab.github.io/ggutils/reference/scale_spiral_axis.md),
  [`scale_y_spiral_axis()`](https://junjunlab.github.io/ggutils/reference/scale_spiral_axis.md)
  – an Archimedean spiral coordinate with matching angle and radial
  axes.

- [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
  and its elements
  [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
  [`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
  [`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
  [`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
  [`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md),
  [`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
  [`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md),
  [`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
  and
  [`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md)
  – annotation tracks beside the panel (top / bottom / left / right):
  each track gets its own gtable row or column, elements take
  [`aes()`](https://ggplot2.tidyverse.org/reference/aes.html) mappings
  like layers, reuse the plot's trained scales, aggregate groups and
  follow facets, free scales, flipped and cluster-reordered axes.

- [`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md),
  [`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md),
  [`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md),
  [`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md),
  [`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md)
  – in-panel annotations at data positions: points, rectangles, segments
  / brackets, text and gradient triangles.

- [`smart_align()`](https://junjunlab.github.io/ggutils/reference/smart_align.md),
  [`box_arrange()`](https://junjunlab.github.io/ggutils/reference/box_arrange.md),
  [`smart_stack()`](https://junjunlab.github.io/ggutils/reference/smart_stack.md)
  – the pure layout algorithms used inside the guides.

The overlap-free label compaction is a port of the `smartAlign`
algorithm of the [circlize](https://github.com/jokergoo/circlize)
package and of the box arrangement of the
[ComplexHeatmap](https://github.com/jokergoo/ComplexHeatmap) package.

## See also

Useful links:

- <https://github.com/junjunlab/ggutils>

- <https://junjunlab.github.io/ggutils/>

- Report bugs at <https://github.com/junjunlab/ggutils/issues>

## Author

**Maintainer**: Zhang Jun <1138976957@qq.com>
