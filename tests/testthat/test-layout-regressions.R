test_that("default ranges and empty inputs work for both layout helpers", {
  for (fn in list(smart_align, box_arrange)) {
    expect_equal(fn(1, 2), data.frame(start = 1, end = 2))
    expect_equal(nrow(fn(numeric(), numeric())), 0L)
    expect_error(fn(2, 1), "end")
    expect_error(fn(numeric(), numeric(), c(1, 0)), "range")
  }
})

test_that("selector callbacks, uneven widths and radial rotation preserve identities", {
  expect_error(.ggse_selection(function(x, pos) 4L, letters[1:3]), "indices")
  expect_error(.ggse_selection(c(TRUE, FALSE, NA), letters[1:3]), "NA")
  expect_error(.ggse_selection(1.5, letters[1:3]), "indices")
  expect_equal(.ggse_even_subset(1:5, c(1, 1, 100, 1, 1), 0, 4)$keep, c(1, 2, 4, 5))
  pos <- c(0.7, 0.1, 0.3)
  expect_equal(.ggse_theta_spread(pos, rep(0.01, 3))$pos, pos)
})

test_that("cluster methods propagate to the guide and ordered linkage", {
  m <- matrix(c(1, 2, 5, 10), ncol = 1, dimnames = list(LETTERS[1:4], NULL))
  for (method in .ggcl_methods) {
    sc <- scale_x_cluster(m, method = method, free = TRUE)
    expect_identical(sc$guide$params$method, method)
    ord <- .ggcl_ordered_hclust(m, method)
    expect_equal(ord$height, stats::hclust(stats::dist(m), method)$height)
    expect_identical(ord$order, 1:4)
  }
})

test_that("tree ordering preserves custom labels, position and extra categories", {
  d <- data.frame(x = LETTERS[1:4], y = 1:4)
  m <- matrix(c(1, 2, 5), ncol = 1, dimnames = list(LETTERS[1:3], NULL))
  p <- ggplot(d, aes(x, y)) + geom_point() +
    scale_x_discrete(labels = tolower, position = "top")
  q <- p + anno_track("top", anno_tree(stats::hclust(stats::dist(m))))
  expect_warning(b <- ggplot_build(q), "absent")
  v <- b$layout$panel_params[[1]]$x
  expect_identical(v$position, "top")
  expect_equal(as.character(v$get_labels()), c("c", "a", "b", "d"))
  expect_false(anyNA(b$data[[1]]$x))
  expect_equal(as.character(ggplot_build(p)$layout$panel_params[[1]]$x$get_labels()), letters[1:4])
})

test_that("equal arc length, degenerate ranges and endpoint pairing", {
  pp <- list(x.range = c(0, 1), y.range = c(0, 1))
  for (start in c(0, 90, 180)) {
    fr <- .ggspiral_frame(pp, coord_spiral(start = start, turns = 3, scale_by = "curve"))
    theta <- .ggspiral_theta(seq(0, 1, length.out = 11), fr)
    expect_equal(theta[c(1, 11)], c(fr$theta0, fr$theta1))
    arcs <- vapply(1:10, function(i) {
      stats::integrate(function(t) sqrt((fr$inner + fr$gap * (t - fr$theta0))^2 +
                                          fr$gap^2), theta[i], theta[i + 1])$value
    }, numeric(1))
    expect_equal(arcs, rep(mean(arcs), 10))
  }
  fr <- .ggspiral_frame(pp, coord_spiral(reverse = TRUE))
  expect_equal(.ggspiral_y(c(0, 1), fr), c(1, 0))
  segment <- data.frame(x = 0, y = 0, xend = 0.25, yend = 1)
  tr <- .ggspiral_transform_position(segment, fr)
  end <- .ggspiral_xy(segment$xend, segment$yend, fr)
  expect_equal(c(tr$xend, tr$yend), c(end$x, end$y))
  fr$xr <- c(1, 1)
  expect_true(is.finite(.ggspiral_theta(1, fr)))
})
