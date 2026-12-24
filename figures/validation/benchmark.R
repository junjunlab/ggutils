# Run Rscript --vanilla figures/validation/benchmark.R from 0.0.5.
# The two versions must be sibling directories. No package installation needed.
load_version <- function(path) {
  e <- new.env()
  files <- c("smart-align.R", "box-arrange.R", "auto-cluster-data.R",
             "guide-axis-cluster.R", "utils.R")
  for (f in files) sys.source(file.path(path, "R", f), envir = e)
  e
}
original <- load_version("../0.0.4")
current <- load_version(".")
set.seed(20261224)
run_case <- function(e, x) {
  n <- length(x)
  m <- matrix(x, ncol = 1)
  a <- x * 0.001
  b <- a + 0.5 / n
  gc()
  start <- proc.time()[[3]]
  hc <- e$.ggcl_ordered_hclust(m, "complete")
  mid <- proc.time()[[3]]
  boxes <- e$box_arrange(a, b, c(0, 1))
  end <- proc.time()[[3]]
  list(tree = hc, boxes = boxes, elapsed = c(mid - start, end - mid))
}
invisible(run_case(original, 1:10))
invisible(run_case(current, 1:10))
for (n in c(200, 400, 800)) {
  x <- seq(0, 1, length.out = n)
  times <- replicate(5, {
    old <- run_case(original, x)
    new <- run_case(current, x)
    stopifnot(isTRUE(all.equal(old$tree, new$tree)),
              isTRUE(all.equal(old$boxes, new$boxes)))
    c(old$elapsed, new$elapsed)
  })
  cat(n, "rows, median seconds (old tree, old boxes, new tree, new boxes):",
      apply(times, 1, median), "\n")
}
for (i in seq_len(50)) {
  m <- matrix(rnorm(sample(3:40, 1) * 5), ncol = 5)
  for (method in c("single", "complete", "average")) {
    new <- current$.ggcl_ordered_hclust(m, method)
    old <- original$.ggcl_ordered_hclust(m, method)
    stopifnot(identical(new$merge, old$merge))
  }
}
cat("150 random merge matrices matched.\n")

# Cumulative bytes allocated in R, measured separately from timings.
if (isTRUE(capabilities("profmem"))) {
  allocated <- function(e, m) {
    path <- tempfile()
    on.exit(unlink(path))
    Rprofmem(path)
    tryCatch(e$.ggcl_ordered_hclust(m, "complete"), finally = Rprofmem(NULL))
    lines <- readLines(path, warn = FALSE)
    sum(as.numeric(sub(" .*", "", grep("^[0-9]+ ", lines, value = TRUE)))) / 1024^2
  }
  m <- matrix(seq(0, 1, length.out = 800), ncol = 1)
  cat("800 rows, cumulative allocation in MiB (old tree, new tree):",
      allocated(original, m), allocated(current, m), "\n")
}
