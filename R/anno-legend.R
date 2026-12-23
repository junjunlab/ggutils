## ---------------------------------------------------------------------------
## Annotation track legends: standard ggplot2 legends for colour annotations
## ---------------------------------------------------------------------------
## `show.legend = TRUE` on `anno_rect()` / `anno_point()` attaches one inert
## layer per element to the plot.  The layer draws nothing; its only job is to
## map the annotation's colour / fill (and point shape / size) through the
## plot's scales, so ggplot2 itself builds a standard legend: same placement,
## theme, key glyphs, merging with the plot's own legends and `guide_*()`
## control as any other ggplot legend.  Training the scale from the annotation
## data is also what makes the annotation inherit that very scale, so the
## colours drawn in the track match the legend keys.

.anno_legend_geom <- function(type) {
  if (type %in% c("rect", "bar")) {
    ggplot2::ggproto(
      "GeomAnnoLegendRect",
      ggplot2::Geom,
      required_aes = character(0),
      default_aes = ggplot2::aes(
        fill = "grey35", colour = NA, linewidth = 0.5,
        linetype = 1, alpha = NA
      ),
      draw_panel = function(data, panel_params, coord, ...) grid::nullGrob(),
      draw_key = ggplot2::draw_key_polygon
    )
  } else if (identical(type, "segment")) {
    ggplot2::ggproto(
      "GeomAnnoLegendSegment",
      ggplot2::Geom,
      required_aes = character(0),
      default_aes = ggplot2::aes(
        colour = "black", linewidth = 2, linetype = 1, alpha = NA
      ),
      draw_panel = function(data, panel_params, coord, ...) grid::nullGrob(),
      draw_key = ggplot2::draw_key_path
    )
  } else {
    ggplot2::ggproto(
      "GeomAnnoLegendPoint",
      ggplot2::Geom,
      required_aes = character(0),
      default_aes = ggplot2::aes(
        shape = 19, size = 2.5, colour = "black", fill = NA,
        alpha = NA, stroke = 0.5
      ),
      draw_panel = function(data, panel_params, coord, ...) grid::nullGrob(),
      draw_key = ggplot2::draw_key_point
    )
  }
}

## Aesthetics that can carry a legend for each annotation type, in a stable
## order (colour / fill first, the rest follow ggplot2's usual grouping).
.anno_legend_aes <- function(type) {
  if (type %in% c("rect", "bar")) {
    c("fill", "colour", "linewidth", "linetype", "alpha")
  } else if (identical(type, "segment")) {
    c("colour", "linewidth", "linetype", "alpha")
  } else {
    c("colour", "fill", "shape", "size", "alpha")
  }
}

## Build the inert legend-only layer for one annotation element.
.anno_legend_layer <- function(elem, mapping, data) {
  type <- elem$type
  style <- intersect(.anno_legend_aes(type), names(elem$params))
  params <- elem$params[style]
  params <- params[!vapply(params, is.null, logical(1))]
  ## `show.legend = TRUE` would put this layer's key into *every* legend of
  ## the plot (ggplot2's "always include" rule), so other annotation layers
  ## would appear inside these keys as extra glyphs.  Enable the layer only
  ## for the aesthetics it actually maps.
  legend_aes <- c("fill", "colour", "shape", "size", "alpha", "linetype",
                  "linewidth")
  show_legend <- stats::setNames(rep(FALSE, length(legend_aes)), legend_aes)
  show_legend[intersect(names(mapping), legend_aes)] <- TRUE
  ggplot2::layer(
    geom = .anno_legend_geom(type),
    stat = "Identity",
    position = "identity",
    data = data,
    mapping = mapping,
    show.legend = show_legend,
    inherit.aes = FALSE,
    params = params
  )
}

## Default key aesthetics per annotation type (mirrors the resolver defaults).
.anno_legend_defaults <- function(type) {
  if (type %in% c("rect", "bar")) {
    list(fill = "grey35", colour = NA, linewidth = 0.5, linetype = 1, alpha = NA)
  } else if (identical(type, "segment")) {
    list(colour = "black", linewidth = 2, linetype = 1, alpha = NA)
  } else {
    list(colour = "black", fill = NA, shape = 19, size = 2.5, alpha = NA,
         stroke = 0.5)
  }
}

## Constant (vector) colour aesthetics can carry a legend without `aes()`:
## `fill = c(...)` / `colour = c(...)` together with `group = c("g1","g1","g2","g2")`
## (or one colour per category).  Keys are labelled by the unique `group`
## values (in order of first appearance) and take the colours at each group's
## first position -- the same positions the resolver aggregates on.
.anno_manual_keys <- function(elem, track, plot) {
  p <- elem$params
  type <- elem$type
  fv <- p$fill
  cv <- p$colour
  g <- elem$group
  ## A `group` vector can label keys even when the colour itself is a single
  ## constant (e.g. fill = "#F47D2B", group = c("g5", "g5") -> one g5 key).
  gn <- if ((is.character(g) || is.factor(g)) && length(g) > 1L) {
    length(g)
  } else {
    0L
  }
  n <- max(length(fv) %||% 0L, length(cv) %||% 0L, gn, 0L)
  if (n <= 1L) return(NULL)
  if (is.null(fv) && is.null(cv)) return(NULL)
  data <- elem$data %||% .anno_plot_data(plot)
  grp <- NULL
  title <- NULL
  if ((is.character(g) || is.factor(g)) && length(g) > 1L) {
    if (length(g) == n) {
      grp <- as.character(g)
      title <- "group"
    }
  } else if (is.character(g) && length(g) == 1L && is.data.frame(data) &&
             g %in% names(data) && nrow(data) == n) {
    grp <- as.character(data[[g]])
    title <- g
  }
  if (!is.null(grp)) {
    keep <- !duplicated(grp)
    idx <- which(keep)
    labels <- grp[keep]
  } else {
    key_aes <- if (track$side %in% c("top", "bottom")) {
      if (inherits(plot$coordinates, "CoordFlip")) "y" else "x"
    } else {
      if (inherits(plot$coordinates, "CoordFlip")) "x" else "y"
    }
    pos <- p[[key_aes]]
    labels <- NULL
    if (!is.null(pos) && length(pos) == n) labels <- as.character(pos)
    if (is.null(labels) && is.data.frame(data) && nrow(data) == n) {
      col <- .ggcl_aes_var(.anno_plot_mapping(plot), key_aes, data)
      if (!is.null(col)) labels <- as.character(data[[col]])
    }
    if (is.null(labels)) labels <- as.character(seq_len(n))
    idx <- seq_len(n)
    title <- if (length(fv) > 1L) "fill" else "colour"
  }
  defs <- .anno_legend_defaults(type)
  keys <- data.frame(label = labels, stringsAsFactors = FALSE)
  for (nm in names(defs)) {
    v <- p[[nm]]
    vv <- if (is.null(v)) {
      rep(defs[[nm]], n)
    } else if (length(v) == 1L) {
      rep(v, n)
    } else {
      v
    }
    if (length(vv) != n) vv <- rep(vv, length.out = n)
    keys[[nm]] <- vv[idx]
  }
  keys$title <- title
  keys
}

## Keys for mapped colours with `inherit = FALSE`: the annotation draws from
## the local palette, so the legend keys must come from that same palette.
## Only discrete mapped columns are supported; continuous ones are skipped
## (no discrete legend can represent them without the plot scale).
.anno_local_legend_keys <- function(elem, keep, mapping, plot) {
  type <- elem$type
  data <- elem$data %||% .anno_plot_data(plot)
  if (!is.data.frame(data)) return(NULL)
  vals_list <- lapply(keep, function(a) {
    tryCatch(rlang::eval_tidy(mapping[[a]], data = data),
             error = function(e) NULL)
  })
  names(vals_list) <- keep
  vals_list <- Filter(Negate(is.null), vals_list)
  if (!length(vals_list)) return(NULL)
  first_aes <- keep[keep %in% names(vals_list)][1]
  first_vals <- vals_list[[first_aes]]
  if (is.numeric(first_vals)) return(NULL)
  lv <- .anno_levels(first_vals)
  if (!length(lv)) return(NULL)
  defs <- .anno_legend_defaults(type)
  keys <- data.frame(label = lv, stringsAsFactors = FALSE)
  for (nm in names(defs)) keys[[nm]] <- rep(defs[[nm]], length(lv))
  for (a in names(vals_list)) {
    v <- vals_list[[a]]
    if (is.numeric(v)) return(NULL)
    lv_a <- .anno_levels(v)
    if (!identical(as.character(lv_a), as.character(lv))) return(NULL)
    keys[[a]] <- if (identical(a, "shape")) {
      .anno_shape_pal(length(lv))
    } else if (a %in% c("colour", "fill")) {
      .anno_pal(length(lv))
    } else if (identical(a, "label")) {
      lv
    } else {
      seq_along(lv)
    }
  }
  keys$title <- .anno_quo_col(mapping[[first_aes]], data) %||%
    rlang::as_label(mapping[[first_aes]])
  keys
}

.anno_keys_sig <- function(prefix, keys) {
  paste(
    prefix, keys$title[1],
    paste(keys$label, collapse = "|"),
    paste(keys$fill, collapse = "|"),
    paste(keys$colour, collapse = "|"),
    paste(keys$shape, collapse = "|"),
    paste(keys$size, collapse = "|"),
    paste(keys$linewidth, collapse = "|"),
    paste(keys$linetype, collapse = "|"),
    paste(keys$alpha, collapse = "|"),
    sep = "::"
  )
}

## Can this mapped element share the plot's existing scale safely (so the
## legend is a normal mapped layer on that scale)?  Only when the plot maps
## the same column to the same aesthetic -- otherwise adding a mapped legend
## layer would train / overwrite the plot's scale (and could feed discrete
## values into a continuous scale or recolour the main plot).  Discrete
## mappings that cannot share instead get a local-palette legend.
.anno_legend_share <- function(plot, elem, keep, m2, data) {
  if (identical(elem$inherit, FALSE)) return(FALSE)
  used <- vapply(keep, function(a) {
    col <- .anno_quo_col(m2[[a]], data)
    !is.null(col) && .anno_plot_uses(plot, a, col)
  }, logical(1))
  if (all(used)) return(TRUE)
  plot_data <- .anno_plot_data(plot)
  mapping_plot <- .anno_plot_mapping(plot)
  if (isTRUE(elem$inherit)) {
    for (a in keep[!used]) {
      v <- tryCatch(rlang::eval_tidy(m2[[a]], data = data),
                    error = function(e) NULL)
      if (is.null(v)) next
      other <- .ggcl_aes_var(mapping_plot, a, plot_data)
      if (!is.null(other) && is.data.frame(plot_data)) {
        pv <- plot_data[[other]]
        if (is.numeric(pv) != is.numeric(v)) return(FALSE)
      }
    }
    return(TRUE)
  }
  if (any(used)) {
    ## Partial share: the remaining aesthetics must not be mapped by the plot
    ## to another scale, or the dummy layer would clash with it.
    for (a in keep[!used]) {
      if (!is.null(.ggcl_aes_var(mapping_plot, a, plot_data))) return(FALSE)
    }
    return(TRUE)
  }
  ## Nothing shared: continuous mappings (e.g. a colourbar legend) are only
  ## safe when the plot neither maps that aesthetic nor carries a scale for
  ## it; discrete mappings use the local-palette legend instead.
  all_num <- vapply(keep, function(a) {
    v <- tryCatch(rlang::eval_tidy(m2[[a]], data = data),
                  error = function(e) NULL)
    is.numeric(v)
  }, logical(1))
  if (!all(all_num)) return(FALSE)
  for (a in keep) {
    if (!is.null(.ggcl_aes_var(mapping_plot, a, plot_data))) return(FALSE)
    sc <- tryCatch(plot$scales$get_scales(a), error = function(e) NULL)
    if (!is.null(sc)) return(FALSE)
  }
  TRUE
}

## Pick a non-positional aesthetic the plot does not use yet, to host the
## manual legend via a standard ggplot2 discrete scale.
.anno_pick_manual_aes <- function(plot, n) {
  used <- character(0)
  maps <- c(list(plot$mapping), lapply(plot$layers %||% list(), function(ly) ly$mapping))
  for (m in maps) if (!is.null(m)) used <- c(used, names(m))
  if (!is.null(plot$scales)) {
    for (sc in plot$scales$scales) used <- c(used, sc$aesthetics)
  }
  used <- unique(used)
  cand <- c("linewidth", "alpha", "size", "shape", "linetype")
  if (n > 25L) cand <- setdiff(cand, "shape")
  if (n > 6L) cand <- setdiff(cand, "linetype")
  cand <- setdiff(cand, used)
  if (length(cand)) cand[1] else NA_character_
}

## Manual-colour legends are aggregated per plot and per title: several
## tracks / elements sharing a title (e.g. "group") contribute keys to one
## standard legend instead of each adding a separate legend.  Each key stores
## the style of every geometry that mentions its label (rect, segment, point),
## so one legend key can show e.g. a block + bracket + point together.

## Convert one element's key table to typed columns (flags per geometry).
.anno_keys_typed <- function(keys, type) {
  n <- nrow(keys)
  out <- data.frame(label = as.character(keys$label), stringsAsFactors = FALSE)
  out$has_rect <- rep(type %in% c("rect", "bar"), n)
  out$r_fill <- if (type %in% c("rect", "bar")) keys$fill else rep(NA, n)
  out$r_colour <- if (type %in% c("rect", "bar")) keys$colour else rep(NA, n)
  out$r_linewidth <- if (type %in% c("rect", "bar")) keys$linewidth else rep(NA, n)
  out$r_linetype <- if (type %in% c("rect", "bar")) keys$linetype else rep(NA, n)
  out$r_alpha <- if (type %in% c("rect", "bar")) as.numeric(keys$alpha) else rep(NA_real_, n)
  out$has_point <- rep(identical(type, "point"), n)
  out$p_colour <- if (identical(type, "point")) keys$colour else rep(NA, n)
  out$p_fill <- if (identical(type, "point")) keys$fill else rep(NA, n)
  out$p_shape <- if (identical(type, "point")) keys$shape else rep(NA, n)
  out$p_size <- if (identical(type, "point")) keys$size else rep(NA, n)
  out$p_alpha <- if (identical(type, "point")) as.numeric(keys$alpha) else rep(NA_real_, n)
  out$p_stroke <- if (identical(type, "point")) keys$stroke else rep(NA, n)
  out$has_segment <- rep(identical(type, "segment"), n)
  out$s_colour <- if (identical(type, "segment")) keys$colour else rep(NA, n)
  out$s_linewidth <- if (identical(type, "segment")) keys$linewidth else rep(NA, n)
  out$s_linetype <- if (identical(type, "segment")) keys$linetype else rep(NA, n)
  out$s_alpha <- if (identical(type, "segment")) as.numeric(keys$alpha) else rep(NA_real_, n)
  out
}

## Merge new typed keys into an existing legend table (by label).
.anno_merge_typed_keys <- function(a, b) {
  for (j in seq_len(nrow(b))) {
    i <- match(b$label[j], a$label)
    if (is.na(i)) {
      a <- rbind(a, b[j, , drop = FALSE])
      next
    }
    bj <- b[j, , drop = FALSE]
    if (isTRUE(bj$has_rect) && !isTRUE(a$has_rect[i])) {
      a$has_rect[i] <- TRUE
      for (nm in c("r_fill", "r_colour", "r_linewidth", "r_linetype", "r_alpha")) {
        a[[nm]][i] <- bj[[nm]][1]
      }
    }
    if (isTRUE(bj$has_point) && !isTRUE(a$has_point[i])) {
      a$has_point[i] <- TRUE
      for (nm in c("p_colour", "p_fill", "p_shape", "p_size", "p_alpha", "p_stroke")) {
        a[[nm]][i] <- bj[[nm]][1]
      }
    }
    if (isTRUE(bj$has_segment) && !isTRUE(a$has_segment[i])) {
      a$has_segment[i] <- TRUE
      for (nm in c("s_colour", "s_linewidth", "s_linetype", "s_alpha")) {
        a[[nm]][i] <- bj[[nm]][1]
      }
    }
  }
  rownames(a) <- NULL
  a
}

## Register the manual legend keys of one element on the plot.
.anno_register_manual_keys <- function(plot, keys, type) {
  title <- keys$title[1] %||% "group"
  typed <- .anno_keys_typed(keys, type)
  reg <- plot$ggutils_anno_manual_legends %||% list()
  idx <- which(vapply(reg, function(e) identical(e$title, title), logical(1)))
  if (!length(idx)) {
    reg[[length(reg) + 1L]] <- list(title = title, keys = typed)
  } else {
    reg[[idx[1L]]]$keys <- .anno_merge_typed_keys(reg[[idx[1L]]]$keys, typed)
  }
  plot$ggutils_anno_manual_legends <- reg
  plot
}

## A composite key grob: standard gTree plus explicit zero width / height
## attributes.  ggplot2 4.0 `set_key_size()` otherwise derives the key size
## from the key data's linewidth / size (a mapped host aesthetic such as
## linewidth = 1..n would stretch keys into huge rectangles); zero attributes
## keep the native legend.key.size square while the children draw normally.
.anno_key_grob <- function(grobs) {
  g <- do.call(grid::grobTree, grobs)
  attr(g, "width") <- 0
  attr(g, "height") <- 0
  g
}

## Composite key glyph: rect / segment / point layers recorded for this label.
.anno_manual_legend_geom_combined <- function(aes_used, vals, keys) {
  draw_key_fn <- function(data, params, size) {
    v <- data[[aes_used]][1]
    i <- which.min(abs(vals - v))
    k <- keys[i, , drop = FALSE]
    grobs <- list()
    if (isTRUE(k$has_rect)) {
      grobs[[length(grobs) + 1L]] <- ggplot2::draw_key_polygon(
        data.frame(fill = k$r_fill[1], colour = k$r_colour[1],
                   linewidth = k$r_linewidth[1], linetype = k$r_linetype[1],
                   alpha = k$r_alpha[1], stringsAsFactors = FALSE),
        params, size
      )
    }
    if (isTRUE(k$has_segment)) {
      grobs[[length(grobs) + 1L]] <- ggplot2::draw_key_path(
        data.frame(colour = k$s_colour[1], linewidth = k$s_linewidth[1],
                   linetype = k$s_linetype[1], alpha = k$s_alpha[1],
                   stringsAsFactors = FALSE),
        params, size
      )
    }
    if (isTRUE(k$has_point)) {
      grobs[[length(grobs) + 1L]] <- ggplot2::draw_key_point(
        data.frame(shape = k$p_shape[1], size = k$p_size[1],
                   colour = k$p_colour[1], fill = k$p_fill[1],
                   alpha = k$p_alpha[1], stroke = k$p_stroke[1],
                   stringsAsFactors = FALSE),
        params, size
      )
    }
    if (!length(grobs)) return(grid::nullGrob())
    .anno_key_grob(grobs)
  }
  ggplot2::ggproto(
    "GeomAnnoLegendManual",
    ggplot2::Geom,
    required_aes = character(0),
    default_aes = ggplot2::aes(fill = NA, colour = NA, shape = 19, size = 2.5,
                               linewidth = 0.5, linetype = 1, alpha = NA,
                               stroke = 0.5, width = 0.5, height = 0.5),
    draw_panel = function(data, panel_params, coord, ...) grid::nullGrob(),
    draw_key = draw_key_fn
  )
}

## Build one legend layer + discrete manual scale for an aggregated entry.
.anno_build_manual_legend <- function(plot, entry) {
  keys <- entry$keys
  k <- nrow(keys)
  aes_used <- .anno_pick_manual_aes(plot, k)
  if (is.na(aes_used)) {
    cli::cli_warn(
      "No unused aesthetic is available to host the manual-colour legend; no legend was added."
    )
    return(NULL)
  }
  vals <- if (identical(aes_used, "alpha")) {
    seq_len(k) / (k + 1)
  } else {
    seq_len(k)
  }
  scale_fn <- switch(
    aes_used,
    linewidth = ggplot2::scale_linewidth_manual,
    alpha = ggplot2::scale_alpha_manual,
    size = ggplot2::scale_size_manual,
    shape = ggplot2::scale_shape_manual,
    linetype = ggplot2::scale_linetype_manual
  )
  ncol <- if (k > 10L) 3L else if (k > 5L) 2L else 1L
  sc <- scale_fn(
    values = vals, breaks = keys$label, labels = keys$label,
    name = entry$title %||% "group",
    guide = ggplot2::guide_legend(ncol = ncol)
  )
  geom <- .anno_manual_legend_geom_combined(aes_used, vals, keys)
  leg_data <- data.frame(.legend_key = factor(keys$label, levels = keys$label))
  mapping <- ggplot2::aes(.legend_key)
  names(mapping) <- aes_used
  legend_aes <- c("fill", "colour", "shape", "size", "alpha", "linetype",
                  "linewidth")
  show_legend <- stats::setNames(rep(FALSE, length(legend_aes)), legend_aes)
  show_legend[aes_used] <- TRUE
  layer <- ggplot2::layer(
    geom = geom,
    stat = "Identity",
    position = "identity",
    data = leg_data,
    mapping = mapping,
    show.legend = show_legend,
    inherit.aes = FALSE,
    params = list()
  )
  ## Mark our dummy legend layers / scales so a rebuild can remove only them.
  attr(layer, "ggutils_anno_manual") <- TRUE
  attr(sc, "ggutils_anno_manual") <- TRUE
  list(layer = layer, scale = sc, aes = aes_used)
}

## Rebuild the combined manual legends after a track has registered its keys.
.anno_refresh_manual_legends <- function(plot) {
  if (length(plot$layers)) {
    drop <- vapply(plot$layers, function(ly) {
      isTRUE(attr(ly, "ggutils_anno_manual"))
    }, logical(1))
    if (any(drop)) plot$layers <- plot$layers[!drop]
  }
  if (!is.null(plot$scales)) {
    scs <- plot$scales$scales
    old_hosts <- plot$ggutils_anno_manual_hosts %||% character(0)
    drop <- vapply(scs, function(sc) {
      isTRUE(attr(sc, "ggutils_anno_manual")) ||
        any(sc$aesthetics %in% old_hosts)
    }, logical(1))
    if (any(drop)) plot$scales$scales <- scs[!drop]
  }
  reg <- plot$ggutils_anno_manual_legends %||% list()
  hosts <- character(0)
  for (entry in reg) {
    bl <- .anno_build_manual_legend(plot, entry)
    if (is.null(bl)) next
    plot$layers <- c(plot$layers, list(bl$layer))
    plot <- ggplot2::ggplot_add(bl$scale, plot)
    hosts <- c(hosts, bl$aes)
  }
  plot$ggutils_anno_manual_hosts <- hosts
  plot
}

## Append the legend-only layers / scales to the plot (called from ggplot_add()).
## Handles mapped aesthetics (`aes(fill = group)`), constant colour vectors and
## single constant colours with `group` labels.
.anno_add_legends <- function(plot, track) {
  seen <- character(0)
  for (elem in track$elements) {
    if (!elem$type %in% c("rect", "bar", "point", "segment")) next
    if (!isTRUE(elem$params$show.legend)) next
    m <- elem$mapping
    keep <- character(0)
    if (!is.null(m) && length(m)) {
      keep <- intersect(names(m), .anno_legend_aes(elem$type))
      keep <- keep[!vapply(keep, function(a) !is.null(elem$params[[a]]), logical(1))]
    }
    if (length(keep)) {
      m2 <- m[keep]
      data <- elem$data %||% .anno_plot_data(plot)
      if (!is.data.frame(data)) {
        if (!.anno_legend_share(plot, elem, keep, m2, data)) next
        cli::cli_abort(
          "The plot has no data frame; supply {.arg data} to the annotation element to show its legend."
        )
      }
      if (!.anno_legend_share(plot, elem, keep, m2, data)) {
        keys <- .anno_local_legend_keys(elem, keep, m2, plot)
        if (is.null(keys)) next
        msig <- .anno_keys_sig(paste("local", elem$type), keys)
        if (msig %in% seen) next
        seen <- c(seen, msig)
        plot <- .anno_register_manual_keys(plot, keys, elem$type)
        next
      }
      sig <- paste(
        elem$type,
        paste(sort(keep), collapse = ","),
        paste(vapply(m2, function(q) rlang::as_label(q), character(1)),
              collapse = "|"),
        paste(names(data), collapse = ","),
        sep = "::"
      )
      if (sig %in% seen) next
      seen <- c(seen, sig)
      plot$layers <- c(plot$layers, list(.anno_legend_layer(elem, m2, data)))
      next
    }
    keys <- .anno_manual_keys(elem, track, plot)
    if (is.null(keys)) next
    msig <- .anno_keys_sig(paste("manual", elem$type), keys)
    if (msig %in% seen) next
    seen <- c(seen, msig)
    plot <- .anno_register_manual_keys(plot, keys, elem$type)
  }
  .anno_refresh_manual_legends(plot)
}
