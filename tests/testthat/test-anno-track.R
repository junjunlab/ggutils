## Annotation tracks: anno_track() + anno_rect() / anno_point() / anno_text() /
## anno_segment().  The resolver is checked on the built plot (positions in
## panel npc, mapped colours) and the gtable is checked for the injected rows /
## columns and grobs.

anno_base_data <- function() {
  data.frame(
    cat = factor(paste0("C", 1:6)),
    value = c(3, 6, 2, 8, 5, 1),
    group = rep(c("g1", "g2"), each = 3)
  )
}

anno_resolved <- function(p, track = 1L, panel = 1L) {
  b <- ggplot2::ggplot_build(p)
  attr(b, "ggutils_anno")[[track]]$panels[[panel]]
}

anno_layout_names <- function(g, pattern = "^ggutils\\.anno-") {
  g$layout$name[grepl(pattern, g$layout$name)]
}

test_that("a top track adds a gap row and a track row above the panel", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  g0 <- ggplot2::ggplotGrob(p)
  q <- p + anno_track("top", height = 0.6, anno_rect(width = 0.8))
  g1 <- ggplot2::ggplotGrob(q)
  expect_equal(length(g1$heights), length(g0$heights) + 2L)
  expect_length(anno_layout_names(g1), 1L)
  expect_true(any(grepl("^panel", g1$layout$name)))
  expect_true(any(grepl("^axis-b", g1$layout$name)))
})

test_that("all four sides inject their own rows / columns", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  g0 <- ggplot2::ggplotGrob(p)

  q_top <- p + anno_track("top", height = 0.5, anno_rect(width = 0.8))
  q_bot <- p + anno_track("bottom", height = 0.5, anno_point(size = 2))
  q_left <- p + anno_track("left", height = 0.5, anno_text(size = 2.5))
  q_right <- p + anno_track("right", height = 0.5, anno_segment(width = 0.8))

  expect_equal(length(ggplot2::ggplotGrob(q_top)$heights), length(g0$heights) + 2L)
  expect_equal(length(ggplot2::ggplotGrob(q_bot)$heights), length(g0$heights) + 2L)
  expect_equal(length(ggplot2::ggplotGrob(q_left)$widths), length(g0$widths) + 2L)
  expect_equal(length(ggplot2::ggplotGrob(q_right)$widths), length(g0$widths) + 2L)
  expect_true(any(grepl("ggutils\\.anno-top-1-", ggplot2::ggplotGrob(q_top)$layout$name)))
  expect_true(any(grepl("ggutils\\.anno-bottom-1-", ggplot2::ggplotGrob(q_bot)$layout$name)))
  expect_true(any(grepl("ggutils\\.anno-left-1-", ggplot2::ggplotGrob(q_left)$layout$name)))
  expect_true(any(grepl("ggutils\\.anno-right-1-", ggplot2::ggplotGrob(q_right)$layout$name)))
})

test_that("mapped fill reuses the plot's trained fill scale", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) +
    ggplot2::geom_col(ggplot2::aes(fill = group))
  q <- p + anno_track("top", height = 0.5,
                      anno_rect(ggplot2::aes(fill = group), width = 0.8))
  rows <- anno_resolved(q)[[1]]$rows
  sc <- ggplot2::ggplot_build(p)$plot$scales$get_scales("fill")
  cols <- sc$map(c("g1", "g2"))
  expect_equal(rows$fill[rows$.key == "C1"], cols[1])
  expect_equal(rows$fill[rows$.key == "C6"], cols[2])
  expect_equal(rows$fill[rows$.key == "C3"], cols[1])
})

test_that("inherit = FALSE and a different mapped column use the default palette", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) +
    ggplot2::geom_col(ggplot2::aes(fill = group))

  q_local <- p + anno_track("top", height = 0.5,
                            anno_rect(ggplot2::aes(fill = group), inherit = FALSE))
  rows <- anno_resolved(q_local)[[1]]$rows
  expect_equal(rows$fill[rows$.key == "C1"], "#D51F26")
  expect_equal(rows$fill[rows$.key == "C4"], "#272E6A")

  ## The plot maps fill to `group`; the annotation maps a different column
  ## with the same values -> auto does not share the plot scale ...
  d$grp2 <- d$group
  p2 <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) +
    ggplot2::geom_col(ggplot2::aes(fill = group))
  q_auto <- p2 + anno_track("top", height = 0.5,
                            anno_rect(ggplot2::aes(fill = grp2)))
  rows <- anno_resolved(q_auto)[[1]]$rows
  expect_equal(rows$fill[rows$.key == "C1"], "#D51F26")

  ## ... while inherit = TRUE does.
  q_share <- p2 + anno_track("top", height = 0.5,
                             anno_rect(ggplot2::aes(fill = grp2), inherit = TRUE))
  rows <- anno_resolved(q_share)[[1]]$rows
  cols <- ggplot2::ggplot_build(p2)$plot$scales$get_scales("fill")$map(c("g1", "g2"))
  expect_equal(rows$fill[rows$.key == "C1"], cols[1])
})

test_that("continuous mapped fill reuses a continuous plot scale", {
  d <- data.frame(cat = factor(paste0("C", 1:4)), value = 1:4, score = c(1, 3, 2, 5))
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) +
    ggplot2::geom_col(ggplot2::aes(fill = score)) +
    ggplot2::scale_fill_viridis_c()
  q <- p + anno_track("top", height = 0.5,
                      anno_rect(ggplot2::aes(fill = score), width = 0.8))
  rows <- anno_resolved(q)[[1]]$rows
  sc <- ggplot2::ggplot_build(p)$plot$scales$get_scales("fill")
  expect_equal(rows$fill, unname(sc$map(d$score)))
})

test_that("constants override mapped values", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) +
    ggplot2::geom_col(ggplot2::aes(fill = group))
  q <- p + anno_track("top", height = 0.5,
                      anno_rect(ggplot2::aes(fill = group), fill = "black"))
  rows <- anno_resolved(q)[[1]]$rows
  expect_true(all(rows$fill == "black"))
})

test_that("group = TRUE aggregates categories into one span per group", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) +
    ggplot2::geom_col(ggplot2::aes(fill = group))
  q <- p + anno_track("bottom", height = 0.6,
                      anno_rect(ggplot2::aes(fill = group), group = TRUE, width = 0.9))
  rows <- anno_resolved(q)[[1]]$rows
  expect_equal(nrow(rows), 2L)
  expect_equal(rows$.group, c("g1", "g2"))

  b <- ggplot2::ggplot_build(p)
  cr <- b$layout$panel_params[[1]]$x$continuous_range
  pos <- (1:6 - cr[1]) / diff(cr)
  expect_equal(rows$pos[1], mean(range(pos[1:3])), tolerance = 1e-10)
  expect_equal(rows$half[1], diff(range(pos[1:3])) / 2 + 0.45 / diff(cr),
               tolerance = 1e-10)
  expect_equal(rows$pos[2], mean(range(pos[4:6])), tolerance = 1e-10)
})

test_that("non-contiguous groups warn but still span the range", {
  d <- anno_base_data()
  d$group <- c("g1", "g2", "g1", "g2", "g1", "g2")
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) +
    ggplot2::geom_col(ggplot2::aes(fill = group))
  q <- p + anno_track("bottom", height = 0.6,
                      anno_rect(ggplot2::aes(fill = group), group = TRUE))
  expect_warning(ggplot2::ggplot_build(q), "not contiguous")
})

test_that("free facets resolve each panel against its own categories", {
  d <- data.frame(
    cat = factor(c("A1", "A2", "A3", "B1", "B2"),
                 levels = c("A1", "A2", "A3", "B1", "B2")),
    value = 1:5,
    panel = c("P1", "P1", "P1", "P2", "P2")
  )
  meta <- data.frame(cat = levels(d$cat), score = 1:5)
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col() +
    ggplot2::facet_wrap(~ panel, scales = "free_x")
  q <- p + anno_track("top", height = 0.5,
                      anno_rect(data = meta, ggplot2::aes(x = cat, fill = score),
                                width = 0.8))
  b <- ggplot2::ggplot_build(q)
  tr <- attr(b, "ggutils_anno")[[1]]$panels
  expect_length(tr, 2L)
  expect_equal(sort(tr[[1]][[1]]$rows$.key), c("A1", "A2", "A3"))
  expect_equal(sort(tr[[2]][[1]]$rows$.key), c("B1", "B2"))
  ## positions are the panel's own breaks, so the first A category sits at
  ## the first slot of panel 1, not at its global slot.
  cr1 <- b$layout$panel_params[[1]]$x$continuous_range
  expect_equal(tr[[1]][[1]]$rows$pos[1], (1 - cr1[1]) / diff(cr1), tolerance = 1e-10)
  g <- ggplot2::ggplotGrob(q)
  expect_length(anno_layout_names(g), 2L)
})

test_that("continuous focal axes place annotations at their data values", {
  d <- data.frame(x = c(1, 2, 3, 4), y = 1:4)
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
  q <- p + anno_track("top", height = 0.4,
                      anno_point(x = c(1, 4), colour = "red", size = 2))
  rows <- anno_resolved(q)[[1]]$rows
  cr <- ggplot2::ggplot_build(p)$layout$panel_params[[1]]$x$continuous_range
  expect_equal(rows$pos, (c(1, 4) - cr[1]) / diff(cr), tolerance = 1e-10)
  expect_equal(rows$colour, c("red", "red"))
})

test_that("coord_flip aligns a left track with the category axis", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) +
    ggplot2::geom_col(ggplot2::aes(fill = group)) + ggplot2::coord_flip()
  q <- p + anno_track("left", height = 0.5,
                      anno_rect(ggplot2::aes(fill = group), width = 0.8))
  rows <- anno_resolved(q)[[1]]$rows
  expect_equal(rows$.key, paste0("C", 1:6))
  cols <- ggplot2::ggplot_build(p)$plot$scales$get_scales("fill")$map(c("g1", "g2"))
  expect_equal(rows$fill[1], cols[1])
  expect_true(any(grepl("ggutils\\.anno-left-1-", ggplot2::ggplotGrob(q)$layout$name)))
})

test_that("text labels default to the category names and can be mapped", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 0.4, anno_text(size = 3))
  rows <- anno_resolved(q)[[1]]$rows
  expect_equal(rows$label, paste0("C", 1:6))

  d$lab <- paste0("L", 1:6)
  p2 <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q2 <- p2 + anno_track("top", height = 0.4,
                        anno_text(ggplot2::aes(label = lab), size = 3))
  rows2 <- anno_resolved(q2)[[1]]$rows
  expect_equal(rows2$label, paste0("L", 1:6))
})

test_that("tracks on the same side stack in plot order", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p +
    anno_track("top", height = 0.5, anno_rect(width = 0.8)) +
    anno_track("top", height = 0.5, anno_point(size = 2))
  g <- ggplot2::ggplotGrob(q)
  t1 <- g$layout$t[grepl("ggutils\\.anno-top-1-", g$layout$name)]
  t2 <- g$layout$t[grepl("ggutils\\.anno-top-2-", g$layout$name)]
  expect_length(t1, 1L)
  expect_length(t2, 1L)
  ## the first listed track sits farther from the panel (smaller row index)
  expect_lt(t1, t2)
})

test_that("annotation tracks follow a cluster-reordered axis", {
  set.seed(1)
  genes <- paste0("g", 1:8)
  d <- expand.grid(gene = factor(genes, levels = genes), sample = paste0("s", 1:4))
  d$z <- round(stats::rnorm(nrow(d)), 2)
  mat <- matrix(d$z, nrow = 8, dimnames = list(genes, paste0("s", 1:4)))
  meta <- data.frame(gene = genes, grp = rep(c("A", "B"), each = 4))
  p <- ggplot2::ggplot(d, ggplot2::aes(gene, sample, fill = z)) +
    ggplot2::geom_tile() +
    scale_x_cluster(mat, position = "bottom")
  q <- p + anno_track("top", height = 0.5,
                      anno_rect(data = meta, ggplot2::aes(x = gene, fill = grp),
                                width = 0.9))
  b <- ggplot2::ggplot_build(q)
  brks <- as.character(b$layout$panel_params[[1]]$x$get_breaks())
  rows <- attr(b, "ggutils_anno")[[1]]$panels[[1]][[1]]$rows
  ## every key's npc position matches its slot in the reordered breaks
  cr <- b$layout$panel_params[[1]]$x$continuous_range
  expect_equal(rows$pos, (match(rows$.key, brks) - cr[1]) / diff(cr),
               tolerance = 1e-10)
  expect_equal(rows$fill[rows$.key == "g1"], "#D51F26")
  expect_equal(rows$fill[rows$.key == "g8"], "#272E6A")
})

test_that("invalid input is rejected", {
  expect_error(anno_track("top"), "at least one annotation element")
  expect_error(anno_track("top", height = -1, anno_rect()), "positive")
  expect_error(anno_rect(mapping = list(fill = 1)), "aes")
  expect_error(anno_track("top", anno_rect(), anno_rect()), NA)
  expect_error(anno_track("top", "nope"), "annotation elements")
  expect_error(anno_track("middle", anno_rect()), "arg")
})

test_that("missing data or unsupported coordinates abort with a clear message", {
  p <- ggplot2::ggplot() + ggplot2::geom_point(ggplot2::aes(1:3, 1:3))
  q <- p + anno_track("top", height = 0.4, anno_point())
  expect_error(ggplot2::ggplot_build(q), "no data")
})

## ---------------------------------------------------------------------------
## gradient blocks, triangles, sheared rectangles, facet selection
## ---------------------------------------------------------------------------

anno_find_grob <- function(g, class) {
  out <- list()
  if (inherits(g, class)) out <- c(out, list(g))
  kids <- list()
  if (!is.null(g$children)) kids <- c(kids, unclass(g$children))
  if (!is.null(g$grobs)) kids <- c(kids, g$grobs)
  for (k in kids) {
    if (inherits(k, "grob")) out <- c(out, anno_find_grob(k, class))
  }
  out
}

test_that("gradient rectangles draw one slice per step and an optional border", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("bottom", height = 0.5,
                      anno_rect(ggplot2::aes(fill = group), group = "group",
                                gradient = TRUE, gradient_n = 12, border = TRUE))
  g <- ggplot2::ggplotGrob(q)
  expect_length(anno_layout_names(g), 1L)
  built <- ggplot2::ggplot_build(q)
  tr <- attr(built, "ggutils_anno")[[1]]$panels[[1]][[1]]$rows
  expect_equal(nrow(tr), 2L)
  expect_equal(tr$fill[1], "#D51F26")
  ## the track grob holds a rect grob with 2 groups x 12 slices and an outline
  track <- g$grobs[[which(grepl("ggutils\\.anno-bottom-1-", g$layout$name))[1]]]
  rects <- anno_find_grob(track, "rect")
  fills <- unlist(lapply(rects, function(z) z$gp$fill))
  expect_true(length(fills) >= 24L)
})

test_that("gradient direction can be reversed and custom ramps are accepted", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q1 <- p + anno_track("left", height = 0.5,
                       anno_rect(ggplot2::aes(fill = group), group = "group",
                                 gradient = TRUE, gradient_n = 8))
  q2 <- p + anno_track("left", height = 0.5,
                       anno_rect(ggplot2::aes(fill = group), group = "group",
                                 gradient = TRUE, gradient_n = 8, rev = TRUE,
                                 gradient_cols = c("white", "navy")))
  g1 <- ggplot2::ggplotGrob(q1)
  g2 <- ggplot2::ggplotGrob(q2)
  r1 <- anno_find_grob(g1$grobs[[which(grepl("ggutils\\.anno-left-1-", g1$layout$name))[1]]], "rect")
  r2 <- anno_find_grob(g2$grobs[[which(grepl("ggutils\\.anno-left-1-", g2$layout$name))[1]]], "rect")
  f1 <- unlist(lapply(r1, function(z) z$gp$fill))
  f2 <- unlist(lapply(r2, function(z) z$gp$fill))
  expect_equal(length(f1), length(f2))
  expect_false(identical(f1, f2))
  expect_true(all(f2 %in% c("#FFFFFF", "#000080", grDevices::colorRampPalette(c("white", "navy"))(8))))
})

test_that("triangle resolves its focal range and draws a gradient raster", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 0.5,
                      anno_triangle(x = c(1, 6), type = "RD", n_bins = 10))
  built <- ggplot2::ggplot_build(q)
  tr <- attr(built, "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_equal(tr$type, "triangle")
  cr <- built$layout$panel_params[[1]]$x$continuous_range
  expect_equal(c(tr$rows$u0, tr$rows$u1), (c(1, 6) - cr[1]) / diff(cr),
               tolerance = 1e-10)
  g <- ggplot2::ggplotGrob(q)
  track <- g$grobs[[which(grepl("ggutils\\.anno-top-1-", g$layout$name))[1]]]
  rasters <- anno_find_grob(track, "rastergrob")
  expect_length(rasters, 1L)
  ## the gradient raster spans exactly the triangle's focal range
  rg <- rasters[[1]]
  expect_equal(as.numeric(rg$x) - as.numeric(rg$width) / 2, tr$rows$u0,
               tolerance = 1e-10)
  expect_equal(as.numeric(rg$x) + as.numeric(rg$width) / 2, tr$rows$u1,
               tolerance = 1e-10)
})

test_that("triangle accepts category names as its range and a border", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 0.5,
                      anno_triangle(x = c("C1", "C6"), type = "LU",
                                    fill_cols = c("blue", "white", "red"),
                                    border = TRUE, linewidth = 1))
  g <- ggplot2::ggplotGrob(q)
  track <- g$grobs[[which(grepl("ggutils\\.anno-top-1-", g$layout$name))[1]]]
  expect_length(anno_find_grob(track, "rastergrob"), 1L)
  polys <- anno_find_grob(track, "polygon")
  ## one outline polygon (fill NA) around the gradient raster
  expect_length(polys, 1L)
  expect_true(is.na(polys[[1]]$gp$fill))
})

test_that("sheared rectangles become parallelograms at draw time", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 0.8,
                      anno_rect(ggplot2::aes(fill = group), group = "group",
                                width = 0.8, rotate = 60, alpha = 0.5))
  g <- ggplot2::ggplotGrob(q)
  track <- g$grobs[[which(grepl("ggutils\\.anno-top-1-", g$layout$name))[1]]]
  rot <- anno_find_grob(track, "ggutils_anno_rotrect")
  expect_length(rot, 1L)
  grid::pushViewport(grid::viewport(width = grid::unit(10, "cm"), height = grid::unit(1, "cm")))
  mc <- grid::makeContent(rot[[1]])
  grid::popViewport()
  polys <- anno_find_grob(mc, "polygon")
  expect_length(polys, 2L)
  xs <- as.numeric(polys[[1]]$x)
  ys <- as.numeric(polys[[1]]$y)
  ## bottom edge is not shifted, top edge is shifted to the right (angle < 90)
  expect_lt(max(xs) - min(xs), 2 * 0.8 / 6 + 1)
  expect_gt(max(xs[ys > 0.5]) - max(xs[ys < 0.5]), 0)
})

test_that("panel = selects a single facet to annotate", {
  d <- data.frame(
    cat = factor(c("A1", "A2", "A3", "B1", "B2"),
                 levels = c("A1", "A2", "A3", "B1", "B2")),
    value = 1:5,
    panel = c("P1", "P1", "P1", "P2", "P2")
  )
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col() +
    ggplot2::facet_wrap(~ panel, scales = "free_x")
  q <- p + anno_track("top", height = 0.5, panel = "P2",
                      anno_rect(ggplot2::aes(fill = panel), width = 0.8))
  b <- ggplot2::ggplot_build(q)
  tr <- attr(b, "ggutils_anno")[[1]]
  expect_null(tr$panels[[1]])
  expect_equal(sort(tr$panels[[2]][[1]]$rows$.key), c("B1", "B2"))
  expect_equal(tr$selected, c(FALSE, TRUE))
  g <- ggplot2::ggplotGrob(q)
  expect_length(anno_layout_names(g), 1L)
})

test_that("panel selection warns when nothing matches or the plot has no facets", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 0.5, panel = "P1", anno_point(size = 2))
  expect_warning(ggplot2::ggplot_build(q), "not facetted")
})

test_that("group can be a column name and text aggregates by group", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) +
    ggplot2::geom_col(ggplot2::aes(fill = group))
  q <- p + anno_track("top", height = 0.5,
                      anno_text(ggplot2::aes(group = group), group = "group"))
  rows <- anno_resolved(q)[[1]]$rows
  expect_equal(nrow(rows), 2L)
  expect_equal(rows$label, c("g1", "g2"))
  cr <- ggplot2::ggplot_build(p)$layout$panel_params[[1]]$x$continuous_range
  pos <- (1:6 - cr[1]) / diff(cr)
  ## default anchor on a horizontal track: start of the block (left edge)
  expect_equal(rows$pos[1], min(pos[1:3]) - 0.4 / diff(cr), tolerance = 1e-10)
  expect_equal(rows$pos[2], min(pos[4:6]) - 0.4 / diff(cr), tolerance = 1e-10)

  ## anchor = "center" centres on the block; on a vertical track the default
  ## anchor is the centre as well
  q2 <- p + anno_track("top", height = 0.5,
                       anno_text(ggplot2::aes(group = group), group = "group",
                                 anchor = "center"))
  expect_equal(anno_resolved(q2)[[1]]$rows$pos[1], mean(range(pos[1:3])),
               tolerance = 1e-10)
  q3 <- p + anno_track("left", height = 0.5,
                       anno_text(y = 1:6, ggplot2::aes(group = group), group = "group"))
  rows3 <- anno_resolved(q3)[[1]]$rows
  cry <- ggplot2::ggplot_build(p)$layout$panel_params[[1]]$y$continuous_range
  posy <- (1:6 - cry[1]) / diff(cry)
  expect_equal(rows3$pos[1], mean(range(posy[1:3])), tolerance = 1e-10)
})

test_that("bottom rotated rectangles keep the panel edge on the category", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("bottom", height = 0.8,
                      anno_rect(ggplot2::aes(fill = group), group = "group",
                                width = 0.8, rotate = 45))
  g <- ggplot2::ggplotGrob(q)
  track <- g$grobs[[which(grepl("ggutils[.]anno-bottom-1-", g$layout$name))[1]]]
  rot <- anno_find_grob(track, "ggutils_anno_rotrect")
  expect_length(rot, 1L)
  grid::pushViewport(grid::viewport(width = grid::unit(10, "cm"), height = grid::unit(0.8, "cm")))
  mc <- grid::makeContent(rot[[1]])
  grid::popViewport()
  polys <- anno_find_grob(mc, "polygon")
  xs <- as.numeric(polys[[1]]$x)
  ys <- as.numeric(polys[[1]]$y)
  top <- xs[ys > 0.5]
  bottom <- xs[ys < 0.5]
  ## the edge next to the panel (top) is on the category, the far edge is
  ## shifted left following the labels
  expect_lt(max(bottom), max(top))
  expect_lt(min(bottom), min(top))
})

test_that("place = inside / outside / orig positions the track relative to the axis labels", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col() +
    ggplot2::labs(x = "X title", y = "Y title")

  grob_pos <- function(q, side) {
    g <- ggplot2::ggplotGrob(q)
    i <- which(grepl(paste0("ggutils[.]anno-", side, "-1-"), g$layout$name))[1]
    list(t = g$layout$t[i], l = g$layout$l[i], g = g)
  }

  ## bottom: inside sits above axis-b, outside below axis-b
  gi <- grob_pos(p + anno_track("bottom", height = 0.5, anno_point(size = 2)), "bottom")
  go <- grob_pos(p + anno_track("bottom", height = 0.5, place = "outside",
                                anno_point(size = 2)), "bottom")
  axis_b_row <- function(g) g$layout$t[grepl("^axis-b", g$layout$name)][1]
  expect_lt(gi$t, axis_b_row(gi$g))
  expect_gt(go$t, axis_b_row(go$g))

  ## left: inside sits right of axis-l, outside left of axis-l
  gi <- grob_pos(p + anno_track("left", height = 0.5, anno_point(size = 2)), "left")
  go <- grob_pos(p + anno_track("left", height = 0.5, place = "outside",
                                anno_point(size = 2)), "left")
  axis_l_col <- function(g) g$layout$l[grepl("^axis-l", g$layout$name)][1]
  expect_gt(gi$l, axis_l_col(gi$g))
  expect_lt(go$l, axis_l_col(go$g))

  ## top with labels on top: inside below axis-t, outside above axis-t
  p_top <- p + ggplot2::scale_x_discrete(position = "top")
  gi <- grob_pos(p_top + anno_track("top", height = 0.5, anno_point(size = 2)), "top")
  go <- grob_pos(p_top + anno_track("top", height = 0.5, place = "outside",
                                    anno_point(size = 2)), "top")
  axis_t_row <- function(g) g$layout$t[grepl("^axis-t", g$layout$name)][1]
  expect_gt(gi$t, axis_t_row(gi$g))
  expect_lt(go$t, axis_t_row(go$g))

  ## right with labels on the right: inside left of axis-r, outside right of it
  p_right <- p + ggplot2::scale_y_discrete(position = "right")
  gi <- grob_pos(p_right + anno_track("right", height = 0.5, anno_point(size = 2)), "right")
  go <- grob_pos(p_right + anno_track("right", height = 0.5, place = "outside",
                                      anno_point(size = 2)), "right")
  axis_r_col <- function(g) g$layout$l[grepl("^axis-r", g$layout$name)][1]
  expect_lt(gi$l, axis_r_col(gi$g))
  expect_gt(go$l, axis_r_col(go$g))
})

test_that("segment arrows and branches are accepted", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 0.8,
                      anno_segment(ggplot2::aes(colour = group), group = "group",
                                   width = 0.9, branch = TRUE, branch_dir = -1,
                                   arrow = grid::arrow(ends = "both", length = grid::unit(0.1, "cm")),
                                   branch_arrow = grid::arrow(length = grid::unit(0.1, "cm"))))
  g <- ggplot2::ggplotGrob(q)
  expect_length(anno_layout_names(g), 1L)
})

test_that("geom_anno_point draws in-panel points at data positions", {
  d <- data.frame(x = 1:4, y = 1:4, g = c("a", "a", "b", "b"))
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
  q <- p + geom_anno_point(x = c(1.5, 3.5), y = c(4, 2), size = 3)
  expect_s3_class(q$layers[[2]]$geom, "GeomAnnoPoint")
  g <- ggplot2::ggplotGrob(q)
  expect_true(any(grepl("^panel", g$layout$name)))
  pts <- anno_find_grob(g$grobs[[which(grepl("^panel", g$layout$name))[1]]], "points")
  expect_true(length(pts) >= 2L)

  ## default colour follows the discrete palette in row order
  b <- ggplot2::ggplot_build(q)
  lay <- b$data[[2]]
  expect_equal(lay$x, c(1.5, 3.5))
  expect_equal(lay$y, c(4, 2))

  ## mapped colour is kept
  q2 <- p + geom_anno_point(data = d, ggplot2::aes(x = x, y = y, colour = g), size = 3)
  expect_s3_class(q2$layers[[2]]$geom, "GeomAnnoPoint")
  expect_silent(ggplot2::ggplotGrob(q2))
})

test_that("shape mapping covers more than six groups", {
  d <- data.frame(
    cat = factor(paste0("C", 1:11)),
    value = 1:11,
    grp = factor(letters[1:11])
  )
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 0.5,
                      anno_point(ggplot2::aes(shape = grp), size = 2))
  rows <- anno_resolved(q)[[1]]$rows
  expect_equal(nrow(rows), 11L)
  expect_false(anyNA(rows$shape))
  expect_equal(length(unique(rows$shape)), 11L)
  expect_silent(ggplot2::ggplotGrob(q))
})

test_that("place = 'orig' overlays the original axis label layer without adding rows", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  g0 <- ggplot2::ggplotGrob(p)
  q <- p + anno_track("bottom", height = 0.5, place = "orig",
                      anno_rect(ggplot2::aes(fill = group), group = "group", width = 0.8))
  g <- ggplot2::ggplotGrob(q)
  ## no extra rows / columns: the grob sits in the existing axis-b row
  expect_equal(length(g$heights), length(g0$heights))
  i <- which(grepl("ggutils[.]anno-bottom-1-", g$layout$name))
  expect_length(i, 1L)
  axis_b <- g$layout[grepl("^axis-b", g$layout$name), , drop = FALSE]
  expect_equal(g$layout$t[i], axis_b$t[1])
  expect_equal(g$layout$b[i], axis_b$b[1])
  ## the overlay grob is drawn after the axis text grob in the same cell
  ax_i <- which(grepl("^axis-b", g$layout$name))[1]
  expect_gt(i, ax_i)

  ## top side with labels moved to the top
  p_top <- p + ggplot2::scale_x_discrete(position = "top")
  g0_top <- ggplot2::ggplotGrob(p_top)
  q_top <- p_top + anno_track("top", height = 0.5, place = "orig",
                              anno_point(size = 2))
  g_top <- ggplot2::ggplotGrob(q_top)
  expect_equal(length(g_top$heights), length(g0_top$heights))
  it <- which(grepl("ggutils[.]anno-top-1-", g_top$layout$name))
  expect_length(it, 1L)
  expect_equal(g_top$layout$t[it], g_top$layout$t[grepl("^axis-t", g_top$layout$name)][1])

  ## left side
  q_left <- p + anno_track("left", height = 0.5, place = "orig", anno_point(size = 2))
  g_left <- ggplot2::ggplotGrob(q_left)
  il <- which(grepl("ggutils[.]anno-left-1-", g_left$layout$name))
  expect_length(il, 1L)
  expect_equal(g_left$layout$l[il], g_left$layout$l[grepl("^axis-l", g_left$layout$name)][1])
})

## ---------------------------------------------------------------------------
## in-panel annotation layers: rect / segment / text / triangle
## ---------------------------------------------------------------------------

test_that("geom_anno_rect draws plain and rounded rectangles", {
  d <- data.frame(x = 1:4, y = 1:4)
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()

  q <- p + geom_anno_rect(x = c(1, 3), y = c(1, 3), fill = "gold",
                          colour = "black")
  b <- ggplot2::ggplot_build(q)
  lay <- b$data[[2]]
  expect_equal(lay$xmin, 1)
  expect_equal(lay$xmax, 3)
  expect_equal(lay$ymin, 1)
  expect_equal(lay$ymax, 3)
  g <- ggplot2::ggplotGrob(q)
  pan <- g$grobs[[which(grepl("^panel", g$layout$name))[1]]]
  expect_true(length(anno_find_grob(pan, "rect")) >= 1L)

  ## mapped fill is a normal ggplot layer aesthetic
  dfm <- data.frame(xmin = c(1, 3), xmax = c(2, 4), ymin = c(1, 2),
                    ymax = c(2, 4), grp = c("A", "B"))
  qm <- p + geom_anno_rect(data = dfm,
                           ggplot2::aes(xmin = xmin, xmax = xmax,
                                        ymin = ymin, ymax = ymax, fill = grp))
  bm <- ggplot2::ggplot_build(qm)
  expect_equal(bm$data[[2]]$fill, c("#F8766D", "#00BFC4"))

  ## rounded corners are built at draw time from the cell size
  qr <- p + geom_anno_rect(xmin = 1, xmax = 3, ymin = 1, ymax = 3,
                           round = TRUE, radius = 0.2)
  gr <- ggplot2::ggplotGrob(qr)
  panr <- gr$grobs[[which(grepl("^panel", gr$layout$name))[1]]]
  rr <- anno_find_grob(panr, "ggutils_anno_roundrect")
  expect_length(rr, 1L)
  grid::pushViewport(grid::viewport(width = grid::unit(10, "cm"),
                                    height = grid::unit(10, "cm")))
  mc <- grid::makeContent(rr[[1]])
  grid::popViewport()
  expect_length(anno_find_grob(mc, "roundrect"), 1L)
})

test_that("geom_anno_segment draws segments and brackets", {
  d <- data.frame(x = 1:4, y = 1:4)
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()

  q <- p + geom_anno_segment(x = c(1, 3), xend = c(2, 4), y = 5, yend = 5,
                             colour = "firebrick", linewidth = 1)
  g <- ggplot2::ggplotGrob(q)
  pan <- g$grobs[[which(grepl("^panel", g$layout$name))[1]]]
  expect_true(length(anno_find_grob(pan, "segments")) >= 1L)

  qb <- p + geom_anno_segment(x = c(1, 3), xend = c(2, 4), y = 5, yend = 5,
                              branch = TRUE, branch_dir = 1,
                              branch_len = 0.2)
  gb <- ggplot2::ggplotGrob(qb)
  panb <- gb$grobs[[which(grepl("^panel", gb$layout$name))[1]]]
  br <- anno_find_grob(panb, "ggutils_anno_bracket")
  expect_length(br, 1L)
  grid::pushViewport(grid::viewport(width = grid::unit(10, "cm"),
                                    height = grid::unit(10, "cm")))
  mc <- grid::makeContent(br[[1]])
  grid::popViewport()
  polys <- anno_find_grob(mc, "polyline")
  expect_length(polys, 2L)
  ys <- as.numeric(polys[[1]]$y)
  ## bracket ticks go up (dir = 1): two points above the baseline
  expect_equal(sum(ys > mean(ys)), 2L)
})

test_that("geom_anno_text draws labels at data positions", {
  d <- data.frame(x = 1:4, y = 1:4)
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
  q <- p + geom_anno_text(x = c(1, 4), y = c(5, 5),
                          label = c("start", "end"), size = 3.2,
                          colour = "steelblue", fontface = "bold")
  b <- ggplot2::ggplot_build(q)
  expect_equal(b$data[[2]]$label, c("start", "end"))
  g <- ggplot2::ggplotGrob(q)
  pan <- g$grobs[[which(grepl("^panel", g$layout$name))[1]]]
  txt <- anno_find_grob(pan, "text")
  labs <- unlist(lapply(txt, function(z) z$label))
  expect_true(all(c("start", "end") %in% labs))
})

test_that("geom_anno_triangle draws a gradient triangle", {
  d <- data.frame(x = 1:4, y = 1:4)
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
  q <- p + geom_anno_triangle(x = c(1, 4), y = c(1, 4), type = "RD",
                              fill_cols = c("white", "navy"), border = TRUE,
                              n_bins = 8)
  g <- ggplot2::ggplotGrob(q)
  pan <- g$grobs[[which(grepl("^panel", g$layout$name))[1]]]
  ## one gradient raster + one outline polygon
  expect_length(anno_find_grob(pan, "rastergrob"), 1L)
  polys <- anno_find_grob(pan, "polygon")
  expect_length(polys, 1L)
  expect_true(is.na(polys[[1]]$gp$fill))
  xs <- as.numeric(polys[[1]]$x)
  ys <- as.numeric(polys[[1]]$y)
  expect_true(all(xs >= -1e-8 & xs <= 1 + 1e-8))
  expect_true(all(ys >= -1e-8 & ys <= 1 + 1e-8))
  ## the triangle spans the transformed box of x = 1..4, y = 1..4
  b <- ggplot2::ggplot_build(q)
  crx <- b$layout$panel_params[[1]]$x$continuous_range
  cry <- b$layout$panel_params[[1]]$y$continuous_range
  ex <- (c(1, 4) - crx[1]) / diff(crx)
  ey <- (c(1, 4) - cry[1]) / diff(cry)
  expect_equal(min(xs), min(ex), tolerance = 1e-6)
  expect_equal(max(xs), max(ex), tolerance = 1e-6)
  expect_equal(min(ys), min(ey), tolerance = 1e-6)
  expect_equal(max(ys), max(ey), tolerance = 1e-6)
})

test_that("in-panel geoms validate explicit positions", {
  p <- ggplot2::ggplot(data.frame(x = 1:3, y = 1:3), ggplot2::aes(x, y)) +
    ggplot2::geom_point()
  expect_error(geom_anno_rect(x = 1), "length-2")
  expect_error(geom_anno_rect(xmin = 1, xmax = 2, ymin = 1), "Supply all")
  expect_error(geom_anno_triangle(x = 1), "length-2")
  expect_error(geom_anno_rect(), "mapping")
  expect_error(geom_anno_segment(), "mapping")
  expect_error(geom_anno_text(), "mapping")
})

test_that("triangle extend spans the full panel along the focal axis", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 0.5,
                      anno_triangle(extend = TRUE, type = "RD", n_bins = 10))
  built <- ggplot2::ggplot_build(q)
  tr <- attr(built, "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_equal(c(tr$rows$u0, tr$rows$u1), c(0, 1))
  g <- ggplot2::ggplotGrob(q)
  track <- g$grobs[[which(grepl("ggutils\\.anno-top-1-", g$layout$name))[1]]]
  rg <- anno_find_grob(track, "rastergrob")[[1]]
  expect_equal(as.numeric(rg$x) - as.numeric(rg$width) / 2, 0, tolerance = 1e-10)
  expect_equal(as.numeric(rg$x) + as.numeric(rg$width) / 2, 1, tolerance = 1e-10)

  ## vertical track: extends along y
  qv <- p + anno_track("left", height = 0.5,
                       anno_triangle(extend = TRUE, type = "LU"))
  bv <- ggplot2::ggplot_build(qv)
  trv <- attr(bv, "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_equal(c(trv$rows$u0, trv$rows$u1), c(0, 1))

  ## an explicit range is ignored when extend = TRUE
  q2 <- p + anno_track("bottom", height = 0.5,
                       anno_triangle(x = c(2, 4), extend = TRUE, type = "RU"))
  tr2 <- attr(ggplot2::ggplot_build(q2), "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_equal(c(tr2$rows$u0, tr2$rows$u1), c(0, 1))
})

test_that("gap sits between the panel and the track on all four sides", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()

  gt <- ggplot2::ggplotGrob(p + anno_track("top", height = 0.5, anno_rect(width = 0.8)))
  tt <- gt$layout$t[grepl("ggutils\\.anno-top-1-", gt$layout$name)]
  pt <- gt$layout$t[grepl("^panel", gt$layout$name)][1]
  expect_equal(tt, pt - 2L)

  gb <- ggplot2::ggplotGrob(p + anno_track("bottom", height = 0.5, anno_rect(width = 0.8)))
  tb <- gb$layout$t[grepl("ggutils\\.anno-bottom-1-", gb$layout$name)]
  pb <- gb$layout$t[grepl("^panel", gb$layout$name)][1]
  expect_equal(tb, pb + 2L)

  gl <- ggplot2::ggplotGrob(p + anno_track("left", height = 0.5, anno_rect(width = 0.8)))
  tl <- gl$layout$l[grepl("ggutils\\.anno-left-1-", gl$layout$name)]
  pl <- gl$layout$l[grepl("^panel", gl$layout$name)][1]
  expect_equal(tl, pl - 2L)

  gr <- ggplot2::ggplotGrob(p + anno_track("right", height = 0.5, anno_rect(width = 0.8)))
  tr <- gr$layout$l[grepl("ggutils\\.anno-right-1-", gr$layout$name)]
  pr <- gr$layout$l[grepl("^panel", gr$layout$name)][1]
  expect_equal(tr, pr + 2L)
})

## ---------------------------------------------------------------------------
## anno_plot(): embedded plots inside a track cell
## ---------------------------------------------------------------------------

test_that("anno_plot validates its parameters", {
  d <- anno_base_data()
  spark <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_line()

  expect_error(anno_plot(), "Supply a plot object")
  expect_error(anno_plot(spark, x = NA_real_), "finite")
  expect_error(anno_plot(spark, width = 0), "positive")
  expect_error(anno_plot(spark, height = -1), "positive")
  expect_error(anno_plot(spark, width = c(0.5, 0.8)), "finite")
})

test_that("anno_plot embeds a ggplot and honours the viewport parameters", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  spark <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_line()

  q <- p + anno_track("top", height = 1.5,
                      anno_plot(spark, x = 0.3, y = 0.7,
                                width = 0.8, height = 0.6))
  b <- ggplot2::ggplot_build(q)
  r <- attr(b, "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_identical(r$type, "plot")
  expect_s3_class(r$rows$plot[[1]], "ggplot")
  expect_equal(unlist(r$params[c("x", "y", "width", "height")]),
               c(x = 0.3, y = 0.7, width = 0.8, height = 0.6))

  g <- ggplot2::ggplotGrob(q)
  track <- g$grobs[[which(grepl("ggutils\\.anno-top-1-", g$layout$name))[1]]]
  gt <- anno_find_grob(track, "gtable")[[1]]
  expect_equal(as.numeric(gt$vp$x), 0.3)
  expect_equal(as.numeric(gt$vp$y), 0.7)
  expect_equal(as.numeric(gt$vp$width), 0.8)
  expect_equal(as.numeric(gt$vp$height), 0.6)
})

test_that("anno_plot supports a function and a recycled list per panel", {
  d <- anno_base_data()
  d2 <- rbind(
    transform(d, facet = "A"),
    transform(d, facet = "B")
  )
  pf <- ggplot2::ggplot(d2, ggplot2::aes(cat, value)) +
    ggplot2::geom_col() + ggplot2::facet_wrap(~facet)
  s1 <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  s2 <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_line()

  seen <- integer()
  mk <- function(panel) {
    seen <<- c(seen, panel)
    if (identical(as.integer(panel), 2L)) s2 else s1
  }
  bf <- ggplot2::ggplot_build(pf + anno_track("top", height = 1.2, anno_plot(mk)))
  panels <- attr(bf, "ggutils_anno")[[1]]$panels
  expect_length(panels, 2L)
  expect_setequal(seen, c(1L, 2L))
  expect_identical(panels[[1]][[1]]$rows$plot[[1]], s1)
  expect_identical(panels[[2]][[1]]$rows$plot[[1]], s2)

  bl <- ggplot2::ggplot_build(
    pf + anno_track("top", height = 1.2, anno_plot(list(s1, s2)))
  )
  panels <- attr(bl, "ggutils_anno")[[1]]$panels
  expect_identical(panels[[1]][[1]]$rows$plot[[1]], s1)
  expect_identical(panels[[2]][[1]]$rows$plot[[1]], s2)
})

test_that("anno_plot redraws a base recordedplot as a vector grob", {
  skip_if_not_installed("gridGraphics")
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()

  grDevices::pdf(file = NULL)
  grDevices::dev.control(displaylist = "enable")
  op <- par(mar = c(1.8, 1.8, 1.0, 0.4), cex = 0.7)
  plot(1:5, main = "base")
  rec <- grDevices::recordPlot()
  par(op)

  q <- p + anno_track("top", height = 1.2, anno_plot(rec))

  g <- ggplot2::ggplotGrob(q)
  track <- g$grobs[[which(grepl("ggutils\\.anno-top-1-", g$layout$name))[1]]]
  expect_length(anno_find_grob(track, "echogrob"), 1L)
  expect_length(anno_find_grob(track, "rastergrob"), 0L)
})

test_that("anno_plot rejects unsupported objects", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 1, anno_plot(1:5))
  expect_error(ggplot2::ggplotGrob(q), "Unsupported embedded plot object")
})

## ---------------------------------------------------------------------------
## anno_text(): several labels per position and wrapping
## ---------------------------------------------------------------------------

anno_text_grob <- function(q, side = "top", id = 1L) {
  g <- ggplot2::ggplotGrob(q)
  track <- g$grobs[[which(grepl(
    paste0("ggutils\\.anno-", side, "-", id, "-"), g$layout$name
  ))[1]]]
  node <- anno_find_grob(track, "ggutils_anno_text")
  if (length(node)) {
    return(anno_find_grob(grid::makeContent(node[[1]]), "text")[[1]])
  }
  anno_find_grob(track, "text")[[1]]
}

test_that("anno_text joins several labels per position on one line by default", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 1.2,
                      anno_text(x = levels(d$cat),
                                label = list(c("a", "b"), c("a", "b", "c"), "a",
                                             c("a", "b", "c", "d"), c("a", "b"), "a"),
                                size = 2.6))
  r <- anno_resolved(q)[[1]]
  expect_identical(r$type, "text")
  expect_equal(r$rows$label[[1]], c("a", "b"))

  txt <- anno_text_grob(q)
  expect_equal(txt$label,
               c("a b", "a b c", "a", "a b c d", "a b", "a"))
})

test_that("anno_text wraps multi-label blocks and honours sep", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()

  q <- p + anno_track("top", height = 1.8,
                      anno_text(x = levels(d$cat),
                                label = list(c("alpha", "beta", "gamma", "delta"),
                                             c("epsilon", "zeta", "eta", "theta"),
                                             "a", "b", "c", "d"),
                                wrap = TRUE, wrap_width = 1.5, size = 3))
  txt <- anno_text_grob(q)
  expect_true(grepl("\n", txt$label[1], fixed = TRUE))
  expect_true(grepl("alpha", txt$label[1], fixed = TRUE))

  q_sep <- p + anno_track("top", height = 1.2,
                          anno_text(x = levels(d$cat),
                                    label = list(c("first", "second"),
                                                 "x", "y", "z", "u", "v"),
                                    sep = "\n", size = 3))
  expect_identical(anno_text_grob(q_sep)$label[1], "first\nsecond")

  q_long <- p + anno_track("top", height = 1.2,
                           anno_text(x = levels(d$cat),
                                     label = list("ABCDEFGHIJKLMNOPQRSTUVWXYZ",
                                                  "a", "b", "c", "d", "e"),
                                     wrap = TRUE, wrap_width = 1.5, size = 3))
  expect_true(grepl("\n", anno_text_grob(q_long)$label[1], fixed = TRUE))
})

test_that("anno_text widens left/right tracks for unwrapped multi-label text", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) +
    ggplot2::geom_col() + ggplot2::coord_flip()
  q <- p + anno_track("right", height = 1,
                      anno_text(x = levels(d$cat),
                                label = list("a very long gene name",
                                             "a", "b", "c", "d", "e"),
                                hjust = 0, offset = 0.05, size = 3))
  g <- ggplot2::ggplotGrob(q)
  col <- g$layout$l[grepl("ggutils\\.anno-right-1-", g$layout$name)][1]
  expect_gt(grid::convertWidth(g$widths[col], "cm", valueOnly = TRUE), 1)
})

test_that("anno_text validates its new wrapping parameters", {
  expect_error(anno_text(label = list(NA_character_)), "cannot contain")
  expect_error(anno_text(sep = NA_character_), "single string")
  expect_error(anno_text(wrap = NA), "TRUE.*FALSE")
  expect_error(anno_text(wrap_width = 0), "positive")
  expect_error(anno_text(lineheight = 0), "positive")
  expect_error(anno_text(padding = -1), "non-negative")
})

## ---------------------------------------------------------------------------
## anno_bar(): variable-length bars in a track
## ---------------------------------------------------------------------------

test_that("anno_bar draws bars scaled by value and max", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  vals <- c(1, 3, 2, 6, 4, 5)
  q <- p + anno_track("right", height = 1.2,
                      anno_bar(value = vals, max = 6, width = 0.7))
  r <- anno_resolved(q)[[1]]
  expect_identical(r$type, "bar")
  expect_equal(r$rows$value, vals)

  g <- ggplot2::ggplotGrob(q)
  track <- g$grobs[[which(grepl("ggutils\\.anno-right-1-", g$layout$name))[1]]]
  rg <- anno_find_grob(track, "rect")[[1]]
  expect_equal(as.numeric(rg$width), vals / 6, tolerance = 1e-8)
  expect_equal(as.numeric(rg$x), vals / 6 / 2, tolerance = 1e-8)
})

test_that("anno_bar supports direction, top tracks and mapped fill", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  vals <- c(1, 3, 2, 6, 4, 5)

  q_far <- p + anno_track("right", height = 1.2,
                          anno_bar(value = vals, max = 6, width = 0.7,
                                   direction = "far"))
  g <- ggplot2::ggplotGrob(q_far)
  track <- g$grobs[[which(grepl("ggutils\\.anno-right-1-", g$layout$name))[1]]]
  rg <- anno_find_grob(track, "rect")[[1]]
  expect_equal(as.numeric(rg$x), 1 - vals / 6 / 2, tolerance = 1e-8)

  q_top <- p + anno_track("top", height = 1.2,
                          anno_bar(aes(fill = group), value = vals,
                                   max = 6, width = 0.7))
  rt <- anno_resolved(q_top)[[1]]
  expect_identical(rt$type, "bar")
  expect_length(rt$rows$fill, 6L)
  expect_equal(length(unique(rt$rows$fill)), 2L)
  expect_true(any(grepl("guide", ggplot2::ggplotGrob(q_top)$layout$name)))
})

test_that("anno_bar validates its arguments", {
  expect_error(anno_bar(value = -1), "non-negative")
  expect_error(anno_bar(value = "a"), "numeric")
  expect_error(anno_bar(value = 1, max = 0), "positive")
  expect_error(anno_bar(value = 1, direction = "x"), "should be one of")
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  expect_error(ggplot2::ggplotGrob(p + anno_track("right", height = 1, anno_bar())),
               "needs.*value")
})

## ---------------------------------------------------------------------------
## anno_tree(): dendrogram element
## ---------------------------------------------------------------------------

test_that("anno_tree accepts hclust and matrices", {
  d <- anno_base_data()
  p_y <- ggplot2::ggplot(d, ggplot2::aes(value, cat)) +
    ggplot2::geom_col(orientation = "y")
  mat <- matrix(c(3, 6, 2, 8, 5, 1), ncol = 1,
                dimnames = list(levels(d$cat), "value"))
  hc <- stats::hclust(stats::dist(mat))

  q_hc <- p_y + anno_track("left", height = 1.5, anno_tree(hc))
  r_hc <- anno_resolved(q_hc)[[1]]
  expect_identical(r_hc$type, "tree")
  expect_gt(nrow(r_hc$rows), 0L)
  g <- ggplot2::ggplotGrob(q_hc)
  track <- g$grobs[[which(grepl("ggutils\\.anno-left-1-", g$layout$name))[1]]]
  expect_length(anno_find_grob(track, "segments"), 1L)

  q_mat <- p_y + anno_track("left", height = 1.5,
                            anno_tree(mat, method = "ward.D2"))
  r_mat <- anno_resolved(q_mat)[[1]]
  expect_identical(r_mat$type, "tree")
  expect_gt(nrow(r_mat$rows), 0L)
})

test_that("anno_tree clusters columns on top/bottom tracks and groups forests", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  p_y <- ggplot2::ggplot(d, ggplot2::aes(value, cat)) +
    ggplot2::geom_col(orientation = "y")
  mat <- matrix(c(3, 6, 2, 8, 5, 1), ncol = 1,
                dimnames = list(levels(d$cat), "value"))
  mat_cols <- rbind(a = c(3, 6, 2, 8, 5, 1), b = c(1, 5, 8, 2, 6, 3))
  colnames(mat_cols) <- levels(d$cat)

  q_bottom <- p + anno_track("bottom", height = 1.2,
                             anno_tree(mat_cols, method = "ward.D2"))
  r_bottom <- anno_resolved(q_bottom)[[1]]
  expect_identical(r_bottom$type, "tree")
  expect_gt(nrow(r_bottom$rows), 0L)

  grp <- rep(c("g1", "g2"), each = 3)
  q_forest <- p_y + anno_track("left", height = 1.5,
                               anno_tree(mat, group = grp, method = "ward.D2",
                                         colours = c(g1 = "#ff0000",
                                                     g2 = "#0000ff")))
  r_forest <- anno_resolved(q_forest)[[1]]
  expect_setequal(unique(r_forest$rows$colour), c("#ff0000", "#0000ff"))
})

test_that("anno_tree validates its arguments", {
  d <- anno_base_data()
  p_y <- ggplot2::ggplot(d, ggplot2::aes(value, cat)) +
    ggplot2::geom_col(orientation = "y")
  mat <- matrix(c(3, 6, 2, 8, 5, 1), ncol = 1,
                dimnames = list(levels(d$cat), "value"))
  expect_error(anno_tree(mat, data = mat), "only one of")
  expect_error(anno_tree(1:5), "must be an")
  expect_error(anno_tree(list(mat)), "only .*hclust")
  expect_error(anno_tree(mat, colours = NA_character_), "without")
  expect_error(anno_tree(mat, leaf_pos = c(1, 2)), "named numeric")
  expect_error(anno_tree(mat, linewidth = 0), "positive")
  expect_error(anno_tree(mat, padding = 1), "in \\[0, 1\\)")
  expect_error(
    ggplot2::ggplotGrob(p_y + anno_track("left", height = 1,
                                         anno_tree(mat, group = c("a", "b")))),
    "one value per row"
  )
})

test_that("anno_tree(reorder = TRUE) reorders the focal discrete axis", {
  d <- anno_base_data()
  p_y <- ggplot2::ggplot(d, ggplot2::aes(value, cat)) +
    ggplot2::geom_col(orientation = "y")
  mat <- matrix(c(3, 6, 2, 8, 5, 1), ncol = 1,
                dimnames = list(levels(d$cat), "value"))
  hc <- stats::hclust(stats::dist(mat), method = "ward.D2")
  expected_y <- rownames(mat)[hc$order]  # matches scale_y_cluster()

  q <- p_y + anno_track("left", height = 1.5,
                        anno_tree(mat, method = "ward.D2"))
  got_y <- ggplot2::ggplot_build(q)$layout$panel_params[[1]]$y$get_labels()
  expect_equal(got_y, expected_y)

  q_fixed <- p_y + anno_track("left", height = 1.5,
                              anno_tree(mat, method = "ward.D2",
                                        reorder = FALSE))
  got_fixed <- ggplot2::ggplot_build(q_fixed)$layout$panel_params[[1]]$y$get_labels()
  expect_equal(got_fixed, levels(d$cat))

  p_x <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  mat_cols <- rbind(a = c(3, 6, 2, 8, 5, 1), b = c(1, 5, 8, 2, 6, 3))
  colnames(mat_cols) <- levels(d$cat)
  hc_col <- stats::hclust(stats::dist(t(mat_cols)), method = "ward.D2")
  expected_x <- colnames(mat_cols)[hc_col$order]

  q_bottom <- p_x + anno_track("bottom", height = 1.2,
                               anno_tree(mat_cols, method = "ward.D2"))
  got_x <- ggplot2::ggplot_build(q_bottom)$layout$panel_params[[1]]$x$get_labels()
  expect_equal(got_x, expected_x)
})

test_that("anno_tree validates reorder", {
  mat <- matrix(c(3, 6, 2, 8, 5, 1), ncol = 1,
                dimnames = list(paste0("C", 1:6), "value"))
  expect_error(anno_tree(mat, reorder = NA), "TRUE.*FALSE")
})

test_that("anno_tree() derives the clustering matrix from the plot", {
  d <- anno_base_data()
  p_x <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  p_y <- ggplot2::ggplot(d, ggplot2::aes(value, cat)) +
    ggplot2::geom_col(orientation = "y")

  q_left <- p_y + anno_track("left", height = 1.5,
                             anno_tree(reorder = TRUE))
  r_left <- anno_resolved(q_left)[[1]]
  expect_identical(r_left$type, "tree")
  expect_gt(nrow(r_left$rows), 0L)

  q_bottom <- p_x + anno_track("bottom", height = 1.2,
                               anno_tree(reorder = TRUE))
  r_bottom <- anno_resolved(q_bottom)[[1]]
  expect_identical(r_bottom$type, "tree")
  expect_gt(nrow(r_bottom$rows), 0L)
})

test_that("anno_tree() supports group as a column name from the plot", {
  d <- anno_base_data()
  d$grp <- rep(c("g1", "g2"), each = 3)
  p_y <- ggplot2::ggplot(d, ggplot2::aes(value, cat)) +
    ggplot2::geom_col(orientation = "y")
  q <- p_y + anno_track("left", height = 1.5,
                        anno_tree(group = "grp", method = "ward.D2",
                                  colours = c(g1 = "#ff0000", g2 = "#0000ff"),
                                  reorder = TRUE))
  r <- anno_resolved(q)[[1]]
  expect_identical(r$type, "tree")
  expect_setequal(unique(r$rows$colour), c("#ff0000", "#0000ff"))
})

test_that("anno_tree() derives a stacked-bar composition matrix", {
  d <- expand.grid(
    oil = factor(c("a", "b", "c", "d")),
    fat = c("S", "M"), stringsAsFactors = FALSE
  )
  d$pct <- c(10, 20, 30, 40, 90, 80, 70, 60)
  d$grp <- rep(c("g1", "g2"), each = 2)
  p <- ggplot2::ggplot(d, ggplot2::aes(x = pct, y = oil, fill = fat)) +
    ggplot2::geom_col(orientation = "y")
  q <- p + anno_track("left", height = 1.2,
    anno_tree(group = "grp", method = "ward.D2", reorder = TRUE))
  g <- ggplot2::ggplotGrob(q)
  track <- g$grobs[[which(grepl("ggutils\\.anno-left-1-", g$layout$name))[1]]]
  expect_length(anno_find_grob(track, "segments"), 1L)
})
