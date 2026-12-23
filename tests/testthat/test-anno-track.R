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

## ---- show.legend: standard ggplot2 legends for colour annotations --------

anno_guide_box <- function(g, side = "right") {
  idx <- which(g$layout$name == paste0("guide-box-", side))[1]
  if (is.na(idx)) return(NULL)
  g$grobs[[idx]]
}

anno_text_labels <- function(g) {
  if (inherits(g, "text")) return(as.character(g$label))
  out <- character()
  kids <- list()
  if (!is.null(g$children)) kids <- c(kids, unclass(g$children))
  if (!is.null(g$grobs)) kids <- c(kids, g$grobs)
  for (k in kids) if (inherits(k, "grob")) out <- c(out, anno_text_labels(k))
  out
}

test_that("annotations show legends by default when colours vary and can opt out", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 0.5,
                      anno_rect(ggplot2::aes(fill = group), width = 0.8)) +
    anno_track("bottom", height = 0.5,
               anno_point(ggplot2::aes(colour = group)))
  g <- ggplot2::ggplotGrob(q)
  gb <- anno_guide_box(g)
  labs <- anno_text_labels(gb)
  expect_true(all(c("g1", "g2", "group") %in% labs))
  ## both tracks share one combined grouped legend ("group")
  expect_equal(sum(labs == "group"), 1L)
  expect_equal(sum(labs == "g1"), 1L)
  expect_equal(sum(labs == "g2"), 1L)
  expect_length(q$layers, length(p$layers) + 1L)

  ## show.legend = FALSE opts out
  q_off <- p + anno_track("top", height = 0.5,
                          anno_rect(ggplot2::aes(fill = group), width = 0.8,
                                    show.legend = FALSE)) +
    anno_track("bottom", height = 0.5,
               anno_point(ggplot2::aes(colour = group), show.legend = FALSE))
  gb_off <- anno_guide_box(ggplot2::ggplotGrob(q_off))
  expect_true(inherits(gb_off, "zeroGrob") || !length(anno_text_labels(gb_off)))
  expect_length(q_off$layers, length(p$layers))

  ## constant single-colour annotations have nothing to legend
  q_const <- p + anno_track("top", height = 0.5,
                            anno_rect(width = 0.8, fill = "grey50")) +
    anno_track("bottom", height = 0.5,
               anno_point(size = 2, colour = "grey20"))
  gb_const <- anno_guide_box(ggplot2::ggplotGrob(q_const))
  expect_true(inherits(gb_const, "zeroGrob") || !length(anno_text_labels(gb_const)))
  expect_length(q_const$layers, length(p$layers))
})

test_that("anno_rect(show.legend = TRUE) shows a standard fill legend that matches", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("top", height = 0.5,
                      anno_rect(ggplot2::aes(fill = group), width = 0.8,
                                show.legend = TRUE))
  expect_length(q$layers, length(p$layers) + 1L)

  g <- ggplot2::ggplotGrob(q)
  gb <- anno_guide_box(g)
  labs <- anno_text_labels(gb)
  expect_true(all(c("g1", "g2", "group") %in% labs))
  expect_equal(sum(labs == "group"), 1L)
  expect_equal(sum(labs == "g1"), 1L)
  expect_equal(sum(labs == "g2"), 1L)

  built <- ggplot2::ggplot_build(q)
  rows <- attr(built, "ggutils_anno")[[1]]$panels[[1]][[1]]$rows
  ## the plot does not map fill to `group`, so the annotation keeps the local
  ## palette and its legend keys use the same local colours
  expect_equal(rows$fill[rows$.key == "C1"], "#D51F26")
  expect_equal(rows$fill[rows$.key == "C6"], "#272E6A")
  fills <- character()
  collect_fills <- function(x) {
    if (inherits(x, "grob")) {
      f <- tryCatch(x$gp$fill, error = function(e) NULL)
      if (length(f)) fills <<- c(fills, f[!is.na(f)])
    }
    if (!is.null(x$children)) for (k in unclass(x$children)) collect_fills(k)
    if (!is.null(x$grobs)) for (k in x$grobs) collect_fills(k)
  }
  collect_fills(gb)
  expect_true(any(grepl("^#D51F26", fills)))
  expect_true(any(grepl("^#272E6A", fills)))
})

test_that("anno_point(show.legend = TRUE) shows a colour legend matching the points", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("bottom", height = 0.5,
                      anno_point(ggplot2::aes(colour = group), size = 3,
                                 shape = 17, show.legend = TRUE))
  g <- ggplot2::ggplotGrob(q)
  gb <- anno_guide_box(g)
  labs <- anno_text_labels(gb)
  expect_true(all(c("g1", "g2", "group") %in% labs))

  built <- ggplot2::ggplot_build(q)
  rows <- attr(built, "ggutils_anno")[[1]]$panels[[1]][[1]]$rows
  expect_equal(rows$colour[rows$.key == "C1"], "#D51F26")
  expect_equal(rows$colour[rows$.key == "C4"], "#272E6A")
})

test_that("annotation legends merge with the plot's own legend and follow theme", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) +
    ggplot2::geom_col(ggplot2::aes(fill = group))
  g0 <- ggplot2::ggplotGrob(p)
  q <- p + anno_track("top", height = 0.5,
                      anno_rect(ggplot2::aes(fill = group), width = 0.8,
                                show.legend = TRUE))
  g <- ggplot2::ggplotGrob(q)
  gb <- anno_guide_box(g)
  labs <- anno_text_labels(gb)
  ## one merged legend: keys g1 / g2 and a single title, not duplicated
  expect_equal(sum(labs == "group"), 1L)
  expect_equal(sum(labs == "g1"), 1L)
  expect_equal(sum(labs == "g2"), 1L)

  ## the plot's custom scale is reused, so legend and annotation agree
  q2 <- p + ggplot2::scale_fill_manual(values = c(g1 = "red", g2 = "blue")) +
    anno_track("top", height = 0.5,
               anno_rect(ggplot2::aes(fill = group), width = 0.8,
                         show.legend = TRUE))
  rows <- attr(ggplot2::ggplot_build(q2), "ggutils_anno")[[1]]$panels[[1]][[1]]$rows
  expect_equal(rows$fill[rows$.key == "C1"], "red")
  expect_equal(rows$fill[rows$.key == "C6"], "blue")

  ## theme(legend.position = "none") hides it like any ggplot legend
  q3 <- q + ggplot2::theme(legend.position = "none")
  gb3 <- anno_guide_box(ggplot2::ggplotGrob(q3))
  expect_true(inherits(gb3, "zeroGrob") || !length(anno_text_labels(gb3)))

  ## legend.position = "bottom" moves it to the bottom guide box
  q4 <- q + ggplot2::theme(legend.position = "bottom")
  g4 <- ggplot2::ggplotGrob(q4)
  gbb <- anno_guide_box(g4, "bottom")
  expect_true(!inherits(gbb, "zeroGrob") &&
                all(c("g1", "g2", "group") %in% anno_text_labels(gbb)))
})

test_that("no legend is added silently when no colour aesthetic varies", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q1 <- p + anno_track("top", height = 0.5,
                       anno_rect(ggplot2::aes(fill = group), fill = "black",
                                 show.legend = TRUE))
  expect_silent(g1 <- ggplot2::ggplotGrob(q1))
  gb1 <- anno_guide_box(g1)
  expect_true(inherits(gb1, "zeroGrob") || !length(anno_text_labels(gb1)))
  expect_length(q1$layers, length(p$layers))

  q2 <- p + anno_track("bottom", height = 0.5,
                       anno_point(show.legend = TRUE))
  expect_silent(g2 <- ggplot2::ggplotGrob(q2))
  gb2 <- anno_guide_box(g2)
  expect_true(inherits(gb2, "zeroGrob") || !length(anno_text_labels(gb2)))
  expect_length(q2$layers, length(p$layers))
})

test_that("show.legend must be a single logical value", {
  expect_error(anno_rect(show.legend = "yes"), "show\\.legend")
  expect_error(anno_point(show.legend = NA), "show\\.legend")
})

test_that("stacked annotation layers keep separate grouping legends with their own glyphs", {
  d <- data.frame(
    cat = factor(paste0("C", 1:12)),
    value = c(4.2, 5.1, 4.8, 6.3, 3.9, 4.4, 5.6, 6.0, 2.8, 3.4, 4.1, 5.2),
    pathway = rep(c("Pathway A", "Pathway B", "Pathway C"), each = 4),
    stage = rep(c("Early", "Late"), times = 6),
    response = rep(c("High", "Low"), each = 6)
  )
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p +
    anno_track("top", height = 0.7,
               anno_rect(ggplot2::aes(fill = pathway), width = 0.86,
                         show.legend = TRUE)) +
    anno_track("top", height = 0.8,
               anno_point(ggplot2::aes(shape = stage), size = 3,
                          colour = "grey20", show.legend = TRUE)) +
    anno_track("bottom", height = 0.7,
               anno_point(ggplot2::aes(colour = response), size = 3,
                          show.legend = TRUE))

  g <- ggplot2::ggplotGrob(q)
  gb <- anno_guide_box(g)
  labs <- anno_text_labels(gb)
  expect_true(all(c("pathway", "stage", "response", "Pathway A", "Pathway B",
                    "Pathway C", "Early", "Late", "High", "Low") %in% labs))
  expect_equal(sum(labs == "pathway"), 1L)
  expect_equal(sum(labs == "stage"), 1L)
  expect_equal(sum(labs == "response"), 1L)

  ## only the two point layers contribute point glyphs (2 keys each); the
  ## path layer's legend must not pick up extra glyphs from the other tracks
  count_grob <- function(x, cls) {
    n <- if (inherits(x, cls)) 1L else 0L
    kids <- list()
    if (!is.null(x$children)) kids <- c(kids, unclass(x$children))
    if (!is.null(x$grobs)) kids <- c(kids, x$grobs)
    for (k in kids) if (inherits(k, "grob")) n <- n + count_grob(k, cls)
    n
  }
  expect_equal(count_grob(gb, "points"), 4L)

  built <- ggplot2::ggplot_build(q)
  tr <- attr(built, "ggutils_anno")
  expect_length(tr, 3L)
  r1 <- tr[[1]]$panels[[1]][[1]]$rows
  r2 <- tr[[2]]$panels[[1]][[1]]$rows
  r3 <- tr[[3]]$panels[[1]][[1]]$rows
  ## the plot maps none of these columns, so the annotation keeps the local
  ## palette and its legends show the same local values
  expect_equal(r1$fill[r1$.key == "C1"], "#D51F26")
  expect_equal(r1$fill[r1$.key == "C9"], "#208A42")
  expect_equal(r2$shape[r2$.key == "C1"], 16)
  expect_equal(r2$shape[r2$.key == "C2"], 17)
  expect_equal(r3$colour[r3$.key == "C1"], "#D51F26")
  expect_equal(r3$colour[r3$.key == "C7"], "#272E6A")
})

test_that("manual colour vectors show a standard legend labelled by group", {
  ## `across = TRUE` on a left track connects categories across vertically
  ## stacked facets (each panel holds its own subset of cell types).
  lineages <- list(
    "T cells" = c("Naive CD4 T", "Memory CD4 T", "CD8 T"),
    "Myeloid" = c("DC", "CD14+ Mono", "FCGR3A+ Mono"),
    "Other" = c("NK", "B", "Platelet")
  )
  cells <- unlist(lineages, use.names = FALSE)
  d <- expand.grid(
    gene = paste0("G", 1:5),
    cell = cells,
    stringsAsFactors = FALSE
  )
  d$value <- seq_len(nrow(d)) / nrow(d)
  d$cell <- factor(d$cell, levels = cells)
  d$cellGroup <- factor(
    rep(names(lineages), times = lengths(lineages))[match(d$cell, cells)],
    levels = names(lineages)
  )
  p <- ggplot2::ggplot(d, ggplot2::aes(gene, cell)) +
    ggplot2::geom_point(ggplot2::aes(size = value, colour = value)) +
    ggplot2::facet_wrap(~cellGroup, ncol = 1, scales = "free_y",
                        strip.position = "right") +
    ggplot2::scale_colour_viridis_c()

  q <- p +
    anno_track(
      "left", height = 0.42, gap = 0.10, place = "outside",
      across = TRUE,
      anno_rect(
        y = c("Naive CD4 T", "DC", "CD14+ Mono", "Platelet"),
        group = c("g1", "g1", "g2", "g2"),
        fill = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
        colour = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
        linewidth = 0.7, width = 0.8, show.legend = TRUE
      )
    )
  expect_length(q$layers, length(p$layers) + 1L)

  g <- ggplot2::ggplotGrob(q)
  gb <- anno_guide_box(g)
  labs <- anno_text_labels(gb)
  expect_true(all(c("g1", "g2", "group") %in% labs))
  expect_equal(sum(labs == "group"), 1L)

  ## the two legend keys carry the annotation's manual colours
  fills <- character()
  collect_fills <- function(x) {
    if (inherits(x, "grob")) {
      f <- tryCatch(x$gp$fill, error = function(e) NULL)
      if (length(f)) fills <<- c(fills, f[!is.na(f)])
    }
    if (!is.null(x$children)) for (k in unclass(x$children)) collect_fills(k)
    if (!is.null(x$grobs)) for (k in x$grobs) collect_fills(k)
  }
  collect_fills(gb)
  expect_true(any(grepl("^#E31A1C", fills)))
  expect_true(any(grepl("^#1E78B4", fills)))

  ## the resolved cross-facet blocks use the same manual colours
  tr <- attr(ggplot2::ggplot_build(q), "ggutils_anno")[[1]]
  expect_length(tr$cross[[1]]$groups, 2L)
  expect_equal(vapply(tr$cross[[1]]$groups, function(z) z$fill[1], character(1)),
               c("#E31A1C", "#1E78B4"))
})

test_that("manual colour vectors also work on points and without a group vector", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()

  ## point colours per category, labels taken from the axis positions
  q <- p + anno_track("bottom", height = 0.5,
    anno_point(x = d$cat,
               colour = c("#E31A1C", "#E31A1C", "#1E78B4",
                          "#1E78B4", "#2CA02C", "#2CA02C"),
               size = 3, show.legend = TRUE))
  g <- ggplot2::ggplotGrob(q)
  gb <- anno_guide_box(g)
  labs <- anno_text_labels(gb)
  expect_true(all(c("C1", "C2", "C3", "C4", "C5", "C6", "colour") %in% labs))
  rows <- attr(ggplot2::ggplot_build(q), "ggutils_anno")[[1]]$panels[[1]][[1]]$rows
  expect_equal(rows$colour[1], "#E31A1C")
  expect_equal(rows$colour[3], "#1E78B4")

  ## point colours grouped into g1 / g2 -> one key per group
  q2 <- p + anno_track("bottom", height = 0.5,
    anno_point(x = d$cat,
               group = c("g1", "g1", "g1", "g2", "g2", "g2"),
               colour = c("#E31A1C", "#E31A1C", "#E31A1C",
                          "#1E78B4", "#1E78B4", "#1E78B4"),
               size = 3, show.legend = TRUE))
  labs2 <- anno_text_labels(anno_guide_box(ggplot2::ggplotGrob(q2)))
  expect_true(all(c("g1", "g2", "group") %in% labs2))
  expect_false("A" %in% labs2)
})

test_that("anno_segment show.legend supports mapped and manual colour vectors", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()

  ## mapped colour -> standard line-key legend reusing the plot scale
  q <- p + anno_track("top", height = 0.8,
    anno_segment(ggplot2::aes(colour = group), width = 0.9,
                 branch = TRUE, branch_dir = 1, show.legend = TRUE))
  gb <- anno_guide_box(ggplot2::ggplotGrob(q))
  labs <- anno_text_labels(gb)
  expect_true(all(c("g1", "g2", "group") %in% labs))
  expect_equal(sum(labs == "group"), 1L)

  built <- ggplot2::ggplot_build(q)
  rows <- attr(built, "ggutils_anno")[[1]]$panels[[1]][[1]]$rows
  ## plot has no colour mapping for `group`: local palette + local-key legend
  expect_equal(rows$colour[rows$.key == "C1"], "#D51F26")
  expect_equal(rows$colour[rows$.key == "C4"], "#272E6A")

  ## manual colour vector + group labels
  q2 <- p + anno_track("bottom", height = 0.8,
    anno_segment(x = d$cat,
                 group = c("g1", "g1", "g1", "g2", "g2", "g2"),
                 colour = c("#E31A1C", "#E31A1C", "#E31A1C",
                            "#1E78B4", "#1E78B4", "#1E78B4"),
                 linewidth = 1.5, width = 0.9, show.legend = TRUE))
  gb2 <- anno_guide_box(ggplot2::ggplotGrob(q2))
  labs2 <- anno_text_labels(gb2)
  expect_true(all(c("g1", "g2", "group") %in% labs2))
  expect_equal(sum(labs2 == "group"), 1L)

  ## the legend line keys carry the manual colours
  cols <- character()
  collect_cols <- function(x) {
    if (inherits(x, "grob")) {
      cc <- tryCatch(x$gp$col, error = function(e) NULL)
      if (length(cc)) cols <<- c(cols, cc[!is.na(cc)])
    }
    if (!is.null(x$children)) for (k in unclass(x$children)) collect_cols(k)
    if (!is.null(x$grobs)) for (k in x$grobs) collect_cols(k)
  }
  collect_cols(gb2)
  expect_true(any(grepl("^#E31A1C", cols)))
  expect_true(any(grepl("^#1E78B4", cols)))

  rows2 <- attr(ggplot2::ggplot_build(q2), "ggutils_anno")[[1]]$panels[[1]][[1]]$rows
  expect_equal(rows2$colour, c("#E31A1C", "#1E78B4"))
  expect_error(anno_segment(show.legend = "yes"), "show\\.legend")
})

test_that("a constant colour with a group vector yields one legend key per group", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p + anno_track("bottom", height = 0.6,
    anno_rect(x = c("C1", "C2"), group = c("g5", "g5"),
              fill = "#F47D2B", colour = "#F47D2B",
              linewidth = 0.5, alpha = 0.75, width = 0.7))

  gb <- anno_guide_box(ggplot2::ggplotGrob(q))
  labs <- anno_text_labels(gb)
  expect_true(all(c("g5", "group") %in% labs))
  expect_equal(sum(labs == "g5"), 1L)
  expect_equal(sum(labs == "group"), 1L)

  fills <- character()
  collect_fills <- function(x) {
    if (inherits(x, "grob")) {
      f <- tryCatch(x$gp$fill, error = function(e) NULL)
      if (length(f)) fills <<- c(fills, f[!is.na(f)])
    }
    if (!is.null(x$children)) for (k in unclass(x$children)) collect_fills(k)
    if (!is.null(x$grobs)) for (k in x$grobs) collect_fills(k)
  }
  collect_fills(gb)
  expect_true(any(grepl("^#F47D2B", fills)))

  rows <- attr(ggplot2::ggplot_build(q), "ggutils_anno")[[1]]$panels[[1]][[1]]$rows
  expect_equal(rows$fill, "#F47D2B")

  ## segments behave the same way
  q2 <- p + anno_track("top", height = 0.6,
    anno_segment(x = c("C1", "C2"), group = c("g3", "g3"),
                 colour = "#208A42", linewidth = 1.2, branch = TRUE))
  labs2 <- anno_text_labels(anno_guide_box(ggplot2::ggplotGrob(q2)))
  expect_true(all(c("g3", "group") %in% labs2))
  expect_equal(sum(labs2 == "g3"), 1L)
})

test_that("manual and composite legend keys keep the native ggplot key size", {
  d <- data.frame(cat = factor(paste0("C", 1:8)), value = 1:8)
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  q <- p
  for (i in 1:8) {
    gi <- paste0("g", i)
    q <- q + anno_track("bottom", height = 0.2,
      anno_rect(x = c(paste0("C", i), paste0("C", (i %% 8) + 1)),
                group = rep(gi, 2), fill = rep(c("#E31A1C", "#1E78B4"), length.out = 2),
                show.legend = TRUE),
      anno_point(x = c(paste0("C", i), paste0("C", (i %% 8) + 1)),
                 group = rep(gi, 2), colour = "#0C727C", show.legend = TRUE))
  }
  key_dims <- function(g) {
    gb <- anno_guide_box(g)
    ig <- gb$grobs[[which(gb$layout$name == "guides")[1]]]
    idx <- grepl("^key-", ig$layout$name)
    w <- as.numeric(ig$widths[ig$layout$l[idx]]) +
      ifelse(ig$layout$l[idx] == ig$layout$r[idx], 0, as.numeric(ig$widths[ig$layout$r[idx]]))
    h <- as.numeric(ig$heights[ig$layout$t[idx]]) +
      ifelse(ig$layout$t[idx] == ig$layout$b[idx], 0, as.numeric(ig$heights[ig$layout$b[idx]]))
    c(w, h)
  }
  dims <- key_dims(ggplot2::ggplotGrob(q))
  ## every key cell stays at the default 1.2 lines (~0.61 cm), never stretched
  ## by the mapped host aesthetic (which used to give 1.35..1.75 cm heights)
  expect_true(all(dims > 0.55 & dims < 0.68))
})

## ---- anno_zoom(): magnified insets inside a track -------------------------

anno_zoom_data <- function() {
  d <- data.frame(x = seq(1, 10, length.out = 40))
  d$y <- sin(d$x)
  d
}

test_that("anno_zoom validates its region and style arguments", {
  expect_error(anno_zoom(xlim = 1), "two finite")
  expect_error(anno_zoom(xlim = c(3, 1)), "increasing")
  expect_error(anno_zoom(xlim = c(1, NA)), "two finite")
  expect_error(anno_zoom(xlim = c("C1", NA)), "category names")
  expect_error(anno_zoom(xlim = c(1, 2), expand = "yes"), "expand")
  expect_error(anno_zoom(xlim = c(1, 2), clean = NA), "clean")
  expect_error(anno_zoom(xlim = c(1, 2), align_panel = "yes"), "align_panel")
  expect_error(anno_zoom(xlim = c(1, 2), connect = "yes"), "connect")
  expect_error(anno_zoom(xlim = c(1, 2), connect_linewidth = -1),
               "connect_linewidth")
  expect_error(anno_zoom(xlim = c(1, 2), width = -1), "width")
  expect_error(anno_zoom(xlim = c(1, 2), height = 0), "height")
  expect_error(anno_zoom(xlim = c(1, 2), zoom_plot = 1), "zoom_plot")
  expect_error(anno_zoom(xlim = c(1, 2), panel = 1), "panel")
  expect_error(anno_zoom(xlim = c(1, 2), panel = list("T1")), "names")
  expect_error(anno_zoom(xlim = c(1, 2), theme = 1), "theme")
  expect_error(anno_zoom(xlim = c(1, 2), label = 1), "label")
  expect_error(anno_zoom(xlim = c(1, 2), border_linewidth = -0.1),
               "non-negative")

  d <- anno_zoom_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
  expect_error(
    p + anno_track("top", place = "orig", anno_zoom(xlim = c(2, 4))),
    "orig"
  )
  expect_error(
    ggplot2::ggplotGrob(p + anno_track("top", anno_zoom(
      xlim = c("C1", "C2")
    ))),
    "continuous"
  )
})

test_that("anno_zoom draws the source rectangle and a rebuilt zoom inset", {
  d <- anno_zoom_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) +
    ggplot2::geom_point() +
    ggplot2::labs(title = "Main title")
  g0 <- ggplot2::ggplotGrob(p)
  b0 <- ggplot2::ggplot_build(p)
  crx <- b0$layout$panel_params[[1]]$x$continuous_range
  cry <- b0$layout$panel_params[[1]]$y$continuous_range
  xlim <- c(3, 5)
  ylim <- c(-0.8, 0.6)
  q <- p + anno_track("right", height = 4, gap = 0.3,
    anno_zoom(xlim = xlim, ylim = ylim,
              x = 0.5, y = 0.75, width = 0.9, height = 0.4,
              rect_fill = "#E31A1C", rect_alpha = 0.12,
              label = "zoom"))
  g <- ggplot2::ggplotGrob(q)
  expect_equal(length(g$widths), length(g0$widths) + 2L)
  expect_true(any(grepl("^ggutils\\.anno-right-1-", g$layout$name)))

  ## highlight rectangle on the panel at the requested data limits
  rn <- grep("^ggutils\\.anno-zoom-rect-", g$layout$name, value = TRUE)
  expect_length(rn, 1L)
  rg <- g$grobs[[which(g$layout$name == rn)]]
  eu <- (xlim - crx[1]) / diff(crx)
  ev <- (ylim - cry[1]) / diff(cry)
  expect_equal(as.numeric(rg$x), mean(eu), tolerance = 1e-6)
  expect_equal(as.numeric(rg$width), diff(eu), tolerance = 1e-6)
  expect_equal(as.numeric(rg$y), mean(ev), tolerance = 1e-6)
  expect_equal(as.numeric(rg$height), diff(ev), tolerance = 1e-6)
  ## default highlight is a grey dashed outline
  expect_equal(rg$gp$col, "grey50")
  expect_equal(rg$gp$lty, 2)

  ## resolved zoom element: bounds + prepared plot
  built <- ggplot2::ggplot_build(q)
  res <- attr(built, "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_equal(res$type, "zoom")
  expect_equal(as.numeric(res$rows[1, ]),
               c(eu[1], eu[2], ev[1], ev[2]), tolerance = 1e-6)
  expect_equal(res$coord_xlim, xlim)
  expect_equal(res$coord_ylim, ylim)
  zp <- res$zoom_plot
  expect_s3_class(zp, "ggplot")
  expect_false("ggutils_anno_plot" %in% class(zp))
  expect_null(zp$ggutils_anno_specs)
  expect_null(zp$labels$title)
  zb <- ggplot2::ggplot_build(zp)
  expect_equal(zb$layout$panel_params[[1]]$x$continuous_range, xlim)
  expect_equal(zb$layout$panel_params[[1]]$y$continuous_range, ylim)
  ## continuous inset axes pick a sparse break set inside the zoomed range
  xb <- as.numeric(zb$layout$panel_params[[1]]$x$get_breaks())
  yb <- as.numeric(zb$layout$panel_params[[1]]$y$get_breaks())
  expect_lte(length(xb), 4L)
  expect_lte(length(yb), 4L)
  expect_true(all(xb >= xlim[1] & xb <= xlim[2]))
  expect_true(all(yb >= ylim[1] & yb <= ylim[2]))
})

test_that("anno_zoom supports full-axis defaults, top tracks and custom plots", {
  d <- anno_zoom_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
  g0 <- ggplot2::ggplotGrob(p)

  ## only xlim: the highlight covers the full panel height
  q <- p + anno_track("top", height = 3, gap = 0.25,
    anno_zoom(xlim = c(2, 4), width = 0.3, height = 0.9))
  g <- ggplot2::ggplotGrob(q)
  expect_equal(length(g$heights), length(g0$heights) + 2L)
  expect_true(any(grepl("^ggutils\\.anno-top-1-", g$layout$name)))
  res <- attr(ggplot2::ggplot_build(q), "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_equal(as.numeric(res$rows$v0), 0)
  expect_equal(as.numeric(res$rows$v1), 1)
  expect_equal(res$coord_xlim, c(2, 4))
  expect_length(res$coord_ylim, 2L)
  expect_equal(
    ggplot2::ggplot_build(res$zoom_plot)$layout$panel_params[[1]]$y$continuous_range,
    ggplot2::ggplot_build(p)$layout$panel_params[[1]]$y$continuous_range
  )

  ## custom zoom plot is used as-is; rect = FALSE adds no panel overlay
  spark <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_line()
  q2 <- p + anno_track("bottom", height = 3,
    anno_zoom(xlim = c(2, 4), ylim = c(-1, 1), rect = FALSE,
              zoom_plot = spark, border = FALSE, bg = NA, label = "custom"))
  g2 <- ggplot2::ggplotGrob(q2)
  expect_false(any(grepl("^ggutils\\.anno-zoom-rect-", g2$layout$name)))
  res2 <- attr(ggplot2::ggplot_build(q2), "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_identical(res2$zoom_plot, spark)

  ## a zoom element can coexist with ordinary elements in the same track
  q3 <- p + anno_track("right", height = 4,
    anno_zoom(xlim = c(2, 4), ylim = c(-1, 1), width = 0.6, height = 0.5),
    anno_point(x = 5, y = 0.5, colour = "red", size = 3))
  expect_silent(ggplot2::ggplotGrob(q3))
})

test_that("anno_zoom handles discrete axes, flipped plots and log scales", {
  d <- anno_base_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(cat, value)) + ggplot2::geom_col()
  b0 <- ggplot2::ggplot_build(p)
  crx <- b0$layout$panel_params[[1]]$x$continuous_range
  cry <- b0$layout$panel_params[[1]]$y$continuous_range

  ## discrete x axis: category names become level boundaries
  q <- p + anno_track("right", height = 4,
    anno_zoom(xlim = c("C2", "C4"), ylim = c(2, 7)))
  res <- attr(ggplot2::ggplot_build(q), "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_equal(res$coord_xlim, c(1.5, 4.5))
  expect_equal(res$coord_ylim, c(2, 7))
  expect_equal(as.numeric(res$rows$u0), (1.5 - crx[1]) / diff(crx))
  expect_equal(as.numeric(res$rows$u1), (4.5 - crx[1]) / diff(crx))
  zb <- ggplot2::ggplot_build(res$zoom_plot)
  expect_equal(zb$layout$panel_params[[1]]$x$continuous_range, c(1.5, 4.5))
  ## out-of-range category labels (C1 / C5 / C6) are dropped from the inset axis
  expect_equal(as.character(zb$layout$panel_params[[1]]$x$get_breaks()),
               c("C2", "C3", "C4"))
  expect_equal(as.character(zb$layout$panel_params[[1]]$x$get_labels()),
               c("C2", "C3", "C4"))
  ## numeric level indices are equivalent
  qn <- p + anno_track("right", height = 4,
    anno_zoom(xlim = c(2, 4), ylim = c(2, 7)))
  resn <- attr(ggplot2::ggplot_build(qn), "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_equal(resn$coord_xlim, c(1.5, 4.5))
  expect_error(
    ggplot2::ggplotGrob(p + anno_track("right",
      anno_zoom(xlim = c("C2", "C9"), ylim = c(2, 7)))),
    "not on the discrete axis"
  )
  expect_silent(ggplot2::ggplotGrob(p + anno_track("top", height = 3,
    anno_zoom(xlim = c("C3", "C5"), ylim = NULL))))

  ## coord_flip: highlight and inset follow the swapped axes
  df <- anno_zoom_data()
  pf <- ggplot2::ggplot(df, ggplot2::aes(x, y)) + ggplot2::geom_point() +
    ggplot2::coord_flip()
  qf <- pf + anno_track("top", height = 3,
    anno_zoom(xlim = c(4, 6), ylim = c(-1, 1)))
  bf <- ggplot2::ggplot_build(qf)
  ppf <- bf$layout$panel_params[[1]]
  resf <- attr(bf, "ggutils_anno")[[1]]$panels[[1]][[1]]
  ## screen horizontal = original y, screen vertical = original x
  ev <- (c(-1, 1) - ppf$x$continuous_range[1]) / diff(ppf$x$continuous_range)
  eu <- (c(4, 6) - ppf$y$continuous_range[1]) / diff(ppf$y$continuous_range)
  expect_equal(as.numeric(resf$rows$u0), min(ev), tolerance = 1e-6)
  expect_equal(as.numeric(resf$rows$u1), max(ev), tolerance = 1e-6)
  expect_equal(as.numeric(resf$rows$v0), min(eu), tolerance = 1e-6)
  expect_equal(as.numeric(resf$rows$v1), max(eu), tolerance = 1e-6)
  expect_silent(ggplot2::ggplotGrob(qf))

  ## log axis: highlight is placed in transformed space, zoom keeps data limits
  dl <- data.frame(x = exp(seq(0, log(1000), length.out = 40)))
  dl$y <- log10(dl$x)
  pl <- ggplot2::ggplot(dl, ggplot2::aes(x, y)) + ggplot2::geom_point() +
    ggplot2::scale_x_log10()
  ql <- pl + anno_track("right", height = 4,
    anno_zoom(xlim = c(10, 100), ylim = c(0.5, 2.5)))
  resl <- attr(ggplot2::ggplot_build(ql), "ggutils_anno")[[1]]$panels[[1]][[1]]
  crl <- ggplot2::ggplot_build(pl)$layout$panel_params[[1]]$x$continuous_range
  expect_equal(as.numeric(resl$rows$u0),
               (log10(10) - crl[1]) / diff(crl), tolerance = 1e-6)
  expect_equal(as.numeric(resl$rows$u1),
               (log10(100) - crl[1]) / diff(crl), tolerance = 1e-6)
  expect_equal(
    ggplot2::ggplot_build(resl$zoom_plot)$layout$panel_params[[1]]$x$continuous_range,
    c(1, 2)
  )
})

test_that("anno_zoom works on faceted plots and selects the facet panel", {
  d <- anno_zoom_data()
  d$facet <- rep(c("A", "B"), each = 20)
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point() +
    ggplot2::facet_wrap(~facet, ncol = 1)

  ## automatic zoom on the selected facet panel: data is subset to that facet
  q <- p + anno_track("right", height = 4, gap = 0.3, panel = "A",
    anno_zoom(xlim = c(2, 4), ylim = c(-1, 1)))
  b <- ggplot2::ggplot_build(q)
  tr <- attr(b, "ggutils_anno")[[1]]
  expect_null(tr$panels[[2]])
  res <- tr$panels[[1]][[1]]
  expect_equal(res$type, "zoom")
  zp <- res$zoom_plot
  expect_equal(nrow(zp$data), 20L)
  expect_true(all(zp$data$facet == "A"))
  expect_s3_class(zp$facet, "FacetNull")
  expect_silent(ggplot2::ggplotGrob(q))

  ## source rectangle is only drawn on the selected panel
  g <- ggplot2::ggplotGrob(q)
  rn <- grep("^ggutils\\.anno-zoom-rect-", g$layout$name, value = TRUE)
  expect_length(rn, 1L)

  ## without panel =, every facet panel gets its own zoom with its facet data
  q_all <- p + anno_track("right", height = 4, gap = 0.3,
    anno_zoom(xlim = c(2, 4), ylim = c(-1, 1)))
  tr_all <- attr(ggplot2::ggplot_build(q_all), "ggutils_anno")[[1]]
  expect_equal(vapply(tr_all$panels, function(el) el[[1]]$type, character(1)),
               c("zoom", "zoom"))
  expect_true(all(tr_all$panels[[1]][[1]]$zoom_plot$data$facet == "A"))
  expect_true(all(tr_all$panels[[2]][[1]]$zoom_plot$data$facet == "B"))
  expect_silent(ggplot2::ggplotGrob(q_all))

  ## facet_grid: the selected panel's data is used for the inset as well
  dg <- anno_zoom_data()
  dg$grp <- rep(c("G1", "G2"), each = 20)
  pg <- ggplot2::ggplot(dg, ggplot2::aes(x, y)) + ggplot2::geom_point() +
    ggplot2::facet_grid(grp ~ ., scales = "free_y")
  qg <- pg + anno_track("top", height = 3, panel = "G1",
    anno_zoom(xlim = c(2, 4), ylim = c(-1, 1)))
  resg <- attr(ggplot2::ggplot_build(qg), "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_true(all(resg$zoom_plot$data$grp == "G1"))
  expect_equal(nrow(resg$zoom_plot$data), 20L)
  expect_silent(ggplot2::ggplotGrob(qg))

  ## element-level panel =: two zoom elements in ONE track, each drawn only
  ## beside its own sub-panel
  g0 <- ggplot2::ggplotGrob(pg)
  qm <- pg + anno_track("right", height = 4, gap = 0.3,
    anno_zoom(panel = "G1", xlim = c(6, 8.5), ylim = c(-1, 1),
              label = "G1 zoom"),
    anno_zoom(panel = "G2", xlim = c(1, 3.5), ylim = c(2.4, 4.4),
              label = "G2 zoom"))
  bm <- ggplot2::ggplot_build(qm)
  pm <- attr(bm, "ggutils_anno")[[1]]$panels
  expect_length(pm, 2L)
  ## panel G1: only the first zoom element resolves; panel G2: only the second
  expect_false(is.null(pm[[1]][[1]]$rows))
  expect_null(pm[[1]][[2]]$rows)
  expect_null(pm[[2]][[1]]$rows)
  expect_false(is.null(pm[[2]][[2]]$rows))
  expect_equal(pm[[1]][[1]]$coord_xlim, c(6, 8.5))
  expect_equal(pm[[2]][[2]]$coord_xlim, c(1, 3.5))
  expect_true(all(pm[[1]][[1]]$zoom_plot$data$grp == "G1"))
  expect_true(all(pm[[2]][[2]]$zoom_plot$data$grp == "G2"))
  gm <- ggplot2::ggplotGrob(qm)
  ## one shared track column (2 extra columns: track + gap)
  expect_equal(length(gm$widths), length(g0$widths) + 2L)
  expect_length(grep("^ggutils\\.anno-zoom-rect-", gm$layout$name), 2L)
  expect_silent(ggplot2::ggplotGrob(qm))
  expect_error(anno_zoom(panel = 1), "panel")

  ## a custom zoom plot still builds on a faceted main plot
  spark <- ggplot2::ggplot(d[d$facet == "A", ], ggplot2::aes(x, y)) +
    ggplot2::geom_point()
  qc <- p + anno_track("top", height = 3, panel = "A",
    anno_zoom(xlim = c(2, 4), ylim = c(-1, 1), zoom_plot = spark))
  expect_silent(ggplot2::ggplotGrob(qc))
})


test_that("anno_zoom with no xlim / ylim shows a full-panel overview inset", {
  d <- anno_zoom_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
  q <- p + anno_track("right", height = 4, gap = 0.3,
    anno_zoom(y = 0.7, height = 0.5, label = "overview"))
  b <- ggplot2::ggplot_build(q)
  res <- attr(b, "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_equal(res$type, "zoom")
  expect_equal(as.numeric(res$rows[1, ]), c(0, 1, 0, 1))
  ## highlight rectangle covers the whole panel
  g <- ggplot2::ggplotGrob(q)
  rn <- grep("^ggutils\\.anno-zoom-rect-", g$layout$name, value = TRUE)
  expect_length(rn, 1L)
  rg <- g$grobs[[which(g$layout$name == rn)]]
  expect_equal(as.numeric(rg$x), 0.5)
  expect_equal(as.numeric(rg$y), 0.5)
  expect_equal(as.numeric(rg$width), 1)
  expect_equal(as.numeric(rg$height), 1)
  ## the inset keeps the same axis ranges as the main panel
  zb <- ggplot2::ggplot_build(res$zoom_plot)
  pb <- ggplot2::ggplot_build(p)
  expect_equal(zb$layout$panel_params[[1]]$x$continuous_range,
               pb$layout$panel_params[[1]]$x$continuous_range)
  expect_equal(zb$layout$panel_params[[1]]$y$continuous_range,
               pb$layout$panel_params[[1]]$y$continuous_range)
  expect_silent(ggplot2::ggplotGrob(p + anno_track("top", height = 3,
    anno_zoom(x = 0.3, y = 0.5, width = 0.25, height = 0.9,
              rect = FALSE, label = "overview"))))
})


test_that("named facet combinations target individual panels in a 2D facet_grid", {
  set.seed(5)
  dm <- expand.grid(
    x = seq(0, 10, length.out = 32),
    grp = c("G1", "G2"), treat = c("T1", "T2"),
    KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
  )
  dm$y <- cos(dm$x) + ifelse(dm$grp == "G2", 4, 0) +
    ifelse(dm$treat == "T2", 2, 0) + rnorm(nrow(dm), 0, 0.12)
  pm <- ggplot2::ggplot(dm, ggplot2::aes(x, y)) +
    ggplot2::geom_line() + ggplot2::geom_point() +
    ggplot2::facet_grid(grp ~ treat, scales = "free_y")

  q <- pm + anno_track("right", height = 3.4, gap = 0.22,
    anno_zoom(panel = c(grp = "G1", treat = "T1"),
              xlim = c(0, 2.5), ylim = c(-1, 1)),
    anno_zoom(panel = list(grp = "G1", treat = "T2"),
              xlim = c(6, 8.5), ylim = c(1, 3)),
    anno_zoom(panel = c(grp = "G2", treat = "T1"),
              xlim = c(3, 5.5), ylim = c(3, 5)),
    anno_zoom(panel = c(grp = "G2", treat = "T2"),
              xlim = c(7.5, 10), ylim = c(5, 7)))

  b <- ggplot2::ggplot_build(q)
  tr <- attr(b, "ggutils_anno")[[1]]
  meta <- b$layout$layout
  expect_length(tr$panels, 4L)
  expect_true(all(c("grp", "treat") %in% names(meta)))
  for (i in seq_len(nrow(meta))) {
    hits <- which(vapply(tr$panels[[i]], function(z) {
      !is.null(z$rows) && nrow(z$rows) > 0L
    }, logical(1)))
    expect_length(hits, 1L)
    z <- tr$panels[[i]][[hits]]
    expect_equal(z$type, "zoom")
    expect_true(all(as.character(z$zoom_plot$data$grp) ==
                      as.character(meta$grp[i])))
    expect_true(all(as.character(z$zoom_plot$data$treat) ==
                      as.character(meta$treat[i])))
    if (meta$grp[i] == "G1" && meta$treat[i] == "T1") {
      expect_equal(z$coord_xlim, c(0, 2.5))
    }
    if (meta$grp[i] == "G2" && meta$treat[i] == "T2") {
      expect_equal(z$coord_xlim, c(7.5, 10))
    }
  }
  g <- ggplot2::ggplotGrob(q)
  expect_length(grep("^ggutils\\.anno-zoom-rect-", g$layout$name), 4L)
  expect_silent(ggplot2::ggplotGrob(q))
})


test_that("zoom source rectangle and two dashed connectors are on by default", {
  d <- anno_zoom_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
  q <- p + anno_track("right", height = 4, gap = 0.3,
    anno_zoom(xlim = c(3, 5), ylim = c(-0.8, 0.6)))
  g <- ggplot2::ggplotGrob(q)
  rn <- grep("^ggutils\\.anno-zoom-rect-", g$layout$name, value = TRUE)
  cn <- grep("^ggutils\\.anno-zoom-connect-", g$layout$name, value = TRUE)
  expect_length(rn, 1L)
  expect_length(cn, 1L)
  cg <- g$grobs[[which(g$layout$name == cn)]]
  expect_s3_class(cg, "ggutils_anno_zoom_conn")
  expect_length(cg$segments, 2L)
  expect_equal(cg$gp$lty, 2)
  expect_equal(cg$gp$col, "grey50")
  ## connector lines are not truncated at the panel border: both segments
  ## keep their full length and end at the zoom box corners
  mc <- grid::makeContent(cg)
  expect_length(mc$children, 2L)
  for (i in 1:2) {
    ch <- mc$children[[i]]
    sg <- cg$segments[[i]]
    expect_equal(grid::convertX(ch$x0, "npc", valueOnly = TRUE),
                 grid::convertX(sg$x0, "npc", valueOnly = TRUE),
                 tolerance = 1e-6)
    expect_equal(grid::convertX(ch$x1, "npc", valueOnly = TRUE),
                 grid::convertX(sg$x1, "npc", valueOnly = TRUE),
                 tolerance = 1e-6)
    expect_equal(grid::convertY(ch$y1, "npc", valueOnly = TRUE),
                 grid::convertY(sg$y1, "npc", valueOnly = TRUE),
                 tolerance = 1e-6)
  }

  ## connect = FALSE drops only the connectors
  q0 <- p + anno_track("right", height = 4, gap = 0.3,
    anno_zoom(xlim = c(3, 5), ylim = c(-0.8, 0.6), connect = FALSE))
  g0 <- ggplot2::ggplotGrob(q0)
  expect_length(grep("^ggutils\\.anno-zoom-rect-", g0$layout$name), 1L)
  expect_length(grep("^ggutils\\.anno-zoom-connect-", g0$layout$name), 0L)

  ## top track connectors also exist (two dashed segments)
  qt <- p + anno_track("top", height = 3, gap = 0.25,
    anno_zoom(xlim = c(3, 5), ylim = c(-0.8, 0.6)))
  gt <- ggplot2::ggplotGrob(qt)
  expect_length(grep("^ggutils\\.anno-zoom-connect-", gt$layout$name), 1L)
  cgt <- gt$grobs[[which(grepl("^ggutils\\.anno-zoom-connect-",
                               gt$layout$name))]]
  expect_length(cgt$segments, 2L)
  mct <- grid::makeContent(cgt)
  expect_length(mct$children, 2L)
  for (i in 1:2) {
    ch <- mct$children[[i]]
    sg <- cgt$segments[[i]]
    expect_equal(grid::convertY(ch$y1, "npc", valueOnly = TRUE),
                 grid::convertY(sg$y1, "npc", valueOnly = TRUE),
                 tolerance = 1e-6)
  }
})


test_that("multiple zoom regions work in one plot and across facet panels", {
  d <- anno_zoom_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point()
  q <- p + anno_track("right", height = 3.6, gap = 0.28,
    anno_zoom(xlim = c(1, 3), ylim = c(-1, 1),
              y = 0.72, height = 0.42, label = "A"),
    anno_zoom(xlim = c(6, 8), ylim = c(-1, 1),
              y = 0.24, height = 0.42, label = "B"))
  res <- attr(ggplot2::ggplot_build(q), "ggutils_anno")[[1]]$panels[[1]]
  expect_length(res, 2L)
  expect_true(all(vapply(res, function(z) {
    !is.null(z$rows) && nrow(z$rows) > 0L
  }, logical(1))))
  g <- ggplot2::ggplotGrob(q)
  expect_length(grep("^ggutils\\.anno-zoom-rect-", g$layout$name), 2L)
  expect_length(grep("^ggutils\\.anno-zoom-connect-", g$layout$name), 2L)
  expect_silent(ggplot2::ggplotGrob(q))

  ## faceted: Panel A gets two zoom boxes in its track cell, Panel B gets one
  d$facet <- rep(c("Panel A", "Panel B"), each = 20)
  pf <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point() +
    ggplot2::facet_wrap(~facet, ncol = 1, scales = "free_y")
  qf <- pf + anno_track("right", height = 3.2, gap = 0.25,
    anno_zoom(panel = "Panel A", xlim = c(1, 3), ylim = c(-1, 1),
              y = 0.72, height = 0.42, label = "A1"),
    anno_zoom(panel = "Panel A", xlim = c(6, 8), ylim = c(-1, 1),
              y = 0.24, height = 0.42, label = "A2"),
    anno_zoom(panel = "Panel B", xlim = c(3, 5), ylim = c(-1, 1),
              label = "B1"))
  tr <- attr(ggplot2::ggplot_build(qf), "ggutils_anno")[[1]]$panels
  expect_length(tr, 2L)
  has <- function(z) !is.null(z$rows) && nrow(z$rows) > 0L
  expect_equal(vapply(tr[[1]], has, logical(1)), c(TRUE, TRUE, FALSE))
  expect_equal(vapply(tr[[2]], has, logical(1)), c(FALSE, FALSE, TRUE))
  expect_true(all(tr[[1]][[1]]$zoom_plot$data$facet == "Panel A"))
  expect_true(all(tr[[1]][[2]]$zoom_plot$data$facet == "Panel A"))
  expect_true(all(tr[[2]][[3]]$zoom_plot$data$facet == "Panel B"))
  gf <- ggplot2::ggplotGrob(qf)
  expect_length(grep("^ggutils\\.anno-zoom-rect-", gf$layout$name), 3L)
  expect_length(grep("^ggutils\\.anno-zoom-connect-", gf$layout$name), 3L)
  expect_silent(ggplot2::ggplotGrob(qf))
})

test_that("zoom axes = TRUE draws axis labels outside the box in the main theme style", {
  d <- anno_zoom_data()
  p <- ggplot2::ggplot(d, ggplot2::aes(x, y)) + ggplot2::geom_point() +
    ggplot2::theme_bw(base_size = 11) +
    ggplot2::theme(axis.text.x = ggplot2::element_text(colour = "#E31A1C",
                                                        size = 12))
  expect_error(anno_zoom(xlim = c(1, 2), axes = "yes"), "axes")
  expect_error(anno_zoom(xlim = c(1, 2), axes_size = 0), "axes_size")

  q0 <- p + anno_track("right", height = 4, gap = 0.3,
    anno_zoom(xlim = c(3, 5), ylim = c(-0.8, 0.6), axes = FALSE))
  q1 <- p + anno_track("right", height = 4, gap = 0.3,
    anno_zoom(xlim = c(3, 5), ylim = c(-0.8, 0.6)))
  tr0 <- attr(ggplot2::ggplot_build(q0), "ggutils_anno")[[1]]$panels[[1]][[1]]
  tr1 <- attr(ggplot2::ggplot_build(q1), "ggutils_anno")[[1]]$panels[[1]][[1]]
  expect_null(tr0$axes_data)
  expect_true(!is.null(tr1$axes_data) && nrow(tr1$axes_data$x) > 0L)
  expect_match(tr1$axes_style$x$text$colour, "^#E31A1C")
  expect_equal(tr1$axes_style$x$text$size, 12)
  g1 <- ggplot2::ggplotGrob(q1)
  expect_length(grep("^ggutils\\.anno-right-", g1$layout$name), 1L)

  ## four sides with outside axes, left track placed outside the main labels
  q4 <- p +
    anno_track("top", height = 2.6, gap = 0.24,
      anno_zoom(xlim = c(1, 3), ylim = c(-1, 1), axes = TRUE)) +
    anno_track("right", height = 3, gap = 0.24,
      anno_zoom(xlim = c(6, 8), ylim = c(-1, 1), axes = TRUE)) +
    anno_track("bottom", height = 2.6, gap = 0.24,
      anno_zoom(xlim = c(3, 5), ylim = c(-1, 1), axes = TRUE)) +
    anno_track("left", height = 3, gap = 0.24, place = "outside",
      anno_zoom(xlim = c(2, 4), ylim = c(-1, 1), axes = TRUE))
  expect_silent(ggplot2::ggplotGrob(q4))
})
