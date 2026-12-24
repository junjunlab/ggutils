## NSE data-mask column used by the manual legend helper layers.
utils::globalVariables(".legend_key")

## Keep non-exported ggplot2 dependencies behind one diagnostic.
.gg2_internal <- function(name) {
  ns <- asNamespace("ggplot2")
  if (!exists(name, envir = ns, inherits = FALSE)) {
    version <- as.character(utils::packageVersion("ggplot2"))
    cli::cli_abort("ggplot2 {version} does not provide {.code {name}} required by ggutils.")
  }
  get(name, envir = ns, inherits = FALSE)
}
