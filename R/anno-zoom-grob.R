## Axis style (text + ticks) taken from the main plot theme so the overlay
## axes of a zoom inset look identical to the main plot's axes.
.anno_zoom_axis_style <- function(plot) {
  th <- tryCatch(plot$theme, error = function(e) NULL)
  el <- function(nm) {
    tryCatch(ggplot2::calc_element(nm, th), error = function(e) NULL)
  }
  text_style <- function(x) {
    if (is.null(x) || inherits(x, "element_blank")) return(NULL)
    pr <- tryCatch(S7::props(x), error = function(e) NULL)
    if (is.null(pr)) return(NULL)
    list(
      family = if (!is.null(pr$family) && nzchar(pr$family)) pr$family else "",
      face = pr$face %||% "plain",
      colour = pr$colour %||% "grey20",
      size = pr$size %||% 8.8,
      angle = pr$angle %||% 0,
      hjust = pr$hjust %||% 0.5,
      vjust = pr$vjust %||% 0.5,
      margin = pr$margin
    )
  }
  line_style <- function(x) {
    if (is.null(x) || inherits(x, "element_blank")) return(NULL)
    pr <- tryCatch(S7::props(x), error = function(e) NULL)
    if (is.null(pr)) return(NULL)
    list(colour = pr$colour %||% "grey20",
         linewidth = pr$linewidth %||% 0.5,
         linetype = pr$linetype %||% 1,
         lineend = pr$lineend %||% "butt")
  }
  tick_len <- function(a) {
    u <- el(paste0("axis.ticks.length.", a))
    if (is.null(u) || inherits(u, "element_blank")) grid::unit(2.75, "pt") else u
  }
  list(
    x = list(text = text_style(el("axis.text.x.bottom")),
             tick = line_style(el("axis.ticks.x.bottom")),
             tick_len = tick_len("x")),
    y = list(text = text_style(el("axis.text.y.left")),
             tick = line_style(el("axis.ticks.y.left")),
             tick_len = tick_len("y"))
  )
}

## Pre-compute tick positions / labels of the zoom plot (npc in its panel)
## so both the padding calculation and the overlay axis drawing can reuse one
## ggplot_build().
.anno_zoom_axes_data <- function(zb) {
  pp <- tryCatch(zb$layout$panel_params[[1L]], error = function(e) NULL)
  if (is.null(pp)) return(NULL)
  axis_df <- function(a) {
    vs <- pp[[a]]
    if (is.null(vs)) return(NULL)
    br <- tryCatch(vs$get_breaks(), error = function(e) NULL)
    lb <- tryCatch(vs$get_labels(), error = function(e) NULL)
    pos <- tryCatch(vs$rescale(br), error = function(e) NULL)
    if (!length(br) || is.null(pos)) return(NULL)
    pos <- suppressWarnings(as.numeric(pos))
    n <- length(pos)
    if (length(lb) < n) lb <- rep_len(lb, n)
    lb <- as.character(lb[seq_len(n)])
    keep <- is.finite(pos) & pos >= 0 & pos <= 1 &
      !is.na(lb) & nzchar(lb)
    if (!any(keep)) return(NULL)
    data.frame(label = lb[keep], pos = pos[keep], stringsAsFactors = FALSE)
  }
  list(x = axis_df("x"), y = axis_df("y"))
}

.anno_unit_cm <- function(u, default = 0) {
  if (is.null(u)) return(default)
  v <- tryCatch(grid::convertWidth(u, "cm", valueOnly = TRUE),
                error = function(e) NA_real_)
  if (!is.finite(v)) return(default)
  v
}

## Space (cm) needed outside the zoom box on the bottom (x labels) and left
## (y labels) edges, derived from the overlay axis style and label lengths.
.anno_zoom_axes_pad <- function(data, style, p) {
  out <- c(x = 0, y = 0)
  for (a in c("x", "y")) {
    df <- data[[a]]
    if (is.null(df) || !nrow(df)) next
    st <- style[[a]] %||% list()
    tx <- st$text
    tick_cm <- .anno_unit_cm(st$tick_len, 2.75 / 72.27 * 2.54)
    size_pt <- if (!is.null(p$axes_size)) p$axes_size * .anno_pt else
      (if (!is.null(tx)) tx$size else 8.8)
    if (!is.null(tx) && !is.null(tx$margin)) {
      m <- if (identical(a, "x")) tx$margin[1] else tx$margin[2]
      marg_cm <- .anno_unit_cm(m, 0)
    } else {
      marg_cm <- 2.2 / 72.27 * 2.54
    }
    if (identical(a, "x")) {
      txt_cm <- size_pt * 1.2 / 72.27 * 2.54
    } else {
      txt_cm <- max(nchar(df$label)) * size_pt * 0.52 / 72.27 * 2.54
    }
    out[a] <- tick_cm + marg_cm + txt_cm + 0.10
  }
  out
}

## Draw small axis ticks / tick labels just OUTSIDE the zoom box (bottom and
## left edges, like the main plot's axes) when `align_panel = TRUE` and
## `axes = TRUE`: the plot panel still fills the whole track cell (aligned
## with the main panel) and the coordinates sit outside the border.  Font
## size / colour / face / family / angle, tick length / colour / line type
## and label margins follow the main plot's axis theme elements.
.anno_zoom_overlay_axes <- function(data, p, style, x, y, w, h) {
  fallback_text <- list(family = "", face = "plain", colour = "grey20",
                        size = 8.8, angle = 0, hjust = 0.5, vjust = 0.5,
                        margin = NULL)
  fallback_tick <- list(colour = "grey20", linewidth = 0.5, linetype = 1,
                        lineend = "butt")
  left <- grid::unit(x - w / 2, "npc")
  bottom <- grid::unit(y - h / 2, "npc")
  out <- list()
  xa <- data$x
  if (!is.null(xa) && nrow(xa)) {
    st <- style$x
    tx <- if (is.null(st)) fallback_text else st$text
    tk <- if (is.null(st)) fallback_tick else (st$tick %||% fallback_tick)
    tl <- if (is.null(st)) grid::unit(2.75, "pt") else
      (st$tick_len %||% grid::unit(2.75, "pt"))
    fs <- if (!is.null(p$axes_size)) p$axes_size * .anno_pt else tx$size
    xn <- grid::unit(x - w / 2 + xa$pos * w, "npc")
    gp_txt <- grid::gpar(
      col = tx$colour, fontsize = fs,
      fontfamily = tx$family, fontface = tx$face
    )
    y_lab <- bottom - tl
    if (!is.null(tx$margin)) y_lab <- y_lab - tx$margin[1]
    hj <- ifelse(xa$pos < 0.02, 0, ifelse(xa$pos > 0.98, 1, tx$hjust))
    gr <- list()
    if (!is.null(tx)) {
      gr <- c(gr, list(grid::textGrob(
        xa$label, x = xn, y = y_lab,
        hjust = hj, vjust = tx$vjust, rot = tx$angle,
        gp = gp_txt
      )))
    }
    if (!is.null(st$tick) || is.null(style)) {
      gr <- c(list(grid::segmentsGrob(
        x0 = xn, y0 = bottom, x1 = xn, y1 = bottom - tl,
        gp = grid::gpar(col = tk$colour, lwd = tk$linewidth * .anno_pt,
                        lty = tk$linetype, lineend = tk$lineend)
      )), gr)
    }
    out <- c(out, gr)
  }
  ya <- data$y
  if (!is.null(ya) && nrow(ya)) {
    st <- style$y
    tx <- if (is.null(st)) fallback_text else st$text
    tk <- if (is.null(st)) fallback_tick else (st$tick %||% fallback_tick)
    tl <- if (is.null(st)) grid::unit(2.75, "pt") else
      (st$tick_len %||% grid::unit(2.75, "pt"))
    fs <- if (!is.null(p$axes_size)) p$axes_size * .anno_pt else tx$size
    yn <- grid::unit(y - h / 2 + ya$pos * h, "npc")
    gp_txt <- grid::gpar(
      col = tx$colour, fontsize = fs,
      fontfamily = tx$family, fontface = tx$face
    )
    x_lab <- left - tl
    if (!is.null(tx$margin)) x_lab <- x_lab - tx$margin[2]
    vj <- ifelse(ya$pos > 0.98, 1, ifelse(ya$pos < 0.02, 0, tx$vjust))
    gr <- list()
    if (!is.null(tx)) {
      gr <- c(gr, list(grid::textGrob(
        ya$label, x = x_lab, y = yn,
        hjust = tx$hjust, vjust = vj, rot = tx$angle,
        gp = gp_txt
      )))
    }
    if (!is.null(st$tick) || is.null(style)) {
      gr <- c(list(grid::segmentsGrob(
        x0 = left, y0 = yn, x1 = left - tl, y1 = yn,
        gp = grid::gpar(col = tk$colour, lwd = tk$linewidth * .anno_pt,
                        lty = tk$linetype, lineend = tk$lineend)
      )), gr)
    }
    out <- c(out, gr)
  }
  out
}

## Zoom inset: border / background box + the rebuilt zoom plot clipped to the
## box + optional text label.  Position and size follow anno_plot(): cell npc.
.anno_grob_zoom <- function(r, horiz) {
  p <- r$params
  obj <- r$zoom_plot
  g <- if (!is.null(r$zoom_built)) {
    ggplot2::ggplot_gtable(r$zoom_built)
  } else {
    .anno_object_to_grob(obj)
  }
  x <- p$x %||% 0.5
  y <- p$y %||% 0.5
  w <- p$width %||% 1
  h <- p$height %||% 1
  has_label <- !is.null(p$label)
  align_panel <- isTRUE(p$align_panel)
  ## Reserve a fixed-height (not fractional) title strip sized from the label
  ## font size, so the inset plot sits right under the label even in a tall
  ## track cell (a percentage band made a huge gap in full-height insets).
  ## With align_panel the plot panel fills the whole cell instead, and the
  ## label is overlaid in the top-left corner.
  strip_cm <- if (has_label && !align_panel) {
    (p$label_size %||% 4) * 0.1 + 0.20
  } else {
    0
  }
  strip <- grid::unit(strip_cm, "cm")
  if (has_label && !align_panel) {
    plot_y <- grid::unit(y, "npc") - 0.5 * strip
    plot_h <- grid::unit.pmax(grid::unit(h, "npc") - strip,
                              grid::unit(0.05, "cm"))
  } else {
    plot_y <- grid::unit(y, "npc")
    plot_h <- grid::unit(h, "npc")
  }
  vp <- grid::viewport(x = x, y = plot_y, width = w, height = plot_h,
                       just = "centre", clip = "on")
  g$vp <- vp
  grobs <- list()
  bg <- p$bg
  if (!is.null(bg) && !is.na(bg)) {
    grobs <- c(grobs, list(grid::rectGrob(
      x = x, y = y, width = w, height = h,
      gp = grid::gpar(fill = bg, col = NA)
    )))
  }
  grobs <- c(grobs, list(g))
  if (isTRUE(p$align_panel) && isTRUE(p$axes) && !is.null(r$axes_data)) {
    grobs <- c(grobs, .anno_zoom_overlay_axes(r$axes_data, p, r$axes_style,
                                              x, y, w, h))
  }
  if (isTRUE(p$border)) {
    grobs <- c(grobs, list(grid::rectGrob(
      x = x, y = y, width = w, height = h,
      gp = grid::gpar(
        fill = NA, col = p$border_colour %||% "grey30",
        lwd = (p$border_linewidth %||% 0.5) * .anno_pt, linejoin = "mitre"
      )
    )))
  }
  if (has_label) {
    ls <- p$label_size %||% 4
    if (align_panel) {
      ## Overlaid label gets a translucent white plate so it stays readable
      ## over the zoomed data points / line.
      lab_left <- grid::unit(x - w / 2, "npc") + grid::unit(0.06, "cm")
      lab_top <- grid::unit(y + h / 2, "npc") - grid::unit(0.06, "cm")
      lab_w <- grid::unit(nchar(p$label) * ls * 0.1 * 0.58 + 0.18, "cm")
      lab_h <- grid::unit(ls * 0.1 + 0.12, "cm")
      grobs <- c(grobs, list(grid::rectGrob(
        x = lab_left, y = lab_top, width = lab_w, height = lab_h,
        just = c("left", "top"),
        gp = grid::gpar(fill = "white", col = NA, alpha = 0.78)
      )))
      grobs <- c(grobs, list(grid::textGrob(
        p$label,
        x = lab_left + grid::unit(0.08, "cm"),
        y = lab_top - grid::unit(0.02, "cm"),
        hjust = 0, vjust = 1,
        gp = grid::gpar(
          col = "grey20",
          fontsize = ls * .anno_pt,
          fontface = "bold"
        )
      )))
    } else {
      grobs <- c(grobs, list(grid::textGrob(
        p$label,
        x = grid::unit(x - w / 2, "npc") + grid::unit(0.12, "cm"),
        y = grid::unit(y + h / 2, "npc") - 0.5 * strip,
        hjust = 0, vjust = 0.5,
        gp = grid::gpar(
          col = "grey20",
          fontsize = ls * .anno_pt,
          fontface = "bold"
        )
      )))
    }
  }
  do.call(grid::grobTree, grobs)
}
