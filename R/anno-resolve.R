## ---------------------------------------------------------------------------
## Annotation tracks: resolving elements against the built plot
## ---------------------------------------------------------------------------
## Everything that needs the trained scales or the panel ranges happens here,
## once `ggplot_build()` has run.  For every track, every panel and every
## element the resolver produces a small data frame of *drawable* rows:
##
##   pos, half   centre and half width along the focal axis, in panel npc
##   <aes>       final values (fill, colour, shape, size, label, ...)
##
## Positions come from the panel's own view scale (`panel_params$x` / `$y`):
## discrete breaks map to `(index - cr[1]) / diff(cr)`, continuous keys to
## `(value - cr[1]) / diff(cr)`.  This keeps annotations aligned on free
## facets, re-ordered cluster axes and flipped coordinates.

.anno_pt <- 72.27 / 25.4
.anno_stroke <- 96 / 25.4

## Default discrete palette.
.anno_pal <- function(n) {
  pal <- c("#D51F26", "#272E6A", "#208A42", "#89288F", "#F47D2B",
           "#FEE500", "#8A9FD1", "#C06CAB", "#E6C2DC", "#90D5E4",
           "#89C75F", "#F37B7D", "#9983BD", "#D24B27", "#3BBCA8",
           "#6E4B9E", "#0C727C", "#7E1416", "#D8A767", "#3D3D3D")
  if (n <= 0L) return(character(0))
  rep(pal, length.out = n)
}

## Viridis-like ramp used when a continuous column is mapped without a
## matching plot scale.
.anno_map_continuous <- function(vals) {
  ramp <- grDevices::colorRampPalette(c(
    "#440154", "#414487", "#2A788E", "#22A884", "#7AD151", "#FDE725"
  ))(256)
  rng <- range(vals, na.rm = TRUE)
  if (!all(is.finite(rng)) || diff(rng) == 0) {
    return(rep(ramp[128], length(vals)))
  }
  idx <- 1L + floor((vals - rng[1]) / diff(rng) * 255)
  idx[is.na(vals)] <- NA_integer_
  ramp[pmin(pmax(idx, 1L), 256L)]
}

## Shape codes for a local discrete shape mapping.  The first six are the
## ggplot2 defaults; further fillable / open shapes follow so that more than
## six groups still get a visible symbol (scales::shape_pal() returns NA
## beyond six).
.anno_shape_pal <- function(n) {
  shapes <- c(16, 17, 15, 3, 7, 8, 19, 21, 22, 23, 24, 25, 1, 2, 4, 5, 6,
              9, 10, 11, 12, 13, 14, 18, 0)
  if (n <= 0L) return(numeric(0))
  rep(shapes, length.out = n)
}

## Levels used by a local discrete mapping: factor levels when available,
## sorted unique values otherwise (matches ggplot2's discrete scale order).
.anno_levels <- function(vals) {
  if (is.factor(vals)) levels(vals) else sort(unique(as.character(vals)))
}

## Merge plot-level and layer-level mappings so annotations can inherit the
## positional key from either style.
.anno_plot_mapping <- function(plot) {
  mapping <- plot$mapping %||% ggplot2::aes()
  aes_all <- c("x", "y", "fill", "colour", "shape", "size", "linewidth",
               "alpha", "linetype", "label", "group", "weight")
  for (ly in plot$layers %||% list()) {
    ly_map <- ly$mapping %||% ggplot2::aes()
    for (a in aes_all) {
      if (is.null(mapping[[a]]) && !is.null(ly_map[[a]])) {
        mapping[[a]] <- ly_map[[a]]
      }
    }
  }
  mapping
}

## The plot data, falling back to the first layer that carries a data frame.
.anno_plot_data <- function(plot) {
  if (is.data.frame(plot$data)) return(plot$data)
  for (ly in plot$layers %||% list()) {
    if (is.data.frame(ly$data)) return(ly$data)
  }
  NULL
}

## Column name behind a mapping quosure, when it is a plain column reference
## (`col`, `.data$col`).
.anno_quo_col <- function(q, data) {
  if (is.null(q)) return(NULL)
  expr <- tryCatch(rlang::quo_get_expr(q), error = function(e) NULL)
  if (is.null(expr)) return(NULL)
  nm <- if (rlang::is_symbol(expr)) {
    rlang::as_name(expr)
  } else {
    sub("^\\.data\\$", "", rlang::as_label(expr))
  }
  if (!nm %in% names(data)) return(NULL)
  nm
}

.anno_recycle <- function(val, n, what) {
  if (length(val) == n) return(val)
  if (length(val) == 1L) return(rep(val, n))
  cli::cli_abort(
    "{.val {what}} has length {length(val)} but {n} position{?s} {?is/are} needed."
  )
}

## Does any layer (or the plot mapping) map `aes` to this very column?
.anno_plot_uses <- function(plot, aes, col) {
  if (is.null(col)) return(FALSE)
  maps <- c(list(plot$mapping), lapply(plot$layers %||% list(), function(ly) ly$mapping))
  data <- .anno_plot_data(plot)
  for (m in maps) {
    if (is.null(m)) next
    v <- .ggcl_aes_var(m, aes, data)
    if (!is.null(v) && identical(v, col)) return(TRUE)
  }
  FALSE
}

.anno_scale_compatible <- function(sc, vals) {
  disc <- isTRUE(tryCatch(sc$is_discrete(), error = function(e) FALSE))
  if (is.numeric(vals)) !disc else disc
}

.anno_local_map <- function(aes, vals) {
  if (aes == "label") return(as.character(vals))
  if (aes %in% c("size", "alpha", "linewidth", "linetype", "shape")) {
    if (is.numeric(vals)) return(vals)
    lv <- .anno_levels(vals)
    idx <- match(as.character(vals), lv)
    if (aes == "shape") {
      pal <- .anno_shape_pal(length(lv))
      return(pal[idx])
    }
    return(idx)
  }
  ## colour / fill
  if (is.numeric(vals)) return(.anno_map_continuous(vals))
  lv <- .anno_levels(vals)
  pal <- .anno_pal(length(lv))
  pal[match(as.character(vals), lv)]
}

## Map one aesthetic column.  `inherit = "auto"` reuses the plot's trained
## scale only when the plot maps the same column to the same aesthetic;
## otherwise the default palette is used.
.anno_map_aes <- function(aes, vals, col, plot, built, inherit) {
  if (identical(inherit, FALSE)) return(.anno_local_map(aes, vals))
  sc <- tryCatch(built$plot$scales$get_scales(aes), error = function(e) NULL)
  can_share <- !is.null(sc) && .anno_scale_compatible(sc, vals) &&
    (isTRUE(inherit) || (!is.null(col) && .anno_plot_uses(plot, aes, col)))
  if (can_share) {
    mapped <- tryCatch(sc$map(vals), error = function(e) NULL)
    if (!is.null(mapped) && length(mapped) == length(vals)) {
      miss <- is.na(mapped) & !is.na(vals)
      if (!any(miss)) {
        return(mapped)
      }
      cli::cli_warn(
        "The plot's {.field {aes}} scale has no value for {sum(miss)} annotation value{?s}; using the default palette instead."
      )
    }
  }
  .anno_local_map(aes, vals)
}

## Resolve an embedded plot element.  No positional key is needed: the plot
## fills its track cell.  A function may generate one object per panel; a list
## of objects is recycled across panels.
.anno_resolve_plot <- function(elem, panel) {
  params <- elem$params
  obj <- params$plot
  if (is.function(obj)) {
    obj <- tryCatch(
      obj(panel = panel),
      error = function(e) {
        msg <- conditionMessage(e)
        if (grepl("unused argument", msg, fixed = TRUE)) return(obj())
        cli::cli_abort("Failed to build the embedded plot: {msg}")
      }
    )
  } else if (is.list(obj) && !grid::is.grob(obj) &&
             !inherits(obj, "ggplot") && !inherits(obj, "patchwork") &&
             !inherits(obj, "recordedplot") && !inherits(obj, "gtable")) {
    if (!length(obj)) cli::cli_abort("{.arg plot} list is empty.")
    obj <- obj[[((panel - 1L) %% length(obj)) + 1L]]
  }
  rows <- data.frame(pos = 0.5, half = 0.5)
  rows$plot <- list(obj)
  list(type = "plot", params = params, rows = rows)
}

## Resolve one element against one panel.
.anno_resolve_elem <- function(elem, plot, data_plot, mapping_plot, built,
                               view, horiz, key_aes, panel = NULL) {
  m <- elem$mapping
  params <- elem$params
  d <- elem$data %||% data_plot
  if (!is.data.frame(d)) {
    cli::cli_abort(
      "The plot has no data frame; supply {.arg data} to the annotation element."
    )
  }
  if (identical(elem$type, "triangle")) {
    return(.anno_resolve_triangle(elem, plot, data_plot, view, key_aes))
  }
  if (identical(elem$type, "plot")) {
    return(.anno_resolve_plot(elem, panel))
  }

  ## ---- 1. focal key -------------------------------------------------------
  key <- NULL
  key_col <- NULL
  if (!is.null(m) && !is.null(m[[key_aes]])) {
    q <- m[[key_aes]]
    key <- rlang::eval_tidy(q, data = d)
    key_col <- .anno_quo_col(q, d)
  } else if (!is.null(params[[key_aes]])) {
    key <- params[[key_aes]]
  } else {
    key_col <- .ggcl_aes_var(mapping_plot, key_aes, d)
    if (is.null(key_col) || !key_col %in% names(d)) {
      cli::cli_abort(c(
        "Cannot find the {.field {key_aes}} position for the annotation.",
        i = "Map {.code {key_aes}} on the plot, pass {.code {key_aes} = } to the element, or use {.code aes({key_aes} = ...)}."
      ))
    }
    key <- d[[key_col]]
  }
  if (is.null(key) || !length(key)) {
    cli::cli_abort("The annotation has no positions to draw.")
  }
  n <- length(key)

  ## ---- 2. mapped aesthetics ----------------------------------------------
  mapped <- list()
  mapped_cols <- list()
  grp_val <- NULL
  if (!is.null(m)) {
    for (a in setdiff(names(m), key_aes)) {
      q <- m[[a]]
      val <- tryCatch(
        rlang::eval_tidy(q, data = d),
        error = function(e) {
          cli::cli_abort("Failed to evaluate {.code aes({a} = ...)}: {conditionMessage(e)}")
        }
      )
      val <- .anno_recycle(val, n, a)
      if (identical(a, "group")) {
        grp_val <- val
      } else {
        mapped[[a]] <- val
        mapped_cols[[a]] <- .anno_quo_col(q, d)
      }
    }
  }

  ## ---- 3. constants override mappings ------------------------------------
  style_aes <- c("fill", "colour", "shape", "size", "label", "alpha",
                 "linewidth", "linetype")
  cols <- list()
  const_aes <- character(0)
  for (a in style_aes) {
    cv <- params[[a]]
    if (!is.null(cv)) {
      cols[[a]] <- .anno_recycle(cv, n, a)
      const_aes <- c(const_aes, a)
    } else if (!is.null(mapped[[a]])) {
      cols[[a]] <- mapped[[a]]
    }
  }

  ## ---- 4. grouping --------------------------------------------------------
  if (is.null(grp_val) && isTRUE(elem$group)) {
    for (a in c("colour", "fill", "group")) {
      gcol <- .ggcl_aes_var(mapping_plot, a, d)
      if (!is.null(gcol) && gcol %in% names(d)) {
        grp_val <- d[[gcol]]
        break
      }
    }
    if (is.null(grp_val)) {
      cli::cli_warn(
        "{.code group = TRUE} needs a mapped colour / fill / group column on the plot; nothing was aggregated."
      )
    }
  } else if (is.null(grp_val) && is.character(elem$group) &&
             length(elem$group) == n && n > 1L) {
    ## explicit per-position grouping, e.g. group = c("g1", "g1", "g2", "g2")
    grp_val <- elem$group
  } else if (is.null(grp_val) && is.factor(elem$group) &&
             length(elem$group) == n && n > 1L) {
    grp_val <- as.character(elem$group)
  } else if (is.null(grp_val) && is.character(elem$group) && length(elem$group) == 1L) {
    if (!elem$group %in% names(d)) {
      cli::cli_abort("The {.arg group} column {.val {elem$group}} was not found in the data.")
    }
    grp_val <- d[[elem$group]]
  }
  if (!is.null(grp_val)) grp_val <- .anno_recycle(grp_val, n, "group")

  ## ---- 5. one row per key ------------------------------------------------
  rows <- data.frame(.key = as.character(key), stringsAsFactors = FALSE)
  for (a in names(cols)) rows[[a]] <- cols[[a]]
  if (!is.null(grp_val)) rows$.group <- as.character(grp_val)

  dup <- duplicated(rows$.key)
  if (any(dup)) {
    uniq <- unique(rows)
    if (anyDuplicated(uniq$.key)) {
      cli::cli_warn(
        "Some annotation keys map to more than one value; only the first row per key is used. Supply annotation-level {.arg data} to avoid this."
      )
    }
    rows <- rows[!dup, , drop = FALSE]
  }

  ## ---- 6. align keys to this panel's positions ---------------------------
  cr <- view$continuous_range
  if (is.null(cr) || length(cr) != 2L || !all(is.finite(cr)) || diff(cr) == 0) {
    return(list(type = elem$type, params = params, rows = NULL))
  }
  disc <- isTRUE(tryCatch(view$is_discrete(), error = function(e) FALSE))
  if (disc) {
    brks <- as.character(view$get_breaks())
    idx <- match(rows$.key, brks)
    miss <- is.na(idx)
    if (any(miss)) {
      ## A free cluster facet re-keys categories as "<panel>__ggcl__<cat>".
      idx[miss] <- match(.ggcl_strip_key(rows$.key[miss]), .ggcl_strip_key(brks))
    }
    keep <- !is.na(idx)
    pos <- (idx - cr[1]) / diff(cr)
  } else {
    num <- suppressWarnings(as.numeric(rows$.key))
    if (anyNA(num)) {
      cli::cli_abort("The focal axis is continuous but the annotation key is not numeric.")
    }
    pos <- (num - cr[1]) / diff(cr)
    keep <- pos >= 0 & pos <= 1
  }
  if (!any(keep)) {
    return(list(type = elem$type, params = params, rows = NULL))
  }
  rows <- rows[keep, , drop = FALSE]
  pos <- pos[keep]

  ## ---- 7. group aggregation / widths -------------------------------------
  width <- params$width %||% 0
  aggregate <- !is.null(rows$.group) && elem$type %in% c("rect", "segment", "text")
  if (aggregate) {
    g <- rows$.group
    ug <- unique(g)
    agg <- rows[match(ug, g), , drop = FALSE]
    pmin <- tapply(pos, g, min)[ug]
    pmax <- tapply(pos, g, max)[ug]
    if (disc) {
      cnt <- as.integer(table(g)[ug])
      slots <- round((pmax - pmin) * diff(cr)) + 1
      bad <- cnt < slots
      if (any(bad)) {
        cli::cli_warn(
          "Group{?s} {.val {ug[bad]}} {?is/are} not contiguous on the axis; the annotation spans the whole range."
        )
      }
    }
    half <- (pmax - pmin) / 2 + width / 2 / diff(cr)
    if (identical(elem$type, "text")) {
      anchor <- params$anchor %||% "auto"
      if (identical(anchor, "auto")) anchor <- if (horiz) "start" else "center"
      pos <- switch(
        anchor,
        start = pmin - width / 2 / diff(cr),
        end = pmax + width / 2 / diff(cr),
        (pmin + pmax) / 2
      )
    } else {
      pos <- (pmin + pmax) / 2
    }
    rows <- agg
  } else {
    half <- rep(width / 2 / diff(cr), nrow(rows))
  }

  ## ---- 8. map aesthetics to final values ---------------------------------
  for (a in names(rows)) {
    if (a %in% c(".key", ".group")) next
    if (a %in% const_aes) next
    rows[[a]] <- .anno_map_aes(a, rows[[a]], mapped_cols[[a]], plot, built,
                               elem$inherit)
  }

  type <- elem$type
  if (type == "rect") {
    if (is.null(rows$fill)) rows$fill <- "grey35"
    if (is.null(rows$colour)) rows$colour <- NA
    if (is.null(rows$linewidth)) rows$linewidth <- 0.5
    if (is.null(rows$linetype)) rows$linetype <- 1
    if (is.null(rows$alpha)) rows$alpha <- NA
  } else if (type == "point") {
    if (is.null(rows$colour)) rows$colour <- "black"
    if (is.null(rows$fill)) rows$fill <- NA
    if (is.null(rows$shape)) rows$shape <- 19
    if (is.null(rows$size)) rows$size <- 2.5
    if (is.null(rows$alpha)) rows$alpha <- NA
  } else if (type == "text") {
    if (is.null(rows$label)) {
      rows$label <- if (aggregate) as.character(rows$.group) else .ggcl_strip_key(rows$.key)
    }
    if (is.null(rows$colour)) rows$colour <- "black"
    if (is.null(rows$size)) rows$size <- 3.5
    if (is.null(rows$alpha)) rows$alpha <- NA
  } else if (type == "segment") {
    if (is.null(rows$colour)) rows$colour <- "black"
    if (is.null(rows$linewidth)) rows$linewidth <- 2
    if (is.null(rows$linetype)) rows$linetype <- 1
    if (is.null(rows$alpha)) rows$alpha <- NA
  }
  rows$pos <- pos
  rows$half <- half
  if (!is.null(rows$alpha)) rows$alpha[is.na(rows$alpha)] <- 1

  list(type = type, params = params, rows = rows)
}

## Resolve a gradient triangle: only the focal range matters.
.anno_resolve_triangle <- function(elem, plot, data_plot, view, key_aes) {
  params <- elem$params
  cr <- view$continuous_range
  if (is.null(cr) || length(cr) != 2L || !all(is.finite(cr)) || diff(cr) == 0) {
    return(list(type = "triangle", params = params, rows = NULL))
  }
  if (isTRUE(params$extend)) {
    return(list(type = "triangle", params = params,
                rows = data.frame(u0 = 0, u1 = 1)))
  }
  m <- elem$mapping
  rng <- params[[key_aes]]
  if (!is.null(m) && !is.null(m[[key_aes]])) {
    d <- elem$data %||% data_plot
    if (!is.data.frame(d)) {
      cli::cli_abort("The plot has no data frame; supply {.arg data} to the annotation element.")
    }
    rng <- rlang::eval_tidy(m[[key_aes]], data = d)
  }
  if (is.null(rng) || !length(rng)) {
    cli::cli_abort(
      "A triangle annotation needs a range on the focal axis, e.g. {.code {key_aes} = c(1, 21)}."
    )
  }
  disc <- isTRUE(tryCatch(view$is_discrete(), error = function(e) FALSE))
  if (disc && !is.numeric(rng)) {
    brks <- as.character(view$get_breaks())
    idx <- match(as.character(rng), brks)
    if (anyNA(idx)) {
      idx <- match(.ggcl_strip_key(as.character(rng)), .ggcl_strip_key(brks))
    }
    if (anyNA(idx)) {
      cli::cli_abort("The triangle range contains values that are not on the axis.")
    }
    u <- (range(idx) - cr[1]) / diff(cr)
  } else {
    num <- suppressWarnings(as.numeric(rng))
    if (anyNA(num)) {
      cli::cli_abort("The triangle range must be numeric (or category names on a discrete axis).")
    }
    u <- (range(num) - cr[1]) / diff(cr)
  }
  u <- pmin(pmax(u, 0), 1)
  if (diff(u) <= 0) {
    return(list(type = "triangle", params = params, rows = NULL))
  }
  list(type = "triangle", params = params,
       rows = data.frame(u0 = u[1], u1 = u[2]))
}

## Panels selected by `panel =` (facet values).  `NULL` selects everything.
.anno_selected_panels <- function(built, panel) {
  n <- length(built$layout$panel_params)
  if (is.null(panel)) return(rep(TRUE, n))
  meta <- built$layout$layout
  facet_cols <- setdiff(
    names(meta),
    c("PANEL", "ROW", "COL", "SCALE_X", "SCALE_Y", "COORD")
  )
  if (!length(facet_cols)) {
    cli::cli_warn("The plot is not facetted; {.arg panel} is ignored.")
    return(rep(TRUE, n))
  }
  sel <- rep(FALSE, n)
  for (k in seq_len(nrow(meta))) {
    vals <- vapply(facet_cols, function(v) as.character(meta[[v]][k]), character(1))
    if (any(vals %in% as.character(panel))) sel[meta$PANEL[k]] <- TRUE
  }
  if (!any(sel)) {
    cli::cli_warn("No panel matches {.arg panel} = {.val {panel}}.")
  }
  sel
}

## Collect resolved rows of one element into groups that span several panels.
## `group` is already attached as `.group` by .anno_resolve_elem(); without one
## every row stays independent (so nothing is connected across facets).
.anno_make_cross <- function(elem, d, horiz, side) {
  if (is.null(d) || !nrow(d)) return(NULL)
  if (!elem$type %in% c("segment", "rect", "point")) {
    cli::cli_warn(
      "{.arg across} currently supports {.fn anno_segment}, {.fn anno_rect} and {.fn anno_point}; skipping {.val {elem$type}}."
    )
    return(NULL)
  }
  grp <- if (!is.null(d$.group)) as.character(d$.group) else {
    paste0(".row", seq_len(nrow(d)))
  }
  groups <- lapply(unique(grp), function(g) {
    z <- d[grp == g, , drop = FALSE]
    if (length(unique(z$.pid)) < 2L) return(NULL)
    z
  })
  groups <- Filter(Negate(is.null), groups)
  if (!length(groups)) return(NULL)
  list(type = elem$type, params = elem$params, groups = groups)
}

## Resolve every track of a built plot.  Returns one entry per track with the
## per-panel resolved elements, or -- with `across = TRUE` -- the cross-facet
## groups to be drawn as single grobs.
.anno_resolve <- function(built, specs) {
  plot <- built$plot
  if (inherits(plot$coordinates, "CoordRadial")) {
    cli::cli_abort("Annotation tracks are not supported on {.fn coord_radial} plots yet.")
  }
  flipped <- inherits(plot$coordinates, "CoordFlip")
  mapping_plot <- .anno_plot_mapping(plot)
  data_plot <- .anno_plot_data(plot)
  pp <- built$layout$panel_params
  lapply(specs, function(spec) {
    horiz <- spec$side %in% c("top", "bottom")
    key_aes <- if (horiz) {
      if (flipped) "y" else "x"
    } else {
      if (flipped) "x" else "y"
    }
    selected <- .anno_selected_panels(built, spec$panel)
    across_ok <- isTRUE(spec$across) &&
      !identical(spec$place %||% "inside", "orig")
    if (isTRUE(spec$across) && length(pp) < 2L) {
      cli::cli_warn("{.arg across} needs a facetted plot; drawing per panel instead.")
    }
    ## Resolve all panels first: the same data frame is reused for the normal
    ## per-panel path and for the cross-facet grouping path.
    raw <- vector("list", length(spec$elements))
    for (pid in seq_along(pp)) {
      if (!selected[pid]) next
      view <- pp[[pid]][[if (horiz) "x" else "y"]]
      if (is.null(view)) next
      for (j in seq_along(spec$elements)) {
        res <- .anno_resolve_elem(spec$elements[[j]], plot, data_plot,
                                  mapping_plot, built, view, horiz, key_aes,
                                  panel = pid)
        if (!is.null(res$rows) && nrow(res$rows)) {
          d <- res$rows
          d$.pid <- pid
          raw[[j]] <- rbind(raw[[j]], d)
        }
      }
    }
    if (across_ok && length(pp) >= 2L) {
      cross <- lapply(seq_along(spec$elements), function(j) {
        .anno_make_cross(spec$elements[[j]], raw[[j]], horiz, spec$side)
      })
      return(list(spec = spec, horiz = horiz, cross = cross, selected = selected))
    }
    panels <- lapply(seq_along(pp), function(pid) {
      if (!selected[pid]) return(NULL)
      view <- pp[[pid]][[if (horiz) "x" else "y"]]
      if (is.null(view)) return(NULL)
      lapply(spec$elements, function(elem) {
        res <- .anno_resolve_elem(elem, plot, data_plot, mapping_plot, built,
                                  view, horiz, key_aes, panel = pid)
        res$side <- spec$side
        res
      })
    })
    list(spec = spec, horiz = horiz, panels = panels, selected = selected)
  })
}
