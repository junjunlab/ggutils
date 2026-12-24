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
#' @exportS3Method grid::makeContent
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
