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
  if (!isTRUE(inherit) && !isFALSE(inherit) && !identical(inherit, "auto")) {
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
#' `"right"` tracks align to the vertical axis. Tracks occupy their own row
#' or column unless `place = "orig"` overlays the original axis labels.
#'
#' @details
#' A data frame containing facet columns is subset by panel before matching
#' categories. Omit those columns to share the same annotation table across
#' panels. Give positions in original data units, including on log scales.
#' Hiding an axis break does not remove the corresponding category.
#' Cross-panel groups need [anno_rect()], [anno_segment()] or [anno_point()]
#' and a separate track. Radial coordinates do not support side tracks.
#'
#' @param side Side of the panel to attach the track to.
#' @param ... Annotation elements created by [anno_rect()], [anno_point()],
#'   [anno_bar()], [ggutils::anno_text()], [anno_segment()], [anno_triangle()],
#'   [anno_tree()], [anno_plot()] or [ggutils::anno_zoom()].  They are drawn in the order given.
#' @param height Thickness of the track in cm (perpendicular to the axis).
#' @param gap Distance between the panel and the track in cm.
#' @param panel Facet value(s) to annotate, e.g. `panel = "cell type1"`.
#'   An unnamed vector matches any facet value. Named conditions such as
#'   `c(row = "A", col = "B")` must all match. A named list allows several
#'   values per dimension. `NULL` selects all panels. Ignored without facets.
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
#'   [ggutils::anno_zoom()]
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
  if (!.ggse_is_number(height) || height <= 0) {
    cli::cli_abort("{.arg height} must be a single positive number (cm).")
  }
  if (!.ggse_is_number(gap) || gap < 0) {
    cli::cli_abort("{.arg gap} must be a single non-negative number (cm).")
  }
  panel <- .anno_validate_panel(panel)
  if (across && place == "orig") {
    cli::cli_abort("{.code across = TRUE} needs a separate track. Choose inside or outside.")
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
#' @param mapping Optional aesthetic mapping created with [ggplot2::aes()].
#'   `fill`, `colour`, `linewidth`, `linetype` and `alpha` are understood.  The
#'   positional key defaults to the plot's own axis mapping, so
#'   `anno_rect(aes(fill = group))` colours every category by `group`.
#' @param data Optional data frame to take the mapped columns from.  Defaults
#'   to the plot data.
#' @param x,y Explicit positions along the focal axis (data values or category
#'   names).  `x` is used by `"top"` / `"bottom"` tracks, `y` by `"left"` /
#'   `"right"` tracks.  When omitted the plot's axis mapping is used.
#' @param width Width in scale units. One category occupies one unit on
#'   a discrete axis. Continuous widths use the transformed axis units.
#' @param height Fraction (0-1) of the track thickness the block occupies.
#' @param fill,colour,linewidth,linetype,alpha Constant aesthetics.  Constants
#'   override mapped values.
#' @param round Draw rounded rectangles.
#' @param radius Corner radius for rounded rectangles (fraction of the
#'   shorter side).
#' @param group Aggregate categories into one block per group.  `TRUE` uses
#'   the plot's mapped `colour` / `fill` / `group` column; a column name
#'   aggregates by that column.  Aggregation is only applied to rectangles,
#'   segments and text. Points and bars retain one mark per category.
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
#' @param mapping Optional mapping created with [ggplot2::aes()]. The
#'   positional key defaults to the corresponding axis of the plot.
#'   Map `value` to a numeric length and optionally map `fill`,
#'   `colour`, `linewidth`, `linetype` or `alpha`.
#' @inheritParams anno_rect
#' @param group Grouping for manual legend keys. Each position keeps its own bar.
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
#' @seealso [anno_track()], [anno_rect()], [anno_point()], [ggutils::anno_text()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1),
#'                  group = rep(c("g1", "g2"), each = 3))
#' p <- ggplot(df, aes(cat, value)) + geom_col()
#' p + anno_track("top", anno_bar(aes(value = value, fill = group)))
#' p + anno_track("bottom", height = 1.2,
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

#' Point annotation element
#'
#' A point for each category inside an [anno_track()].
#'
#' @param mapping Optional mapping created with [ggplot2::aes()]. The
#'   positional key defaults to the corresponding axis of the plot.
#'   Map `shape`, `size`, `colour`, `fill` or `alpha`.
#'   Explicit constants take precedence over mapped values.
#' @inheritParams anno_rect
#' @param group Grouping for manual legend keys and cross-panel connections.
#'   Points retain individual positions within each panel.
#' @param size Point size in mm. An explicit constant overrides `aes(size = ...)`.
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
  if (missing(size) && is.list(mapping) && !is.null(mapping$size)) size <- NULL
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
#' @param mapping Optional mapping created with [ggplot2::aes()]. The
#'   positional key defaults to the corresponding axis of the plot.
#'   Map `label`, `size`, `colour`, `alpha` or `group`.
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
  if (missing(size) && is.list(mapping) && !is.null(mapping$size)) size <- NULL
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
#' @param mapping Optional mapping created with [ggplot2::aes()]. The
#'   positional key defaults to the corresponding axis of the plot.
#'   Map `colour`, `linewidth`, `linetype`, `alpha` or `group`.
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
  for (i in seq_along(object$elements)) {
    el <- object$elements[[i]]
    if (el$type == "tree") {
      object$elements[[i]]$params$trees <- .anno_tree_hclusts(
        el$params, object$side %in% c("top", "bottom")
      )
    }
  }
  plot <- .anno_tree_reorder_plot(plot, object)
  plot <- .anno_add_legends(plot, object)
  plot$ggutils_anno_specs <- c(plot$ggutils_anno_specs %||% list(), list(object))
  cls <- class(plot)
  if (!"ggutils_anno_plot" %in% cls) {
    class(plot) <- c("ggutils_anno_plot", cls)
  }
  plot
}
