#' Tree / dendrogram annotation element
#'
#' Draws a hierarchical clustering dendrogram inside an [anno_track()].  `x`
#' can be an [stats::hclust()] object, a [stats::dist()] object, a matrix /
#' data frame, or a list of `hclust` objects.  When a matrix or data frame is
#' supplied the clustering is computed automatically: rows are clustered on
#' left / right tracks and columns on top / bottom tracks (override with
#' `by`).  Use `group` to cluster each group separately and draw a forest.
#'
#' @param x An `hclust` object, a `dist` object, a matrix / data frame, or a
#'   list of `hclust` objects.  If `NULL` (and `data` is `NULL`), the clustering
#'   matrix is derived automatically from the plot's own data and aesthetic
#'   mapping (same as [scale_y_cluster()] without `data`).
#' @param data Alias for `x` when supplying a matrix or data frame.
#' @param method Clustering method passed to [stats::hclust()] when `x` is not
#'   already an `hclust` (default `"complete"`).
#' @param dist_method Distance method passed to [stats::dist()] (default
#'   `"euclidean"`).
#' @param by Which margin of a matrix / data frame to cluster: `"auto"`
#'   (default) clusters rows on left / right tracks and columns on top /
#'   bottom tracks; `"rows"` / `"cols"` set it explicitly.
#' @param group Optional grouping vector for a matrix / data frame (or names
#'   for a list of `hclust` objects).  Each group is clustered separately and
#'   drawn as its own tree.  When `x` is `NULL` (matrix derived from the plot),
#'   `group` can be a single column name in the plot data, looked up per focal
#'   category automatically.
#' @param colours Tree colour(s): a single colour, one colour per tree, or a
#'   named vector matched to the group / list names.
#' @param leaf_pos Optional named numeric vector of leaf positions in npc
#'   along the focal axis.  By default leaf labels are matched to the discrete
#'   axis categories of the panel, including categories without ticks.
#' @param linewidth Line width of the tree branches in points (matching
#'   [scale_y_cluster()]'s `lwd`; default `0.7`).
#' @param padding Fraction of the track thickness kept free at the far side
#'   (default `0.05`).
#' @param reorder If `TRUE` (default), reorder the focal discrete axis to the
#'   clustering leaf order. The original axis settings are preserved. Extra
#'   categories follow the ordered leaves and trigger a warning. Use
#'   `FALSE` when the axis order is already fixed or when `leaf_pos` is used.
#'
#' @return An annotation element to be passed to [anno_track()].
#' @seealso [anno_track()], [anno_plot()], [anno_segment()]
#' @family annotation tracks
#' @export
#' @examples
#' library(ggplot2)
#' df <- data.frame(cat = factor(paste0("C", 1:6)), value = c(3, 6, 2, 8, 5, 1))
#' p <- ggplot(df, aes(value, cat)) + geom_col(orientation = "y")
#' p + anno_track("left", height = 1.5,
#'   anno_tree(matrix(c(3, 6, 2, 8, 5, 1), ncol = 1,
#'                    dimnames = list(levels(df$cat), "value")),
#'             method = "ward.D2")
#' )
anno_tree <- function(x = NULL, data = NULL,
                      method = "complete", dist_method = "euclidean",
                      by = c("auto", "rows", "cols"),
                      group = NULL, colours = NULL, leaf_pos = NULL,
                      linewidth = 0.7, padding = 0.05,
                      reorder = TRUE) {
  by <- match.arg(by)
  if (!is.null(x) && !is.null(data)) {
    cli::cli_abort("Supply only one of {.arg x} and {.arg data}.")
  }
  obj <- x %||% data
  if (!is.null(obj)) {
    if (is.list(obj) && !inherits(obj, "hclust") && !is.data.frame(obj)) {
      ok <- vapply(obj, inherits, logical(1), what = "hclust")
      if (!all(ok)) {
        cli::cli_abort("A list passed to {.arg x} must contain only {.cls hclust} objects.")
      }
    } else if (!inherits(obj, "hclust") && !inherits(obj, "dist") &&
               !is.matrix(obj) && !is.data.frame(obj)) {
      cli::cli_abort("{.arg x} must be an {.cls hclust}, {.cls dist}, matrix, data frame or a list of {.cls hclust} objects.")
    }
  }

  if (!is.character(method) || length(method) != 1L || is.na(method)) {
    cli::cli_abort("{.arg method} must be a single string.")
  }
  if (!is.character(dist_method) || length(dist_method) != 1L || is.na(dist_method)) {
    cli::cli_abort("{.arg dist_method} must be a single string.")
  }
  if (!is.null(colours)) {
    if (!is.character(colours) || anyNA(colours)) {
      cli::cli_abort("{.arg colours} must be a character vector without {.code NA}.")
    }
  }
  if (!is.null(leaf_pos)) {
    if (!is.numeric(leaf_pos) || is.null(names(leaf_pos)) ||
        any(!is.finite(leaf_pos))) {
      cli::cli_abort("{.arg leaf_pos} must be a named numeric vector.")
    }
  }
  if (!is.numeric(linewidth) || length(linewidth) != 1L ||
      !is.finite(linewidth) || linewidth <= 0) {
    cli::cli_abort("{.arg linewidth} must be a single positive number.")
  }
  if (!is.numeric(padding) || length(padding) != 1L || !is.finite(padding) ||
      padding < 0 || padding >= 1) {
    cli::cli_abort("{.arg padding} must be a number in [0, 1).")
  }
  if (!is.logical(reorder) || length(reorder) != 1L || is.na(reorder)) {
    cli::cli_abort("{.arg reorder} must be {.code TRUE} or {.code FALSE}.")
  }
  by <- if (is.null(obj)) "rows" else by
  params <- list(x = obj, method = method, dist_method = dist_method,
                 by = by, group = group, colours = colours,
                 leaf_pos = leaf_pos, linewidth = as.numeric(linewidth),
                 padding = as.numeric(padding), reorder = reorder)
  .anno_new_elem("tree", NULL, NULL, params, FALSE, "auto")
}
