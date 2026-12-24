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
#'   legend is usually enough). Use `align_panel = FALSE` to retain it.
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
  panel <- .anno_validate_panel(panel)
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
