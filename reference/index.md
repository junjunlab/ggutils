# Package index

## Smart axis guides

When a discrete axis carries too many labels, keep only the ones you ask
for, draw a leader line back to each tick, and spread the labels over
several rows (x axis) or columns (y axis) outside the panel.

- [`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md)
  : Smart axis labels for ggplot2

## Coordinates

Bend an ordinary ggplot into an Archimedean spiral: x runs along the
spiral as the angle, y as the radius of the lane, with an angular axis
and a radial tick axis, and full facet_wrap() / facet_grid() support.

- [`coord_spiral()`](https://junjunlab.github.io/ggutils/reference/coord_spiral.md)
  : Spiral coordinates for ggplot2
- [`scale_x_spiral_axis()`](https://junjunlab.github.io/ggutils/reference/scale_spiral_axis.md)
  [`scale_y_spiral_axis()`](https://junjunlab.github.io/ggutils/reference/scale_spiral_axis.md)
  : Fine-tune the axes drawn along a spiral

## Cluster trees

Add a hierarchical cluster tree to a discrete x / y axis: the matching
scales reorder the categories by dendrogram leaf order so tree and data
stay aligned, and faceted plots get one tree per panel attached inside
the strip.

- [`guide_axis_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  [`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  [`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
  : Cluster axis guide for ggplot2
- [`cluster_order()`](https://junjunlab.github.io/ggutils/reference/cluster_order.md)
  : Retrieve the dendrogram leaf order
- [`strip_cluster()`](https://junjunlab.github.io/ggutils/reference/strip_cluster.md)
  : Keep cluster trees inside the facet strip

## Facets

A facet_grid that frees each panel: scales = “free_x” / “free_y” /
“free” are released per panel instead of per column or per row as in
facet_grid().

- [`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)
  [`FacetGridN`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)
  :

  A `facet_grid()` that can free scales panel by panel

## Annotation tracks

Annotate beside the panel (top / bottom / left / right). A track is a
real gtable row or column of its own, so it is never clipped and never
overlaps the axis labels; anno_track() collects elements, and the
elements (rect, point, text, segment, triangle) take aes() mappings like
layers, reuse the plot’s trained scales, aggregate groups and follow
facets, free scales, flipped and cluster-reordered axes. Colour
annotations show standard ggplot2 legends by default
(`show.legend = TRUE`, mapped aesthetics or manual colour vectors);
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
embeds an existing ggplot, grob, patchwork / cowplot composition or base
plot inside a track cell, and
[`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md)
magnifies a data region of the plot with a highlight rectangle and a
rebuilt inset panel (continuous, discrete, flipped, log and faceted
plots supported).

- [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
  [`print(`*`<ggutils_anno_track>`*`)`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
  : Annotation tracks for ggplot2
- [`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md)
  : Rectangle annotation element
- [`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md)
  : Bar annotation element
- [`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md)
  : Tree / dendrogram annotation element
- [`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md)
  : Point annotation element
- [`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md)
  : Text annotation element
- [`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md)
  : Segment annotation element
- [`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md)
  : Gradient triangle annotation element
- [`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)
  : Embedded plot annotation element
- [`anno_zoom()`](https://junjunlab.github.io/ggutils/reference/anno_zoom.md)
  : Zoomed inset annotation element

## In-panel annotations

Annotations that belong to the data area rather than to a side track:
points, rectangles (optionally rounded), segments and brackets, text
labels and gradient triangles placed at data coordinates. Being ordinary
ggplot layers they follow every scale, facet and coordinate of the plot,
and mapped aesthetics use the plot’s own scales and legends.

- [`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md)
  : In-panel points at data positions
- [`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md)
  : In-panel rectangles at data positions
- [`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md)
  : In-panel segments and brackets at data positions
- [`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md)
  : In-panel text labels at data positions
- [`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md)
  : In-panel gradient triangles at data positions

## Layout algorithms

The three low level placement algorithms used inside the guides: one
dimensional anti overlap packing (a port of circlize::smartAlign), box
arrangement (a port of ComplexHeatmap::BoxArrange) and multi row
stacking on top of them. They can also be called on their own.

- [`smart_align()`](https://junjunlab.github.io/ggutils/reference/smart_align.md)
  :

  One-dimensional label-box de-overlap packing (a `smartAlign()` port)

- [`box_arrange()`](https://junjunlab.github.io/ggutils/reference/box_arrange.md)
  :

  One-dimensional label-box clustering and packing (a `BoxArrange` port)

- [`smart_stack()`](https://junjunlab.github.io/ggutils/reference/smart_stack.md)
  : Multi-row label placement engine

## Datasets

Real data used by the examples and the vignette: an RNA seq heat map
from GEO GSE52778 (a 300 highly variable genes x 8 samples matrix of row
z scores) and the marker table and dot plot data from the Seurat PBMC3k
tutorial.

- [`airway_heatmap`](https://junjunlab.github.io/ggutils/reference/airway_heatmap.md)
  : Processed RNA-seq expression matrix (GEO GSE52778)
- [`pbmc3k_markers`](https://junjunlab.github.io/ggutils/reference/pbmc3k_markers.md)
  : PBMC3k single-cell marker table
- [`pbmc3k_dotplot`](https://junjunlab.github.io/ggutils/reference/pbmc3k_dotplot.md)
  : PBMC3k dot plot data
