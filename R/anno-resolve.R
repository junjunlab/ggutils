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

## Build the hclust object(s) for an `anno_tree()` element.  Used both by the
## resolver and by `ggplot_add` when `reorder = TRUE` needs the leaf order.
.anno_tree_hclusts <- function(p, horiz) {
  obj <- p$x
  by <- p$by
  if (identical(by, "auto")) by <- if (horiz) "cols" else "rows"
  if (is.list(obj) && !inherits(obj, "hclust") && !is.data.frame(obj)) {
    hcs <- obj
    if (is.null(names(hcs))) names(hcs) <- as.character(seq_along(hcs))
    return(hcs)
  }
  if (inherits(obj, "hclust")) return(list(obj))
  if (inherits(obj, "dist")) {
    return(list(stats::hclust(obj, method = p$method)))
  }
  mat <- as.matrix(obj)
  if (identical(by, "cols")) mat <- t(mat)
  group <- p$group
  if (is.null(group)) {
    return(list(stats::hclust(
      stats::dist(mat, method = p$dist_method), method = p$method
    )))
  }
  g_chr <- as.character(group)
  if (length(g_chr) != nrow(mat)) {
    cli::cli_abort(
      "{.arg group} must have one value per {if (by == 'rows') 'row' else 'column'} ({nrow(mat)} expected)."
    )
  }
  glev <- if (is.factor(group)) {
    levels(group)[levels(group) %in% g_chr]
  } else {
    unique(g_chr)
  }
  hcs <- list()
  for (g in glev) {
    idx <- which(g_chr == g)
    if (length(idx) < 2L) next
    sub <- mat[idx, , drop = FALSE]
    hcs[[g]] <- stats::hclust(
      stats::dist(sub, method = p$dist_method), method = p$method
    )
  }
  hcs
}

## Leaf order for `anno_tree(reorder = TRUE)`: unlike `.anno_tree_hclusts()`,
## this keeps single-row groups (e.g. a Control group with one oil) so the
## reordered axis does not drop them.
.anno_tree_leaf_order <- function(p, horiz) {
  obj <- p$x
  by <- p$by
  if (identical(by, "auto")) by <- if (horiz) "cols" else "rows"
  if (is.list(obj) && !inherits(obj, "hclust") && !is.data.frame(obj)) {
    hcs <- obj
    if (is.null(names(hcs))) names(hcs) <- as.character(seq_along(hcs))
    return(unlist(lapply(hcs, function(h) h$labels[h$order]), use.names = FALSE))
  }
  if (inherits(obj, "hclust")) return(obj$labels[obj$order])
  if (inherits(obj, "dist")) {
    hc <- stats::hclust(obj, method = p$method)
    return(hc$labels[hc$order])
  }
  mat <- as.matrix(obj)
  if (identical(by, "cols")) mat <- t(mat)
  labels <- rownames(mat)
  if (is.null(labels)) labels <- as.character(seq_len(nrow(mat)))
  group <- p$group
  if (is.null(group)) {
    hc <- stats::hclust(stats::dist(mat, method = p$dist_method),
                        method = p$method)
    return(labels[hc$order])
  }
  g_chr <- as.character(group)
  if (length(g_chr) != nrow(mat)) {
    cli::cli_abort(
      "{.arg group} must have one value per {if (by == 'rows') 'row' else 'column'} ({nrow(mat)} expected)."
    )
  }
  glev <- if (is.factor(group)) {
    levels(group)[levels(group) %in% g_chr]
  } else {
    unique(g_chr)
  }
  out <- character()
  for (g in glev) {
    idx <- which(g_chr == g)
    if (length(idx) == 1L) {
      out <- c(out, labels[idx])
      next
    }
    sub <- mat[idx, , drop = FALSE]
    hc <- stats::hclust(stats::dist(sub, method = p$dist_method),
                        method = p$method)
    out <- c(out, labels[idx][hc$order])
  }
  out
}

## Resolve a tree element: compute hclust objects when data is supplied, map
## leaf labels to panel npc positions, and return right-angle segments in
## (u, v) tree space (u along the focal axis, v = height fraction away from
## the panel).  The grob maps u / v to the actual cell orientation.
.anno_resolve_tree <- function(elem, view, horiz) {
  p <- elem$params
  hcs <- .anno_tree_hclusts(p, horiz)
  if (!length(hcs)) {
    return(list(type = "tree", params = p, rows = NULL))
  }

  leaf_pos <- p$leaf_pos
  cr <- view$continuous_range
  disc <- isTRUE(tryCatch(view$is_discrete(), error = function(e) FALSE))
  map_u <- function(labels) {
    if (!is.null(leaf_pos)) {
      u <- leaf_pos[as.character(labels)]
      if (anyNA(u)) {
        cli::cli_abort("Some tree leaf labels were not found in {.arg leaf_pos}.")
      }
      return(as.numeric(u))
    }
    if (!disc) {
      cli::cli_abort(
        "A tree on a continuous axis needs {.arg leaf_pos} (named npc positions)."
      )
    }
    if (is.null(cr) || length(cr) != 2L || !all(is.finite(cr)) || diff(cr) == 0) {
      return(rep(NA_real_, length(labels)))
    }
    brks <- as.character(view$get_breaks())
    idx <- match(as.character(labels), brks)
    miss <- is.na(idx)
    if (any(miss)) {
      idx[miss] <- match(.ggcl_strip_key(as.character(labels[miss])),
                         .ggcl_strip_key(brks))
    }
    if (anyNA(idx)) {
      cli::cli_abort(
        "Some tree leaf labels are not on the panel's discrete axis: {.val {as.character(labels[is.na(idx)])}}."
      )
    }
    (idx - cr[1]) / diff(cr)
  }

  max_h <- max(vapply(hcs, function(h) {
    if (!length(h$height)) 0 else max(h$height, na.rm = TRUE)
  }, numeric(1)))
  if (!is.finite(max_h) || max_h <= 0) max_h <- 1
  cols <- p$colours
  tree_names <- names(hcs) %||% as.character(seq_along(hcs))
  tree_col <- function(i) {
    if (is.null(cols)) return("black")
    if (length(cols) == 1L) return(cols)
    nm <- tree_names[i]
    if (!is.null(names(cols)) && nm %in% names(cols)) {
      return(unname(cols[[nm]]))
    }
    cols[((i - 1L) %% length(cols)) + 1L]
  }

  segs <- list()
  for (i in seq_along(hcs)) {
    hc <- hcs[[i]]
    labels <- hc$labels
    if (is.null(labels)) {
      cli::cli_abort("The {.cls hclust} object has no leaf labels.")
    }
    u_leaf <- map_u(labels)
    if (anyNA(u_leaf)) {
      return(list(type = "tree", params = p, rows = NULL))
    }
    n <- length(labels)
    node_u <- numeric(n - 1)
    node_v <- numeric(n - 1)
    add <- function(u0, v0, u1, v1) {
      segs[[length(segs) + 1L]] <<- data.frame(
        u0 = u0, v0 = v0, u1 = u1, v1 = v1, colour = tree_col(i)
      )
    }
    for (j in seq_len(n - 1)) {
      ch <- hc$merge[j, ]
      cu <- cv <- numeric(2)
      for (k in 1:2) {
        if (ch[k] < 0) {
          cu[k] <- u_leaf[-ch[k]]
          cv[k] <- 0
        } else {
          cu[k] <- node_u[ch[k]]
          cv[k] <- node_v[ch[k]]
        }
      }
      pu <- mean(cu)
      pv <- hc$height[j] / max_h * (1 - p$padding)
      for (k in 1:2) add(cu[k], cv[k], cu[k], pv)
      add(min(cu), pv, max(cu), pv)
      node_u[j] <- pu
      node_v[j] <- pv
    }
  }
  if (!length(segs)) {
    return(list(type = "tree", params = p, rows = NULL))
  }
  list(type = "tree", params = p, rows = do.call(rbind, segs))
}

## Resolve one axis range of an `anno_zoom()` element: return the npc bounds
## on the main panel (for the highlight rectangle) and the limits to pass to
## the zoom plot's `coord_cartesian()` (always in the axis' data units).
.anno_zoom_axis <- function(view, lim, what) {
  cr <- view$continuous_range
  if (is.null(cr) || length(cr) != 2L || !all(is.finite(cr)) || diff(cr) == 0) {
    cli::cli_abort("Could not resolve the {.field {what}} range for {.fn anno_zoom}.")
  }
  disc <- isTRUE(tryCatch(view$is_discrete(), error = function(e) FALSE))
  if (is.null(lim)) {
    ## Keep the full axis exactly as in the main panel (including its
    ## expansion): pass the panel's own range back to coord_cartesian().
    coord <- if (disc) {
      cr
    } else {
      inv <- tryCatch(view$scale$trans$inverse, error = function(e) NULL)
      suppressWarnings(if (is.function(inv)) inv(cr) else cr)
    }
    if (!all(is.finite(coord))) coord <- cr
    return(list(npc = c(0, 1), coord = coord, disc = disc))
  }
  if (disc) {
    brks <- as.character(view$get_breaks())
    n <- length(brks)
    if (!n) {
      cli::cli_abort("The {.field {what}} axis has no categories for {.fn anno_zoom}.")
    }
    if (is.character(lim) || is.factor(lim)) {
      lim <- as.character(lim)
      idx <- match(lim, brks)
      miss <- is.na(idx)
      if (any(miss)) {
        idx[miss] <- match(.ggcl_strip_key(lim[miss]), .ggcl_strip_key(brks))
      }
      if (anyNA(idx)) {
        cli::cli_abort(
          "The {.field {what}} value{?s} {.val {lim[is.na(idx)]}} {?is/are} not on the discrete axis."
        )
      }
      idx <- range(idx)
    } else {
      idx <- range(round(lim))
      if (any(idx < 1L) || any(idx > n)) {
        cli::cli_abort(
          "Numeric {.arg {what}} on a discrete axis must be level indices between 1 and {n}."
        )
      }
    }
    vals <- c(idx[1] - 0.5, idx[2] + 0.5)
    npc <- (vals - cr[1]) / diff(cr)
    kept <- brks[idx[1]:idx[2]]
    labs <- tryCatch(view$get_labels(), error = function(e) NULL)
    klabs <- if (!is.null(labs) && length(labs) >= idx[2]) {
      as.character(labs)[idx[1]:idx[2]]
    } else {
      kept
    }
    return(list(npc = npc, coord = vals, disc = TRUE,
                kept = kept, kept_labels = klabs))
  }
  if (!is.numeric(lim)) {
    cli::cli_abort(
      "The {.field {what}} axis is continuous; supply numeric limits to {.fn anno_zoom}."
    )
  }
  ## Panel ranges are stored in transformed scale space (e.g. log10 axis);
  ## transform the data limits the same way for the highlight bounds, while
  ## `coord_cartesian()` wants the original data limits.
  tr <- tryCatch(view$scale$trans$transform, error = function(e) NULL)
  tvals <- suppressWarnings(if (is.function(tr)) tr(lim) else lim)
  if (!all(is.finite(tvals))) {
    cli::cli_abort("The {.arg {what}} limits are not valid on the continuous axis.")
  }
  npc <- (tvals - cr[1]) / diff(cr)
  list(npc = npc, coord = lim, disc = FALSE)
}

## Build the zoom plot: copy the main plot without annotation tracks / legend
## helper layers, replace its coordinate system with zoomed `coord_cartesian`,
## then apply the clean-up theme and optional user theme.
.anno_make_zoom_plot <- function(elem, plot, xlim, ylim, built = NULL,
                                panel = NULL,
                                x_kept = NULL, x_labels = NULL,
                                y_kept = NULL, y_labels = NULL,
                                x_disc = FALSE, y_disc = FALSE) {
  params <- elem$params
  zp <- plot
  zp$ggutils_anno_specs <- NULL
  zp$ggutils_anno_manual_legends <- NULL
  zp$ggutils_anno_manual_hosts <- NULL
  zp$ggutils_anno_manual_artifacts <- NULL
  ## `built$plot$scales` carries the default scales trained during the main
  ## ggplot_build(); deep-ish clone the ScalesList and drop those defaults
  ## (and annotation legend helper scales) so adding sparse zoom-axis scales
  ## neither leaks into the main plot nor gets skipped by an existing scale.
  if (!is.null(zp$scales)) {
    zp$scales <- tryCatch(zp$scales$clone(), error = function(e) zp$scales)
    scs <- zp$scales$scales %||% list()
    is_default_scale <- function(sc) {
      trans <- tryCatch(sc$trans$name, error = function(e) NULL)
      trans_ok <- is.null(trans) || identical(trans, "identity")
      br_ok <- inherits(tryCatch(sc$breaks, error = function(e) NULL), "waiver")
      lab_ok <- inherits(tryCatch(sc$labels, error = function(e) NULL), "waiver")
      lim <- tryCatch(sc$limits, error = function(e) NULL)
      trans_ok && br_ok && lab_ok && is.null(lim)
    }
    keep_s <- !vapply(scs, function(sc) {
      isTRUE(attr(sc, "ggutils_anno_manual")) || is_default_scale(sc)
    }, logical(1))
    if (any(!keep_s)) zp$scales$scales <- scs[keep_s]
  }
  if (length(zp$layers)) {
    keep <- !vapply(zp$layers, function(ly) {
      isTRUE(attr(ly, "ggutils_anno_manual")) ||
        grepl("^GeomAnnoLegend", class(ly$geom)[1])
    }, logical(1))
    if (any(!keep)) zp$layers <- zp$layers[keep]
  }
  cls <- class(zp)
  class(zp) <- setdiff(cls, c("ggutils_anno_plot", "ggutils_anno_built"))
  ## Faceted main plot: rebuild the inset for the selected facet panel only
  ## (the data is subset to that panel's facet values and the facet is
  ## dropped, so the inset shows exactly one magnified panel).
  if (!is.null(built) && !is.null(panel)) {
    meta <- tryCatch(built$layout$layout, error = function(e) NULL)
    fcols <- if (is.data.frame(meta)) {
      setdiff(names(meta), c("PANEL", "ROW", "COL", "SCALE_X", "SCALE_Y",
                             "COORD"))
    } else {
      character(0)
    }
    if (length(fcols) && is.data.frame(meta)) {
      row <- meta[as.integer(meta$PANEL) == as.integer(panel), fcols, drop = FALSE]
      if (nrow(row)) {
        vals <- lapply(fcols, function(nm) as.character(row[[nm]][1]))
        names(vals) <- fcols
        filter_df <- function(df) {
          if (!is.data.frame(df) || !nrow(df)) return(df)
          keep <- rep(TRUE, nrow(df))
          matched <- FALSE
          for (nm in fcols) {
            if (nm %in% names(df)) {
              keep <- keep & as.character(df[[nm]]) == vals[[nm]]
              matched <- TRUE
            }
          }
          if (!matched) return(df)
          df[keep, , drop = FALSE]
        }
        before <- if (is.data.frame(zp$data)) nrow(zp$data) else NA_integer_
        zp$data <- filter_df(zp$data)
        if (length(zp$layers)) {
          for (i in seq_along(zp$layers)) {
            if (is.data.frame(zp$layers[[i]]$data)) {
              zp$layers[[i]]$data <- filter_df(zp$layers[[i]]$data)
            }
          }
        }
        if (!is.na(before) && before > 0L &&
            is.data.frame(zp$data) && nrow(zp$data) == 0L) {
          cli::cli_abort(c(
            "Could not subset the plot data for facet panel {.val {panel}} in {.fn anno_zoom}.",
            i = "Supply {.arg zoom_plot} directly when the facet values are not plain columns."
          ))
        }
        zp$facet <- ggplot2::facet_null()
      }
    }
  }
  old <- zp$coordinates
  if (inherits(old, "CoordFlip")) {
    zp$coordinates <- ggplot2::coord_flip(
      xlim = xlim, ylim = ylim, expand = params$expand, clip = "on"
    )
  } else if (inherits(old, "CoordFixed")) {
    zp$coordinates <- ggplot2::coord_fixed(
      ratio = old$ratio %||% 1, xlim = xlim, ylim = ylim,
      expand = params$expand, clip = "on"
    )
  } else if (inherits(old, "CoordCartesian")) {
    zp$coordinates <- ggplot2::coord_cartesian(
      xlim = xlim, ylim = ylim, expand = params$expand, clip = "on"
    )
  } else {
    cli::cli_abort(c(
      "{.fn anno_zoom} does not support the main plot's coordinate system {.cls {class(old)[1]}}.",
      i = "Supply a custom {.arg zoom_plot} or use a Cartesian / flipped / fixed coordinate system."
    ))
  }
  ## Discrete axes: keep only the categories inside the zoomed range as
  ## breaks, otherwise ggplot2 still draws the out-of-range tick labels
  ## (e.g. C5 / C6) around the clipped panel.
  add_disc_breaks <- function(zp, aes, kept, labels) {
    if (is.null(kept)) return(zp)
    args <- list(breaks = kept)
    if (!is.null(labels)) args$labels <- labels
    sc <- do.call(
      if (identical(aes, "x")) ggplot2::scale_x_discrete else
        ggplot2::scale_y_discrete,
      args
    )
    ## Respect an explicit user scale on this axis; otherwise add via `+` so
    ## the original plot's scales are never modified in place.
    scs <- zp$scales$scales %||% list()
    if (any(vapply(scs, function(z) any(aes %in% z$aesthetics), logical(1)))) {
      return(zp)
    }
    zp + sc
  }
  zp <- add_disc_breaks(zp, "x", x_kept, x_labels)
  zp <- add_disc_breaks(zp, "y", y_kept, y_labels)
  ## Continuous axes: choose a small number of breaks for the zoomed range so
  ## the inset's tick labels (and titles) stay readable in the small cell
  ## instead of inheriting the main panel's denser tick spacing.
  add_auto_breaks <- function(zp, aes, lim, disc) {
    if (isTRUE(disc) || is.null(lim) || length(lim) != 2L ||
        !all(is.finite(lim))) {
      return(zp)
    }
    scs <- zp$scales$scales %||% list()
    ## Respect an explicit user scale on this axis (log transform, custom
    ## breaks, etc.).
    if (any(vapply(scs, function(z) aes %in% z$aesthetics, logical(1)))) {
      return(zp)
    }
    pick <- function(n) {
      br <- tryCatch(scales::extended_breaks(n = n)(lim),
                     error = function(e) NULL)
      if (is.null(br)) return(NULL)
      br[br >= min(lim) - 1e-9 & br <= max(lim) + 1e-9]
    }
    br <- pick(3)
    if (length(br) < 2L) br <- pick(4)
    if (length(br) < 2L) return(zp)
    sc <- if (identical(aes, "x")) {
      ggplot2::scale_x_continuous(breaks = br)
    } else {
      ggplot2::scale_y_continuous(breaks = br)
    }
    zp + sc
  }
  zp <- add_auto_breaks(zp, "x", xlim, x_disc)
  zp <- add_auto_breaks(zp, "y", ylim, y_disc)
  if (isTRUE(params$clean)) {
    zp <- zp + ggplot2::labs(title = NULL, subtitle = NULL,
                             caption = NULL, tag = NULL)
  }
  if (!is.null(params$theme)) {
    zp <- zp + params$theme
  }
  ## Hide the legend last so a user theme such as theme_minimal() cannot
  ## bring the inset legend back when `legend = FALSE`.
  if (!isTRUE(params$legend)) {
    zp <- zp + ggplot2::theme(legend.position = "none")
  }
  ## align_panel: strip axes / titles / margins so the inset data panel fills
  ## the entire track cell and matches the main panel's extent.
  if (isTRUE(params$align_panel)) {
    zp <- zp + ggplot2::theme(
      legend.position = "none",
      axis.title = ggplot2::element_blank(),
      axis.text = ggplot2::element_blank(),
      axis.ticks = ggplot2::element_blank(),
      axis.ticks.length = grid::unit(0, "pt"),
      plot.title = ggplot2::element_blank(),
      plot.subtitle = ggplot2::element_blank(),
      plot.caption = ggplot2::element_blank(),
      plot.tag = ggplot2::element_blank(),
      plot.margin = ggplot2::margin(0, 0, 0, 0, "pt"),
      panel.spacing = grid::unit(0, "pt")
    )
  }
  zp
}

## Resolve an `anno_zoom()` element against one panel: bounds for the source
## highlight and the prepared plot object for the inset.
.anno_resolve_zoom <- function(elem, plot, built, panel) {
  params <- elem$params
  pp <- built$layout$panel_params
  if (is.null(panel) || panel < 1L || panel > length(pp)) {
    return(list(type = "zoom", params = params, rows = NULL))
  }
  ## Element-level `panel =`: skip panels that do not match its facet values.
  ## Unnamed values match any facet variable; a named vector/list matches all
  ## named facet variables (e.g. c(grp = "G1", treat = "T1") on a 2D grid).
  epanel <- params$panel
  if (!is.null(epanel) && length(epanel)) {
    meta <- tryCatch(built$layout$layout, error = function(e) NULL)
    fcols <- if (is.data.frame(meta)) {
      setdiff(names(meta), c("PANEL", "ROW", "COL", "SCALE_X", "SCALE_Y",
                             "COORD"))
    } else {
      character(0)
    }
    if (length(fcols)) {
      row <- meta[as.integer(meta$PANEL) == as.integer(panel), fcols,
                  drop = FALSE]
      if (!nrow(row)) return(list(type = "zoom", params = params, rows = NULL))
      is_list <- is.list(epanel)
      named <- is_list ||
        (!is.null(names(epanel)) && any(nzchar(names(epanel))))
      hits <- if (named) {
        wanted <- if (is_list) epanel else as.list(epanel)
        wnames <- names(wanted)
        ok <- !is.null(wnames) && length(wnames) > 0L &&
          all(nzchar(wnames)) && all(wnames %in% fcols)
        if (ok) {
          for (nm in wnames) {
            if (!(as.character(row[[nm]][1]) %in%
                  as.character(wanted[[nm]]))) {
              ok <- FALSE
              break
            }
          }
        }
        ok
      } else {
        any(vapply(fcols, function(nm) {
          as.character(row[[nm]][1]) %in% as.character(epanel)
        }, logical(1)))
      }
      if (!hits) return(list(type = "zoom", params = params, rows = NULL))
    }
  }
  pv <- pp[[panel]]
  flipped <- inherits(plot$coordinates, "CoordFlip")
  ## `panel_params$x` is the horizontal axis and `$y` the vertical one; on a
  ## flipped plot those carry the original y and x scales respectively.
  x_view <- if (flipped) pv$y else pv$x
  y_view <- if (flipped) pv$x else pv$y
  xr <- .anno_zoom_axis(x_view, params$xlim, "xlim")
  yr <- .anno_zoom_axis(y_view, params$ylim, "ylim")
  if (flipped) {
    h_bounds <- yr$npc
    v_bounds <- xr$npc
  } else {
    h_bounds <- xr$npc
    v_bounds <- yr$npc
  }
  h_bounds <- sort(pmin(pmax(h_bounds, 0), 1))
  v_bounds <- sort(pmin(pmax(v_bounds, 0), 1))
  rows <- data.frame(
    u0 = h_bounds[1], u1 = h_bounds[2],
    v0 = v_bounds[1], v1 = v_bounds[2]
  )
  zp <- if (!is.null(params$zoom_plot)) {
    params$zoom_plot
  } else {
    .anno_make_zoom_plot(elem, plot, xr$coord, yr$coord, built = built,
                         panel = panel,
                         x_kept = xr$kept, x_labels = xr$kept_labels,
                         y_kept = yr$kept, y_labels = yr$kept_labels,
                         x_disc = xr$disc, y_disc = yr$disc)
  }
  axes_style <- NULL
  axes_data <- NULL
  if (isTRUE(params$align_panel) && isTRUE(params$axes) &&
      is.null(params$zoom_plot)) {
    axes_style <- .anno_zoom_axis_style(plot)
    axes_data <- .anno_zoom_axes_data(zp)
  }
  list(type = "zoom", params = params, rows = rows, zoom_plot = zp,
       coord_xlim = xr$coord, coord_ylim = yr$coord,
       axes_style = axes_style, axes_data = axes_data)
}

## Resolve one element against one panel.
.anno_resolve_elem <- function(elem, plot, data_plot, mapping_plot, built,
                               view, horiz, key_aes, panel = NULL) {
  m <- elem$mapping
  params <- elem$params
  if (identical(elem$type, "zoom")) {
    return(.anno_resolve_zoom(elem, plot, built, panel))
  }
  if (identical(elem$type, "tree")) {
    return(.anno_resolve_tree(elem, view, horiz))
  }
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
                 "linewidth", "linetype", "value")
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
  } else if (type == "bar") {
    if (is.null(rows$value)) {
      cli::cli_abort("A bar annotation needs {.arg value} or {.code aes(value = ...)}.")
    }
    rows$value <- suppressWarnings(as.numeric(rows$value))
    if (anyNA(rows$value) || any(!is.finite(rows$value))) {
      cli::cli_abort("Bar {.arg value} must be numeric and finite.")
    }
    if (any(rows$value < 0)) {
      cli::cli_abort("Bar {.arg value} must be non-negative.")
    }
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
    ## Cross-facet grouping needs rows from every panel; plain per-panel
    ## tracks skip this extra resolution pass.
    if (across_ok && length(pp) >= 2L) {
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
