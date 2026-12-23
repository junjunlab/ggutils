## ---------------------------------------------------------------------------
## Annotation tracks: specification objects
## ---------------------------------------------------------------------------
## `anno_track()` collects annotation elements (`anno_rect()`, `anno_point()`,
## `anno_text()`, `anno_segment()`, `anno_triangle()`) into one side track; the
## track is attached to a ggplot with `+` and stored on the plot.  Elements keep
## their mapping as quosures -- nothing is evaluated until `ggplot_build()`,
## when the trained scales and the panel ranges are both available (see
## anno-resolve.R).  The track itself is drawn into the finished gtable by
## `ggplot_gtable()` (see anno-grob.R), in a row / column of its own next to
## the panel.

.anno_new_elem <- function(type, mapping, data, params, group, inherit) {
  if (!is.null(mapping)) {
    if (!inherits(mapping, "uneval")) {
      cli::cli_abort("{.arg mapping} must be created with {.fn ggplot2::aes}.")
    }
    nm <- names(mapping)
    nm <- sub("^color$", "colour", nm)
    names(mapping) <- nm
  }
  if (!is.null(data) && !is.data.frame(data)) {
    cli::cli_abort("{.arg data} must be a data frame.")
  }
  if (is.character(inherit)) {
    inherit <- match.arg(inherit, "auto")
  }
  if (!is.logical(inherit) && !identical(inherit, "auto")) {
    cli::cli_abort("{.arg inherit} must be {.val auto}, {.code TRUE} or {.code FALSE}.")
  }
  structure(
    list(type = type, mapping = mapping, data = data, params = params,
         group = group, inherit = inherit),
    class = "ggutils_anno_elem"
  )
}

#' Annotation tracks for ggplot2
#'
#' `anno_track()` adds a row or column of annotations next to the panel:
#' `"top"` and `"bottom"` tracks align to the horizontal axis, `"left"` and
#' `"right"` tracks align to the vertical axis.  The track gets its own gtable
#' row / column, so it is never clipped and never overlaps the axis labels.
#'
#' @param side Side of the panel to attach the track to.
#' @param ... Annotation elements created by [anno_rect()], [anno_point()],
#'   [anno_bar()], [ggutils::anno_text()], [anno_segment()], [anno_triangle()],
#'   [anno_tree()] or [anno_plot()].  They are drawn in the order given.
#' @param height Thickness of the track in cm (perpendicular to the axis).
#' @param gap Distance between the panel and the track in cm.
#' @param panel Facet value(s) to annotate, e.g. `panel = "cell type1"`.
#'   `NULL` (default) annotates every panel.  Ignored on an unfacetted plot.
#' @param place Where to place the track relative to the axis labels of that
#'   side: `"inside"` (default) inserts a new row / column between the panel
#'   and the labels / facet strip; `"outside"` inserts it beyond the labels
#'   (between the labels and the axis title); `"orig"` draws the track
#'   directly on top of the original axis label layer (no new row / column,
#'   so `height` is ignored and the track uses the label layer's extent).
#' @param across If `TRUE`, resolve elements **across facets**: rows sharing
#'   the same `group` are connected by one annotation spanning several panels
#'   instead of being drawn separately in each panel.  Requires a facetted
#'   plot and a `group` on the element (`group = "col"` or `aes(group = col)`).
#'
#' @return An object of class `ggutils_anno_track` to be added to a ggplot with
#'   `+`.
#' @seealso [anno_rect()], [anno_point()], [anno_bar()], [ggutils::anno_text()],
#'   [anno_segment()], [anno_triangle()], [anno_tree()], [anno_plot()],
#'   [anno_zoom()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(
#'   cat = factor(paste0("C", 1:6)),
#'   value = c(3, 6, 2, 8, 5, 1),
#'   group = rep(c("g1", "g2"), each = 3)
#' )
#' p <- ggplot(df, aes(cat, value)) +
#'   geom_col(aes(fill = group))
#'
#' p +
#'   anno_track("top", height = 0.6,
#'     anno_rect(aes(fill = group), width = 0.85)
#'   ) +
#'   anno_track("bottom", height = 0.5,
#'     anno_point(aes(colour = group), size = 2)
#'   )
#'
#' ## all four sides: top / bottom follow the x axis, left / right the y axis
#' df2 <- data.frame(
#'   gene = factor(rep(paste0("G", 1:4), each = 3)),
#'   cell = factor(rep(paste0("S", 1:3), times = 4)),
#'   value = c(3, 6, 2, 8, 5, 1, 4, 7, 2, 5, 3, 6)
#' )
#' p2 <- ggplot(df2, aes(gene, cell)) +
#'   geom_point(aes(size = value, colour = value)) +
#'   scale_colour_viridis_c()
#' p2 +
#'   anno_track("top", height = 0.5,
#'     anno_rect(aes(fill = gene), width = 0.8)) +
#'   anno_track("bottom", height = 0.5,
#'     anno_point(aes(colour = gene), size = 2.5)) +
#'   anno_track("left", height = 0.5,
#'     anno_rect(aes(fill = cell), width = 0.8)) +
#'   anno_track("right", height = 0.5,
#'     anno_point(aes(colour = cell), size = 2.5))
#'
#' ## place: where the track sits relative to the axis labels
#' p + anno_track("bottom", height = 0.5, place = "inside",
#'   anno_point(aes(colour = group), size = 2.5))
#' p + anno_track("bottom", height = 0.5, place = "outside",
#'   anno_rect(aes(fill = group), width = 0.85))
#' p + anno_track("bottom", height = 0.5, place = "orig",
#'   anno_rect(aes(fill = group), width = 0.85, height = 0.4, alpha = 0.5))
anno_track <- function(side = c("top", "bottom", "left", "right"),
                       ..., height = 0.8, gap = 0.1, panel = NULL,
                       place = c("inside", "outside", "orig"),
                       across = FALSE) {
  side <- match.arg(side)
  place <- match.arg(place)
  if (!is.logical(across) || length(across) != 1L || is.na(across)) {
    cli::cli_abort("{.arg across} must be {.code TRUE} or {.code FALSE}.")
  }
  if (!is.numeric(height) || length(height) != 1L || is.na(height) || height <= 0) {
    cli::cli_abort("{.arg height} must be a single positive number (cm).")
  }
  if (!is.numeric(gap) || length(gap) != 1L || is.na(gap) || gap < 0) {
    cli::cli_abort("{.arg gap} must be a single non-negative number (cm).")
  }
  if (!is.null(panel)) {
    if (is.factor(panel)) panel <- as.character(panel)
    if (is.list(panel)) {
      if (!length(panel) || is.null(names(panel)) ||
          any(!nzchar(names(panel)))) {
        cli::cli_abort(
          "{.arg panel} as a list must have non-empty names, e.g. {.code list(grp = \"G1\", treat = \"T1\")}."
        )
      }
    } else if (is.character(panel)) {
      if (anyNA(panel) || !length(panel)) {
        cli::cli_abort("{.arg panel} cannot be empty or contain {.code NA}.")
      }
      if (!is.null(names(panel)) && any(!nzchar(names(panel)))) {
        cli::cli_abort("Named {.arg panel} entries must have non-empty names.")
      }
    } else {
      cli::cli_abort(
        "{.arg panel} must be a character vector of facet values or a named list/vector of facet combinations."
      )
    }
  }
  elems <- list(...)
  if (!length(elems)) {
    cli::cli_abort("Supply at least one annotation element, e.g. {.fn anno_rect}.")
  }
  ok <- vapply(elems, inherits, logical(1), what = "ggutils_anno_elem")
  if (!all(ok)) {
    cli::cli_abort(c(
      "All arguments in {.code ...} must be annotation elements.",
      i = "Use {.fn anno_rect}, {.fn anno_point}, {.fn anno_bar}, {.fn anno_text}, {.fn anno_segment}, {.fn anno_triangle}, {.fn anno_tree}, {.fn anno_plot} or {.fn anno_zoom}."
    ))
  }
  structure(
    list(side = side, height = as.numeric(height), gap = as.numeric(gap),
         panel = panel, place = place, across = across, elements = elems),
    class = "ggutils_anno_track"
  )
}

#' @rdname anno_track
#' @param x An [anno_track()] object.
#' @export
print.ggutils_anno_track <- function(x, ...) {
  types <- vapply(x$elements, function(e) e$type, character(1))
  cat("<ggutils_anno_track> side = \"", x$side, "\", height = ", x$height,
      " cm, gap = ", x$gap, " cm\n", sep = "")
  if (!is.null(x$panel)) {
    cat("  panel: ", paste(x$panel, collapse = ", "), "\n", sep = "")
  }
  if (!identical(x$place %||% "inside", "inside")) {
    cat("  place: ", x$place, "\n", sep = "")
  }
  if (isTRUE(x$across)) {
    cat("  across: TRUE\n")
  }
  cat("  elements: ", paste(types, collapse = ", "), "\n", sep = "")
  invisible(x)
}

#' Rectangle annotation element
#'
#' A coloured block for each category (or each group of categories when
#' `group` is used) inside an [anno_track()].
#'
#' @inheritParams anno_track
#' @param mapping Optional aesthetic mapping created with [ggplot2::aes()].
#'   `fill`, `colour`, `linewidth`, `linetype` and `alpha` are understood.  The
#'   positional key defaults to the plot's own axis mapping, so
#'   `anno_rect(aes(fill = group))` colours every category by `group`.
#' @param data Optional data frame to take the mapped columns from.  Defaults
#'   to the plot data.
#' @param x,y Explicit positions along the focal axis (data values or category
#'   names).  `x` is used by `"top"` / `"bottom"` tracks, `y` by `"left"` /
#'   `"right"` tracks.  When omitted the plot's axis mapping is used.
#' @param width Width of each block in data units (one category = 1 on a
#'   discrete axis).
#' @param height Fraction (0-1) of the track thickness the block occupies.
#' @param fill,colour,linewidth,linetype,alpha Constant aesthetics.  Constants
#'   override mapped values.
#' @param round Draw rounded rectangles.
#' @param radius Corner radius for rounded rectangles (fraction of the
#'   shorter side).
#' @param group Aggregate categories into one block per group.  `TRUE` uses
#'   the plot's mapped `colour` / `fill` / `group` column; a column name
#'   aggregates by that column.  Aggregation is only applied to rectangles
#'   and segments (points and text stay one per category).
#' @param inherit Whether to reuse the plot's trained scale for the same
#'   mapped column.  `"auto"` (default) reuses it only when the plot maps the
#'   same column to the same aesthetic, so annotation colours match the plot;
#'   `TRUE` always tries the plot scale; `FALSE` always uses the default
#'   palette.
#' @param gradient Fill each block with a colour gradient along the focal
#'   axis instead of a flat colour.  With `gradient_cols = NULL` the gradient
#'   runs from white to the block's `fill` colour; a colour vector gives one
#'   ramp for all blocks; a list of colour vectors gives one ramp per block
#'   (recycled).
#' @param gradient_cols Colours for the gradient (see `gradient`).
#' @param gradient_n Number of gradient steps.
#' @param rev Reverse the gradient direction.
#' @param border Draw an outline around a gradient block.
#' @param border_colour Outline colour for `border = TRUE` (defaults to
#'   `colour`, or black when that is `NULL`).
#' @param rotate Shear the block into a parallelogram, following rotated axis
#'   labels.  Angle in degrees (e.g. `45` for labels rotated by 45 degrees).
#' @param shift Extra shift of the sheared block along the focal axis, as a
#'   fraction of the track thickness (positive = right / up).
#' @param show.legend Whether to show a standard ggplot2 legend for the mapped
#'   or manual colour aesthetics (colour / fill and, for points, shape / size).
#'   `TRUE` (default) adds the legend whenever a varying colour aesthetic is
#'   available, so annotations with mapped colours or per-group colour vectors
#'   show a legend out of the box; a constant single colour without a `group`
#'   vector adds nothing (with a `group` vector such as
#'   `fill = "#F47D2B", group = c("g5", "g5")` it shows one key labelled
#'   `g5`).  When the legend applies, an invisible legend-only layer is added
#'   to the plot, so the legend follows the usual ggplot2 rules: theme
#'   placement, merging with existing legends, `guide_*()` settings and the
#'   plot's trained scales.  If the plot does not map the same column, the
#'   legend layer trains the scale from the annotation data, so the annotation
#'   adopts that scale and its colours match the legend keys.  Alternatively,
#'   **without `aes()`**, constant colour vectors such as
#'   `fill = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4")` combined with
#'   `group = c("g1", "g1", "g2", "g2")` (or one colour per category) also get
#'   a standard legend: keys are labelled by the unique `group` values (or the
#'   categories) and take the colours at each group's first appearance; the
#'   legend title is `"group"` for a `group` vector, the column name when
#'   `group` names a column, otherwise `"fill"` / `"colour"`.  Manual/local
#'   legends that share a title across tracks are combined into one legend at
#'   the plot level (a key overlays every geometry using that label and lays
#'   out in 2 / 3 key columns once it has more than 5 / 10 keys), so several
#'   annotation tracks still produce a single standard legend.  `inherit = FALSE`
#'   mapped colours use the annotation's local palette, and the legend keys are
#'   built from that same local palette.  Set `FALSE` to suppress the legend.
#'
#' @return An annotation element to be passed to [anno_track()].
#' @seealso [anno_track()], [anno_point()], [ggutils::anno_text()], [anno_segment()],
#'   [anno_triangle()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(
#'   cat = factor(paste0("C", 1:6)),
#'   value = c(3, 6, 2, 8, 5, 1),
#'   group = rep(c("g1", "g2"), each = 3)
#' )
#' p <- ggplot(df, aes(cat, value)) + geom_col(aes(fill = group))
#'
#' p + anno_track("top", height = 0.6,
#'   anno_rect(aes(fill = group), width = 0.85)
#' )
#' p + anno_track("top", height = 0.6,
#'   anno_rect(aes(fill = group), group = TRUE)
#' )
#' p + anno_track("bottom", height = 0.6,
#'   anno_rect(aes(fill = group), gradient = TRUE, border = TRUE)
#' )
#' ## a standard ggplot2 legend for the annotation colours
#' p + anno_track("top", height = 0.6,
#'   anno_rect(aes(fill = group), width = 0.85, show.legend = TRUE)
#' )
anno_rect <- function(mapping = NULL, data = NULL, x = NULL, y = NULL,
                      width = 0.8, height = 1,
                      fill = NULL, colour = NULL, linewidth = NULL,
                      linetype = NULL, alpha = NULL,
                      round = FALSE, radius = 0.1,
                      group = FALSE, inherit = "auto",
                      gradient = FALSE, gradient_cols = NULL,
                      gradient_n = 50, rev = FALSE,
                      border = FALSE, border_colour = NULL,
                      rotate = 0, shift = 0, show.legend = TRUE) {
  if (!is.logical(show.legend) || length(show.legend) != 1L || is.na(show.legend)) {
    cli::cli_abort("{.arg show.legend} must be {.code TRUE} or {.code FALSE}.")
  }
  params <- list(x = x, y = y, width = width, height = height,
                 fill = fill, colour = colour, linewidth = linewidth,
                 linetype = linetype, alpha = alpha,
                 round = round, radius = radius,
                 gradient = gradient, gradient_cols = gradient_cols,
                 gradient_n = gradient_n, rev = rev,
                 border = border, border_colour = border_colour,
                 rotate = rotate, shift = shift, show.legend = show.legend)
  .anno_new_elem("rect", mapping, data, params, group, inherit)
}

#' Bar annotation element
#'
#' Draws one bar per category inside an [anno_track()], with the bar length
#' controlled by `value` and the track thickness by `max`.  On `"top"` /
#' `"bottom"` tracks bars grow vertically; on `"left"` / `"right"` tracks they
#' grow horizontally.  `direction` chooses where each bar starts across the
#' track thickness: `"panel"` (default) starts next to the panel, `"far"`
#' starts at the far edge, and `"center"` centres the bar.
#'
#' @inheritParams anno_rect
#' @param value Numeric bar length, or a mapped column (`aes(value = ...)`).
#'   Values must be non-negative.
#' @param max Maximum value mapped to the full track thickness.  `NULL`
#'   (default) uses the largest `value` in the panel; values above `max` are
#'   clipped to the full thickness.
#' @param direction Where bars start across the track thickness: `"panel"`
#'   (next to the panel, growing outwards), `"far"` (far edge, growing towards
#'   the panel) or `"center"` (centred on the track).
#' @param fill,colour,linewidth,linetype,alpha Bar fill, outline and
#'   transparency; these support `aes()` mappings like [anno_rect()].
#' @param show.legend Whether to show a standard ggplot2 legend for the mapped
#'   or manual bar aesthetics (default `TRUE`), following the same rules as
#'   [anno_rect()].
#'
#' @return An annotation element to be passed to [anno_track()].
#' @seealso [anno_track()], [anno_rect()], [anno_point()], [anno_text()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1),
#'                  group = rep(c("g1", "g2"), each = 3))
#' p <- ggplot(df, aes(cat, value)) + geom_col()
#' p + anno_track("right", height = 1.2,
#'   anno_bar(aes(fill = group), value = c(1, 3, 2, 6, 4, 5),
#'            max = 6, width = 0.7)
#' )
anno_bar <- function(mapping = NULL, data = NULL, x = NULL, y = NULL,
                     value = NULL, max = NULL, width = 0.8,
                     fill = NULL, colour = NULL, linewidth = NULL,
                     linetype = NULL, alpha = NULL,
                     direction = c("panel", "far", "center"),
                     group = FALSE, inherit = "auto",
                     show.legend = TRUE) {
  direction <- match.arg(direction)
  if (!is.logical(show.legend) || length(show.legend) != 1L || is.na(show.legend)) {
    cli::cli_abort("{.arg show.legend} must be {.code TRUE} or {.code FALSE}.")
  }
  if (!is.null(value)) {
    if (!is.numeric(value) || any(!is.finite(value))) {
      cli::cli_abort("{.arg value} must be numeric and finite.")
    }
    if (any(value < 0)) {
      cli::cli_abort("{.arg value} must be non-negative.")
    }
  }
  if (!is.null(max)) {
    if (!is.numeric(max) || length(max) != 1L || !is.finite(max) || max <= 0) {
      cli::cli_abort("{.arg max} must be a single positive number.")
    }
    max <- as.numeric(max)
  }
  params <- list(x = x, y = y, value = value, max = max, width = width,
                 fill = fill, colour = colour, linewidth = linewidth,
                 linetype = linetype, alpha = alpha, direction = direction,
                 show.legend = show.legend)
  .anno_new_elem("bar", mapping, data, params, group, inherit)
}

#' Tree / dendrogram annotation element
#'
#' Draws a hierarchical clustering dendrogram inside an [anno_track()].  `x`
#' can be an [stats::hclust()] object, a [stats::dist()] object, a matrix /
#' data frame, or a list of `hclust` objects.  When a matrix or data frame is
#' supplied the clustering is computed automatically: rows are clustered on
#' left / right tracks and columns on top / bottom tracks (override with
#' `by`).  Use `group` to cluster each group separately and draw a forest.
#'
#' @param x An `hclust` object, a `dist` object, a matrix / data frame, or a
#'   list of `hclust` objects.  If `NULL` (and `data` is `NULL`), the clustering
#'   matrix is derived automatically from the plot's own data and aesthetic
#'   mapping (same as [scale_y_cluster()] without `data`).
#' @param data Alias for `x` when supplying a matrix or data frame.
#' @param method Clustering method passed to [stats::hclust()] when `x` is not
#'   already an `hclust` (default `"complete"`).
#' @param dist_method Distance method passed to [stats::dist()] (default
#'   `"euclidean"`).
#' @param by Which margin of a matrix / data frame to cluster: `"auto"`
#'   (default) clusters rows on left / right tracks and columns on top /
#'   bottom tracks; `"rows"` / `"cols"` set it explicitly.
#' @param group Optional grouping vector for a matrix / data frame (or names
#'   for a list of `hclust` objects).  Each group is clustered separately and
#'   drawn as its own tree.  When `x` is `NULL` (matrix derived from the plot),
#'   `group` can be a single column name in the plot data, looked up per focal
#'   category automatically.
#' @param colours Tree colour(s): a single colour, one colour per tree, or a
#'   named vector matched to the group / list names.
#' @param leaf_pos Optional named numeric vector of leaf positions in npc
#'   along the focal axis.  By default leaf labels are matched to the discrete
#'   axis breaks of the panel.
#' @param linewidth Line width of the tree branches in points (matching
#'   [scale_y_cluster()]'s `lwd`; default `0.7`).
#' @param padding Fraction of the track thickness kept free at the far side
#'   (default `0.05`).
#' @param reorder If `TRUE` (default), reorder the focal discrete axis to the
#'   clustering leaf order automatically (sets the axis scale limits).  Use
#'   `FALSE` when the axis order is already fixed or when `leaf_pos` is used.
#'
#' @return An annotation element to be passed to [anno_track()].
#' @seealso [anno_track()], [anno_plot()], [anno_segment()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1))
#' p <- ggplot(df, aes(cat, value)) + geom_col()
#' p + anno_track("left", height = 1.5,
#'   anno_tree(matrix(c(3, 6, 2, 8, 5, 1), ncol = 1,
#'                    dimnames = list(levels(df$cat), "value")),
#'             method = "ward.D2")
#' )
anno_tree <- function(x = NULL, data = NULL,
                      method = "complete", dist_method = "euclidean",
                      by = c("auto", "rows", "cols"),
                      group = NULL, colours = NULL, leaf_pos = NULL,
                      linewidth = 0.7, padding = 0.05,
                      reorder = TRUE) {
  by <- match.arg(by)
  if (!is.null(x) && !is.null(data)) {
    cli::cli_abort("Supply only one of {.arg x} and {.arg data}.")
  }
  obj <- x %||% data
  if (!is.null(obj)) {
    if (is.list(obj) && !inherits(obj, "hclust") && !is.data.frame(obj)) {
      ok <- vapply(obj, inherits, logical(1), what = "hclust")
      if (!all(ok)) {
        cli::cli_abort("A list passed to {.arg x} must contain only {.cls hclust} objects.")
      }
    } else if (!inherits(obj, "hclust") && !inherits(obj, "dist") &&
               !is.matrix(obj) && !is.data.frame(obj)) {
      cli::cli_abort("{.arg x} must be an {.cls hclust}, {.cls dist}, matrix, data frame or a list of {.cls hclust} objects.")
    }
  }

  if (!is.character(method) || length(method) != 1L || is.na(method)) {
    cli::cli_abort("{.arg method} must be a single string.")
  }
  if (!is.character(dist_method) || length(dist_method) != 1L || is.na(dist_method)) {
    cli::cli_abort("{.arg dist_method} must be a single string.")
  }
  if (!is.null(colours)) {
    if (!is.character(colours) || anyNA(colours)) {
      cli::cli_abort("{.arg colours} must be a character vector without {.code NA}.")
    }
  }
  if (!is.null(leaf_pos)) {
    if (!is.numeric(leaf_pos) || is.null(names(leaf_pos)) ||
        any(!is.finite(leaf_pos))) {
      cli::cli_abort("{.arg leaf_pos} must be a named numeric vector.")
    }
  }
  if (!is.numeric(linewidth) || length(linewidth) != 1L ||
      !is.finite(linewidth) || linewidth <= 0) {
    cli::cli_abort("{.arg linewidth} must be a single positive number.")
  }
  if (!is.numeric(padding) || length(padding) != 1L || !is.finite(padding) ||
      padding < 0 || padding >= 1) {
    cli::cli_abort("{.arg padding} must be a number in [0, 1).")
  }
  if (!is.logical(reorder) || length(reorder) != 1L || is.na(reorder)) {
    cli::cli_abort("{.arg reorder} must be {.code TRUE} or {.code FALSE}.")
  }
  by <- if (is.null(obj)) "rows" else by
  params <- list(x = obj, method = method, dist_method = dist_method,
                 by = by, group = group, colours = colours,
                 leaf_pos = leaf_pos, linewidth = as.numeric(linewidth),
                 padding = as.numeric(padding), reorder = reorder)
  .anno_new_elem("tree", NULL, NULL, params, FALSE, "auto")
}

#' Point annotation element
#'
#' A point for each category inside an [anno_track()].
#'
#' @inheritParams anno_rect
#' @param size Point size in mm.
#' @param shape Point shape (ggplot2 shape code), or a mapped column.
#' @param colour,fill,alpha Point colour, fill (shapes 21-25) and transparency.
#'
#' @return An annotation element to be passed to [anno_track()].
#' @seealso [anno_track()], [anno_rect()], [ggutils::anno_text()], [anno_segment()],
#'   [anno_triangle()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1),
#'                  group = rep(c("g1", "g2"), each = 3))
#' p <- ggplot(df, aes(cat, value)) + geom_col(aes(fill = group))
#' p + anno_track("bottom", height = 0.5,
#'   anno_point(aes(colour = group), size = 2.5)
#' )
#' ## a standard ggplot2 legend for the point colours
#' p + anno_track("bottom", height = 0.5,
#'   anno_point(aes(colour = group), size = 2.5, show.legend = TRUE)
#' )
anno_point <- function(mapping = NULL, data = NULL, x = NULL, y = NULL,
                       size = 2.5, shape = NULL, colour = NULL, fill = NULL,
                       alpha = NULL, group = FALSE, inherit = "auto",
                       show.legend = TRUE) {
  if (!is.logical(show.legend) || length(show.legend) != 1L || is.na(show.legend)) {
    cli::cli_abort("{.arg show.legend} must be {.code TRUE} or {.code FALSE}.")
  }
  params <- list(x = x, y = y, size = size, shape = shape, colour = colour,
                 fill = fill, alpha = alpha, show.legend = show.legend)
  .anno_new_elem("point", mapping, data, params, group, inherit)
}

#' Text annotation element
#'
#' A text label for each category inside an [anno_track()].  When no `label`
#' is mapped or supplied, the category names themselves are drawn.  `label`
#' can also be a list with one character vector per position, so one category
#' can show several text annotations; those values are joined with `sep` and
#' can be wrapped to `wrap_width` with `wrap = TRUE`.
#'
#' @inheritParams anno_rect
#' @param label Text label, a mapped column (`aes(label = ...)`), or a list of
#'   character vectors (one vector per position, for several labels in one
#'   category).  Values for one position are joined with `sep`.
#' @param size Font size in mm (as in [ggplot2::geom_text()]).
#' @param colour,alpha Text colour and transparency.
#' @param rot Rotation angle in degrees.
#' @param hjust,vjust Horizontal and vertical justification.
#' @param family Font family.
#' @param fontface Font face.
#' @param width Width of the group block the label belongs to (same meaning as
#'   in [anno_rect()]).  Only used for aggregated labels with
#'   `anchor = "start"` / `"end"`, so a label can start at the left edge of a
#'   block drawn by an [anno_rect()] / [anno_segment()] of the same width.
#'   This is **not** the text-wrapping width; use `wrap_width` for that.
#' @param anchor Anchor of an aggregated label inside its group block:
#'   `"auto"` (default) starts at the left edge on `"top"` / `"bottom"` tracks
#'   (like rotated class labels) and centres on `"left"` / `"right"` tracks;
#'   `"start"`, `"center"` and `"end"` set it explicitly.
#' @param offset Position across the track thickness: `0` = next to the panel,
#'   `0.5` (default) = centre of the track, `1` = far edge.  Useful for rotated
#'   labels that should start just above the blocks and grow outwards, e.g.
#'   `offset = 0.06` on a tall `"top"` track.
#' @param sep Separator used to join several labels of one position (default
#'   `" "`); `sep = "\n"` puts each value on its own line.
#' @param wrap If `TRUE`, wrap each label block to `wrap_width` (in cm) or to
#'   the track-cell width minus `padding` when `wrap_width = NULL`.
#' @param wrap_width Maximum line width in cm when `wrap = TRUE`; `NULL`
#'   (default) uses the width of the track cell minus `padding`.
#' @param lineheight Line-height multiplier (passed to [grid::gpar()]).
#' @param padding Padding in cm kept on both sides when `wrap_width = NULL`
#'   and `wrap = TRUE`.
#'
#' @return An annotation element to be passed to [anno_track()].
#' @seealso [anno_track()], [anno_rect()], [anno_point()], [anno_segment()],
#'   [anno_triangle()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1))
#' p <- ggplot(df, aes(cat, value)) + geom_col()
#' p + anno_track("top", height = 0.5,
#'   anno_text(size = 3, rot = 45)
#' )
#'
#' ## several labels per category, wrapped to a fixed width
#' p + anno_track("top", height = 1.2,
#'   anno_text(x = levels(df$cat),
#'             label = list(c("a", "b"), c("a", "b", "c"), "a",
#'                          c("a", "b", "c", "d"), c("a", "b"), "a"),
#'             wrap = TRUE, wrap_width = 1.8, size = 2.6)
#' )
anno_text <- function(mapping = NULL, data = NULL, x = NULL, y = NULL,
                      label = NULL, size = 3.5, colour = NULL, rot = 0,
                      hjust = 0.5, vjust = 0.5, family = NULL,
                      fontface = NULL, alpha = NULL, width = 0.8,
                      anchor = c("auto", "start", "center", "end"),
                      offset = 0.5,
                      sep = " ", wrap = FALSE, wrap_width = NULL,
                      lineheight = 1.2, padding = 0.1,
                      group = FALSE, inherit = "auto") {
  anchor <- match.arg(anchor)
  if (is.list(label)) {
    label <- lapply(label, function(z) {
      if (!is.character(z)) z <- as.character(z)
      if (anyNA(z)) {
        cli::cli_abort("{.arg label} cannot contain {.code NA}.")
      }
      z
    })
  } else if (!is.null(label)) {
    if (!is.character(label)) label <- as.character(label)
    if (anyNA(label)) {
      cli::cli_abort("{.arg label} cannot contain {.code NA}.")
    }
  }
  if (!is.character(sep) || length(sep) != 1L || is.na(sep)) {
    cli::cli_abort("{.arg sep} must be a single string.")
  }
  if (!is.logical(wrap) || length(wrap) != 1L || is.na(wrap)) {
    cli::cli_abort("{.arg wrap} must be {.code TRUE} or {.code FALSE}.")
  }
  if (!is.null(wrap_width)) {
    if (!is.numeric(wrap_width) || length(wrap_width) != 1L ||
        !is.finite(wrap_width) || wrap_width <= 0) {
      cli::cli_abort("{.arg wrap_width} must be a single positive number (cm).")
    }
    wrap_width <- as.numeric(wrap_width)
  }
  if (!is.numeric(lineheight) || length(lineheight) != 1L ||
      !is.finite(lineheight) || lineheight <= 0) {
    cli::cli_abort("{.arg lineheight} must be a single positive number.")
  }
  if (!is.numeric(padding) || length(padding) != 1L ||
      !is.finite(padding) || padding < 0) {
    cli::cli_abort("{.arg padding} must be a single non-negative number.")
  }
  params <- list(x = x, y = y, label = label, size = size, colour = colour,
                 rot = rot, hjust = hjust, vjust = vjust, family = family,
                 fontface = fontface, alpha = alpha, width = width,
                 anchor = anchor, offset = offset,
                 sep = sep, wrap = wrap, wrap_width = wrap_width,
                 lineheight = as.numeric(lineheight),
                 padding = as.numeric(padding))
  .anno_new_elem("text", mapping, data, params, group, inherit)
}

#' Segment annotation element
#'
#' A thick segment for each category inside an [anno_track()], optionally with
#' branch ticks at both ends (as in a bracket / dendrogram annotation).
#'
#' @inheritParams anno_rect
#' @param colour,linewidth,linetype,alpha Line colour, width, type and transparency.
#' @param branch Draw branch ticks at both ends of each segment.
#' @param branch_dir Direction of the branch ticks: `1` (up / right) or `-1`
#'   (down / left).
#' @param branch_len Length of the branch ticks as a fraction of the track
#'   thickness.
#' @param arrow Optional [grid::arrow()] drawn at the ends of the segments.
#' @param branch_arrow Optional [grid::arrow()] drawn at the ends of the
#'   branch ticks.
#' @param show.legend Whether to show a standard ggplot2 legend for the mapped
#'   or manual line aesthetics (`colour`, `linewidth`, `linetype`, `alpha`).
#'   `TRUE` (default) shows it whenever a varying colour / line aesthetic is
#'   available; a constant single colour without a `group` vector adds nothing
#'   (with `group` labels it gets one key for its group).  As with
#'   [anno_rect()], constant colour vectors (e.g.
#'   `colour = c("#E31A1C", "#1E78B4")`) combined with a `group` vector also
#'   produce a standard legend with line keys labelled by `group`, and mapped
#'   colours with `inherit = FALSE` get keys from the local palette.  The key
#'   glyph is a horizontal line segment regardless of `branch`.  Set `FALSE` to
#'   suppress the legend.
#'
#' @return An annotation element to be passed to [anno_track()].
#' @seealso [anno_track()], [anno_rect()], [anno_point()], [ggutils::anno_text()],
#'   [anno_triangle()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1),
#'                  group = rep(c("g1", "g2"), each = 3))
#' p <- ggplot(df, aes(cat, value)) + geom_col()
#' p + anno_track("top", height = 0.8,
#'   anno_segment(aes(colour = group), width = 0.9, branch = TRUE, branch_dir = 1)
#' )
#' ## a standard ggplot2 legend for the segment colours
#' p + anno_track("top", height = 0.8,
#'   anno_segment(aes(colour = group), width = 0.9, branch = TRUE,
#'                show.legend = TRUE)
#' )
anno_segment <- function(mapping = NULL, data = NULL, x = NULL, y = NULL,
                         width = 0.8, colour = NULL, linewidth = NULL,
                         linetype = NULL, alpha = NULL,
                         branch = FALSE, branch_dir = 1, branch_len = 0.3,
                         arrow = NULL, branch_arrow = NULL,
                         group = FALSE, inherit = "auto",
                         show.legend = TRUE) {
  if (!is.logical(show.legend) || length(show.legend) != 1L || is.na(show.legend)) {
    cli::cli_abort("{.arg show.legend} must be {.code TRUE} or {.code FALSE}.")
  }
  params <- list(x = x, y = y, width = width, colour = colour,
                 linewidth = linewidth, linetype = linetype, alpha = alpha,
                 branch = branch, branch_dir = branch_dir,
                 branch_len = branch_len, arrow = arrow,
                 branch_arrow = branch_arrow, show.legend = show.legend)
  .anno_new_elem("segment", mapping, data, params, group, inherit)
}

#' Gradient triangle annotation element
#'
#' A gradient-filled triangle spanning a range of the focal axis, inside an
#' [anno_track()].  It fills the whole track thickness; choose the track
#' `height` to set its depth.
#'
#' @inheritParams anno_track
#' @param mapping Optional aesthetic mapping; only the focal axis (`aes(x = )`
#'   for `"top"` / `"bottom"`, `aes(y = )` for `"left"` / `"right"`) is used
#'   and evaluated to a numeric or categorical range.
#' @param data Optional data frame for `mapping`.
#' @param x,y Range of the triangle along the focal axis, e.g.
#'   `x = c(1, 21)` or `x = c("C1", "C6")`.  `x` for `"top"` / `"bottom"`
#'   tracks, `y` for `"left"` / `"right"` tracks.
#' @param type Orientation of the triangle: `"RD"` (right angle at top-left),
#'   `"LU"` (bottom-right), `"RU"` (bottom-left) or `"LD"` (top-right).
#' @param fill_cols Colours of the gradient (default: a green-blue palette).
#' @param border Draw an outline around the triangle.
#' @param border_colour Outline colour.
#' @param linewidth Outline width.
#' @param linetype Outline line type.
#' @param alpha Fill transparency.
#' @param n_bins Number of gradient steps.
#' @param extend If `TRUE`, ignore the `x` / `y` range and span the whole
#'   panel along the focal axis, so both ends of the triangle align with the
#'   start and end of the axis: left / right on `"top"` / `"bottom"` tracks,
#'   top / bottom on `"left"` / `"right"` tracks.  Default `FALSE` uses the
#'   explicit or mapped range.
#' @param inherit Unused; kept for symmetry with the other elements.
#'
#' @return An annotation element to be passed to [anno_track()].
#' @seealso [anno_track()], [anno_rect()], [anno_segment()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1))
#' p <- ggplot(df, aes(cat, value)) + geom_col()
#' p + anno_track("top", height = 0.5,
#'   anno_triangle(x = c(1, 6), type = "RD", border = TRUE)
#' )
anno_triangle <- function(mapping = NULL, data = NULL, x = NULL, y = NULL,
                          type = c("RD", "LU", "RU", "LD"),
                          fill_cols = NULL, border = FALSE,
                          border_colour = "black", linewidth = NULL,
                          linetype = NULL, alpha = NULL,
                          n_bins = 100, extend = FALSE, inherit = "auto") {
  type <- match.arg(type)
  params <- list(x = x, y = y, type = type, fill_cols = fill_cols,
                 border = border, border_colour = border_colour,
                 linewidth = linewidth, linetype = linetype, alpha = alpha,
                 n_bins = n_bins, extend = extend)
  .anno_new_elem("triangle", mapping, data, params, FALSE, inherit)
}

#' Embedded plot annotation element
#'
#' Embeds a plot object inside an [anno_track()].  The object can be a `grid`
#' grob, a `ggplot`, a `patchwork` / `cowplot` composition, a base
#' `recordedplot` (redrawn as a vector grob with \pkg{gridGraphics}), or a
#' function returning one of these.  A list of objects is recycled across panels.
#'
#' @inheritParams anno_track
#' @param plot Plot object, list of plot objects, or a function returning one.
#'   A function is called with `panel = <panel id>`; use `function(...) ...`
#'   when the panel id is not needed.
#' @param x,y Centre of the embedded plot inside the track cell, in npc
#'   coordinates (`0.5` = centre).
#' @param width,height Size of the embedded plot as a fraction of the track
#'   cell (`1` = fill the cell).
#' @param inherit Unused; kept for symmetry with the other elements.
#'
#' @return An annotation element to be passed to [anno_track()].
#' @seealso [anno_track()], [anno_rect()], [anno_point()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(cat = factor(paste0("C", 1:5)), value = 1:5)
#' p <- ggplot(df, aes(cat, value)) + geom_col()
#' spark <- ggplot(df, aes(cat, value)) + geom_line() + theme_void()
#' p + anno_track("top", height = 1.5, anno_plot(spark))
anno_plot <- function(plot = NULL, x = 0.5, y = 0.5, width = 1, height = 1,
                      inherit = "auto") {
  if (is.null(plot)) {
    cli::cli_abort("Supply a plot object to {.fn anno_plot}.")
  }
  num1 <- function(v, nm, positive = FALSE) {
    if (!is.numeric(v) || length(v) != 1L || !is.finite(v) ||
        (positive && v <= 0)) {
      cli::cli_abort("{.arg {nm}} must be a single finite {if (positive) 'positive' else ''} number.")
    }
    as.numeric(v)
  }
  x <- num1(x, "x")
  y <- num1(y, "y")
  width <- num1(width, "width", TRUE)
  height <- num1(height, "height", TRUE)
  params <- list(plot = plot, x = x, y = y, width = width, height = height)
  .anno_new_elem("plot", NULL, NULL, params, FALSE, inherit)
}

#' Zoomed inset annotation element
#'
#' Adds a magnified view of a rectangular region of the main plot inside an
#' [anno_track()] cell, and draws a highlight rectangle around the source
#' region on the main panel.  `anno_zoom()` is only meant to be used as an
#' element of [anno_track()]: the track chooses the side, thickness, gap and
#' panel placement, while the element chooses the zoomed data region and how
#' the inset looks inside the track cell.
#'
#' The inset is produced by rebuilding the main plot with
#' [ggplot2::coord_cartesian()] set to the requested limits, so it stays a
#' vector graphic and keeps the plot's layers, scales and theme.  By default
#' the inset drops the main title / subtitle / caption / tag and hides the
#' legend (which already exists beside the main plot) and tightens the
#' coordinate window to the requested range without extra expansion.  Pass
#' `zoom_plot` to supply a custom plot for the inset instead.
#'
#' On a faceted plot the inset is built for the facet panel(s) selected by the
#' enclosing track's `panel =` argument: the plot data (and layer data) is
#' subset to that panel's facet values and the facet is dropped, so the inset
#' shows only that panel magnified.  Without `panel =` every facet panel gets
#' its own zoom inset and highlight box.  Fixed, `free`, discrete, continuous,
#' flipped and log-scaled axes are handled; the highlight rectangle of a
#' flipped plot follows the swapped panel axes automatically.
#'
#' @inheritParams anno_track
#' @param xlim,ylim Data range to magnify as a length-2 vector (continuous
#'   axis: increasing numbers; discrete axis: two category names or level
#'   indices).  `NULL` keeps the full axis range on that axis; leaving both
#'   `NULL` draws the whole panel as an overview inset.
#' @param x,y Centre of the zoom inset inside the track cell, in npc
#'   coordinates (`0.5` = centre).
#' @param width,height Size of the zoom inset as a fraction of the track cell
#'   (`1` = fill the cell), same convention as [anno_plot()].
#' @param zoom_plot Optional custom plot for the inset (a `ggplot`, grob,
#'   `patchwork` composition or base `recordedplot`).  When supplied it is
#'   rendered as given; `expand`, `clean`, `legend` and `theme` only apply to
#'   the automatic zoom clone.
#' @param panel Optional facet selection for this particular zoom element.
#'   Useful for putting several `anno_zoom()` elements with different regions
#'   into one [anno_track()]: each element is drawn in the matching panel's
#'   track cell.  Either a character vector of facet values (a panel matches
#'   when any facet variable equals one of them), or a **named** vector / list
#'   matching every facet variable, e.g. `c(grp = "G1", treat = "T1")` for one
#'   panel of a two-way `facet_grid()`.  Ignored on unfacetted plots;
#'   intersects with the enclosing track's `panel`.
#' @param expand If `TRUE`, allow the default ggplot2 expansion around the
#'   zoom limits; `FALSE` (default) fits the zoomed region exactly.
#' @param clean Remove the main plot's title, subtitle, caption and tag from
#'   the automatic zoom inset (`TRUE`, default).
#' @param legend Show the inset legend (`FALSE`, default; the main plot's
#'   legend is usually enough).
#' @param theme Optional [ggplot2::theme()] object added to the automatic
#'   zoom inset, e.g. smaller axis text.
#' @param rect Draw the highlight rectangle around the zoomed region on the
#'   main panel (`TRUE`, default).
#' @param rect_colour,rect_linewidth,rect_linetype Highlight rectangle outline
#'   colour, width and line type (defaults: grey50, 0.6, dashed).
#' @param rect_fill,rect_alpha Highlight rectangle fill colour and alpha
#'   (`NA` = no fill).
#' @param border Draw a border around the zoom inset cell (`TRUE`, default).
#' @param border_colour,border_linewidth Border colour and width.
#' @param bg Background colour behind the zoom inset (`NA` for transparent).
#' @param label Optional text label drawn in the top-left corner of the zoom
#'   inset.
#' @param label_size Label font size (mm, like `anno_text()` size).
#' @param connect If `TRUE` (default), draw two dashed connector lines from the
#'   source rectangle's corners on the nearest edge to the corresponding
#'   corners of the zoom inset box (right → right edge to inset left edge,
#'   left, top and bottom treated the same way).  The connector lines stay
#'   inside the main panel: they end on the panel border facing the track at
#'   the positions aligned with the matching edges of the zoom inset box (for
#'   a full-cell inset, at the panel corners on that side), so they never
#'   leave the main panel.  Use `FALSE` to suppress the connector lines.
#' @param connect_colour,connect_linewidth,connect_linetype Colour, width and
#'   line type of the connector lines (defaults grey50, 0.6, dashed `2`).
#' @param align_panel If `TRUE` (default), suppress the inset's native ggplot
#'   axes / titles and zero its plot margins so the inset's data panel fills
#'   the whole track cell.  On a right / left track the cell height equals the
#'   main panel height and on a top / bottom track the cell width equals the
#'   main panel width, so the zoomed panel lines up with the main panel along
#'   that axis (e.g. facet_grid zoom insets aligned with their sub-panels).
#'   Any `label` is drawn on top of the panel instead of reserving a title
#'   band.  Set `FALSE` to keep the inset's native axes and title band (in
#'   which case `axes` is ignored).
#' @param axes If `TRUE` (default, with `align_panel = TRUE`), draw tick marks
#'   and tick labels just OUTSIDE the inset box (x below the box, y to its
#'   left), like the main plot's axes.  Their font size / colour / family /
#'   face / angle / margins and tick length / colour / line width / line type
#'   are copied from the main plot's axis theme.  The enclosing track
#'   automatically reserves the needed clearance (gap, padding row or column,
#'   and padding rows below upper facet rows) so the main plot's own x axis
#'   stays attached to its panel.  Set `FALSE` to hide the outside axes.
#'   Ignored when `align_panel = FALSE` or when a custom `zoom_plot` is
#'   supplied (the custom plot keeps its own axes).
#' @param axes_size Font size (mm) of the outside axis tick labels.  `NULL`
#'   (default) uses the main plot's axis text size; a number overrides it.
#'
#' @return An annotation element to be passed to [anno_track()].
#' @seealso [anno_track()], [anno_plot()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' set.seed(1)
#' df <- data.frame(x = seq(0, 10, length.out = 60))
#' df$y <- sin(df$x) + rnorm(nrow(df), 0, 0.2)
#' p <- ggplot(df, aes(x, y)) + geom_point() + geom_line()
#'
#' ## magnify x 4-6 on the right of the plot
#' p + anno_track("right", height = 4, gap = 0.3,
#'   anno_zoom(xlim = c(4, 6), ylim = c(-1, 1),
#'             x = 0.5, y = 0.7, width = 1, height = 0.5,
#'             label = "zoom x 4-6"))
#'
#' ## a top track can host the zoom above the panel
#' p + anno_track("top", height = 3, gap = 0.3,
#'   anno_zoom(xlim = c(4, 6), x = 0.25, y = 0.5,
#'             width = 0.25, height = 0.9))
#'
#' ## no xlim / ylim -> full-plot overview inset
#' p + anno_track("right", height = 4, gap = 0.3,
#'   anno_zoom(y = 0.7, height = 0.5, label = "overview"))
#'
#' ## axis ticks / labels outside the inset box, styled like the main plot
#' p + anno_track("right", height = 4, gap = 0.3,
#'   anno_zoom(xlim = c(4, 6), ylim = c(-1, 1), axes = TRUE,
#'             label = "axes outside"))
anno_zoom <- function(xlim = NULL, ylim = NULL,
                      x = 0.5, y = 0.5, width = 1, height = 1,
                      zoom_plot = NULL,
                      expand = FALSE, clean = TRUE, legend = FALSE,
                      theme = NULL, panel = NULL,
                      rect = TRUE, rect_colour = "grey50",
                      rect_linewidth = 0.6, rect_linetype = 2,
                      rect_fill = NA, rect_alpha = NA,
                      border = TRUE, border_colour = "grey30",
                      border_linewidth = 0.5, bg = "white",
                      label = NULL, label_size = 4, align_panel = TRUE,
                      axes = TRUE, axes_size = NULL,
                      connect = TRUE, connect_colour = "grey50",
                      connect_linewidth = 0.6, connect_linetype = 2) {
  check_lim <- function(v, nm) {
    if (is.null(v)) return(v)
    if (is.numeric(v)) {
      if (length(v) != 2L || anyNA(v) || !all(is.finite(v)) || !(v[1] < v[2])) {
        cli::cli_abort("{.arg {nm}} must be two finite increasing numbers (data values).")
      }
      return(as.numeric(v))
    }
    if (is.character(v) || is.factor(v)) {
      v <- as.character(v)
      if (length(v) != 2L || anyNA(v)) {
        cli::cli_abort("{.arg {nm}} must be two category names.")
      }
      return(v)
    }
    cli::cli_abort(
      "{.arg {nm}} must be two numbers (continuous axis) or two category names (discrete axis)."
    )
  }
  xlim <- check_lim(xlim, "xlim")
  ylim <- check_lim(ylim, "ylim")
  num1 <- function(v, nm, positive = FALSE) {
    if (!is.numeric(v) || length(v) != 1L || is.na(v) || !is.finite(v) ||
        (positive && v <= 0)) {
      cli::cli_abort("{.arg {nm}} must be a single finite {if (positive) 'positive ' else ''}number.")
    }
    as.numeric(v)
  }
  x <- num1(x, "x")
  y <- num1(y, "y")
  width <- num1(width, "width", TRUE)
  height <- num1(height, "height", TRUE)
  flag <- function(v, nm) {
    if (!is.logical(v) || length(v) != 1L || is.na(v)) {
      cli::cli_abort("{.arg {nm}} must be {.code TRUE} or {.code FALSE}.")
    }
    v
  }
  expand <- flag(expand, "expand")
  clean <- flag(clean, "clean")
  legend <- flag(legend, "legend")
  rect <- flag(rect, "rect")
  border <- flag(border, "border")
  align_panel <- flag(align_panel, "align_panel")
  axes <- flag(axes, "axes")
  if (!is.null(axes_size)) axes_size <- num1(axes_size, "axes_size", TRUE)
  connect <- flag(connect, "connect")
  connect_linewidth <- num1(connect_linewidth, "connect_linewidth")
  if (connect_linewidth < 0) {
    cli::cli_abort("{.arg connect_linewidth} must be non-negative.")
  }
  if (!is.null(panel)) {
    if (is.factor(panel)) panel <- as.character(panel)
    if (is.list(panel)) {
      if (!length(panel) || is.null(names(panel)) ||
          any(!nzchar(names(panel)))) {
        cli::cli_abort(
          "{.arg panel} as a list must have non-empty names, e.g. {.code list(grp = \"G1\", treat = \"T1\")}."
        )
      }
    } else if (is.character(panel)) {
      if (anyNA(panel) || !length(panel)) {
        cli::cli_abort("{.arg panel} cannot be empty or contain {.code NA}.")
      }
      if (!is.null(names(panel)) && any(!nzchar(names(panel)))) {
        cli::cli_abort("Named {.arg panel} entries must have non-empty names.")
      }
    } else {
      cli::cli_abort(
        "{.arg panel} must be a character vector of facet values or a named list/vector of facet combinations."
      )
    }
  }
  if (!is.null(zoom_plot) &&
      !inherits(zoom_plot, c("ggplot", "grob", "gtable", "patchwork",
                             "recordedplot"))) {
    cli::cli_abort(
      "{.arg zoom_plot} must be a {.cls ggplot}, grob, {.cls patchwork} or base {.cls recordedplot} object."
    )
  }
  if (!is.null(theme) && !inherits(theme, "theme")) {
    cli::cli_abort("{.arg theme} must be a {.fn ggplot2::theme} object.")
  }
  rect_linewidth <- num1(rect_linewidth, "rect_linewidth")
  border_linewidth <- num1(border_linewidth, "border_linewidth")
  if (rect_linewidth < 0 || border_linewidth < 0) {
    cli::cli_abort("{.arg rect_linewidth} and {.arg border_linewidth} must be non-negative.")
  }
  if (!is.null(label)) {
    if (!is.character(label) || length(label) != 1L || is.na(label)) {
      cli::cli_abort("{.arg label} must be a single string or {.code NULL}.")
    }
  }
  label_size <- num1(label_size, "label_size", TRUE)
  params <- list(
    xlim = xlim, ylim = ylim, x = x, y = y, width = width, height = height,
    zoom_plot = zoom_plot, expand = expand, clean = clean, legend = legend,
    theme = theme, panel = panel, rect = rect, rect_colour = rect_colour,
    rect_linewidth = rect_linewidth, rect_linetype = rect_linetype,
    rect_fill = rect_fill, rect_alpha = rect_alpha, border = border,
    border_colour = border_colour, border_linewidth = border_linewidth,
    bg = bg, label = label, label_size = label_size,
    align_panel = align_panel, axes = axes, axes_size = axes_size,
    connect = connect,
    connect_colour = connect_colour, connect_linewidth = connect_linewidth,
    connect_linetype = connect_linetype
  )
  .anno_new_elem("zoom", NULL, NULL, params, FALSE, "auto")
}

## For a stacked bar (discrete focal axis + discrete fill/colour + numeric
## other axis holding the stacked value), reshape into a
## focal-category x fill-category matrix so clustering uses the composition
## columns rather than the mean/sd/median of the stacked values.
.anno_tree_stacked_matrix <- function(data, mapping, focal) {
  other <- if (focal == "x") "y" else "x"
  fv <- .ggcl_aes_var(mapping, focal, data)
  ov <- .ggcl_aes_var(mapping, other, data)
  if (is.null(fv) || is.null(ov)) return(NULL)
  if (!is.numeric(data[[ov]])) return(NULL)
  gv <- NULL
  for (a in c("fill", "colour", "color")) {
    v <- .ggcl_aes_var(mapping, a, data)
    if (!is.null(v) && !is.numeric(data[[v]])) { gv <- v; break }
  }
  if (is.null(gv)) return(NULL)
  m <- tapply(data[[ov]], list(as.character(data[[fv]]), as.character(data[[gv]])), mean)
  m <- matrix(as.numeric(m), nrow = nrow(m), dimnames = dimnames(m))
  if (anyNA(m)) {
    rm <- rowMeans(m, na.rm = TRUE); rm[!is.finite(rm)] <- 0
    for (j in seq_len(ncol(m))) {
      na <- is.na(m[, j]); if (any(na)) m[na, j] <- rm[na]
    }
  }
  m
}

## When `anno_tree()` is called without `x` / `data`, derive the clustering
## matrix from the plot's own data and aesthetic mapping (same machinery as
## `scale_x_cluster()` / `scale_y_cluster()` without `data`).  The derived
## matrix always has the focal categories as rows, so `by` becomes "rows".
.anno_tree_fill_from_plot <- function(object, plot) {
  for (i in seq_along(object$elements)) {
    el <- object$elements[[i]]
    if (!identical(el$type, "tree") || !is.null(el$params$x)) next
    horiz <- object$side %in% c("top", "bottom")
    flipped <- inherits(plot$coordinates, "CoordFlip")
    focal <- if (horiz) {
      if (flipped) "y" else "x"
    } else {
      if (flipped) "x" else "y"
    }
    data <- .anno_plot_data(plot)
    mapping <- .anno_plot_mapping(plot)
    stacked <- .anno_tree_stacked_matrix(data, mapping, focal)
    if (!is.null(stacked)) {
      derived <- list(mat = stacked)
    } else {
      derived <- .ggcl_data_from_plot(data = data, mapping = mapping,
                                      focal = focal, value = NULL)
    }
    object$elements[[i]]$params$x <- derived$mat
    object$elements[[i]]$params$by <- "rows"
    ## `group` can be a column name in the plot data: look up one group value
    ## per focal category (in the derived matrix's row order).
    grp <- object$elements[[i]]$params$group
    if (is.character(grp) && length(grp) == 1L && grp %in% names(data)) {
      fv <- .ggcl_aes_var(mapping, focal, data)
      if (!is.null(fv)) {
        key <- as.character(data[[fv]])
        val <- as.character(data[[grp]])
        object$elements[[i]]$params$group <- unname(val[match(rownames(derived$mat), key)])
      }
    }
  }
  object
}

## Apply `anno_tree(reorder = TRUE)` by setting the focal discrete axis limits
## to the clustering leaf order.  A track element cannot change scales while
## resolving, so this runs when the track is added to the plot.
.anno_set_tree_axis_order <- function(plot, aes, limits) {
  sc <- plot$scales$get_scales(aes)
  if (!is.null(sc) && !inherits(sc, "ScaleDiscrete")) {
    cli::cli_warn(
      "anno_tree(reorder = TRUE) needs a discrete {aes} axis; use reorder = FALSE."
    )
    return(plot)
  }
  new <- if (identical(aes, "x")) {
    ggplot2::scale_x_discrete(limits = limits)
  } else {
    ggplot2::scale_y_discrete(limits = limits)
  }
  suppressMessages(plot + new)
}

.anno_tree_reorder_plot <- function(plot, track) {
  if (!length(track$elements)) return(plot)
  horiz <- track$side %in% c("top", "bottom")
  flipped <- inherits(plot$coordinates, "CoordFlip")
  focal_aes <- if (horiz) {
    if (flipped) "y" else "x"
  } else {
    if (flipped) "x" else "y"
  }
  for (el in track$elements) {
    if (!identical(el$type, "tree")) next
    p <- el$params
    if (!isTRUE(p$reorder) || !is.null(p$leaf_pos)) next
    leaf_order <- .anno_tree_leaf_order(p, horiz)
    if (!length(leaf_order)) next
    limits <- leaf_order
    plot <- .anno_set_tree_axis_order(plot, focal_aes, limits)
  }
  plot
}

#' @exportS3Method ggplot2::ggplot_add
ggplot_add.ggutils_anno_track <- function(object, plot, ...) {
  if (!inherits(plot, "ggplot")) {
    cli::cli_abort("{.arg plot} must be a {.cls ggplot} object.")
  }
  if (identical(object$place, "orig") &&
      any(vapply(object$elements, function(e) identical(e$type, "zoom"), logical(1)))) {
    cli::cli_abort("{.fn anno_zoom} cannot be used with {.code place = \"orig\"}.")
  }
  object <- .anno_tree_fill_from_plot(object, plot)
  plot <- .anno_tree_reorder_plot(plot, object)
  plot <- .anno_add_legends(plot, object)
  plot$ggutils_anno_specs <- c(plot$ggutils_anno_specs %||% list(), list(object))
  cls <- class(plot)
  if (!"ggutils_anno_plot" %in% cls) {
    class(plot) <- c("ggutils_anno_plot", cls)
  }
  plot
}
