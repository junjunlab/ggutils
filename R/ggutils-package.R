#' ggutils: Utilities for ggplot2
#'
#' Small, reusable helpers that plug into the usual `ggplot2` grammar -- no
#' new geometry, no special data format -- so a plot keeps being a plot.
#' Each helper solves one concrete problem and comes with runnable examples.
#'
#' @section Main functions:
#' * [guide_axis_smart()] -- readable labels on crowded discrete axes: pick the
#'   labels, spread them over rows / columns without overlap and tie every
#'   label back to its tick with a leader line.
#' * [guide_axis_cluster()], [scale_x_cluster()], [scale_y_cluster()],
#'   [strip_cluster()], [cluster_order()] -- hierarchical clustering on a
#'   discrete axis: the axis is ordered by the dendrogram and the tree is drawn
#'   next to it (also on `coord_radial()` plots and per free facet).
#' * [facet_gridn()] -- `facet_grid()` with scales that are free per panel.
#' * [coord_spiral()], [scale_x_spiral_axis()], [scale_y_spiral_axis()] -- an
#'   Archimedean spiral coordinate with matching angle and radial axes.
#' * [anno_track()] and its elements [anno_rect()], [anno_point()],
#'   [ggutils::anno_text()], [anno_segment()], [anno_triangle()] -- annotation tracks
#'   beside the panel (top / bottom / left / right): each track gets its own
#'   gtable row or column, elements take `aes()` mappings like layers, reuse
#'   the plot's trained scales, aggregate groups and follow facets, free
#'   scales, flipped and cluster-reordered axes.
#' * [geom_anno_point()], [geom_anno_rect()], [geom_anno_segment()],
#'   [geom_anno_text()], [geom_anno_triangle()] -- in-panel annotations at
#'   data positions: points, rectangles, segments / brackets, text and
#'   gradient triangles.
#' * [smart_align()], [box_arrange()], [smart_stack()] -- the pure layout
#'   algorithms used inside the guides.
#'
#' The overlap-free label compaction is a port of the `smartAlign` algorithm of
#' the [circlize](https://github.com/jokergoo/circlize) package and of the box
#' arrangement of the
#' [ComplexHeatmap](https://github.com/jokergoo/ComplexHeatmap) package.
#'
#' @keywords internal
#' @importFrom grid unit unit.c gpar gList gTree setChildren textGrob
#'   segmentsGrob convertWidth convertHeight stringWidth stringHeight
#'   grobWidth grobHeight viewport pushViewport popViewport nullGrob
#'   makeContent
"_PACKAGE"

#' @importFrom rlang `%||%`
#' @keywords internal
NULL

## ---------------------------------------------------------------------------
## Package state
## ---------------------------------------------------------------------------

## Registered in .onLoad(); see zzz.R
.ggse_env <- new.env(parent = emptyenv())
