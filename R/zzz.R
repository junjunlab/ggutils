## NSE data-mask column used by the manual legend helper layers.
utils::globalVariables(".legend_key")

## A few ggplot2 4 internals have no public API; resolve them via the
## namespace at call time instead of the `:::` operator (which CRAN flags).
.gg2_internal <- function(name) utils::getFromNamespace(name, "ggplot2")

## S3 methods used by grid have to be registered explicitly because `grid`
## only knows about its own classes.
.onLoad <- function(libname, pkgname) {
  registerS3method(
    "makeContent", "ggse_smart_labels",
    makeContent.ggse_smart_labels,
    envir = asNamespace("grid")
  )
  registerS3method(
    "makeContent", "ggutils_cluster_tree",
    makeContent.ggutils_cluster_tree,
    envir = asNamespace("grid")
  )
  registerS3method(
    "makeContent", "ggutils_anno_rotrect",
    makeContent.ggutils_anno_rotrect,
    envir = asNamespace("grid")
  )
  registerS3method(
    "makeContent", "ggutils_anno_text",
    makeContent.ggutils_anno_text,
    envir = asNamespace("grid")
  )
  registerS3method(
    "makeContent", "ggutils_anno_roundrect",
    makeContent.ggutils_anno_roundrect,
    envir = asNamespace("grid")
  )
  registerS3method(
    "makeContent", "ggutils_anno_bracket",
    makeContent.ggutils_anno_bracket,
    envir = asNamespace("grid")
  )
  registerS3method(
    "makeContent", "ggutils_anno_cross",
    makeContent.ggutils_anno_cross,
    envir = asNamespace("grid")
  )
  registerS3method(
    "makeContent", "ggutils_anno_zoom_conn",
    makeContent.ggutils_anno_zoom_conn,
    envir = asNamespace("grid")
  )
}

.onUnload <- function(libpath) {
  ## nothing to clean up currently
  invisible(NULL)
}
