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
  if (anyNA(group)) cli::cli_abort("Tree {.arg group} cannot contain {.code NA}.")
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
  trees <- p$trees %||% .anno_tree_hclusts(p, horiz)
  ordered <- function(h) h$labels[h$order]
  if (is.null(p$group) || !(is.matrix(p$x) || is.data.frame(p$x))) {
    return(unlist(lapply(trees, ordered), use.names = FALSE))
  }
  by <- p$by
  if (by == "auto") by <- if (horiz) "cols" else "rows"
  labs <- if (by == "cols") colnames(p$x) else rownames(p$x)
  group <- p$group
  g <- as.character(group)
  lev <- if (is.factor(group)) intersect(levels(group), g) else unique(g)
  unlist(lapply(lev, function(id) {
    if (is.null(trees[[id]])) labs[g == id] else ordered(trees[[id]])
  }), use.names = FALSE)
}

## Resolve a tree element: compute hclust objects when data is supplied, map
## leaf labels to panel npc positions, and return right-angle segments in
## (u, v) tree space (u along the focal axis, v = height fraction away from
## the panel).  The grob maps u / v to the actual cell orientation.
.anno_resolve_tree <- function(elem, view, horiz) {
  p <- elem$params
  hcs <- p$trees %||% .anno_tree_hclusts(p, horiz)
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
    brks <- as.character(view$get_limits())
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
