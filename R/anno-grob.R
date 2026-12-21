## ---------------------------------------------------------------------------
## Annotation tracks: grobs and gtable injection
## ---------------------------------------------------------------------------
## Each resolved element becomes one (usually vectorised) grob inside the track
## cell: along the focal axis in panel npc, across the track thickness in cell
## npc (0 = left / bottom edge, 1 = right / top edge).  The track cell is a
## real gtable row / column, so nothing needs clipping tricks and the axis
## labels stay where they are.

.anno_grob_rect <- function(r, horiz) {
  rows <- r$rows
  p <- r$params
  n <- nrow(rows)
  h <- p$height %||% 1
  if (isTRUE(p$gradient)) {
    return(.anno_grob_gradient_rect(r, horiz))
  }
  if (!is.null(p$rotate) && isTRUE(p$rotate != 0)) {
    return(.anno_rot_rect_grob(rows, p, horiz, side = r$side %||% if (horiz) "top" else "left"))
  }
  if (horiz) {
    cx <- rows$pos
    cy <- rep(0.5, n)
    w <- 2 * rows$half
    hh <- rep(h, n)
  } else {
    cx <- rep(0.5, n)
    cy <- rows$pos
    w <- rep(h, n)
    hh <- 2 * rows$half
  }
  gp <- grid::gpar(
    fill = rows$fill, col = rows$colour, lwd = rows$linewidth * .anno_pt,
    lty = rows$linetype, alpha = rows$alpha
  )
  if (isTRUE(p$round)) {
    ## roundrectGrob() only takes scalar positions: one grob per row.
    rad <- grid::unit(p$radius %||% 0.1, "snpc")
    grobs <- lapply(seq_len(n), function(i) {
      grid::roundrectGrob(
        x = cx[i], y = cy[i], width = w[i], height = hh[i], r = rad,
        gp = grid::gpar(
          fill = rows$fill[i], col = rows$colour[i],
          lwd = rows$linewidth[i] * .anno_pt, lty = rows$linetype[i],
          alpha = rows$alpha[i]
        ),
        just = "centre"
      )
    })
    return(do.call(grid::grobTree, grobs))
  }
  grid::rectGrob(x = cx, y = cy, width = w, height = hh, gp = gp, just = "centre")
}

## Gradient block: the block is split into `gradient_n` slices along the focal
## axis, each filled with one step of the ramp.
.anno_grob_gradient_rect <- function(r, horiz) {
  rows <- r$rows
  p <- r$params
  n <- nrow(rows)
  h <- p$height %||% 1
  n_bin <- max(2L, as.integer(p$gradient_n %||% 50))
  gcols <- p$gradient_cols
  ramp_for <- function(i) {
    ramp <- if (is.null(gcols)) {
      grDevices::colorRampPalette(c("white", rows$fill[i]))(n_bin)
    } else if (is.list(gcols)) {
      grDevices::colorRampPalette(gcols[[((i - 1L) %% length(gcols)) + 1L]])(n_bin)
    } else {
      grDevices::colorRampPalette(gcols)(n_bin)
    }
    if (isTRUE(p$rev)) ramp <- rev(ramp)
    a <- rows$alpha[i]
    if (!is.na(a) && a < 1) ramp <- grDevices::adjustcolor(ramp, alpha.f = a)
    ramp
  }
  fills <- unlist(lapply(seq_len(n), ramp_for), use.names = FALSE)
  centers <- unlist(lapply(seq_len(n), function(i) {
    e <- seq(rows$pos[i] - rows$half[i], rows$pos[i] + rows$half[i],
             length.out = n_bin + 1L)
    (e[-1L] + e[-(n_bin + 1L)]) / 2
  }), use.names = FALSE)
  widths <- rep(2 * rows$half / n_bin, each = n_bin)
  m <- length(centers)
  if (horiz) {
    body <- grid::rectGrob(
      x = centers, y = rep(0.5, m), width = widths, height = rep(h, m),
      just = "centre", gp = grid::gpar(fill = fills, col = NA)
    )
  } else {
    body <- grid::rectGrob(
      x = rep(0.5, m), y = centers, width = rep(h, m), height = widths,
      just = "centre", gp = grid::gpar(fill = fills, col = NA)
    )
  }
  if (!isTRUE(p$border)) return(body)
  bcol <- p$border_colour %||% p$colour %||% "black"
  bgp <- grid::gpar(
    fill = NA, col = bcol, lwd = (p$linewidth %||% 0.5) * .anno_pt,
    lty = p$linetype %||% 1
  )
  outline <- if (horiz) {
    grid::rectGrob(x = rows$pos, y = rep(0.5, n), width = 2 * rows$half,
                   height = rep(h, n), just = "centre", gp = bgp)
  } else {
    grid::rectGrob(x = rep(0.5, n), y = rows$pos, width = rep(h, n),
                   height = 2 * rows$half, just = "centre", gp = bgp)
  }
  grid::grobTree(body, outline)
}

## Sheared parallelogram following rotated axis labels.  The shear depends on
## the physical size of the cell (track thickness vs. panel length), which is
## only known at draw time, so the polygon is built in makeContent().
.anno_rot_rect_grob <- function(rows, p, horiz, side = NULL) {
  g <- grid::gTree(rows = rows, params = p, horiz = horiz,
                   side = side %||% if (horiz) "top" else "left")
  class(g) <- c("ggutils_anno_rotrect", class(g))
  g
}

makeContent.ggutils_anno_rotrect <- function(x) {
  rows <- x$rows
  p <- x$params
  horiz <- x$horiz
  side <- x$side %||% if (horiz) "top" else "left"
  w_cm <- grid::convertWidth(grid::unit(1, "npc"), "cm", valueOnly = TRUE)
  h_cm <- grid::convertHeight(grid::unit(1, "npc"), "cm", valueOnly = TRUE)
  h <- p$height %||% 1
  angle <- p$rotate %||% 0
  cot <- 1 / tan(angle * pi / 180)
  extra <- p$shift %||% 0
  n <- nrow(rows)
  mag <- if (horiz) h * (h_cm / w_cm) * cot else h * (w_cm / h_cm) * cot
  polys <- lapply(seq_len(n), function(i) {
    if (horiz) {
      x0 <- rows$pos[i] - rows$half[i]
      x1 <- rows$pos[i] + rows$half[i]
      y0 <- 0.5 - h / 2
      y1 <- 0.5 + h / 2
      if (identical(side, "bottom")) {
        ## labels below the panel extend down-left: the edge next to the
        ## panel stays on the category, the far edge is shifted left
        xs <- c(x0 - mag, x1 - mag, x1, x0) + extra
      } else {
        ## labels above the panel extend up-right: far edge shifted right
        xs <- c(x0, x1, x1 + mag, x0 + mag) + extra
      }
      ys <- c(y0, y0, y1, y1)
    } else {
      y0 <- rows$pos[i] - rows$half[i]
      y1 <- rows$pos[i] + rows$half[i]
      x0 <- 0.5 - h / 2
      x1 <- 0.5 + h / 2
      if (identical(side, "right")) {
        xs <- c(x0, x0, x1, x1)
        ys <- c(y0, y1, y1 + mag, y0 + mag) + extra
      } else {
        xs <- c(x0, x0, x1, x1)
        ys <- c(y0 - mag, y1 - mag, y1, y0) + extra
      }
    }
    grid::polygonGrob(
      x = xs, y = ys, default.units = "npc",
      gp = grid::gpar(
        fill = rows$fill[i], col = rows$colour[i],
        lwd = rows$linewidth[i] * .anno_pt, lty = rows$linetype[i],
        alpha = rows$alpha[i]
      )
    )
  })
  grid::setChildren(x, do.call(grid::gList, polys))
}

## Triangle vertices in the unit square (u along the focal axis, v across the
## track, 0 = bottom).  Four orientations are available.
.anno_tri_vertices <- function(type) {
  switch(
    type,
    RD = list(u = c(0, 0, 1), v = c(0, 1, 1)),
    LU = list(u = c(0, 1, 1), v = c(0, 0, 1)),
    RU = list(u = c(0, 0, 1), v = c(0, 1, 0)),
    LD = list(u = c(0, 1, 1), v = c(1, 0, 1)),
    list(u = c(0, 0, 1), v = c(0, 1, 1))
  )
}

## Sutherland-Hodgman clip of a polygon against the half plane u >= cut
## (keep_ge = TRUE) or u <= cut (keep_ge = FALSE).
.anno_clip_u <- function(u, v, cut, keep_ge = TRUE) {
  n <- length(u)
  ou <- numeric(0)
  ov <- numeric(0)
  for (i in seq_len(n)) {
    j <- if (i == n) 1L else i + 1L
    au <- u[i]
    av <- v[i]
    bu <- u[j]
    bv <- v[j]
    ina <- if (keep_ge) au >= cut else au <= cut
    inb <- if (keep_ge) bu >= cut else bu <= cut
    if (ina) {
      ou <- c(ou, au)
      ov <- c(ov, av)
    }
    if (ina != inb && bu != au) {
      t <- (cut - au) / (bu - au)
      ou <- c(ou, cut)
      ov <- c(ov, av + t * (bv - av))
    }
  }
  list(u = ou, v = ov)
}

## Gradient triangle in an npc box: the gradient is rendered once as a small
## raster (colour along `u`, alpha mask = triangle) and stretched over the box
## with bilinear interpolation.  A single raster avoids the anti-aliasing seams
## (and alpha stacking) that adjacent gradient strips would leave.
.anno_tri_raster_grob <- function(x0, x1, y0, y1, type = "RD",
                                  fill_cols = NULL, alpha = 1,
                                  n_bins = 100, border = FALSE,
                                  border_colour = "black", linewidth = 0.5,
                                  linetype = 1, vertical = FALSE) {
  tv <- .anno_tri_vertices(type)
  cols <- fill_cols %||%
    c("#e0f3db", "#ccebc5", "#a8ddb5", "#4eb3d3", "#2b8cbe", "#0868ac", "#084081")
  res <- 512L
  nu <- res
  nv <- res
  u <- (seq_len(nu) - 0.5) / nu
  v <- (seq_len(nv) - 0.5) / nv
  U <- matrix(u, nrow = nv, ncol = nu, byrow = TRUE)
  V <- matrix(v, nrow = nv, ncol = nu)
  x1v <- tv$u[1]; y1v <- tv$v[1]
  x2v <- tv$u[2]; y2v <- tv$v[2]
  x3v <- tv$u[3]; y3v <- tv$v[3]
  d1 <- (U - x2v) * (y1v - y2v) - (x1v - x2v) * (V - y2v)
  d2 <- (U - x3v) * (y2v - y3v) - (x2v - x3v) * (V - y3v)
  d3 <- (U - x1v) * (y3v - y1v) - (x3v - x1v) * (V - y1v)
  inside <- !(((d1 < 0) | (d2 < 0) | (d3 < 0)) &
                ((d1 > 0) | (d2 > 0) | (d3 > 0)))
  n_col <- max(2L, as.integer(n_bins))
  ramp <- grDevices::colorRampPalette(cols)(n_col)
  idx <- pmin(n_col, pmax(1L, floor(u * n_col) + 1L))
  rgbm <- grDevices::col2rgb(ramp[idx])
  a <- if (is.null(alpha) || is.na(alpha)) 1 else max(0, min(1, alpha))
  cols_in <- grDevices::rgb(rgbm[1, ], rgbm[2, ], rgbm[3, ],
                            round(255 * a), maxColorValue = 255)
  cols_out <- grDevices::rgb(rgbm[1, ], rgbm[2, ], rgbm[3, ],
                             0, maxColorValue = 255)
  mat <- matrix(cols_out, nrow = nv, ncol = nu)
  for (j in seq_len(nu)) {
    ii <- inside[, j]
    if (any(ii)) mat[ii, j] <- cols_in[j]
  }
  ## rasterGrob draws the first matrix row at the top, while `mat` is built
  ## with v increasing upwards: flip so the alpha mask matches the outline.
  if (isTRUE(vertical)) {
    mat <- t(mat)
    mat <- mat[nrow(mat):1, , drop = FALSE]
  } else {
    mat <- mat[nv:1, , drop = FALSE]
  }
  grobs <- list(grid::rasterGrob(
    grDevices::as.raster(mat),
    x = (x0 + x1) / 2, y = (y0 + y1) / 2,
    width = x1 - x0, height = y1 - y0,
    default.units = "npc", interpolate = TRUE
  ))
  if (isTRUE(border)) {
    UU <- if (isTRUE(vertical)) x0 + tv$v * (x1 - x0) else x0 + tv$u * (x1 - x0)
    VV <- if (isTRUE(vertical)) y0 + tv$u * (y1 - y0) else y0 + tv$v * (y1 - y0)
    grobs <- c(grobs, list(grid::polygonGrob(
      x = UU, y = VV, default.units = "npc",
      gp = grid::gpar(
        fill = NA, col = border_colour,
        lwd = linewidth * .anno_pt, lty = linetype
      )
    )))
  }
  do.call(grid::grobTree, grobs)
}

.anno_grob_triangle <- function(r, horiz) {
  rows <- r$rows
  p <- r$params
  if (is.null(rows) || !nrow(rows)) return(grid::nullGrob())
  u0 <- rows$u0[1]
  u1 <- rows$u1[1]
  args <- list(
    type = p$type, fill_cols = p$fill_cols, alpha = p$alpha %||% 1,
    n_bins = p$n_bins %||% 100, border = isTRUE(p$border),
    border_colour = p$border_colour %||% "black",
    linewidth = p$linewidth %||% 0.5, linetype = p$linetype %||% 1
  )
  if (horiz) {
    do.call(.anno_tri_raster_grob, c(list(x0 = u0, x1 = u1, y0 = 0, y1 = 1), args))
  } else {
    do.call(.anno_tri_raster_grob, c(list(x0 = 0, x1 = 1, y0 = u0, y1 = u1,
                                          vertical = TRUE), args))
  }
}

.anno_grob_point <- function(r, horiz) {
  rows <- r$rows
  n <- nrow(rows)
  x <- if (horiz) rows$pos else rep(0.5, n)
  y <- if (horiz) rep(0.5, n) else rows$pos
  stroke <- 0.5
  gp <- grid::gpar(
    col = rows$colour, fill = rows$fill, alpha = rows$alpha,
    fontsize = rows$size * .anno_pt + stroke * .anno_stroke / 2,
    lwd = stroke * .anno_stroke / 2
  )
  grid::pointsGrob(x = x, y = y, pch = rows$shape, gp = gp)
}

.anno_grob_text <- function(r, horiz) {
  rows <- r$rows
  p <- r$params
  n <- nrow(rows)
  off <- p$offset %||% 0.5
  side <- r$side %||% if (horiz) "top" else "left"
  ## `offset` counts from the panel side of the track: 0 = next to the panel.
  across <- switch(
    side,
    top = off, bottom = 1 - off, left = 1 - off, right = off
  )
  x <- if (horiz) rows$pos else rep(across, n)
  y <- if (horiz) rep(across, n) else rows$pos
  grid::textGrob(
    label = as.character(rows$label), x = x, y = y,
    rot = p$rot %||% 0, hjust = p$hjust %||% 0.5, vjust = p$vjust %||% 0.5,
    gp = grid::gpar(
      col = rows$colour, fontsize = rows$size * .anno_pt,
      fontfamily = p$family, fontface = p$fontface, alpha = rows$alpha
    )
  )
}

.anno_grob_segment <- function(r, horiz) {
  rows <- r$rows
  p <- r$params
  n <- nrow(rows)
  if (isTRUE(p$branch)) {
    ## Draw the bracket as one polyline per row: vertical tick, horizontal
    ## bar, vertical tick.  A single path with mitre joins gives clean corners
    ## (separate segments would leave a notch where the tick meets the bar).
    dir <- p$branch_dir %||% 1
    ## ticks start at the middle of the track: cap at half the thickness so
    ## they never reach into the gap / panel
    len <- min(p$branch_len %||% 0.3, 0.5)
    arrow <- p$branch_arrow
    if (!is.null(arrow)) {
      ## rebuild a proper arrow with heads at both tick ends
      atype <- arrow$type
      if (!is.character(atype)) atype <- if (identical(as.integer(atype), 1L)) "open" else "closed"
      arrow <- grid::arrow(
        angle = arrow$angle, length = arrow$length, ends = "both",
        type = atype
      )
    }
    grobs <- lapply(seq_len(n), function(i) {
      gp <- grid::gpar(
        col = rows$colour[i], lwd = rows$linewidth[i] * .anno_pt,
        lty = rows$linetype[i], alpha = rows$alpha[i],
        lineend = "butt", linejoin = "mitre"
      )
      if (horiz) {
        x0 <- rows$pos[i] - rows$half[i]
        x1 <- rows$pos[i] + rows$half[i]
        ye <- 0.5 + dir * len
        grid::polylineGrob(
          x = c(x0, x0, x1, x1), y = c(ye, 0.5, 0.5, ye),
          default.units = "npc", gp = gp, arrow = arrow
        )
      } else {
        y0 <- rows$pos[i] - rows$half[i]
        y1 <- rows$pos[i] + rows$half[i]
        xe <- 0.5 + dir * len
        grid::polylineGrob(
          x = c(xe, 0.5, 0.5, xe), y = c(y0, y0, y1, y1),
          default.units = "npc", gp = gp, arrow = arrow
        )
      }
    })
    return(do.call(grid::grobTree, grobs))
  }
  gp <- grid::gpar(
    col = rows$colour, lwd = rows$linewidth * .anno_pt, lty = rows$linetype,
    alpha = rows$alpha, lineend = "butt"
  )
  if (horiz) {
    x0 <- rows$pos - rows$half
    x1 <- rows$pos + rows$half
    y0 <- y1 <- rep(0.5, n)
    return(grid::segmentsGrob(x0 = x0, x1 = x1, y0 = y0, y1 = y1, gp = gp,
                              arrow = p$arrow))
  }
  y0 <- rows$pos - rows$half
  y1 <- rows$pos + rows$half
  x0 <- x1 <- rep(0.5, n)
  grid::segmentsGrob(x0 = x0, x1 = x1, y0 = y0, y1 = y1, gp = gp,
                     arrow = p$arrow)
}

## Convert a user-supplied plot object into a grid grob for an embedded plot.
.anno_object_to_grob <- function(obj) {
  if (grid::is.grob(obj)) return(obj)
  if (inherits(obj, "ggplot")) return(ggplot2::ggplotGrob(obj))
  if (inherits(obj, "patchwork")) {
    if (requireNamespace("patchwork", quietly = TRUE)) {
      g <- tryCatch(patchwork::patchworkGrob(obj), error = function(e) NULL)
      if (!is.null(g)) return(g)
    }
    return(ggplot2::ggplotGrob(obj))
  }
  if (inherits(obj, "recordedplot")) {
    if (!requireNamespace("png", quietly = TRUE)) {
      cli::cli_abort(
        "Embedding a base {.cls recordedplot} needs the {.pkg png} package."
      )
    }
    ## Rasterise the recorded base plot: replaying it as a grid grob ignores
    ## the track viewport, while a rasterGrob always stays inside its cell.
    tmp <- tempfile(fileext = ".png")
    grDevices::png(tmp, width = 1000, height = 500, res = 150)
    grDevices::dev.control(displaylist = "enable")
    grDevices::replayPlot(obj)
    grDevices::dev.off()
    img <- png::readPNG(tmp)
    return(grid::rasterGrob(img, x = 0.5, y = 0.5, width = 1, height = 1,
                            interpolate = TRUE))
  }
  cli::cli_abort(c(
    "Unsupported embedded plot object: {.cls {class(obj)[1]}}.",
    i = "Supply a {.cls grob}, {.cls ggplot}, {.cls patchwork}, {.cls cowplot} or base {.cls recordedplot} object."
  ))
}

.anno_grob_plot <- function(r, horiz) {
  p <- r$params
  obj <- r$rows$plot[[1L]]
  g <- .anno_object_to_grob(obj)
  vp <- grid::viewport(
    x = p$x %||% 0.5, y = p$y %||% 0.5,
    width = p$width %||% 1, height = p$height %||% 1,
    just = "centre", clip = "on"
  )
  ## Put the viewport on the converted grob itself: base plots captured by
  ## gridGraphics carry child viewports that otherwise ignore a wrapper gTree.
  g$vp <- vp
  g
}

.anno_panel_grob <- function(elems, horiz) {
  grobs <- list()
  for (r in elems) {
    if (is.null(r) || is.null(r$rows) || !nrow(r$rows)) next
    g <- switch(
      r$type,
      rect = .anno_grob_rect(r, horiz),
      point = .anno_grob_point(r, horiz),
      text = .anno_grob_text(r, horiz),
      segment = .anno_grob_segment(r, horiz),
      triangle = .anno_grob_triangle(r, horiz),
      plot = .anno_grob_plot(r, horiz),
      NULL
    )
    if (!is.null(g)) grobs <- c(grobs, list(g))
  }
  if (!length(grobs)) return(grid::nullGrob())
  do.call(grid::grobTree, grobs)
}

## Panel cells of the finished gtable: gtable row / column, panel row / column
## in the facet layout and the panel id (index into `panel_params`).
.anno_cells <- function(g, built) {
  lay <- g$layout
  pl <- which(grepl("^panel($|-[0-9]+-[0-9]+$)", lay$name))
  if (!length(pl)) return(NULL)
  meta <- built$layout$layout
  if (is.null(meta) || !nrow(meta)) return(NULL)
  parsed <- regmatches(lay$name[pl], regexec("^panel-([0-9]+)-([0-9]+)$", lay$name[pl]))
  col <- vapply(parsed, function(z) if (length(z) >= 3L) as.integer(z[2]) else 1L, integer(1))
  row <- vapply(parsed, function(z) if (length(z) >= 3L) as.integer(z[3]) else 1L, integer(1))
  cells <- data.frame(
    t = lay$t[pl], b = lay$b[pl], l = lay$l[pl], r = lay$r[pl],
    row = row, col = col, panel = NA_integer_, stringsAsFactors = FALSE
  )
  for (k in seq_len(nrow(cells))) {
    hit <- if (all(c("ROW", "COL") %in% names(meta))) {
      which(meta$ROW == cells$row[k] & meta$COL == cells$col[k])
    } else if (nrow(meta) == 1L) {
      1L
    } else {
      integer(0)
    }
    if (length(hit)) cells$panel[k] <- hit[1]
  }
  cells[!is.na(cells$panel), , drop = FALSE]
}

## Outer anchor for `labels = "outside"`: the topmost / bottommost axis or
## strip cell that overlaps the panel cell and sits outside it.
.anno_outer_anchor <- function(g, cells, side) {
  lay <- g$layout
  n <- nrow(cells)
  anchor <- switch(side, top = cells$t, bottom = cells$b,
                   left = cells$l, right = cells$r)
  if (side %in% c("top", "bottom")) {
    pat <- if (side == "top") "^(axis-t|strip-t)" else "^(axis-b|strip-b)"
    idx <- which(grepl(pat, lay$name))
    if (!length(idx)) return(anchor)
    for (k in seq_len(n)) {
      if (side == "top") {
        hit <- idx[lay$l[idx] <= cells$r[k] & lay$r[idx] >= cells$l[k] &
                     lay$t[idx] < cells$t[k]]
        if (length(hit)) anchor[k] <- min(lay$t[hit])
      } else {
        hit <- idx[lay$l[idx] <= cells$r[k] & lay$r[idx] >= cells$l[k] &
                     lay$b[idx] > cells$b[k]]
        if (length(hit)) anchor[k] <- max(lay$b[hit])
      }
    }
  } else {
    pat <- if (side == "left") "^(axis-l|strip-l)" else "^(axis-r|strip-r)"
    idx <- which(grepl(pat, lay$name))
    if (!length(idx)) return(anchor)
    for (k in seq_len(n)) {
      if (side == "left") {
        hit <- idx[lay$t[idx] <= cells$b[k] & lay$b[idx] >= cells$t[k] &
                     lay$l[idx] < cells$l[k]]
        ## nearest axis / strip to the left of this panel (important when
        ## several panels sit side by side in the same row)
        if (length(hit)) anchor[k] <- max(lay$l[hit])
      } else {
        hit <- idx[lay$t[idx] <= cells$b[k] & lay$b[idx] >= cells$t[k] &
                     lay$r[idx] > cells$r[k]]
        ## nearest axis / strip to the right of this panel
        if (length(hit)) anchor[k] <- min(lay$r[hit])
      }
    }
  }
  anchor
}

.anno_unit_sum <- function(u) {
  if (!length(u)) return(grid::unit(0, "cm"))
  Reduce(`+`, u)
}

## Map a resolved row (panel id + npc position inside that panel) to a unit
## expression spanning all selected panels.  The conversion to npc happens at
## draw time, when null units (panel rows) have a real viewport size.
.anno_cross_coord <- function(g, cells, row, horiz) {
  cell <- cells[cells$panel == row$.pid, , drop = FALSE]
  if (!nrow(cell)) return(NULL)
  cell <- cell[1L, , drop = FALSE]
  dims_all <- if (horiz) g$widths else g$heights
  lo <- if (horiz) min(cells$l) else min(cells$t)
  hi <- if (horiz) max(cells$r) else max(cells$b)
  dims <- grid::unit.c(dims_all[lo:hi])
  idx <- (if (horiz) cell$l else cell$t) - lo + 1L
  below <- if (idx < length(dims)) dims[(idx + 1L):length(dims)] else list()
  pos_u <- if (length(below)) {
    grid::unit.c(below, row$pos * dims[[idx]])
  } else {
    row$pos * dims[[idx]]
  }
  list(
    pos = .anno_unit_sum(pos_u),
    half = row$half * dims[[idx]],
    order = (idx - 1L) + row$pos
  )
}

## Build one gTree holding all cross-facet groups.  makeContent() resolves the
## units against the track viewport and creates the actual grobs.
.anno_cross_grob <- function(cross, side, g, cells, horiz) {
  specs <- list()
  for (el in cross) {
    if (is.null(el) || is.null(el$groups)) next
    for (gr in el$groups) {
      coords <- lapply(seq_len(nrow(gr)), function(i) {
        .anno_cross_coord(g, cells, gr[i, , drop = FALSE], horiz)
      })
      if (any(vapply(coords, is.null, logical(1)))) next
      specs[[length(specs) + 1L]] <- list(
        type = el$type, params = el$params %||% list(),
        rows = gr, coords = coords, horiz = horiz
      )
    }
  }
  if (!length(specs)) return(grid::nullGrob())
  x <- grid::gTree(specs = specs)
  class(x) <- c("ggutils_anno_cross", class(x))
  x
}

makeContent.ggutils_anno_cross <- function(x) {
  grobs <- list()
  for (sp in x$specs) {
    ord <- vapply(sp$coords, function(z) z$order, numeric(1))
    if (anyNA(ord)) next
    c_lo <- sp$coords[[which.min(ord)]]
    c_hi <- sp$coords[[which.max(ord)]]
    r <- sp$rows[1L, , drop = FALSE]
    p <- sp$params
    horiz <- sp$horiz
    alpha <- if (!is.null(r$alpha)) r$alpha[1L] else NA
    if (identical(sp$type, "segment")) {
      gp <- grid::gpar(
        col = if (!is.null(r$colour)) r$colour[1L] else "black",
        lwd = (if (!is.null(r$linewidth)) r$linewidth[1L] else 2) * .anno_pt,
        lty = if (!is.null(r$linetype)) r$linetype[1L] else 1,
        alpha = alpha, lineend = "butt"
      )
      ## p0 / p1 are unit expressions; grid resolves them in the track cell.
      if (horiz) {
        p0 <- c_lo$pos; p1 <- c_hi$pos
      } else {
        p0 <- c_hi$pos; p1 <- c_lo$pos  # bottom to top
      }
      if (isTRUE(p$branch)) {
        len <- min(p$branch_len %||% 0.3, 0.5)
        dir <- p$branch_dir %||% 1
        if (horiz) {
          ye <- 0.5 + dir * len
          grobs <- c(grobs, list(
            grid::polylineGrob(x = grid::unit.c(p0, p1), y = c(0.5, 0.5),
                               gp = gp, arrow = p$arrow),
            grid::segmentsGrob(x0 = grid::unit.c(p0, p1),
                               x1 = grid::unit.c(p0, p1),
                               y0 = c(0.5, 0.5), y1 = c(ye, ye),
                               gp = gp, arrow = p$branch_arrow)
          ))
        } else {
          xe <- 0.5 + dir * len
          grobs <- c(grobs, list(grid::polylineGrob(
            x = c(xe, 0.5, 0.5, xe),
            y = grid::unit.c(p0, p0, p1, p1),
            gp = gp, arrow = p$arrow
          )))
        }
      } else if (horiz) {
        grobs <- c(grobs, list(grid::segmentsGrob(
          x0 = p0, x1 = p1, y0 = 0.5, y1 = 0.5,
          gp = gp, arrow = p$arrow
        )))
      } else {
        grobs <- c(grobs, list(grid::segmentsGrob(
          x0 = 0.5, x1 = 0.5, y0 = p0, y1 = p1,
          gp = gp, arrow = p$arrow
        )))
      }
    } else if (identical(sp$type, "rect")) {
      h <- p$height %||% 1
      gp <- grid::gpar(
        fill = if (!is.null(r$fill)) r$fill[1L] else "grey35",
        col = if (!is.null(r$colour)) r$colour[1L] else NA,
        lwd = (if (!is.null(r$linewidth)) r$linewidth[1L] else 0.5) * .anno_pt,
        lty = if (!is.null(r$linetype)) r$linetype[1L] else 1,
        alpha = alpha
      )
      if (horiz) {
        lo <- c_lo$pos - c_lo$half
        hi <- c_hi$pos + c_hi$half
        grobs <- c(grobs, list(grid::rectGrob(
          x = (lo + hi) / 2, y = 0.5, width = hi - lo, height = h,
          gp = gp, just = "centre"
        )))
      } else {
        lo <- c_hi$pos - c_hi$half   # lower end (larger row index)
        hi <- c_lo$pos + c_lo$half   # upper end
        grobs <- c(grobs, list(grid::rectGrob(
          x = 0.5, y = (lo + hi) / 2, width = h, height = hi - lo,
          gp = gp, just = "centre"
        )))
      }
    }
  }
  grid::setChildren(x, do.call(grid::gList, grobs))
}

.anno_cross_gp <- function(style, type, params) {
  alpha <- if (!is.null(style$alpha)) style$alpha[1L] else NA
  if (identical(type, "rect")) {
    return(grid::gpar(
      fill = if (!is.null(style$fill)) style$fill[1L] else "grey35",
      col = if (!is.null(style$colour)) style$colour[1L] else NA,
      lwd = (if (!is.null(style$linewidth)) style$linewidth[1L] else 0.5) * .anno_pt,
      lty = if (!is.null(style$linetype)) style$linetype[1L] else 1,
      alpha = alpha
    ))
  }
  grid::gpar(
    col = if (!is.null(style$colour)) style$colour[1L] else "black",
    lwd = (if (!is.null(style$linewidth)) style$linewidth[1L] else 2) * .anno_pt,
    lty = if (!is.null(style$linetype)) style$linetype[1L] else 1,
    alpha = alpha, lineend = "square", linejoin = "mitre"
  )
}

## One local piece of a cross-facet annotation, drawn in a single gtable cell.
.anno_cross_piece <- function(type, params, style, u0, u1, horiz) {
  gp <- .anno_cross_gp(style, type, params)
  lo <- min(u0, u1); hi <- max(u0, u1)
  if (identical(type, "rect")) {
    h <- params$height %||% 1
    if (horiz) {
      return(grid::rectGrob(x = (lo + hi) / 2, y = 0.5,
                            width = hi - lo, height = h, gp = gp, just = "centre"))
    }
    return(grid::rectGrob(x = 0.5, y = (lo + hi) / 2,
                          width = h, height = hi - lo, gp = gp, just = "centre"))
  }
  if (horiz) {
    grid::segmentsGrob(x0 = u0, x1 = u1, y0 = 0.5, y1 = 0.5,
                       gp = gp, arrow = params$arrow)
  } else {
    grid::segmentsGrob(x0 = 0.5, x1 = 0.5, y0 = u0, y1 = u1,
                       gp = gp, arrow = params$arrow)
  }
}

.anno_cross_branch <- function(style, params, pos, horiz) {
  len <- min(params$branch_len %||% 0.3, 0.5)
  dir <- params$branch_dir %||% 1
  gp <- .anno_cross_gp(style, "segment", params)
  if (horiz) {
    grid::segmentsGrob(x0 = pos, x1 = pos, y0 = 0.5,
                       y1 = 0.5 + dir * len, gp = gp,
                       arrow = params$branch_arrow)
  } else {
    grid::segmentsGrob(x0 = 0.5, x1 = 0.5 + dir * len,
                       y0 = pos, y1 = pos, gp = gp,
                       arrow = params$branch_arrow)
  }
}

.anno_cross_point <- function(style, params, pos, horiz) {
  stroke <- 0.5
  gp <- grid::gpar(
    col = if (!is.null(style$colour)) style$colour[1L] else "black",
    fill = if (!is.null(style$fill)) style$fill[1L] else NA,
    alpha = if (!is.null(style$alpha)) style$alpha[1L] else NA,
    fontsize = (if (!is.null(style$size)) style$size[1L] else 2.5) * .anno_pt +
      stroke * .anno_stroke / 2,
    lwd = stroke * .anno_stroke / 2
  )
  pch <- if (!is.null(style$shape)) style$shape[1L] else 19
  if (horiz) {
    grid::pointsGrob(x = pos, y = 0.5, pch = pch, gp = gp)
  } else {
    grid::pointsGrob(x = 0.5, y = pos, pch = pch, gp = gp)
  }
}

## Endpoint piece of a cross-facet bracket.  The branch tick and the vertical /
## horizontal bar are one polyline so the corner is mitred instead of showing
## a notch between two butt-capped segments.
.anno_cross_bracket_piece <- function(style, params, pos, horiz, edge) {
  gp <- .anno_cross_gp(style, "segment", params)
  len <- min(params$branch_len %||% 0.3, 0.5)
  dir <- params$branch_dir %||% 1
  arrow <- params$branch_arrow
  if (!is.null(arrow)) {
    atype <- arrow$type
    if (!is.character(atype)) {
      atype <- if (identical(as.integer(atype), 1L)) "open" else "closed"
    }
    arrow <- grid::arrow(angle = arrow$angle, length = arrow$length,
                         ends = "both", type = atype)
  }
  if (horiz) {
    ye <- 0.5 + dir * len
    if (edge == 1) {
      grid::polylineGrob(x = c(pos, pos, 1), y = c(ye, 0.5, 0.5),
                         default.units = "npc", gp = gp, arrow = arrow)
    } else {
      grid::polylineGrob(x = c(0, pos, pos), y = c(0.5, 0.5, ye),
                         default.units = "npc", gp = gp, arrow = arrow)
    }
  } else {
    xe <- 0.5 + dir * len
    if (edge == 0) {
      grid::polylineGrob(x = c(xe, 0.5, 0.5), y = c(pos, pos, 0),
                         default.units = "npc", gp = gp, arrow = arrow)
    } else {
      grid::polylineGrob(x = c(0.5, 0.5, xe), y = c(1, pos, pos),
                         default.units = "npc", gp = gp, arrow = arrow)
    }
  }
}

.anno_cross_border_gp <- function(style) {
  grid::gpar(
    col = if (!is.null(style$colour)) style$colour[1L] else "black",
    lwd = (if (!is.null(style$linewidth)) style$linewidth[1L] else 0.5) * .anno_pt,
    lty = if (!is.null(style$linetype)) style$linetype[1L] else 1,
    alpha = if (!is.null(style$alpha)) style$alpha[1L] else NA,
    lineend = "butt"
  )
}

## Insert the track row / column and draw each cross-facet group as local
## pieces: a piece in every endpoint panel cell plus connectors in the gaps.
.anno_inject_cross <- function(g, built, cells, track, side, id = 1L) {
  horiz <- side %in% c("top", "bottom")
  before <- side %in% c("top", "left")
  gap <- track$spec$gap
  height <- track$spec$height
  for (a in sort(unique(cells$anchor), decreasing = TRUE)) {
    if (horiz) {
      if (before) {
        g <- gtable::gtable_add_rows(g, grid::unit(gap, "cm"), pos = a - 1L)
        g <- gtable::gtable_add_rows(g, grid::unit(height, "cm"), pos = a - 1L)
      } else {
        g <- gtable::gtable_add_rows(g, grid::unit(height, "cm"), pos = a)
        g <- gtable::gtable_add_rows(g, grid::unit(gap, "cm"), pos = a)
      }
    } else {
      if (before) {
        g <- gtable::gtable_add_cols(g, grid::unit(gap, "cm"), pos = a - 1L)
        g <- gtable::gtable_add_cols(g, grid::unit(height, "cm"), pos = a - 1L)
      } else {
        g <- gtable::gtable_add_cols(g, grid::unit(height, "cm"), pos = a)
        g <- gtable::gtable_add_cols(g, grid::unit(gap, "cm"), pos = a)
      }
    }
  }
  a0 <- cells$anchor[1L]
  at <- if (before) a0 else a0 + 2L
  tag <- paste0("ggutils.anno-cross-", side, "-", id, "-")
  counter <- 0L

  add_grob_piece <- function(cell_lo, cell_hi, grob) {
    counter <<- counter + 1L
    if (horiz) {
      gtable::gtable_add_grob(
        g, grob, t = at, b = at, l = cell_lo, r = cell_hi,
        name = paste0(tag, counter), clip = "off"
      )
    } else {
      gtable::gtable_add_grob(
        g, grob, t = cell_lo, b = cell_hi, l = at, r = at,
        name = paste0(tag, counter), clip = "off"
      )
    }
  }
  add_piece <- function(cell_lo, cell_hi, type, params, style, u0, u1) {
    add_grob_piece(cell_lo, cell_hi,
                   .anno_cross_piece(type, params, style, u0, u1, horiz))
  }
  add_cell_grob <- function(e, grob) {
    if (horiz) add_grob_piece(e$cell$l, e$cell$r, grob)
    else add_grob_piece(e$cell$t, e$cell$b, grob)
  }

  for (el in track$cross) {
    if (is.null(el) || is.null(el$groups)) next
    for (gr in el$groups) {
      eps <- lapply(seq_len(nrow(gr)), function(i) {
        cell <- cells[cells$panel == gr$.pid[i], , drop = FALSE]
        if (!nrow(cell)) return(NULL)
        list(cell = cell[1L, , drop = FALSE], pos = gr$pos[i],
             half = gr$half[i], style = gr[i, , drop = FALSE])
      })
      eps <- Filter(Negate(is.null), eps)
      if (length(eps) < 2L) next
      ord <- vapply(eps, function(e) if (horiz) e$cell$l else e$cell$t, numeric(1))
      eps <- eps[order(ord)]
      is_rect <- identical(el$type, "rect")
      if (identical(el$type, "point")) {
        for (e in eps) {
          grob <- .anno_cross_point(e$style, el$params, e$pos, horiz)
          if (horiz) {
            g <- add_grob_piece(e$cell$l, e$cell$r, grob)
          } else {
            g <- add_grob_piece(e$cell$t, e$cell$b, grob)
          }
        }
        next
      }
      if (!is_rect && isTRUE(el$params$branch)) {
        ## Connectors in the gaps between panels.
        for (j in seq_len(length(eps) - 1L)) {
          a <- eps[[j]]; b <- eps[[j + 1L]]
          if (horiz) {
            if (b$cell$l > a$cell$r + 1L) {
              g <- add_piece(a$cell$r + 1L, b$cell$l - 1L, "segment",
                             el$params, a$style, 0, 1)
            }
          } else {
            if (b$cell$t > a$cell$b + 1L) {
              g <- add_piece(a$cell$b + 1L, b$cell$t - 1L, "segment",
                             el$params, a$style, 0, 1)
            }
          }
        }
        ## Endpoint cells: tick + bar as one mitred polyline.
        for (k in seq_along(eps)) {
          e <- eps[[k]]
          if (length(eps) == 2L || k == 1L || k == length(eps)) {
            edge <- if (k == 1L) {
              if (horiz) 1 else 0
            } else {
              if (horiz) 0 else 1
            }
            grob <- .anno_cross_bracket_piece(e$style, el$params, e$pos,
                                              horiz, edge)
            g <- add_cell_grob(e, grob)
          } else {
            g <- add_piece(if (horiz) e$cell$l else e$cell$t,
                           if (horiz) e$cell$r else e$cell$b,
                           "segment", el$params, e$style, 0, 1)
            g <- add_cell_grob(e, .anno_cross_branch(e$style, el$params,
                                                     e$pos, horiz))
          }
        }
        next
      }
      for (j in seq_len(length(eps) - 1L)) {
        a <- eps[[j]]; b <- eps[[j + 1L]]
        a_style <- a$style; b_style <- b$style
        if (is_rect) {
          ## Fill pieces carry no border: internal seams would otherwise show
          ## up as extra horizontal / vertical lines.  The outline is drawn
          ## once around the whole group below.
          a_style$colour <- NA
          b_style$colour <- NA
        }
        if (horiz) {
          a0 <- a$pos - a$half; b0 <- b$pos + b$half
          g <- add_piece(a$cell$l, a$cell$r, el$type, el$params, a_style,
                         if (is_rect) a0 else a$pos, 1)
          if (b$cell$l > a$cell$r + 1L) {
            g <- add_piece(a$cell$r + 1L, b$cell$l - 1L, el$type,
                           el$params, a_style, 0, 1)
          }
          g <- add_piece(b$cell$l, b$cell$r, el$type, el$params, b_style,
                         0, if (is_rect) b0 else b$pos)
        } else {
          a0 <- a$pos + a$half; b0 <- b$pos - b$half
          g <- add_piece(a$cell$t, a$cell$b, el$type, el$params, a_style,
                         if (is_rect) a0 else a$pos, 0)
          if (b$cell$t > a$cell$b + 1L) {
            g <- add_piece(a$cell$b + 1L, b$cell$t - 1L, el$type,
                           el$params, a_style, 0, 1)
          }
          g <- add_piece(b$cell$t, b$cell$b, el$type, el$params, b_style,
                         1, if (is_rect) b0 else b$pos)
        }
      }
      if (is_rect) {
        h <- el$params$height %||% 1
        gp <- .anno_cross_border_gp(eps[[1]]$style)
        first <- eps[[1]]; last <- eps[[length(eps)]]
        if (horiz) {
          ylo <- 0.5 - h / 2; yhi <- 0.5 + h / 2
          g <- add_grob_piece(first$cell$l, first$cell$r, grid::segmentsGrob(
            x0 = first$pos - first$half, x1 = first$pos - first$half,
            y0 = ylo, y1 = yhi, gp = gp
          ))
          g <- add_grob_piece(last$cell$l, last$cell$r, grid::segmentsGrob(
            x0 = last$pos + last$half, x1 = last$pos + last$half,
            y0 = ylo, y1 = yhi, gp = gp
          ))
          for (j in seq_len(length(eps) - 1L)) {
            a <- eps[[j]]; b <- eps[[j + 1L]]
            g <- add_grob_piece(a$cell$l, a$cell$r, grid::segmentsGrob(
              x0 = a$pos - a$half, x1 = 1,
              y0 = c(ylo, yhi), y1 = c(ylo, yhi), gp = gp
            ))
            if (b$cell$l > a$cell$r + 1L) {
              g <- add_grob_piece(a$cell$r + 1L, b$cell$l - 1L,
                grid::segmentsGrob(x0 = 0, x1 = 1,
                                   y0 = c(ylo, yhi), y1 = c(ylo, yhi), gp = gp))
            }
            g <- add_grob_piece(b$cell$l, b$cell$r, grid::segmentsGrob(
              x0 = 0, x1 = b$pos + b$half,
              y0 = c(ylo, yhi), y1 = c(ylo, yhi), gp = gp
            ))
          }
        } else {
          xlo <- 0.5 - h / 2; xhi <- 0.5 + h / 2
          g <- add_grob_piece(first$cell$t, first$cell$b, grid::segmentsGrob(
            x0 = xlo, x1 = xhi,
            y0 = first$pos + first$half, y1 = first$pos + first$half, gp = gp
          ))
          g <- add_grob_piece(last$cell$t, last$cell$b, grid::segmentsGrob(
            x0 = xlo, x1 = xhi,
            y0 = last$pos - last$half, y1 = last$pos - last$half, gp = gp
          ))
          for (j in seq_len(length(eps) - 1L)) {
            a <- eps[[j]]; b <- eps[[j + 1L]]
            g <- add_grob_piece(a$cell$t, a$cell$b, grid::segmentsGrob(
              x0 = c(xlo, xhi), x1 = c(xlo, xhi),
              y0 = a$pos + a$half, y1 = 0, gp = gp
            ))
            if (b$cell$t > a$cell$b + 1L) {
              g <- add_grob_piece(a$cell$b + 1L, b$cell$t - 1L,
                grid::segmentsGrob(x0 = c(xlo, xhi), x1 = c(xlo, xhi),
                                   y0 = 0, y1 = 1, gp = gp))
            }
            g <- add_grob_piece(b$cell$t, b$cell$b, grid::segmentsGrob(
              x0 = c(xlo, xhi), x1 = c(xlo, xhi),
              y0 = 1, y1 = b$pos - b$half, gp = gp
            ))
          }
        }
      }
    }
  }
  g
}

## Inject one track.  The panel cells are recomputed on every call because the
## previous track has shifted the panel rows / columns.
.anno_inject_one <- function(g, built, track, side, id = 1L) {
  cells <- .anno_cells(g, built)
  if (is.null(cells) || !nrow(cells)) return(g)
  sel <- track$selected
  if (!is.null(sel)) {
    cells <- cells[sel[cells$panel], , drop = FALSE]
    if (!nrow(cells)) return(g)
  }
  place <- track$spec$place %||% "inside"
  if (identical(place, "orig")) {
    if (isTRUE(track$spec$across)) {
      cli::cli_warn("{.arg across} is ignored with {.code place = \"orig\"}; drawing per panel.")
    }
    return(.anno_inject_orig(g, cells, track, side, id))
  }
  height <- track$spec$height
  gap <- track$spec$gap
  outside <- identical(place, "outside")
  cells$anchor <- if (outside) {
    .anno_outer_anchor(g, cells, side)
  } else {
    switch(side, top = cells$t, bottom = cells$b, left = cells$l, right = cells$r)
  }
  if (isTRUE(track$spec$across)) {
    return(.anno_inject_cross(g, built, cells, track, side, id))
  }
  panel_grob <- function(panel) {
    elems <- track$panels[[panel]]
    .anno_panel_grob(elems, track$horiz)
  }
  tag <- paste0("ggutils.anno-", side, "-", id, "-")
  horiz <- side %in% c("top", "bottom")
  ## "top" / "left" insert before the anchor row / column; "bottom" / "right"
  ## insert after it.  Anchors are processed from the far end so earlier
  ## insertions never shift the anchors still to handle.
  before <- side %in% c("top", "left")

  for (a in sort(unique(cells$anchor), decreasing = TRUE)) {
    ks <- which(cells$anchor == a)
    if (before) {
      ## top / left: track, gap, panel
      pos <- a - 1L
      at <- a
    } else {
      ## bottom / right: panel, gap, track
      pos <- a
      at <- a + 2L
    }
    if (horiz) {
      if (before) {
        g <- gtable::gtable_add_rows(g, grid::unit(gap, "cm"), pos = pos)
        g <- gtable::gtable_add_rows(g, grid::unit(height, "cm"), pos = pos)
      } else {
        g <- gtable::gtable_add_rows(g, grid::unit(height, "cm"), pos = pos)
        g <- gtable::gtable_add_rows(g, grid::unit(gap, "cm"), pos = pos)
      }
      for (k in ks) {
        g <- gtable::gtable_add_grob(
          g, panel_grob(cells$panel[k]),
          t = at, b = at, l = cells$l[k], r = cells$r[k],
          name = paste0(tag, cells$row[k], "-", cells$col[k]), clip = "off"
        )
      }
    } else {
      if (before) {
        g <- gtable::gtable_add_cols(g, grid::unit(gap, "cm"), pos = pos)
        g <- gtable::gtable_add_cols(g, grid::unit(height, "cm"), pos = pos)
      } else {
        g <- gtable::gtable_add_cols(g, grid::unit(height, "cm"), pos = pos)
        g <- gtable::gtable_add_cols(g, grid::unit(gap, "cm"), pos = pos)
      }
      for (k in ks) {
        g <- gtable::gtable_add_grob(
          g, panel_grob(cells$panel[k]),
          t = cells$t[k], b = cells$b[k], l = at, r = at,
          name = paste0(tag, cells$row[k], "-", cells$col[k]), clip = "off"
        )
      }
    }
  }
  g
}

## `place = "orig"`: draw the track directly in the existing axis label cell,
## on top of the labels, without adding a row / column.
.anno_inject_orig <- function(g, cells, track, side, id = 1L) {
  lay <- g$layout
  horiz <- side %in% c("top", "bottom")
  pat <- switch(side, top = "^axis-t", bottom = "^axis-b",
                left = "^axis-l", right = "^axis-r")
  idx <- which(grepl(pat, lay$name))
  if (!length(idx)) return(g)
  tag <- paste0("ggutils.anno-", side, "-", id, "-")
  panel_grob <- function(panel) {
    elems <- track$panels[[panel]]
    .anno_panel_grob(elems, track$horiz)
  }
  for (k in seq_len(nrow(cells))) {
    if (horiz) {
      hit <- idx[lay$l[idx] <= cells$r[k] & lay$r[idx] >= cells$l[k] &
                   (if (side == "top") lay$t[idx] < cells$t[k] else lay$t[idx] > cells$b[k])]
      if (!length(hit)) next
      j <- hit[which.min(abs(lay$t[hit] - cells$t[k]))]
      g <- gtable::gtable_add_grob(
        g, panel_grob(cells$panel[k]),
        t = lay$t[j], b = lay$b[j], l = cells$l[k], r = cells$r[k],
        name = paste0(tag, cells$row[k], "-", cells$col[k]), clip = "off"
      )
    } else {
      hit <- idx[lay$t[idx] <= cells$b[k] & lay$b[idx] >= cells$t[k] &
                   (if (side == "left") lay$l[idx] < cells$l[k] else lay$l[idx] > cells$r[k])]
      if (!length(hit)) next
      j <- hit[which.min(abs(lay$l[hit] - cells$l[k]))]
      g <- gtable::gtable_add_grob(
        g, panel_grob(cells$panel[k]),
        t = cells$t[k], b = cells$b[k], l = lay$l[j], r = lay$r[j],
        name = paste0(tag, cells$row[k], "-", cells$col[k]), clip = "off"
      )
    }
  }
  g
}

.anno_inject_tracks <- function(g, built) {
  tracks <- attr(built, "ggutils_anno")
  if (is.null(tracks)) {
    tracks <- .anno_resolve(built, built$plot$ggutils_anno_specs %||% list())
  }
  if (!length(tracks)) return(g)
  ## "top" / "left": first listed is outermost; "bottom" / "right": first
  ## listed sits closest to the panel.  Both read naturally in plot order.
  for (side in c("top", "bottom", "left", "right")) {
    idx <- which(vapply(tracks, function(tr) identical(tr$spec$side, side), logical(1)))
    if (!length(idx)) next
    if (side %in% c("bottom", "right")) idx <- rev(idx)
    for (i in idx) g <- .anno_inject_one(g, built, tracks[[i]], side, id = i)
  }
  g
}

#' @exportS3Method ggplot2::ggplot_build
ggplot_build.ggutils_anno_plot <- function(plot) {
  out <- NextMethod()
  specs <- out$plot$ggutils_anno_specs %||% list()
  ## `ggplot_built` is an S7 object without room for extra properties, so the
  ## resolved tracks travel as an attribute.
  attr(out, "ggutils_anno") <- .anno_resolve(out, specs)
  class(out) <- c("ggutils_anno_built", class(out))
  out
}

#' @exportS3Method ggplot2::ggplot_gtable
ggplot_gtable.ggutils_anno_built <- function(data) {
  g <- NextMethod()
  .anno_inject_tracks(g, data)
}
