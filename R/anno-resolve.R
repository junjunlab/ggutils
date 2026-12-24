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
## Positions use the complete trained scale, independently of tick visibility.

.anno_pt <- 72.27 / 25.4
.anno_stroke <- 96 / 25.4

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
  if (identical(elem$type, "zoom")) {
    return(.anno_resolve_zoom(elem, plot, built, panel))
  }
  if (identical(elem$type, "tree")) {
    return(.anno_resolve_tree(elem, view, horiz))
  }
  if (identical(elem$type, "plot")) return(.anno_resolve_plot(elem, panel))
  d <- elem$data %||% data_plot
  if (!is.data.frame(d)) {
    cli::cli_abort(
      "The plot has no data frame; supply {.arg data} to the annotation element."
    )
  }
  if (identical(elem$type, "triangle")) {
    return(.anno_resolve_triangle(elem, data_plot, view, key_aes, built, panel))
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
  if (nrow(d) == n && (!is.null(m[[key_aes]]) || is.null(params[[key_aes]]) ||
                       !is.null(elem$data) || length(mapped))) {
    in_panel <- .anno_panel_rows(d, built, panel)
    rows <- rows[in_panel, , drop = FALSE]
    key <- key[in_panel]
  }
  if (!nrow(rows)) return(list(type = elem$type, params = params, rows = NULL))
  if (anyNA(rows$.group)) cli::cli_abort("Annotation {.arg group} cannot contain {.code NA}.")

  dup <- duplicated(rows$.key)
  if (any(dup)) {
    uniq <- unique(rows)
    if (anyDuplicated(uniq$.key)) {
      cli::cli_warn(
        "Some annotation keys map to more than one value; only the first row per key is used. Supply annotation-level {.arg data} to avoid this."
      )
    }
    rows <- rows[!dup, , drop = FALSE]
    key <- key[!dup]
  }

  ## ---- 6. align keys to this panel's positions ---------------------------
  cr <- view$continuous_range
  if (is.null(cr) || length(cr) != 2L || !all(is.finite(cr)) || diff(cr) == 0) {
    return(list(type = elem$type, params = params, rows = NULL))
  }
  disc <- isTRUE(tryCatch(view$is_discrete(), error = function(e) FALSE))
  if (disc) {
    brks <- as.character(view$get_limits())
    idx <- match(rows$.key, brks)
    miss <- is.na(idx)
    if (any(miss)) {
      ## A free cluster facet re-keys categories as "<panel>__ggcl__<cat>".
      idx[miss] <- match(.ggcl_strip_key(rows$.key[miss]), .ggcl_strip_key(brks))
    }
    keep <- !is.na(idx)
    pos <- (idx - cr[1]) / diff(cr)
  } else {
    pos <- .anno_continuous_pos(view, key)
    keep <- is.finite(pos) & pos >= 0 & pos <= 1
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
                               elem$inherit, domain = mapped[[a]])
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
    if (!is.numeric(rows$value)) cli::cli_abort("Bar {.arg value} must be numeric and finite.")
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
.anno_resolve_triangle <- function(elem, data_plot, view, key_aes, built, panel) {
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
    d <- d[.anno_panel_rows(d, built, panel), , drop = FALSE]
    if (!nrow(d)) return(list(type = "triangle", params = params, rows = NULL))
    rng <- rlang::eval_tidy(m[[key_aes]], data = d)
  }
  if (is.null(rng) || !length(rng)) {
    cli::cli_abort(
      "A triangle annotation needs a range on the focal axis, e.g. {.code {key_aes} = c(1, 21)}."
    )
  }
  disc <- isTRUE(tryCatch(view$is_discrete(), error = function(e) FALSE))
  if (!disc) {
    u <- range(.anno_continuous_pos(view, rng))
  } else if (!is.numeric(rng)) {
    brks <- as.character(view$get_limits())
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
  if (any(!is.finite(u)) || diff(u) <= 0) {
    return(list(type = "triangle", params = params, rows = NULL))
  }
  list(type = "triangle", params = params,
       rows = data.frame(u0 = u[1], u1 = u[2]))
}

## Keep date and time classes until the scale has applied its transform.
.anno_continuous_pos <- function(view, key) {
  if (!is.numeric(key) && !inherits(key, c("Date", "POSIXt", "difftime"))) {
    key <- suppressWarnings(as.numeric(as.character(key)))
    if (anyNA(key)) {
      cli::cli_abort("The focal axis is continuous but the annotation key is not numeric.")
    }
  }
  as.numeric(view$rescale(view$scale$transform(key)))
}

.anno_make_cross <- function(elem, d, horiz, side) {
  if (is.null(d) || !nrow(d)) return(NULL)
  if (!elem$type %in% c("segment", "rect", "point")) {
    cli::cli_warn(
      "{.arg across} currently supports {.fn anno_segment}, {.fn anno_rect} and {.fn anno_point}; skipping {.val {elem$type}}."
    )
    return(NULL)
  }
  if (is.null(d$.group)) {
    cli::cli_abort("{.code across = TRUE} needs {.arg group} or {.code aes(group = ...)}.")
  }
  grp <- as.character(d$.group)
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
      raw <- lapply(spec$elements, function(e) vector("list", length(pp)))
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
            raw[[j]][[pid]] <- d
          }
        }
      }
      cross <- lapply(seq_along(spec$elements), function(j) {
        .anno_make_cross(spec$elements[[j]], do.call(rbind, raw[[j]]), horiz, spec$side)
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
