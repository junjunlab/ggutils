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

#' @exportS3Method grid::makeContent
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
