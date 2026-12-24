resolved_track <- function(plot) attr(ggplot_build(plot), "ggutils_anno")[[1L]]
resolved_element <- function(plot) resolved_track(plot)$panels[[1L]][[1L]]

test_that("zoom isolates layer data and preserves main colour limits", {
  d <- data.frame(x = 1:4, y = 1:4, g = rep(c("a", "b"), each = 2))
  p <- ggplot(d, aes(x, y, colour = y)) + geom_point(data = d) +
    scale_colour_gradient(low = "red", high = "green") + facet_wrap(~g) +
    anno_track("right", anno_zoom(xlim = c(1, 4)))
  b <- ggplot_build(p)
  panels <- attr(b, "ggutils_anno")[[1]]$panels
  expect_identical(p$layers[[1]]$data, d)
  expect_identical(ggplot_build(p)$data[[1]]$x, b$data[[1]]$x)
  for (i in 1:2) {
    inset <- panels[[i]][[1]]
    expect_equal(nrow(inset$zoom_plot$layers[[1]]$data), 2L)
    expect_equal(inset$zoom_built$data[[1]]$colour,
                 b$data[[1]]$colour[as.integer(b$data[[1]]$PANEL) == i])
    expect_true(length(inset$axes_data$x$label) > 0)
  }
  expect_s3_class(ggplot_gtable(b), "gtable")
  expect_identical(p$layers[[1]]$data, d)
})

test_that("track and zoom selectors match complete facet combinations", {
  d <- expand.grid(g = c("G1", "G2"), h = c("T1", "T2"), k = c("A", "B"))
  d$z <- seq_len(nrow(d))
  p <- ggplot(d, aes(k, z)) + geom_point() + facet_grid(g ~ h)
  panels <- resolved_track(p + anno_track("top", anno_text(aes(label = z))))$panels
  expect_equal(lapply(panels, function(el) el[[1]]$rows$label),
               list(c("1", "5"), c("3", "7"), c("2", "6"), c("4", "8")))
  sel <- c(g = "G1", h = "T2")
  for (query in list(sel, as.list(sel))) {
    tr <- resolved_track(p + anno_track("top", panel = query, anno_point()))
    expect_identical(which(tr$selected), 2L)
    z <- resolved_track(p + anno_track("right", anno_zoom(panel = query)))
    expect_identical(which(vapply(z$panels, function(e) !is.null(e[[1]]$rows),
                                  logical(1))), 2L)
  }
  shared <- data.frame(k = c("A", "B"), lab = c("one", "two"))
  tr <- resolved_track(p + anno_track("top", anno_text(aes(label = lab), data = shared)))
  expect_true(all(vapply(tr$panels, function(el) identical(el[[1]]$rows$label,
                                                         shared$lab), logical(1))))
  expect_error(anno_track("top", panel = list(g = NA), anno_point()), "NA")
})

test_that("category positions do not depend on displayed ticks", {
  d <- data.frame(k = LETTERS[1:3], z = c(1, 10, 100))
  base <- ggplot(d, aes(k, z)) + geom_point()
  for (ticks in list(NULL, c("A", "C"), c("C", "A", "B"))) {
    p <- base + scale_x_discrete(breaks = ticks)
    pts <- resolved_element(p + anno_track("top", anno_point()))
    expect_equal(pts$rows$pos, c(0.1875, 0.5, 0.8125))
    z <- resolved_element(p + anno_track("right", anno_zoom(xlim = c("B", "C"))))
    expect_equal(z$coord_xlim, c(1.5, 3.5))
    tri <- resolved_element(p + anno_track("top", anno_triangle(x = c("A", "C"))))
    expect_equal(tri$rows$u1, 0.8125)
  }
})

test_that("transformed positions and colours follow the main plot", {
  d <- data.frame(k = LETTERS[1:3], z = c(1, 10, 100))
  p <- ggplot(d, aes(k, z, colour = z)) + geom_point() +
    scale_colour_gradient(transform = "log10", low = "red", high = "green")
  for (sc in list(scale_y_log10(), scale_y_reverse())) {
    q <- p + sc + anno_track("left", anno_point(aes(colour = z)))
    b <- ggplot_build(q)
    pts <- attr(b, "ggutils_anno")[[1]]$panels[[1]][[1]]$rows
    expect_equal(pts$pos, b$layout$panel_params[[1]]$y$rescale(b$data[[1]]$y))
    expect_equal(pts$colour, b$data[[1]]$colour)
  }
  q <- p + scale_y_log10() + coord_flip() +
    anno_track("top", anno_zoom(ylim = c(1, 10)))
  expect_equal(resolved_element(q)$rows$u1, 0.5)
  d$day <- as.Date("2026-01-01") + 0:2
  t <- ggplot(d, aes(day, z)) + geom_point() + anno_track("top", anno_point())
  expect_equal(resolved_element(t)$rows$pos[2], 0.5)
})

test_that("mapped bar values, point sizes and shapes survive defaults", {
  d <- data.frame(k = LETTERS[1:3], z = c(1, 10, 100))
  p <- ggplot(d, aes(k, z)) + geom_point()
  tr <- resolved_element(p + anno_track("top", anno_bar(aes(value = z))))
  expect_identical(tr$rows$value, d$z)
  expect_error(resolved_element(p + anno_track("top", anno_bar(aes(value = -z)))),
               "non-negative")
  tr <- resolved_element(p + anno_track("top", anno_point(aes(size = z))))
  expect_true(all(diff(tr$rows$size) > 0))
  tr <- resolved_element(p + anno_track("top", anno_point(aes(size = z), size = 3)))
  expect_equal(tr$rows$size, rep(3, 3))
  b <- ggplot_build(p + geom_anno_point(aes(k, z, size = z, shape = k)))
  expect_equal(length(unique(b$data[[2]]$shape)), 3L)
  expect_true(all(diff(b$data[[2]]$size) > 0))
  b <- ggplot_build(p + geom_anno_text(aes(k, z, label = k, size = z)))
  expect_true(all(diff(b$data[[2]]$size) > 0))
})

test_that("across groups join panels and reject missing group values", {
  d <- data.frame(k = LETTERS[1:4], z = 1:4, g = rep(1:2, each = 2))
  p <- ggplot(d, aes(k, z)) + geom_point() + facet_wrap(~g, scales = "free_x")
  q <- p + anno_track("top", across = TRUE,
                      anno_rect(x = c("B", "C"), group = c("a", "a")))
  expect_equal(resolved_track(q)$cross[[1]]$groups[[1]]$.pid, 1:2)
  expect_s3_class(ggplotGrob(q), "gtable")
  expect_error(anno_track("top", across = TRUE, place = "orig", anno_point()), "separate")
  expect_error(resolved_track(p + anno_track("top", across = TRUE, anno_point())), "group")
  expect_error(resolved_track(p + anno_track("top",
    anno_rect(group = c("a", NA, "b", "b")))), "group")
})

test_that("patchwork keeps both panels in embedded plots and custom zooms", {
  skip_if_not_installed("patchwork")
  p <- ggplot(mtcars, aes(mpg, wt)) + geom_point()
  obj <- patchwork::wrap_plots(p, p + labs(title = "second"))
  expect_true(all(c("panel-1", "panel-2") %in% .anno_object_to_grob(obj)$layout$name))
  expect_s3_class(ggplotGrob(p + anno_track("top", anno_plot(obj))), "gtable")
  expect_s3_class(ggplotGrob(p + anno_track("right", anno_zoom(zoom_plot = obj))), "gtable")
})

test_that("local palettes and triangle ranges respect panel membership", {
  d <- data.frame(k = rep(LETTERS[1:3], 2), z = 1:6, g = rep(c("a", "b"), each = 3))
  p <- ggplot(d, aes(k, z)) + geom_point() + facet_wrap(~g)
  q <- p + anno_track("top", anno_rect(aes(fill = g)),
    anno_triangle(aes(x = k), data = d[c(1, 2, 5, 6), ]))
  b <- ggplot_build(q)
  panels <- attr(b, "ggutils_anno")[[1]]$panels
  keys <- b$plot$ggutils_anno_manual_legends[[1]]$keys
  for (i in seq_along(panels)) {
    expect_equal(unique(panels[[i]][[1]]$rows$fill), keys$r_fill[i])
  }
  expect_equal(panels[[1]][[2]]$rows$u1, 0.5)
  expect_equal(panels[[2]][[2]]$rows$u0, 0.5)
})
