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
    brks <- as.character(view$get_limits())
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
    return(list(npc = npc, coord = vals, disc = TRUE,
                kept = kept))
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
                                x_kept = NULL,
                                y_kept = NULL,
                                x_disc = FALSE, y_disc = FALSE) {
  params <- elem$params
  zp <- plot
  zp$ggutils_anno_specs <- NULL
  zp$ggutils_anno_manual_legends <- NULL
  zp$ggutils_anno_manual_hosts <- NULL
  zp$ggutils_anno_manual_artifacts <- NULL
  ## ggproto objects have reference semantics. Clone before modifying
  ## layers or scales, and keep the parent plot's non-position domains.
  original <- plot$scales$scales
  zp$scales <- plot$scales$clone()
  keep <- !vapply(original, function(sc) isTRUE(attr(sc, "ggutils_anno_manual")), logical(1))
  for (i in which(keep)) {
    sc <- zp$scales$scales[[i]]
    if (!any(c("x", "y") %in% sc$aesthetics) && !original[[i]]$is_empty()) {
      sc$limits <- original[[i]]$get_limits()
    }
  }
  zp$scales$scales <- zp$scales$scales[keep]
  if (length(zp$layers)) {
    keep <- !vapply(zp$layers, function(ly) {
      isTRUE(attr(ly, "ggutils_anno_manual")) ||
        grepl("^GeomAnnoLegend", class(ly$geom)[1])
    }, logical(1))
    zp$layers <- lapply(zp$layers[keep], function(ly) ggplot2::ggproto(NULL, ly))
  }
  cls <- class(zp)
  class(zp) <- setdiff(cls, c("ggutils_anno_plot", "ggutils_anno_built"))
  ## Faceted main plot: rebuild the inset for the selected facet panel only
  ## (the data is subset to that panel's facet values and the facet is
  ## dropped, so the inset shows exactly one magnified panel).
  if (!is.null(built) && !is.null(panel) && ncol(.anno_facets(built))) {
    filter_df <- function(df) {
      if (!is.data.frame(df)) return(df)
      df[.anno_panel_rows(df, built, panel), , drop = FALSE]
    }
    zp$data <- filter_df(zp$data)
    for (ly in zp$layers) {
      if (is.data.frame(ly$data)) ly$data <- filter_df(ly$data)
    }
    zp$facet <- ggplot2::facet_null()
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
  ## Adapt position scales in place on the copy. Keep custom transforms,
  ## tick functions, hidden breaks and the full discrete panel order.
  tune_axis <- function(aes, lim, disc, kept) {
    sc <- zp$scales$get_scales(aes)
    if (is.null(sc)) return(invisible(NULL))
    if (disc) {
      if (!is.null(built) && !is.null(panel)) {
        axis <- if (inherits(old, "CoordFlip")) switch(aes, x = "y", y = "x") else aes
        sc$limits <- built$layout$panel_params[[panel]][[axis]]$get_limits()
      }
      if (!is.null(kept) && inherits(sc$breaks, "waiver") &&
          inherits(sc$labels, "waiver")) {
        sc$breaks <- kept
      }
    } else if (inherits(sc$breaks, "waiver") && inherits(sc$labels, "waiver") &&
               identical(sc$trans$name, "identity") && is.numeric(lim)) {
      br <- scales::extended_breaks(n = 3)(lim)
      br <- br[br >= min(lim) & br <= max(lim)]
      if (length(br) >= 2L) sc$breaks <- br
    }
  }
  tune_axis("x", xlim, x_disc, x_kept)
  tune_axis("y", ylim, y_disc, y_kept)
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
  if (!is.null(epanel)) {
    meta <- .anno_facets(built)
    i <- match(panel, as.integer(built$layout$layout$PANEL))
    if (ncol(meta) && !.anno_panel_mask(meta[i, , drop = FALSE], epanel)) {
      return(list(type = "zoom", params = params, rows = NULL))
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
                         x_kept = xr$kept,
                         y_kept = yr$kept,
                         x_disc = xr$disc, y_disc = yr$disc)
  }
  axes_style <- NULL
  axes_data <- NULL
  zoom_built <- NULL
  if (isTRUE(params$align_panel) && isTRUE(params$axes) &&
      is.null(params$zoom_plot)) {
    axes_style <- .anno_zoom_axis_style(plot)
    zoom_built <- ggplot2::ggplot_build(zp)
    axes_data <- .anno_zoom_axes_data(zoom_built)
  }
  list(type = "zoom", params = params, rows = rows, zoom_plot = zp,
       zoom_built = zoom_built, coord_xlim = xr$coord, coord_ylim = yr$coord,
       axes_style = axes_style, axes_data = axes_data)
}
