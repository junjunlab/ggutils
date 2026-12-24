## For a stacked bar (discrete focal axis + discrete fill/colour + numeric
## other axis holding the stacked value), reshape into a
## focal-category x fill-category matrix so clustering uses the composition
## columns rather than the mean/sd/median of the stacked values.
.anno_tree_stacked_matrix <- function(data, mapping, focal) {
  other <- if (focal == "x") "y" else "x"
  fv <- .ggcl_aes_var(mapping, focal, data)
  ov <- .ggcl_aes_var(mapping, other, data)
  if (is.null(fv) || is.null(ov)) return(NULL)
  if (!is.numeric(data[[ov]])) return(NULL)
  gv <- NULL
  for (a in c("fill", "colour", "color")) {
    v <- .ggcl_aes_var(mapping, a, data)
    if (!is.null(v) && !is.numeric(data[[v]])) { gv <- v; break }
  }
  if (is.null(gv)) return(NULL)
  m <- tapply(data[[ov]], list(as.character(data[[fv]]), as.character(data[[gv]])), mean)
  m <- matrix(as.numeric(m), nrow = nrow(m), dimnames = dimnames(m))
  if (anyNA(m)) {
    rm <- rowMeans(m, na.rm = TRUE); rm[!is.finite(rm)] <- 0
    for (j in seq_len(ncol(m))) {
      na <- is.na(m[, j]); if (any(na)) m[na, j] <- rm[na]
    }
  }
  m
}

## When `anno_tree()` is called without `x` / `data`, derive the clustering
## matrix from the plot's own data and aesthetic mapping (same machinery as
## `scale_x_cluster()` / `scale_y_cluster()` without `data`).  The derived
## matrix always has the focal categories as rows, so `by` becomes "rows".
.anno_tree_fill_from_plot <- function(object, plot) {
  for (i in seq_along(object$elements)) {
    el <- object$elements[[i]]
    if (!identical(el$type, "tree") || !is.null(el$params$x)) next
    horiz <- object$side %in% c("top", "bottom")
    flipped <- inherits(plot$coordinates, "CoordFlip")
    focal <- if (horiz) {
      if (flipped) "y" else "x"
    } else {
      if (flipped) "x" else "y"
    }
    data <- .anno_plot_data(plot)
    mapping <- .anno_plot_mapping(plot)
    stacked <- .anno_tree_stacked_matrix(data, mapping, focal)
    if (!is.null(stacked)) {
      derived <- list(mat = stacked)
    } else {
      derived <- .ggcl_data_from_plot(data = data, mapping = mapping,
                                      focal = focal, value = NULL)
    }
    object$elements[[i]]$params$x <- derived$mat
    object$elements[[i]]$params$by <- "rows"
    ## `group` can be a column name in the plot data: look up one group value
    ## per focal category (in the derived matrix's row order).
    grp <- object$elements[[i]]$params$group
    if (is.character(grp) && length(grp) == 1L && grp %in% names(data)) {
      fv <- .ggcl_aes_var(mapping, focal, data)
      if (!is.null(fv)) {
        key <- as.character(data[[fv]])
        val <- as.character(data[[grp]])
        object$elements[[i]]$params$group <- unname(val[match(rownames(derived$mat), key)])
      }
    }
  }
  object
}

## Apply `anno_tree(reorder = TRUE)` by setting the focal discrete axis limits
## to the clustering leaf order.  A track element cannot change scales while
## resolving, so this runs when the track is added to the plot.
.anno_set_tree_axis_order <- function(plot, aes, limits) {
  sc <- plot$scales$get_scales(aes)
  if (!is.null(sc) && !inherits(sc, "ScaleDiscrete")) {
    cli::cli_warn(
      "anno_tree(reorder = TRUE) needs a discrete {aes} axis; use reorder = FALSE."
    )
    return(plot)
  }
  new <- if (!is.null(sc)) sc$clone() else if (identical(aes, "x")) {
    ggplot2::scale_x_discrete()
  } else {
    ggplot2::scale_y_discrete()
  }
  original <- new$limits
  force(limits)
  warned <- FALSE
  new$limits <- function(values) {
    allowed <- if (is.function(original)) original(values) else original %||% values
    extra <- setdiff(allowed, limits)
    if (length(extra) && !warned) {
      warned <<- TRUE
      cli::cli_warn("Keeping {length(extra)} axis value{?s} absent from {.fn anno_tree} after the ordered leaves.")
    }
    c(intersect(limits, allowed), extra)
  }
  suppressMessages(plot + new)
}

.anno_tree_reorder_plot <- function(plot, track) {
  if (!length(track$elements)) return(plot)
  horiz <- track$side %in% c("top", "bottom")
  flipped <- inherits(plot$coordinates, "CoordFlip")
  focal_aes <- if (horiz) {
    if (flipped) "y" else "x"
  } else {
    if (flipped) "x" else "y"
  }
  for (el in track$elements) {
    if (!identical(el$type, "tree")) next
    p <- el$params
    if (!isTRUE(p$reorder) || !is.null(p$leaf_pos)) next
    leaf_order <- .anno_tree_leaf_order(p, horiz)
    if (!length(leaf_order)) next
    limits <- leaf_order
    plot <- .anno_set_tree_axis_order(plot, focal_aes, limits)
  }
  plot
}
