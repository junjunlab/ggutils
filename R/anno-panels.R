## Named conditions match jointly. An unnamed vector selects any facet value.
.anno_validate_panel <- function(panel) {
  if (is.factor(panel)) panel <- as.character(panel)
  if (is.null(panel)) return(NULL)
  if (!is.list(panel) && !is.character(panel)) {
    cli::cli_abort("{.arg panel} must be a character vector or a named list.")
  }
  nm <- names(panel)
  if ((is.list(panel) && is.null(nm)) || anyNA(nm) ||
      any(!nzchar(nm)) || anyDuplicated(nm)) {
    cli::cli_abort("Named {.arg panel} entries need unique, non-empty names.")
  }
  if (!length(panel) || any(vapply(panel, function(x) {
    !length(x) || !is.atomic(x) || anyNA(x)
  }, logical(1)))) {
    cli::cli_abort("{.arg panel} cannot be empty or contain {.code NA}.")
  }
  panel
}

.anno_facets <- function(built) {
  meta <- built$layout$layout
  meta[setdiff(names(meta), c("PANEL", "ROW", "COL", "SCALE_X", "SCALE_Y", "COORD"))]
}

.anno_panel_mask <- function(meta, panel) {
  if (!is.null(names(panel))) {
    if (!all(names(panel) %in% names(meta))) return(rep(FALSE, nrow(meta)))
    return(Reduce(`&`, lapply(names(panel), function(nm) {
      as.character(meta[[nm]]) %in% as.character(panel[[nm]])
    })))
  }
  Reduce(`|`, lapply(meta, function(x) as.character(x) %in% panel))
}

.anno_selected_panels <- function(built, panel) {
  n <- length(built$layout$panel_params)
  if (is.null(panel)) return(rep(TRUE, n))
  meta <- .anno_facets(built)
  if (!ncol(meta)) {
    cli::cli_warn("The plot is not facetted; {.arg panel} is ignored.")
    return(rep(TRUE, n))
  }
  sel <- rep(FALSE, n)
  sel[as.integer(built$layout$layout$PANEL)] <- .anno_panel_mask(meta, panel)
  if (!any(sel)) cli::cli_warn("No panel matches {.arg panel} = {.val {panel}}.")
  sel
}

## A table without facet columns is shared across panels, like a ggplot layer.
.anno_panel_rows <- function(data, built, panel) {
  facets <- .anno_facets(built)
  cols <- intersect(names(facets), names(data))
  keep <- rep(TRUE, nrow(data))
  if (!length(cols) || is.null(panel)) return(keep)
  i <- match(panel, as.integer(built$layout$layout$PANEL))
  for (nm in cols) {
    val <- as.character(facets[[nm]][i])
    if (!identical(val, "(all)")) keep <- keep & as.character(data[[nm]]) %in% val
  }
  keep
}
