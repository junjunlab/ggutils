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

#' @exportS3Method grid::makeContent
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

#' @exportS3Method grid::makeContent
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
  if (inherits(obj, "patchwork")) {
    if (!requireNamespace("patchwork", quietly = TRUE)) {
      cli::cli_abort("Embedding a patchwork composition requires {.pkg patchwork}.")
    }
    return(patchwork::patchworkGrob(obj))
  }
  if (inherits(obj, "ggplot")) return(ggplot2::ggplotGrob(obj))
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
