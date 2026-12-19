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
        if (length(hit)) anchor[k] <- min(lay$l[hit])
      } else {
        hit <- idx[lay$t[idx] <= cells$b[k] & lay$b[idx] >= cells$t[k] &
                     lay$r[idx] > cells$r[k]]
        if (length(hit)) anchor[k] <- max(lay$r[hit])
      }
    }
  }
  anchor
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
