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

.anno_grob_bar <- function(r, horiz) {
  rows <- r$rows
  p <- r$params
  n <- nrow(rows)
  if (!n) return(grid::nullGrob())
  vals <- rows$value
  maxv <- p$max
  if (is.null(maxv)) {
    maxv <- suppressWarnings(max(vals, na.rm = TRUE))
    if (!is.finite(maxv) || maxv <= 0) maxv <- 1
  }
  frac <- pmin(pmax(vals / maxv, 0), 1)
  dir <- p$direction %||% "panel"
  side <- r$side %||% if (horiz) "top" else "left"
  a_panel <- switch(side, top = 0, bottom = 1, left = 1, right = 0)
  a_far <- 1 - a_panel
  if (identical(dir, "panel")) {
    lo <- a_panel
    hi <- a_panel + frac * (a_far - a_panel)
  } else if (identical(dir, "far")) {
    lo <- a_far - frac * (a_far - a_panel)
    hi <- a_far
  } else {
    lo <- 0.5 - frac / 2
    hi <- 0.5 + frac / 2
  }
  lo2 <- pmin(lo, hi)
  hi2 <- pmax(lo, hi)
  if (horiz) {
    x <- rows$pos
    y <- (lo2 + hi2) / 2
    width <- 2 * rows$half
    height <- hi2 - lo2
  } else {
    x <- (lo2 + hi2) / 2
    y <- rows$pos
    width <- hi2 - lo2
    height <- 2 * rows$half
  }
  gp <- grid::gpar(
    fill = rows$fill, col = rows$colour, lwd = rows$linewidth * .anno_pt,
    lty = rows$linetype, alpha = rows$alpha
  )
  grid::rectGrob(
    x = x, y = y, width = width, height = height, just = "centre",
    gp = gp, default.units = "npc"
  )
}

.anno_grob_tree <- function(r, horiz) {
  rows <- r$rows
  if (is.null(rows) || !nrow(rows)) return(grid::nullGrob())
  p <- r$params
  side <- r$side %||% if (horiz) "top" else "left"
  a_panel <- switch(side, top = 0, bottom = 1, left = 1, right = 0)
  a_far <- 1 - a_panel
  v0 <- a_panel + rows$v0 * (a_far - a_panel)
  v1 <- a_panel + rows$v1 * (a_far - a_panel)
  if (horiz) {
    x0 <- rows$u0
    x1 <- rows$u1
    y0 <- v0
    y1 <- v1
  } else {
    x0 <- v0
    x1 <- v1
    y0 <- rows$u0
    y1 <- rows$u1
  }
  grid::segmentsGrob(
    x0 = x0, y0 = y0, x1 = x1, y1 = y1, default.units = "npc",
    gp = grid::gpar(
      col = rows$colour, lwd = p$linewidth %||% 0.7,
      lineend = "round"
    )
  )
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

.anno_join_labels <- function(labels, sep) {
  if (is.list(labels)) {
    vapply(labels, function(z) paste(as.character(z), collapse = sep), character(1))
  } else {
    as.character(labels)
  }
}

.anno_grob_text <- function(r, horiz) {
  rows <- r$rows
  p <- r$params
  if (isTRUE(p$wrap)) {
    g <- grid::gTree(
      rows = rows, params = p, horiz = horiz,
      side = r$side %||% if (horiz) "top" else "left"
    )
    class(g) <- c("ggutils_anno_text", class(g))
    return(g)
  }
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
  labels <- .anno_join_labels(rows$label, p$sep %||% " ")
  grid::textGrob(
    label = labels, x = x, y = y,
    rot = p$rot %||% 0, hjust = p$hjust %||% 0.5, vjust = p$vjust %||% 0.5,
    gp = grid::gpar(
      col = rows$colour, fontsize = rows$size * .anno_pt,
      fontfamily = p$family, fontface = p$fontface, alpha = rows$alpha,
      lineheight = p$lineheight %||% 1.2
    )
  )
}

## Greedy word wrap measured with grid's text metrics.  Words longer than the
## available width (e.g. CJK text without spaces) are wrapped per character.
.anno_wrap_text <- function(text, max_width, gp) {
  measure <- function(s) {
    if (!nzchar(s)) return(0)
    grid::convertWidth(
      grid::grobWidth(grid::textGrob(s, gp = gp)), "cm", valueOnly = TRUE
    )
  }
  paragraphs <- strsplit(text, "\n", fixed = TRUE)[[1]]
  if (!length(paragraphs)) paragraphs <- ""
  out <- character()
  for (para in paragraphs) {
    if (!nzchar(trimws(para))) {
      out <- c(out, "")
      next
    }
    words <- strsplit(trimws(para), "[[:space:]]+")[[1]]
    if (!length(words)) {
      out <- c(out, "")
      next
    }
    space_w <- measure(" ")
    cur <- ""
    cur_w <- 0
    push <- function() {
      if (nzchar(cur)) out <<- c(out, cur)
      cur <<- ""
      cur_w <<- 0
    }
    add_word <- function(word, word_w) {
      if (!nzchar(cur)) {
        cur <<- word
        cur_w <<- word_w
      } else if (cur_w + space_w + word_w <= max_width) {
        cur <<- paste0(cur, " ", word)
        cur_w <<- cur_w + space_w + word_w
      } else {
        push()
        cur <<- word
        cur_w <<- word_w
      }
    }
    for (w in words) {
      ww <- measure(w)
      if (ww <= max_width) {
        add_word(w, ww)
      } else {
        chars <- strsplit(w, "", fixed = TRUE)[[1]]
        for (ch in chars) {
          cw <- measure(ch)
          if (!nzchar(cur)) {
            cur <- ch
            cur_w <- cw
          } else if (cur_w + cw <= max_width) {
            cur <- paste0(cur, ch)
            cur_w <- cur_w + cw
          } else {
            push()
            cur <- ch
            cur_w <- cw
          }
        }
      }
    }
    push()
  }
  if (!length(out)) "" else out
}

makeContent.ggutils_anno_text <- function(x) {
  p <- x$params
  rows <- x$rows
  n <- nrow(rows)
  off <- p$offset %||% 0.5
  side <- x$side %||% if (x$horiz) "top" else "left"
  across <- switch(
    side,
    top = off, bottom = 1 - off, left = 1 - off, right = off
  )
  xpos <- if (x$horiz) rows$pos else rep(across, n)
  ypos <- if (x$horiz) rep(across, n) else rows$pos
  w_cm <- grid::convertWidth(grid::unit(1, "npc"), "cm", valueOnly = TRUE)
  pad <- p$padding %||% 0.1
  max_width <- if (!is.null(p$wrap_width)) p$wrap_width else w_cm - 2 * pad
  if (!is.finite(max_width) || max_width <= 0) max_width <- w_cm
  labels <- .anno_join_labels(rows$label, p$sep %||% " ")
  grobs <- lapply(seq_len(n), function(i) {
    alpha <- rows$alpha[i]
    if (is.null(alpha) || is.na(alpha)) alpha <- 1
    gpi <- grid::gpar(
      col = rows$colour[i], fontsize = rows$size[i] * .anno_pt,
      fontfamily = p$family, fontface = p$fontface, alpha = alpha,
      lineheight = p$lineheight %||% 1.2
    )
    lines <- .anno_wrap_text(labels[i], max_width, gpi)
    grid::textGrob(
      label = paste(lines, collapse = "\n"), x = xpos[i], y = ypos[i],
      rot = p$rot %||% 0, hjust = p$hjust %||% 0.5,
      vjust = p$vjust %||% 0.5, gp = gpi, default.units = "npc"
    )
  })
  grid::setChildren(x, do.call(grid::gList, grobs))
}

## Required track thickness (cm) for `anno_text()` on a left / right track.
## Multi-label or wrapped text blocks are widened to fit: with `wrap = FALSE`
## the single-line block must fit as-is (accounting for its anchor position
## and hjust); with `wrap = TRUE` and an explicit `wrap_width` the track is at
## least that wide.  Plain single-label text keeps its previous fixed track
## thickness.  Horizontal tracks are not widened: their thickness is vertical
## and text width runs along the panel axis.
.anno_text_required_width <- function(track, side) {
  if (!side %in% c("left", "right")) return(0)
  measure <- function(s, gp) {
    if (!nzchar(s)) return(0)
    tryCatch(
      grid::convertWidth(
        grid::grobWidth(grid::textGrob(s, gp = gp)), "cm", valueOnly = TRUE
      ),
      error = function(e) 0
    )
  }
  req <- 0
  for (panel in track$panels) {
    if (is.null(panel)) next
    for (r in panel) {
      if (is.null(r) || !identical(r$type, "text")) next
      p <- r$params
      multi <- is.list(p$label)
      if (!multi && !isTRUE(p$wrap)) next
      pad <- p$padding %||% 0.1
      if (isTRUE(p$wrap)) {
        if (!is.null(p$wrap_width)) req <- max(req, p$wrap_width + 2 * pad)
        next
      }
      labels <- .anno_join_labels(r$rows$label, p$sep %||% " ")
      lines <- unlist(strsplit(labels, "\n", fixed = TRUE), use.names = FALSE)
      if (!length(lines)) next
      rows <- r$rows
      alpha <- rows$alpha[1L]
      if (is.null(alpha) || is.na(alpha)) alpha <- 1
      gp <- grid::gpar(
        col = rows$colour[1L], fontsize = rows$size[1L] * .anno_pt,
        fontfamily = p$family, fontface = p$fontface, alpha = alpha,
        lineheight = p$lineheight %||% 1.2
      )
      widths <- vapply(lines, function(s) measure(s, gp), numeric(1))
      maxw <- max(widths)
      if (!is.finite(maxw) || maxw <= 0) next
      off <- p$offset %||% 0.5
      a <- if (identical(side, "right")) off else 1 - off
      hj <- p$hjust %||% 0.5
      need1 <- if (a > 0) hj * maxw / a else 0
      need2 <- if (a < 1) (1 - hj) * maxw / (1 - a) else 0
      req <- max(req, need1, need2) + 2 * pad
    }
  }
  req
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
    if (!requireNamespace("gridGraphics", quietly = TRUE)) {
      cli::cli_abort(
        "Embedding a base {.cls recordedplot} needs the {.pkg gridGraphics} package."
      )
    }
    ## Redraw the base plot as a real vector grob.  gridGraphics replays the
    ## display list at the size of the current viewport, so the result stays
    ## inside the track cell and remains fully editable/vector.
    return(gridGraphics::echoGrob(obj))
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
.anno_zoom_axes_data <- function(zp) {
  if (!inherits(zp, "ggplot")) return(NULL)
  zb <- tryCatch(ggplot2::ggplot_build(zp), error = function(e) NULL)
  if (is.null(zb)) return(NULL)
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
  g <- if (inherits(obj, "ggplot")) {
    ggplot2::ggplotGrob(obj)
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

.anno_panel_grob <- function(elems, horiz) {
  grobs <- list()
  for (r in elems) {
    if (is.null(r) || is.null(r$rows) || !nrow(r$rows)) next
    g <- switch(
      r$type,
      rect = .anno_grob_rect(r, horiz),
      bar = .anno_grob_bar(r, horiz),
      tree = .anno_grob_tree(r, horiz),
      point = .anno_grob_point(r, horiz),
      text = .anno_grob_text(r, horiz),
      segment = .anno_grob_segment(r, horiz),
      triangle = .anno_grob_triangle(r, horiz),
      plot = .anno_grob_plot(r, horiz),
      zoom = .anno_grob_zoom(r, horiz),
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
## Effective padding (cm) needed by zoom elements with outside axes in one
## track: x = space below the box (bottom/top tracks), y = space left of the
## box (right/left tracks).
.anno_track_axes_pad <- function(track) {
  out <- c(x = 0, y = 0)
  if (is.null(track$panels)) return(out)
  for (elems in track$panels) {
    if (is.null(elems)) next
    for (r in elems) {
      if (is.null(r) || !identical(r$type, "zoom")) next
      if (!isTRUE(r$params$align_panel) || !isTRUE(r$params$axes)) next
      if (is.null(r$axes_data) || is.null(r$axes_style)) next
      pad <- .anno_zoom_axes_pad(r$axes_data, r$axes_style, r$params)
      out <- pmax(out, pad)
    }
  }
  out
}

.anno_inject_one <- function(g, built, track, side, id = 1L, pad_below = 0) {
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
  if (side %in% c("left", "right")) {
    req_w <- .anno_text_required_width(track, side)
    if (req_w > height) height <- req_w
  }
  gap <- track$spec$gap
  ## Zoom insets with outside axes need a little extra clearance: x labels
  ## below / above the box on top / bottom tracks, y labels left of the box
  ## on right tracks (left tracks get a dedicated padding column instead).
  axpad <- .anno_track_axes_pad(track)
  gap_x <- gap + 0
  gap_y <- gap + 0
  if (identical(side, "top") && axpad[["x"]] > 0) {
    gap_y <- max(gap, axpad[["x"]])
  }
  if (axpad[["y"]] > 0) gap_x <- max(gap, axpad[["y"]])
  ## Vertical tracks (left / right) draw the inset's x tick labels below the
  ## box: insert a padding row under every panel row so those labels sit
  ## between the panel and whatever follows (facet strips, bottom track, or
  ## the main x axis row) instead of being overdrawn by it.
  if (side %in% c("left", "right") && axpad[["x"]] > 0) {
    ## Only upper facet rows need a pad row: the bottom-most row already has
    ## the main x-axis row beneath it.  Adding one everywhere would detach
    ## the main plot's x tick labels from the bottom of its panel.
    bs <- sort(unique(cells$b), decreasing = TRUE)
    if (length(bs) > 1L) {
      for (bb in bs[-1L]) {
        g <- gtable::gtable_add_rows(g, grid::unit(axpad[["x"]], "cm"),
                                     pos = bb)
      }
      cells <- .anno_cells(g, built)
      if (!is.null(sel)) cells <- cells[sel[cells$panel], , drop = FALSE]
      if (!nrow(cells)) return(g)
    }
  }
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
        g <- gtable::gtable_add_rows(g, grid::unit(gap_y, "cm"), pos = pos)
        g <- gtable::gtable_add_rows(g, grid::unit(height, "cm"), pos = pos)
      } else {
        g <- gtable::gtable_add_rows(g, grid::unit(height, "cm"), pos = pos)
        gap_b <- if (identical(side, "bottom")) max(gap, pad_below) else gap
        g <- gtable::gtable_add_rows(g, grid::unit(gap_b, "cm"), pos = pos)
        if (identical(side, "bottom") && axpad[["x"]] > 0) {
          ## Extra row below a bottom track holds the inset's x tick labels
          ## (between the track and the main plot's own x axis row).
          g <- gtable::gtable_add_rows(g, grid::unit(axpad[["x"]], "cm"),
                                       pos = at)
        }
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
        if (identical(side, "left") && axpad[["y"]] > 0) {
          ## Extra column between the main y-axis labels and the zoom track
          ## holds the inset's own y tick labels.
          g <- gtable::gtable_add_cols(g, grid::unit(axpad[["y"]], "cm"),
                                       pos = pos)
          at <- at + 1L
        }
      } else {
        g <- gtable::gtable_add_cols(g, grid::unit(height, "cm"), pos = pos)
        g <- gtable::gtable_add_cols(g, grid::unit(gap_x, "cm"), pos = pos)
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

## Coordinates of one point inside a cell range, expressed in the npc system
## of the bounding viewport spanning the panel cell (pl..pr, pt..pb) and the
## zoom track cell.  The panel cell is the flexible (null-unit) part of the
## bounds; every other column / row in the bounds has a fixed size, so the
## panel size is `1 npc - fixed part`.
.anno_zoom_point_units <- function(g, cell, pt, pb, pl, pr, u, v, cc, rr) {
  safe_sum <- function(dims, idx) {
    if (!length(idx)) return(grid::unit(0, "cm"))
    .anno_unit_sum(dims[idx])
  }
  panel_cols <- pl:pr
  panel_rows <- pt:pb
  fixed_w <- safe_sum(g$widths, setdiff(cc, panel_cols))
  Wp <- grid::unit(1, "npc") - fixed_w
  fixed_h <- safe_sum(g$heights, setdiff(rr, panel_rows))
  Hp <- grid::unit(1, "npc") - fixed_h
  ## x from the left edge of the bounding viewport
  cl <- cell$l
  cr <- cell$r
  if (cl >= pl && cr <= pr) {
    before <- safe_sum(g$widths, cc[cc < pl])
    x <- before + u * Wp
  } else {
    before_cols <- cc[cc < cl]
    fixed_before <- safe_sum(g$widths, setdiff(before_cols, panel_cols))
    panel_before <- pr < cl
    cell_w <- safe_sum(g$widths, cl:cr)
    x <- fixed_before +
      (if (panel_before) Wp else grid::unit(0, "cm")) + u * cell_w
  }
  ## y from the bottom edge of the bounding viewport (rows run top to bottom)
  zt <- cell$t
  zb <- cell$b
  if (zt >= pt && zb <= pb) {
    below <- safe_sum(g$heights, rr[rr > pb])
    y <- below + v * Hp
  } else {
    below_rows <- rr[rr > zb]
    fixed_below <- safe_sum(g$heights, setdiff(below_rows, panel_rows))
    panel_below <- pt > zb
    cell_h <- safe_sum(g$heights, zt:zb)
    y <- fixed_below +
      (if (panel_below) Hp else grid::unit(0, "cm")) + v * cell_h
  }
  list(x = x, y = y)
}

## Draw connector lines from the source rectangle corners to the zoom inset
## corners for every zoom element with `connect = TRUE`.
.anno_inject_zoom_connectors <- function(g, built) {
  tracks <- attr(built, "ggutils_anno")
  if (is.null(tracks) || !length(tracks)) return(g)
  cells <- .anno_cells(g, built)
  if (is.null(cells) || !nrow(cells)) return(g)
  counter <- 0L
  for (ti in seq_along(tracks)) {
    tr <- tracks[[ti]]
    side <- tr$spec$side
    if (is.null(tr$panels)) next
    for (pid in seq_along(tr$panels)) {
      elems <- tr$panels[[pid]]
      if (is.null(elems)) next
      cellP <- cells[cells$panel == pid, , drop = FALSE]
      if (!nrow(cellP)) next
      cellP <- cellP[1L, , drop = FALSE]
      tag <- paste0("ggutils.anno-", side, "-", ti, "-",
                    cellP$row, "-", cellP$col)
      zi <- which(g$layout$name == tag)
      if (!length(zi)) next
      layZ <- g$layout[zi[1L], , drop = FALSE]
      cellZ <- list(t = layZ$t, b = layZ$b, l = layZ$l, r = layZ$r)
      cc <- min(cellP$l, cellZ$l):max(cellP$r, cellZ$r)
      rr <- min(cellP$t, cellZ$t):max(cellP$b, cellZ$b)
      for (r in elems) {
        if (is.null(r) || !identical(r$type, "zoom") ||
            is.null(r$rows) || !nrow(r$rows) || !isTRUE(r$params$connect)) next
        p <- r$params
        row <- r$rows[1L, , drop = FALSE]
        u0 <- row$u0; u1 <- row$u1; v0 <- row$v0; v1 <- row$v1
        xc <- p$x %||% 0.5
        yc <- p$y %||% 0.5
        bw <- p$width %||% 1
        bh <- p$height %||% 1
        bl <- xc - bw / 2; br <- xc + bw / 2
        bb <- yc - bh / 2; bt <- yc + bh / 2
        ## The connectors stay inside the main panel: each line runs from a
        ## source rectangle corner to the panel border on the track side, at
        ## the position aligned with the matching edge of the zoom box (so for
        ## a full-cell inset the lines end at the panel corners on that side).
        ends <- switch(
          side,
          right = list(src = list(c(u1, v1), c(u1, v0)),
                       dst = list(c(1, bt), c(1, bb))),
          left = list(src = list(c(u0, v1), c(u0, v0)),
                      dst = list(c(0, bt), c(0, bb))),
          top = list(src = list(c(u0, v1), c(u1, v1)),
                     dst = list(c(bl, 1), c(br, 1))),
          bottom = list(src = list(c(u0, v0), c(u1, v0)),
                        dst = list(c(bl, 0), c(br, 0)))
        )
        src_pts <- lapply(ends$src, function(e) {
          .anno_zoom_point_units(g, list(t = cellP$t, b = cellP$b,
                                         l = cellP$l, r = cellP$r),
                                 cellP$t, cellP$b, cellP$l, cellP$r,
                                 e[1], e[2], cc, rr)
        })
        dst_pts <- lapply(ends$dst, function(e) {
          .anno_zoom_point_units(g, list(t = cellP$t, b = cellP$b,
                                         l = cellP$l, r = cellP$r),
                                 cellP$t, cellP$b, cellP$l, cellP$r,
                                 e[1], e[2], cc, rr)
        })
        segs <- list(
          list(x0 = src_pts[[1L]]$x, y0 = src_pts[[1L]]$y,
               x1 = dst_pts[[1L]]$x, y1 = dst_pts[[1L]]$y),
          list(x0 = src_pts[[2L]]$x, y0 = src_pts[[2L]]$y,
               x1 = dst_pts[[2L]]$x, y1 = dst_pts[[2L]]$y)
        )
        ## Clip rectangle = the main panel cell in the same bounding units, so
        ## the dashed connectors never leave the main panel.
        clip_pts <- list(
          x0 = .anno_zoom_point_units(
            g, list(t = cellP$t, b = cellP$b, l = cellP$l, r = cellP$r),
            cellP$t, cellP$b, cellP$l, cellP$r, 0, 0, cc, rr)$x,
          x1 = .anno_zoom_point_units(
            g, list(t = cellP$t, b = cellP$b, l = cellP$l, r = cellP$r),
            cellP$t, cellP$b, cellP$l, cellP$r, 1, 0, cc, rr)$x,
          y0 = .anno_zoom_point_units(
            g, list(t = cellP$t, b = cellP$b, l = cellP$l, r = cellP$r),
            cellP$t, cellP$b, cellP$l, cellP$r, 0, 0, cc, rr)$y,
          y1 = .anno_zoom_point_units(
            g, list(t = cellP$t, b = cellP$b, l = cellP$l, r = cellP$r),
            cellP$t, cellP$b, cellP$l, cellP$r, 0, 1, cc, rr)$y
        )
        conn <- grid::gTree(
          segments = segs, clip = clip_pts,
          gp = grid::gpar(
            col = p$connect_colour %||% "grey50",
            lwd = (p$connect_linewidth %||% 0.6) * .anno_pt,
            lty = p$connect_linetype %||% 2,
            lineend = "butt"
          )
        )
        class(conn) <- c("ggutils_anno_zoom_conn", class(conn))
        counter <- counter + 1L
        g <- gtable::gtable_add_grob(
          g, conn, t = min(rr), b = max(rr), l = min(cc), r = max(cc),
          name = paste0("ggutils.anno-zoom-connect-", counter),
          clip = "off"
        )
      }
    }
  }
  g
}

## Resolve connector coordinates in the bounding viewport and clip each line
## to the main panel rectangle (Liang-Barsky), returning plain segments.
makeContent.ggutils_anno_zoom_conn <- function(x) {
  cx <- function(u) grid::convertX(u, "npc", valueOnly = TRUE)
  cy <- function(u) grid::convertY(u, "npc", valueOnly = TRUE)
  xmin <- min(cx(x$clip$x0), cx(x$clip$x1))
  xmax <- max(cx(x$clip$x0), cx(x$clip$x1))
  ymin <- min(cy(x$clip$y0), cy(x$clip$y1))
  ymax <- max(cy(x$clip$y0), cy(x$clip$y1))
  clip_seg <- function(x0, y0, x1, y1) {
    dx <- x1 - x0
    dy <- y1 - y0
    p <- c(-dx, dx, -dy, dy)
    q <- c(x0 - xmin, xmax - x0, y0 - ymin, ymax - y0)
    u1 <- 0
    u2 <- 1
    for (i in 1:4) {
      if (p[i] == 0) {
        if (q[i] < 0) return(NULL)
      } else {
        t <- q[i] / p[i]
        if (p[i] < 0) {
          if (t > u2) return(NULL)
          if (t > u1) u1 <- t
        } else {
          if (t < u1) return(NULL)
          if (t < u2) u2 <- t
        }
      }
    }
    if (u2 <= u1) return(NULL)
    list(x0 = x0 + u1 * dx, y0 = y0 + u1 * dy,
         x1 = x0 + u2 * dx, y1 = y0 + u2 * dy)
  }
  grobs <- list()
  for (sg in x$segments) {
    cl <- clip_seg(cx(sg$x0), cy(sg$y0), cx(sg$x1), cy(sg$y1))
    if (is.null(cl)) next
    grobs[[length(grobs) + 1L]] <- grid::segmentsGrob(
      x0 = cl$x0, y0 = cl$y0, x1 = cl$x1, y1 = cl$y1, gp = x$gp
    )
  }
  grid::setChildren(x, do.call(grid::gList, grobs))
}

## Draw the highlight rectangle of every resolved zoom element on its source
## panel.  Done after track injection so panel cell indices are final; the
## rectangle sits inside the panel cell, underneath no track grob.
.anno_inject_zoom_rects <- function(g, built) {
  tracks <- attr(built, "ggutils_anno")
  if (is.null(tracks) || !length(tracks)) return(g)
  cells <- .anno_cells(g, built)
  if (is.null(cells) || !nrow(cells)) return(g)
  counter <- 0L
  for (tr in tracks) {
    if (is.null(tr$panels)) next
    for (pid in seq_along(tr$panels)) {
      elems <- tr$panels[[pid]]
      if (is.null(elems)) next
      cell <- cells[cells$panel == pid, , drop = FALSE]
      if (!nrow(cell)) next
      cell <- cell[1L, , drop = FALSE]
      for (r in elems) {
        if (is.null(r) || !identical(r$type, "zoom") ||
            is.null(r$rows) || !nrow(r$rows) || !isTRUE(r$params$rect)) next
        counter <- counter + 1L
        row <- r$rows[1L, , drop = FALSE]
        p <- r$params
        rg <- grid::rectGrob(
          x = (row$u0 + row$u1) / 2,
          y = (row$v0 + row$v1) / 2,
          width = abs(row$u1 - row$u0),
          height = abs(row$v1 - row$v0),
          gp = grid::gpar(
            fill = p$rect_fill %||% NA,
            col = p$rect_colour %||% "grey50",
            lwd = (p$rect_linewidth %||% 0.6) * .anno_pt,
            lty = p$rect_linetype %||% 2,
            alpha = if (is.null(p$rect_alpha) || is.na(p$rect_alpha)) 1 else p$rect_alpha
          )
        )
        g <- gtable::gtable_add_grob(
          g, rg, t = cell$t, b = cell$b, l = cell$l, r = cell$r,
          name = paste0("ggutils.anno-zoom-rect-", counter), clip = "on"
        )
      }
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
    pad_below <- 0
    if (identical(side, "bottom")) {
      for (tr in tracks) {
        if (!(tr$spec$side %in% c("left", "right"))) next
        ax <- .anno_track_axes_pad(tr)
        pad_below <- max(pad_below, ax[["x"]])
      }
    }
    for (i in idx) {
      g <- .anno_inject_one(g, built, tracks[[i]], side, id = i,
                            pad_below = pad_below)
    }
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
  g <- .anno_inject_tracks(g, data)
  g <- .anno_inject_zoom_rects(g, data)
  .anno_inject_zoom_connectors(g, data)
}
