## ---------------------------------------------------------------------------
## In-panel annotation layers (data coordinates)
## ---------------------------------------------------------------------------
## Tracks (`anno_track()`) annotate *beside* the panel.  Some annotations live
## *inside* the panel at data positions instead -- e.g. points marking cells of
## a correlation matrix, a box around a region, a bracket over two groups, a
## gradient triangle spanning a range, or a text label next to a point.  Those
## are ordinary ggplot layers: the `geom_anno_*()` functions draw at data
## coordinates and therefore follow every scale, facet and coordinate of the
## plot.

## Font face names used by grid.
.anno_fontface <- function(x) {
  if (is.numeric(x)) return(as.integer(x))
  map <- c(plain = 1L, bold = 2L, italic = 3L, "bold.italic" = 4L)
  out <- unname(map[as.character(x)])
  out[is.na(out)] <- 1L
  out
}

## ---------------------------------------------------------------------------
## geom_anno_point()
## ---------------------------------------------------------------------------

GeomAnnoPoint <- ggplot2::ggproto(
  "GeomAnnoPoint",
  ggplot2::Geom,
  required_aes = c("x", "y"),
  default_aes = ggplot2::aes(
    shape = 19, size = 2.5, colour = "black", fill = NA, alpha = NA,
    stroke = 0.5
  ),
  draw_key = ggplot2::draw_key_point,
  draw_panel = function(data, panel_params, coord, use_palette = FALSE) {
    coords <- coord$transform(data, panel_params)
    n <- nrow(coords)
    col <- coords$colour
    if (isTRUE(use_palette)) col <- .anno_pal(n)[seq_len(n)]
    stroke <- coords$stroke %||% 0.5
    alpha <- coords$alpha
    alpha[is.na(alpha)] <- 1
    grid::pointsGrob(
      x = coords$x, y = coords$y, pch = coords$shape,
      gp = grid::gpar(
        col = col, fill = coords$fill, alpha = alpha,
        fontsize = coords$size * .anno_pt + stroke * .anno_stroke / 2,
        lwd = stroke * .anno_stroke / 2
      )
    )
  }
)

#' In-panel points at data positions
#'
#' `geom_anno_point()` draws points inside the panel at data coordinates.  It
#' is the counterpart of [anno_track()] for annotations that belong to the
#' data area rather than to a side track -- for example marking cells of a
#' correlation matrix, or points placed by position (`x = -0.8` just left of
#' the panel when the coordinate has `clip = "off"`).  Being an ordinary
#' ggplot layer it follows every scale, facet and coordinate of the plot.
#'
#' @param mapping Aesthetic mapping created with [ggplot2::aes()]; `x` and `y`
#'   are required, `colour`, `fill`, `shape`, `size`, `alpha` are understood.
#' @param data Data frame for `mapping`.
#' @param x,y Explicit positions (vectors recycled to a common length).  When
#'   given they are used as data columns and mapped to `x` / `y`.
#' @param size Point size in mm. An explicit constant overrides a mapped size.
#' @param shape Point shape code. Omit it to use a mapped shape.
#' @param colour,fill,alpha Constant aesthetics.  When `colour` is omitted and
#'   not mapped, points take the default discrete palette in row order.
#' @param ... Passed on to [ggplot2::layer()].
#' @param na.rm Remove missing values silently.
#' @param show.legend Whether to show a legend for mapped aesthetics.
#'
#' @return A ggplot layer to be added to a plot with `+`.
#' @family annotation tracks
#' @seealso [geom_anno_rect()], [geom_anno_segment()], [geom_anno_text()],
#'   [geom_anno_triangle()], [anno_track()], [anno_point()]
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(x = 1:5, y = 1:5, g = letters[1:5])
#' p <- ggplot(df, aes(x, y)) + geom_point()
#'
#' ## points at arbitrary data positions
#' p + geom_anno_point(x = c(1.5, 3.5), y = c(4, 2), size = 3)
#'
#' ## mapped aesthetics
#' p + geom_anno_point(data = df, aes(x = x, y = y, colour = g), size = 3)
geom_anno_point <- function(mapping = NULL, data = NULL, x = NULL, y = NULL,
                            size = 2.5, shape = 19, colour = NULL,
                            fill = NULL, alpha = NULL, ...,
                            na.rm = TRUE, show.legend = FALSE) {
  if (!is.null(x) || !is.null(y)) {
    n <- max(length(x), length(y))
    pos <- data.frame(
      x = rep_len(if (is.null(x)) NA_real_ else x, n),
      y = rep_len(if (is.null(y)) NA_real_ else y, n)
    )
    data <- if (is.null(data)) pos else cbind(data, pos)
    if (is.null(mapping)) mapping <- ggplot2::aes(x = x, y = y)
  }
  if (is.null(mapping)) mapping <- ggplot2::aes()
  has_colour_map <- !is.null(mapping$colour) || !is.null(mapping$color)
  use_palette <- is.null(colour) && !has_colour_map
  params <- list(na.rm = na.rm, use_palette = use_palette)
  if (!missing(size)) params$size <- size
  if (!missing(shape)) params$shape <- shape
  if (!is.null(colour)) params$colour <- colour
  if (!is.null(fill)) params$fill <- fill
  if (!is.null(alpha)) params$alpha <- alpha
  ggplot2::layer(
    data = data, mapping = mapping, stat = ggplot2::StatIdentity,
    geom = GeomAnnoPoint, position = ggplot2::PositionIdentity,
    show.legend = show.legend, inherit.aes = FALSE, params = params, ...
  )
}

## ---------------------------------------------------------------------------
## geom_anno_rect()
## ---------------------------------------------------------------------------

GeomAnnoRect <- ggplot2::ggproto(
  "GeomAnnoRect",
  ggplot2::Geom,
  required_aes = c("xmin", "xmax", "ymin", "ymax"),
  default_aes = ggplot2::aes(
    fill = "grey35", colour = NA, linewidth = 0.5, linetype = 1, alpha = NA
  ),
  draw_key = ggplot2::draw_key_polygon,
  draw_panel = function(data, panel_params, coord, round = FALSE,
                        radius = 0.2) {
    coords <- coord$transform(data, panel_params)
    x0 <- pmin(coords$xmin, coords$xmax)
    x1 <- pmax(coords$xmin, coords$xmax)
    y0 <- pmin(coords$ymin, coords$ymax)
    y1 <- pmax(coords$ymin, coords$ymax)
    cx <- (x0 + x1) / 2
    cy <- (y0 + y1) / 2
    w <- x1 - x0
    h <- y1 - y0
    alpha <- coords$alpha
    alpha[is.na(alpha)] <- 1
    if (isTRUE(round)) {
      g <- grid::gTree(
        cx = cx, cy = cy, w = w, h = h, radius = radius,
        fill = coords$fill, col = coords$colour,
        lwd = coords$linewidth * .anno_pt, lty = coords$linetype,
        alpha = alpha
      )
      class(g) <- c("ggutils_anno_roundrect", class(g))
      return(g)
    }
    grid::rectGrob(
      x = cx, y = cy, width = w, height = h, default.units = "npc",
      gp = grid::gpar(
        fill = coords$fill, col = coords$colour,
        lwd = coords$linewidth * .anno_pt, lty = coords$linetype,
        alpha = alpha
      )
    )
  }
)

#' @exportS3Method grid::makeContent
makeContent.ggutils_anno_roundrect <- function(x) {
  w_cm <- grid::convertWidth(grid::unit(1, "npc"), "cm", valueOnly = TRUE)
  h_cm <- grid::convertHeight(grid::unit(1, "npc"), "cm", valueOnly = TRUE)
  n <- length(x$cx)
  grobs <- lapply(seq_len(n), function(i) {
    r <- min(x$w[i] * w_cm, x$h[i] * h_cm) * x$radius
    grid::roundrectGrob(
      x = grid::unit(x$cx[i], "npc"), y = grid::unit(x$cy[i], "npc"),
      width = grid::unit(x$w[i], "npc"), height = grid::unit(x$h[i], "npc"),
      r = grid::unit(r, "cm"),
      gp = grid::gpar(
        fill = x$fill[i], col = x$col[i], lwd = x$lwd[i],
        lty = x$lty[i], alpha = x$alpha[i]
      )
    )
  })
  grid::setChildren(x, do.call(grid::gList, grobs))
}

#' In-panel rectangles at data positions
#'
#' `geom_anno_rect()` draws rectangles inside the panel given by data bounds.
#' It is an ordinary ggplot layer, so mapped aesthetics use the plot's own
#' scales and legends.  `round = TRUE` draws rounded corners with `radius` as
#' a fraction of the shorter side.
#'
#' @param mapping Aesthetic mapping created with [ggplot2::aes()]; `xmin`,
#'   `xmax`, `ymin` and `ymax` are required, `fill`, `colour`, `linewidth`,
#'   `linetype`, `alpha` are understood.
#' @param data Data frame for `mapping`.
#' @param xmin,xmax,ymin,ymax Explicit rectangle bounds (vectors recycled
#'   to a common length).
#' @param x,y Length-2 ranges `c(min, max)` as a shorthand for the bounds.
#' @param fill,colour,linewidth,linetype,alpha Constant aesthetics; they
#'   override mapped values.
#' @param round Draw rounded rectangles.
#' @param radius Corner radius as a fraction of the shorter side of the
#'   rectangle.
#' @param ... Passed on to [ggplot2::layer()].
#' @param na.rm Remove missing values silently.
#' @param show.legend Whether to show a legend for mapped aesthetics.
#'
#' @return A ggplot layer to be added to a plot with `+`.
#' @family annotation tracks
#' @seealso [geom_anno_point()], [geom_anno_segment()], [geom_anno_text()],
#'   [geom_anno_triangle()], [anno_rect()]
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(x = 1:5, y = 1:5, g = letters[1:5])
#' p <- ggplot(df, aes(x, y)) + geom_point()
#'
#' ## a box around a region, optionally with rounded corners
#' p + geom_anno_rect(x = c(2, 4), y = c(2, 4), fill = NA, colour = "firebrick")
#' p + geom_anno_rect(x = c(1.5, 4.5), y = c(1.5, 4.5), fill = "gold",
#'                    alpha = 0.25, round = TRUE, radius = 0.2)
geom_anno_rect <- function(mapping = NULL, data = NULL,
                           xmin = NULL, xmax = NULL, ymin = NULL, ymax = NULL,
                           x = NULL, y = NULL,
                           fill = NULL, colour = NULL, linewidth = NULL,
                           linetype = NULL, alpha = NULL,
                           round = FALSE, radius = 0.2, ...,
                           na.rm = TRUE, show.legend = NA) {
  if (!is.null(x)) {
    if (length(x) != 2L) {
      cli::cli_abort("{.arg x} must be a length-2 vector {.code c(xmin, xmax)}.")
    }
    xmin <- min(x)
    xmax <- max(x)
  }
  if (!is.null(y)) {
    if (length(y) != 2L) {
      cli::cli_abort("{.arg y} must be a length-2 vector {.code c(ymin, ymax)}.")
    }
    ymin <- min(y)
    ymax <- max(y)
  }
  if (!is.null(xmin) || !is.null(xmax) || !is.null(ymin) || !is.null(ymax)) {
    if (is.null(xmin) || is.null(xmax) || is.null(ymin) || is.null(ymax)) {
      cli::cli_abort(
        "Supply all of {.arg xmin}, {.arg xmax}, {.arg ymin} and {.arg ymax}, or use the ranges {.arg x} and {.arg y}."
      )
    }
    n <- max(length(xmin), length(xmax), length(ymin), length(ymax))
    pos <- data.frame(
      xmin = rep_len(xmin, n), xmax = rep_len(xmax, n),
      ymin = rep_len(ymin, n), ymax = rep_len(ymax, n)
    )
    data <- if (is.null(data)) pos else cbind(data, pos)
    if (is.null(mapping)) {
      mapping <- ggplot2::aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax)
    }
  }
  if (is.null(mapping)) {
    cli::cli_abort(
      "Supply a {.arg mapping} with {.code xmin}, {.code xmax}, {.code ymin} and {.code ymax}, or explicit positions."
    )
  }
  params <- list(round = round, radius = radius, na.rm = na.rm)
  if (!is.null(fill)) params$fill <- fill
  if (!is.null(colour)) params$colour <- colour
  if (!is.null(linewidth)) params$linewidth <- linewidth
  if (!is.null(linetype)) params$linetype <- linetype
  if (!is.null(alpha)) params$alpha <- alpha
  ggplot2::layer(
    data = data, mapping = mapping, stat = ggplot2::StatIdentity,
    geom = GeomAnnoRect, position = ggplot2::PositionIdentity,
    show.legend = show.legend, inherit.aes = FALSE, params = params, ...
  )
}

## ---------------------------------------------------------------------------
## geom_anno_segment()
## ---------------------------------------------------------------------------

GeomAnnoSegment <- ggplot2::ggproto(
  "GeomAnnoSegment",
  ggplot2::Geom,
  required_aes = c("x", "y", "xend", "yend"),
  default_aes = ggplot2::aes(
    colour = "black", linewidth = 0.5, linetype = 1, alpha = NA
  ),
  draw_key = ggplot2::draw_key_path,
  draw_panel = function(data, panel_params, coord, arrow = NULL,
                        branch = FALSE, branch_dir = 1, branch_len = 0.2,
                        branch_arrow = NULL) {
    coords <- coord$transform(data, panel_params)
    alpha <- coords$alpha
    alpha[is.na(alpha)] <- 1
    if (isTRUE(branch)) {
      g <- grid::gTree(
        x0 = coords$x, y0 = coords$y, x1 = coords$xend, y1 = coords$yend,
        col = coords$colour, lwd = coords$linewidth * .anno_pt,
        lty = coords$linetype, alpha = alpha,
        dir = branch_dir, len = branch_len, arrow = branch_arrow
      )
      class(g) <- c("ggutils_anno_bracket", class(g))
      return(g)
    }
    grid::segmentsGrob(
      x0 = coords$x, y0 = coords$y, x1 = coords$xend, y1 = coords$yend,
      gp = grid::gpar(
        col = coords$colour, lwd = coords$linewidth * .anno_pt,
        lty = coords$linetype, alpha = alpha, lineend = "butt"
      ),
      arrow = arrow
    )
  }
)

#' @exportS3Method grid::makeContent
makeContent.ggutils_anno_bracket <- function(x) {
  w_cm <- grid::convertWidth(grid::unit(1, "npc"), "cm", valueOnly = TRUE)
  h_cm <- grid::convertHeight(grid::unit(1, "npc"), "cm", valueOnly = TRUE)
  n <- length(x$x0)
  grobs <- vector("list", n)
  for (i in seq_len(n)) {
    dx <- abs(x$x1[i] - x$x0[i])
    dy <- abs(x$y1[i] - x$y0[i])
    gp <- grid::gpar(
      col = x$col[i], lwd = x$lwd[i], lty = x$lty[i], alpha = x$alpha[i],
      lineend = "butt", linejoin = "mitre"
    )
    ar <- x$arrow
    if (!is.null(ar)) {
      atype <- ar$type
      if (!is.character(atype)) {
        atype <- if (identical(as.integer(atype), 1L)) "open" else "closed"
      }
      ar <- grid::arrow(
        angle = ar$angle, length = ar$length, ends = "both", type = atype
      )
    }
    if (dx >= dy) {
      len <- x$dir * x$len / h_cm
      xx <- c(x$x0[i], x$x0[i], x$x1[i], x$x1[i])
      yy <- c(x$y0[i] + len, x$y0[i], x$y0[i], x$y0[i] + len)
    } else {
      len <- x$dir * x$len / w_cm
      xx <- c(x$x0[i] + len, x$x0[i], x$x0[i], x$x0[i] + len)
      yy <- c(x$y0[i], x$y0[i], x$y1[i], x$y1[i])
    }
    grobs[[i]] <- grid::polylineGrob(
      x = xx, y = yy, default.units = "npc", gp = gp, arrow = ar
    )
  }
  grid::setChildren(x, do.call(grid::gList, grobs))
}

#' In-panel segments and brackets at data positions
#'
#' `geom_anno_segment()` draws segments inside the panel between data
#' coordinates.  With `branch = TRUE` each segment becomes a bracket with
#' ticks at both ends joined by the segment (for horizontal or vertical
#' segments), like the brackets of [anno_segment()] but in data space.
#'
#' @param mapping Aesthetic mapping created with [ggplot2::aes()]; `x`, `y`,
#'   `xend` and `yend` are required, `colour`, `linewidth`, `linetype`,
#'   `alpha` are understood.
#' @param data Data frame for `mapping`.
#' @param x,y,xend,yend Explicit segment end points (vectors recycled to a
#'   common length).
#' @param colour,linewidth,linetype,alpha Constant line aesthetics.
#' @param arrow Optional `grid::arrow()` heads on the segments.
#' @param branch Draw a bracket instead of a plain segment: ticks at both
#'   ends joined by the segment (for horizontal / vertical segments).
#' @param branch_dir Direction of the bracket ticks: `1` up (horizontal
#'   segments) / right (vertical segments), `-1` down / left.
#' @param branch_len Tick length in cm.
#' @param branch_arrow Optional `grid::arrow()` heads on the bracket ticks.
#' @param ... Passed on to [ggplot2::layer()].
#' @param na.rm Remove missing values silently.
#' @param show.legend Whether to show a legend for mapped aesthetics.
#'
#' @return A ggplot layer to be added to a plot with `+`.
#' @family annotation tracks
#' @seealso [geom_anno_point()], [geom_anno_rect()], [geom_anno_text()],
#'   [geom_anno_triangle()], [anno_segment()]
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(x = 1:5, y = 1:5, g = letters[1:5])
#' p <- ggplot(df, aes(x, y)) + geom_point()
#'
#' ## segments and brackets between data positions
#' p + geom_anno_segment(x = c(1, 3), xend = c(2, 5), y = 5.5, yend = 5.5)
#' p + geom_anno_segment(x = c(1, 3), xend = c(2, 5), y = 5.6, yend = 5.6,
#'                       branch = TRUE, branch_dir = 1, branch_len = 0.15)
geom_anno_segment <- function(mapping = NULL, data = NULL,
                              x = NULL, y = NULL, xend = NULL, yend = NULL,
                              colour = NULL, linewidth = NULL, linetype = NULL,
                              alpha = NULL, arrow = NULL,
                              branch = FALSE, branch_dir = 1,
                              branch_len = 0.2, branch_arrow = NULL, ...,
                              na.rm = TRUE, show.legend = NA) {
  if (!is.null(x) || !is.null(y) || !is.null(xend) || !is.null(yend)) {
    n <- max(length(x), length(y), length(xend), length(yend))
    pos <- data.frame(
      x = rep_len(if (is.null(x)) NA_real_ else x, n),
      y = rep_len(if (is.null(y)) NA_real_ else y, n),
      xend = rep_len(if (is.null(xend)) NA_real_ else xend, n),
      yend = rep_len(if (is.null(yend)) NA_real_ else yend, n)
    )
    data <- if (is.null(data)) pos else cbind(data, pos)
    if (is.null(mapping)) {
      mapping <- ggplot2::aes(x = x, y = y, xend = xend, yend = yend)
    }
  }
  if (is.null(mapping)) {
    cli::cli_abort(
      "Supply a {.arg mapping} with {.code x}, {.code y}, {.code xend} and {.code yend}, or explicit positions."
    )
  }
  params <- list(
    arrow = arrow, branch = branch, branch_dir = branch_dir,
    branch_len = branch_len, branch_arrow = branch_arrow, na.rm = na.rm
  )
  if (!is.null(colour)) params$colour <- colour
  if (!is.null(linewidth)) params$linewidth <- linewidth
  if (!is.null(linetype)) params$linetype <- linetype
  if (!is.null(alpha)) params$alpha <- alpha
  ggplot2::layer(
    data = data, mapping = mapping, stat = ggplot2::StatIdentity,
    geom = GeomAnnoSegment, position = ggplot2::PositionIdentity,
    show.legend = show.legend, inherit.aes = FALSE, params = params, ...
  )
}

## ---------------------------------------------------------------------------
## geom_anno_text()
## ---------------------------------------------------------------------------

GeomAnnoText <- ggplot2::ggproto(
  "GeomAnnoText",
  ggplot2::Geom,
  required_aes = c("x", "y", "label"),
  default_aes = ggplot2::aes(
    colour = "black", size = 3.5, angle = 0, hjust = 0.5, vjust = 0.5,
    alpha = NA, family = "", fontface = 1, lineheight = 1.2
  ),
  draw_key = ggplot2::draw_key_text,
  draw_panel = function(data, panel_params, coord) {
    coords <- coord$transform(data, panel_params)
    alpha <- coords$alpha
    alpha[is.na(alpha)] <- 1
    grid::textGrob(
      label = coords$label, x = coords$x, y = coords$y,
      hjust = coords$hjust, vjust = coords$vjust, rot = coords$angle,
      gp = grid::gpar(
        col = coords$colour, fontsize = coords$size * .anno_pt,
        fontfamily = coords$family, fontface = .anno_fontface(coords$fontface),
        lineheight = coords$lineheight, alpha = alpha
      )
    )
  }
)

#' In-panel text labels at data positions
#'
#' `geom_anno_text()` draws text labels inside the panel at data coordinates,
#' with the same aesthetics as [ggplot2::geom_text()].
#'
#' @param mapping Aesthetic mapping created with [ggplot2::aes()]; `x`, `y`
#'   and `label` are required, `colour`, `size`, `angle`, `hjust`, `vjust`,
#'   `family`, `fontface`, `alpha`, `lineheight` are understood.
#' @param data Data frame for `mapping`.
#' @param x,y Explicit positions (vectors recycled to a common length).
#' @param label Text label (or a mapped column with `aes(label = )`).
#' @param size Font size in mm.
#' @param colour,alpha,family,fontface Constant text style.
#' @param angle Rotation angle in degrees (as in [ggplot2::geom_text()]).
#' @param hjust,vjust Horizontal and vertical justification.
#' @param lineheight Line height of multi-line text.
#' @param ... Passed on to [ggplot2::layer()].
#' @param na.rm Remove missing values silently.
#' @param show.legend Whether to show a legend for mapped aesthetics.
#'
#' @return A ggplot layer to be added to a plot with `+`.
#' @family annotation tracks
#' @seealso [geom_anno_point()], [geom_anno_rect()], [geom_anno_segment()],
#'   [geom_anno_triangle()], [ggutils::anno_text()]
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(x = 1:5, y = 1:5, g = letters[1:5])
#' p <- ggplot(df, aes(x, y)) + geom_point()
#'
#' ## text at data positions
#' p + geom_anno_text(x = c(1, 5), y = c(5.4, 5.4), label = c("start", "end"),
#'                    size = 3.2, angle = 0)
geom_anno_text <- function(mapping = NULL, data = NULL,
                           x = NULL, y = NULL, label = NULL,
                           size = 3.5, colour = NULL, angle = 0,
                           hjust = 0.5, vjust = 0.5, family = NULL,
                           fontface = NULL, alpha = NULL, lineheight = NULL,
                           ...,
                           na.rm = TRUE, show.legend = NA) {
  if (!is.null(x) || !is.null(y) || !is.null(label)) {
    n <- max(length(x), length(y), length(label))
    pos <- data.frame(
      x = rep_len(if (is.null(x)) NA_real_ else x, n),
      y = rep_len(if (is.null(y)) NA_real_ else y, n),
      label = rep_len(if (is.null(label)) NA_character_ else as.character(label), n),
      stringsAsFactors = FALSE
    )
    data <- if (is.null(data)) pos else cbind(data, pos)
    if (is.null(mapping)) mapping <- ggplot2::aes(x = x, y = y, label = label)
  }
  if (is.null(mapping)) {
    cli::cli_abort(
      "Supply a {.arg mapping} with {.code x}, {.code y} and {.code label}, or explicit positions and {.arg label}."
    )
  }
  params <- list(na.rm = na.rm)
  if (!missing(size)) params$size <- size
  if (!missing(angle)) params$angle <- angle
  if (!missing(hjust)) params$hjust <- hjust
  if (!missing(vjust)) params$vjust <- vjust
  if (!is.null(colour)) params$colour <- colour
  if (!is.null(family)) params$family <- family
  if (!is.null(fontface)) params$fontface <- fontface
  if (!is.null(alpha)) params$alpha <- alpha
  if (!is.null(lineheight)) params$lineheight <- lineheight
  ggplot2::layer(
    data = data, mapping = mapping, stat = ggplot2::StatIdentity,
    geom = GeomAnnoText, position = ggplot2::PositionIdentity,
    show.legend = show.legend, inherit.aes = FALSE, params = params, ...
  )
}

## ---------------------------------------------------------------------------
## geom_anno_triangle()
## ---------------------------------------------------------------------------

GeomAnnoTriangle <- ggplot2::ggproto(
  "GeomAnnoTriangle",
  ggplot2::Geom,
  required_aes = c("xmin", "xmax", "ymin", "ymax"),
  default_aes = ggplot2::aes(alpha = NA),
  draw_key = ggplot2::draw_key_blank,
  draw_panel = function(data, panel_params, coord, type = "RD",
                        fill_cols = NULL, border = FALSE,
                        border_colour = "black", linewidth = 0.5,
                        linetype = 1, alpha = NA, n_bins = 100) {
    coords <- coord$transform(data, panel_params)
    n <- nrow(coords)
    grobs <- vector("list", n)
    for (i in seq_len(n)) {
      x0 <- min(coords$xmin[i], coords$xmax[i])
      x1 <- max(coords$xmin[i], coords$xmax[i])
      y0 <- min(coords$ymin[i], coords$ymax[i])
      y1 <- max(coords$ymin[i], coords$ymax[i])
      cols <- fill_cols
      if (is.list(cols)) {
        cols <- cols[[(i - 1L) %% length(cols) + 1L]]
      }
      a <- alpha
      if (is.null(a) || (length(a) == 1L && is.na(a))) a <- coords$alpha[i]
      if (is.null(a) || is.na(a)) a <- 1
      grobs[[i]] <- .anno_tri_raster_grob(
        x0, x1, y0, y1, type = type, fill_cols = cols,
        border = border, border_colour = border_colour,
        linewidth = linewidth, linetype = linetype, alpha = a,
        n_bins = n_bins
      )
    }
    do.call(grid::grobTree, grobs)
  }
)

#' In-panel gradient triangles at data positions
#'
#' `geom_anno_triangle()` fills the bounding box `xmin`..`xmax` x
#' `ymin`..`ymax` with a gradient triangle clipped to its shape -- the
#' in-panel version of [anno_triangle()].  The gradient is rendered once as a
#' raster with an analytic triangular alpha mask, so it is smooth on any
#' background and works with transparency.
#'
#' @param mapping Aesthetic mapping created with [ggplot2::aes()]; `xmin`,
#'   `xmax`, `ymin` and `ymax` are required.
#' @param data Data frame for `mapping`.
#' @param xmin,xmax,ymin,ymax Explicit bounding box (vectors recycled to a
#'   common length).
#' @param x,y Length-2 ranges `c(min, max)` as a shorthand for the bounds.
#' @param type Orientation of the triangle: `"RD"`, `"LU"`, `"RU"` or `"LD"`.
#' @param fill_cols Gradient colours (a colour vector, or a list with one
#'   colour vector per triangle).
#' @param border Draw an outline around the triangle.
#' @param border_colour,linewidth,linetype Outline style.
#' @param alpha Transparency of the gradient.
#' @param n_bins Number of gradient steps.
#' @param ... Passed on to [ggplot2::layer()].
#' @param na.rm Remove missing values silently.
#' @param show.legend Whether to show a legend for mapped aesthetics.
#'
#' @return A ggplot layer to be added to a plot with `+`.
#' @family annotation tracks
#' @seealso [geom_anno_point()], [geom_anno_rect()], [geom_anno_segment()],
#'   [geom_anno_text()], [anno_triangle()]
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(x = 1:5, y = 1:5, g = letters[1:5])
#' p <- ggplot(df, aes(x, y)) + geom_point()
#'
#' ## gradient triangle inside the panel
#' p + geom_anno_triangle(x = c(2, 5), y = c(2, 5), type = "RD",
#'                        border = TRUE, alpha = 0.6)
geom_anno_triangle <- function(mapping = NULL, data = NULL,
                               xmin = NULL, xmax = NULL, ymin = NULL,
                               ymax = NULL, x = NULL, y = NULL,
                               type = c("RD", "LU", "RU", "LD"),
                               fill_cols = NULL, border = FALSE,
                               border_colour = "black", linewidth = NULL,
                               linetype = NULL, alpha = NULL, n_bins = 100,
                               ...,
                               na.rm = TRUE, show.legend = FALSE) {
  type <- match.arg(type)
  if (!is.null(x)) {
    if (length(x) != 2L) {
      cli::cli_abort("{.arg x} must be a length-2 vector {.code c(xmin, xmax)}.")
    }
    xmin <- min(x)
    xmax <- max(x)
  }
  if (!is.null(y)) {
    if (length(y) != 2L) {
      cli::cli_abort("{.arg y} must be a length-2 vector {.code c(ymin, ymax)}.")
    }
    ymin <- min(y)
    ymax <- max(y)
  }
  if (!is.null(xmin) || !is.null(xmax) || !is.null(ymin) || !is.null(ymax)) {
    if (is.null(xmin) || is.null(xmax) || is.null(ymin) || is.null(ymax)) {
      cli::cli_abort(
        "Supply all of {.arg xmin}, {.arg xmax}, {.arg ymin} and {.arg ymax}, or use the ranges {.arg x} and {.arg y}."
      )
    }
    n <- max(length(xmin), length(xmax), length(ymin), length(ymax))
    pos <- data.frame(
      xmin = rep_len(xmin, n), xmax = rep_len(xmax, n),
      ymin = rep_len(ymin, n), ymax = rep_len(ymax, n)
    )
    data <- if (is.null(data)) pos else cbind(data, pos)
    if (is.null(mapping)) {
      mapping <- ggplot2::aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax)
    }
  }
  if (is.null(mapping)) {
    cli::cli_abort(
      "Supply a {.arg mapping} with {.code xmin}, {.code xmax}, {.code ymin} and {.code ymax}, or explicit positions."
    )
  }
  params <- list(
    type = type, fill_cols = fill_cols, border = border,
    border_colour = border_colour, n_bins = n_bins, na.rm = na.rm
  )
  if (!is.null(linewidth)) params$linewidth <- linewidth
  if (!is.null(linetype)) params$linetype <- linetype
  if (!is.null(alpha)) params$alpha <- alpha
  ggplot2::layer(
    data = data, mapping = mapping, stat = ggplot2::StatIdentity,
    geom = GeomAnnoTriangle, position = ggplot2::PositionIdentity,
    show.legend = show.legend, inherit.aes = FALSE, params = params, ...
  )
}
