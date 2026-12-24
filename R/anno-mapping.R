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
.anno_map_continuous <- function(vals, domain = vals) {
  ramp <- grDevices::colorRampPalette(c(
    "#440154", "#414487", "#2A788E", "#22A884", "#7AD151", "#FDE725"
  ))(256)
  rng <- range(domain, na.rm = TRUE)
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
.anno_plot_mapping <- function(plot) .ggcl_plot_mapping(plot)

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
  .ggcl_aes_var(list(key = q), "key", data)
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

.anno_local_map <- function(aes, vals, domain = vals) {
  if (aes == "label") return(as.character(vals))
  if (aes %in% c("size", "alpha", "linewidth", "linetype", "shape")) {
    if (is.numeric(vals)) return(vals)
    lv <- .anno_levels(domain)
    idx <- match(as.character(vals), lv)
    if (aes == "shape") {
      pal <- .anno_shape_pal(length(lv))
      return(pal[idx])
    }
    return(idx)
  }
  ## colour / fill
  if (is.numeric(vals)) return(.anno_map_continuous(vals, domain))
  lv <- .anno_levels(domain)
  pal <- .anno_pal(length(lv))
  pal[match(as.character(vals), lv)]
}

## Map one aesthetic column.  `inherit = "auto"` reuses the plot's trained
## scale only when the plot maps the same column to the same aesthetic;
## otherwise the default palette is used.
## Use all levels for the local palette, even if a panel contains just one.
.anno_map_aes <- function(aes, vals, col, plot, built, inherit, domain = vals) {
  if (aes == "value") return(vals)
  if (aes == "label") return(as.character(vals))
  if (identical(inherit, FALSE)) return(.anno_local_map(aes, vals, domain))
  sc <- tryCatch(built$plot$scales$get_scales(aes), error = function(e) NULL)
  can_share <- !is.null(sc) && .anno_scale_compatible(sc, vals) &&
    (isTRUE(inherit) || (!is.null(col) && .anno_plot_uses(plot, aes, col)))
  if (can_share) {
    mapped <- tryCatch(sc$map(sc$transform(vals)), error = function(e) NULL)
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
  .anno_local_map(aes, vals, domain)
}
