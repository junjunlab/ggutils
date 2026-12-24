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
