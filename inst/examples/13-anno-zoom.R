## Zoomed insets inside annotation tracks: anno_track(..., anno_zoom(...))
## A zoom element magnifies a data rectangle of the main plot: an inset panel
## is drawn in the track cell and a highlight rectangle marks the source
## region on the main panel.  All examples leave the inset position/size at
## its defaults: x = 0.5, y = 0.5, width = 1, height = 1, i.e. the inset fills
## the whole track cell.
suppressMessages(library(ggplot2))
library(ggutils)

out_dir <- Sys.getenv("ggutils_FIG_DIR", unset = file.path(tempdir(), "ggutils-examples"))
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

set.seed(1)
d <- data.frame(x = seq(0, 10, length.out = 70))
d$y <- sin(d$x) + rnorm(nrow(d), 0, 0.18)
d$group <- factor(ifelse(d$y >= 0, "above", "below"))

## 1. right track: continuous region, shaded source rectangle, label and the
##    main plot's legend kept beside the inset
p1 <- ggplot(d, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.6) +
  geom_point(aes(colour = group), size = 1.8) +
  scale_colour_manual(values = c(above = "#E31A1C", below = "#1E78B4")) +
  labs(title = "Zoom inset on the right", x = "x", y = "y") +
  theme_bw(base_size = 11)

q1 <- p1 + anno_track("right", height = 4.2, gap = 0.30,
  anno_zoom(
    xlim = c(4, 6), ylim = c(-1, 1),
    rect_colour = "#E31A1C", rect_fill = "#E31A1C", rect_alpha = 0.12,
    label = "zoom x 4-6"
  )
)
ggsave(file.path(out_dir, "anno-zoom-01-basic.png"), q1, width = 9.0, height = 5.0, dpi = 150)

## 2. top track: only xlim is given, so the zoom keeps the full y axis.
##    A normal anno_rect() track sits between the zoom row and the panel.
p2 <- ggplot(d, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.6) +
  geom_point(size = 1.6) +
  labs(title = "Top track zoom (x range only) + a rect track",
       x = "x", y = "y") +
  theme_bw(base_size = 11)

q2 <- p2 +
  anno_track("top", height = 3.3, gap = 0.28,
    anno_zoom(
      xlim = c(6, 8.5),
      border_colour = "#1E78B4", border_linewidth = 0.8
    )
  ) +
  anno_track("top", height = 0.28, gap = 0.08,
    anno_rect(
      x = c(6, 8.5), group = c("highlight", "highlight"),
      fill = "#1E78B4", colour = "#1E78B4", width = 0.06,
      show.legend = FALSE
    )
  )
ggsave(file.path(out_dir, "anno-zoom-02-top.png"), q2, width = 7.2, height = 5.4, dpi = 150)

## 3. discrete axis: category names define the region (C2-C4)
dd <- data.frame(
  cat = factor(paste0("C", 1:6)),
  value = c(3, 6, 2, 8, 5, 1),
  grp = c("g1", "g1", "g2", "g2", "g2", "g1")
)
pd <- ggplot(dd, aes(cat, value)) +
  geom_col(aes(fill = grp), width = 0.72) +
  labs(title = "Discrete axis zoom: categories C2-C4", x = "category", y = "value") +
  theme_bw(base_size = 11)

qd <- pd + anno_track("right", height = 4.5, gap = 0.30,
  anno_zoom(
    xlim = c("C2", "C4"),
    label = "C2-C4"
  )
)
ggsave(file.path(out_dir, "anno-zoom-03-discrete.png"), qd, width = 8.6, height = 4.8, dpi = 150)

## 4. coord_flip(): the inset and highlight follow the swapped axes
pf <- ggplot(d, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.6) +
  geom_point(size = 1.6) +
  labs(title = "Zoom on a flipped plot", x = "x", y = "y") +
  theme_bw(base_size = 11) +
  coord_flip()

qf <- pf + anno_track("top", height = 3.4, gap = 0.28,
  anno_zoom(
    xlim = c(4, 6), ylim = c(-1, 1),
    border_colour = "#208A42", border_linewidth = 0.8
  )
)
ggsave(file.path(out_dir, "anno-zoom-04-flip.png"), qf, width = 7.2, height = 5.4, dpi = 150)

## 5. log-scaled x axis + custom inset theme
dl <- data.frame(x = exp(seq(0, log(1000), length.out = 90)))
dl$y <- log10(dl$x) + rnorm(nrow(dl), 0, 0.12)
pl <- ggplot(dl, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.6) +
  geom_point(size = 1.6) +
  scale_x_log10() +
  labs(title = "Zoom on a log-scaled axis", x = "x (log)", y = "y") +
  theme_bw(base_size = 11)

ql <- pl + anno_track("right", height = 4.2, gap = 0.30,
  anno_zoom(
    xlim = c(20, 100), ylim = c(0.8, 1.4),
    border_colour = "#6E4B9E", border_linewidth = 0.8,
    theme = theme_minimal(base_size = 7.5)
  )
)
ggsave(file.path(out_dir, "anno-zoom-05-log.png"), ql, width = 9.0, height = 5.0, dpi = 150)

## 6. custom zoom_plot: rendered as given instead of cloning the main plot
spark <- ggplot(d[d$x >= 4 & d$x <= 6, ], aes(x, y)) +
  geom_area(fill = "#E6C2DC", alpha = 0.7) +
  geom_line(colour = "#89288F", linewidth = 0.6) +
  geom_point(size = 1.5, colour = "#89288F") +
  theme_minimal(base_size = 7)

q6 <- p2 + anno_track("right", height = 3.8, gap = 0.28,
  anno_zoom(
    xlim = c(4, 6), ylim = c(-1, 1),
    zoom_plot = spark,
    border_colour = "#89288F", border_linewidth = 0.8
  )
)
ggsave(file.path(out_dir, "anno-zoom-06-custom.png"), q6, width = 8.6, height = 5.0, dpi = 150)

## 7. faceted plot (facet_wrap, free_y): panel = selects the panel whose data
##    is magnified; the source rectangle and inset belong to that panel only
set.seed(2)
df <- data.frame(
  x = rep(seq(0, 10, length.out = 45), times = 2),
  facet = rep(c("Panel A", "Panel B"), each = 45)
)
df$y <- sin(df$x) + ifelse(df$facet == "Panel A", 0, 3) +
  rnorm(nrow(df), 0, 0.16)
pf <- ggplot(df, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.6) +
  geom_point(size = 1.4) +
  facet_wrap(~facet, ncol = 1, scales = "free_y") +
  labs(title = "Faceted zoom: selected facet panel A", x = "x", y = "y") +
  theme_bw(base_size = 11)

qf <- pf + anno_track("right", height = 4.2, gap = 0.30, panel = "Panel A",
  anno_zoom(
    xlim = c(3, 5), ylim = c(-1, 1),
    rect_colour = "#208A42", rect_fill = "#208A42", rect_alpha = 0.12,
    label = "Panel A: x 3-5"
  )
)
ggsave(file.path(out_dir, "anno-zoom-07-facet-wrap.png"), qf, width = 8.8, height = 6.4, dpi = 150)

## 8. faceted plot (facet_grid) with both panels selected by panel = "G1"
set.seed(3)
dg <- data.frame(
  x = rep(seq(0, 10, length.out = 45), times = 2),
  grp = rep(c("G1", "G2"), each = 45)
)
dg$y <- cos(dg$x) + ifelse(dg$grp == "G2", 2.5, 0) + rnorm(nrow(dg), 0, 0.15)
pg <- ggplot(dg, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.6) +
  geom_point(size = 1.4) +
  facet_grid(grp ~ ., scales = "free_y") +
  labs(title = "Faceted zoom: facet_grid panel G1", x = "x", y = "y") +
  theme_bw(base_size = 11)

qg <- pg + anno_track("top", height = 3.3, gap = 0.28, panel = "G1",
  anno_zoom(
    xlim = c(6, 8.5), ylim = c(-1, 1),
    border_colour = "#1E78B4", border_linewidth = 0.8
  )
)
ggsave(file.path(out_dir, "anno-zoom-08-facet-grid.png"), qg, width = 7.6, height = 6.0, dpi = 150)


## 9. no xlim / ylim at all: the whole panel becomes an overview inset
p9 <- ggplot(d, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.6) +
  geom_point(size = 1.6) +
  labs(title = "Full-panel overview inset (xlim = ylim = NULL)",
       x = "x", y = "y") +
  theme_bw(base_size = 11)
q9 <- p9 + anno_track("right", height = 4.0, gap = 0.30,
  anno_zoom(
    theme = theme_bw(base_size = 7),
    rect_colour = "#F47D2B", rect_linewidth = 0.8,
    border_colour = "#F47D2B", border_linewidth = 0.8,
    label = "overview"
  )
)
ggsave(file.path(out_dir, "anno-zoom-09-full.png"), q9, width = 8.8, height = 5.0, dpi = 150)

## 10. facet_grid: different zoom for different sub-panels in ONE track.
##     anno_zoom(panel = ...) targets individual facet panels, so two zoom
##     elements can share the same right track column and each lands beside
##     its own facet panel.
set.seed(4)
dm <- data.frame(
  x = rep(seq(0, 10, length.out = 45), times = 2),
  grp = rep(c("G1", "G2"), each = 45)
)
dm$y <- cos(dm$x) + ifelse(dm$grp == "G2", 3, 0) + rnorm(nrow(dm), 0, 0.15)
pm <- ggplot(dm, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.6) +
  geom_point(size = 1.4) +
  facet_grid(grp ~ ., scales = "free_y") +
  labs(title = "facet_grid: per-panel zoom elements in one track",
       x = "x", y = "y") +
  theme_bw(base_size = 11)

qm <- pm + anno_track("right", height = 4.2, gap = 0.30,
  anno_zoom(panel = "G1", xlim = c(6, 8.5), ylim = c(-1, 1),
            label = "G1 zoom"),
  anno_zoom(panel = "G2", xlim = c(1, 3.5), ylim = c(2.4, 4.4),
            label = "G2 zoom")
)
ggsave(file.path(out_dir, "anno-zoom-10-facet-grid-multi.png"), qm, width = 8.6, height = 6.4,
       dpi = 150)

## 11. facet_grid with row x col facets (2 x 2): every panel gets its own
##     zoom element, targeted by a named facet combination
##     panel = c(grp = ..., treat = ...)
set.seed(5)
dm2 <- expand.grid(
  x = seq(0, 10, length.out = 32),
  grp = c("G1", "G2"), treat = c("T1", "T2"),
  KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE
)
dm2$y <- cos(dm2$x) + ifelse(dm2$grp == "G2", 4, 0) +
  ifelse(dm2$treat == "T2", 2, 0) + rnorm(nrow(dm2), 0, 0.12)

pm2 <- ggplot(dm2, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.55) +
  geom_point(size = 1.1) +
  facet_grid(grp ~ treat, scales = "free_y") +
  labs(title = "facet_grid (rows x cols): one zoom per sub-panel",
       x = "x", y = "y") +
  theme_bw(base_size = 10)

qm2 <- pm2 + anno_track("right", height = 3.4, gap = 0.22,
  anno_zoom(panel = c(grp = "G1", treat = "T1"),
            xlim = c(0, 2.5), ylim = c(-1, 1),
            align_panel = TRUE, label = "G1 / T1"),
  anno_zoom(panel = c(grp = "G1", treat = "T2"),
            xlim = c(6, 8.5), ylim = c(1, 3),
            align_panel = TRUE, label = "G1 / T2"),
  anno_zoom(panel = c(grp = "G2", treat = "T1"),
            xlim = c(3, 5.5), ylim = c(3, 5),
            align_panel = TRUE, label = "G2 / T1"),
  anno_zoom(panel = c(grp = "G2", treat = "T2"),
            xlim = c(7.5, 10), ylim = c(5, 7),
            align_panel = TRUE, label = "G2 / T2")
)
ggsave(file.path(out_dir, "anno-zoom-11-facet-grid-2d.png"), qm2, width = 10.0, height = 7.0,
       dpi = 150)

## 12. one plot, multiple zoom regions: two zoom elements in the same right
##     track stacked vertically, each with its own source highlight and
##     clipped dashed connectors
set.seed(6)
dn <- data.frame(x = seq(0, 10, length.out = 80))
dn$y <- sin(dn$x * 1.4) + cos(dn$x * 0.5) * 0.5 + rnorm(nrow(dn), 0, 0.15)
pn <- ggplot(dn, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.6) +
  geom_point(size = 1.5) +
  labs(title = "One plot, multiple zoom regions", x = "x", y = "y") +
  theme_bw(base_size = 11)

qn <- pn + anno_track("right", height = 3.6, gap = 0.28,
  anno_zoom(
    xlim = c(1, 3), ylim = c(-1.5, 0),
    x = 0.5, y = 0.72, width = 1, height = 0.42,
    rect_colour = "#1E78B4", border_colour = "#1E78B4",
    border_linewidth = 0.8, label = "A"
  ),
  anno_zoom(
    xlim = c(6.8, 9), ylim = c(-0.5, 1.3),
    x = 0.5, y = 0.24, width = 1, height = 0.42,
    rect_colour = "#E31A1C", border_colour = "#E31A1C",
    border_linewidth = 0.8, label = "B"
  )
)
ggsave(file.path(out_dir, "anno-zoom-12-multi-regions.png"), qn, width = 8.8, height = 5.2,
       dpi = 150)

## 13. faceted plot with multiple zoom regions: Panel A has two separate zoom
##     boxes in its right track cell, Panel B has one; all in one track
set.seed(7)
dfm2 <- data.frame(
  x = rep(seq(0, 10, length.out = 50), times = 2),
  facet = rep(c("Panel A", "Panel B"), each = 50)
)
dfm2$y <- sin(dfm2$x) + rnorm(nrow(dfm2), 0, 0.14) +
  ifelse(dfm2$facet == "Panel B", 2.5, 0)
pfm2 <- ggplot(dfm2, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.6) +
  geom_point(size = 1.3) +
  facet_wrap(~facet, ncol = 1, scales = "free_y") +
  labs(title = "Facets, multiple zoom regions per panel", x = "x", y = "y") +
  theme_bw(base_size = 11)

qm2 <- pfm2 + anno_track("right", height = 3.3, gap = 0.25,
  anno_zoom(panel = "Panel A", xlim = c(1, 3), ylim = c(-1, 1),
            x = 0.5, y = 0.78, width = 1, height = 0.36,
            rect_colour = "#1E78B4", border_colour = "#1E78B4",
            border_linewidth = 0.8, label = "A: x 1-3"),
  anno_zoom(panel = "Panel A", xlim = c(6.5, 8.5), ylim = c(-1, 1),
            x = 0.5, y = 0.22, width = 1, height = 0.36,
            rect_colour = "#E31A1C", border_colour = "#E31A1C",
            border_linewidth = 0.8, label = "A: x 6.5-8.5"),
  anno_zoom(panel = "Panel B", xlim = c(3.5, 5.5), ylim = c(2, 4),
            x = 0.5, y = 0.5, width = 1, height = 0.8,
            rect_colour = "#208A42", border_colour = "#208A42",
            border_linewidth = 0.8, label = "B: x 3.5-5.5")
)
ggsave(file.path(out_dir, "anno-zoom-13-multi-region-facet.png"), qm2, width = 8.8, height = 7.0,
       dpi = 150)

## 14. one plot with zoom insets on all four sides (top / right / bottom / left)
set.seed(8)
d14 <- data.frame(x = seq(0, 10, length.out = 90))
d14$y <- sin(d14$x * 1.35) + cos(d14$x * 0.55) * 0.5 +
  rnorm(nrow(d14), 0, 0.14)
p14 <- ggplot(d14, aes(x, y)) +
  geom_line(colour = "grey45", linewidth = 0.6) +
  geom_point(size = 1.5) +
  labs(title = "One plot: zoom insets on all four sides", x = "x", y = "y") +
  theme_bw(base_size = 11)

q14 <- p14 +
  anno_track("top", height = 2.6, gap = 0.24,
    anno_zoom(xlim = c(1, 3), ylim = c(0.2, 1.3),
              rect_colour = "#1E78B4", border_colour = "#1E78B4",
              border_linewidth = 0.8, label = "top")) +
  anno_track("right", height = 2.9, gap = 0.24,
    anno_zoom(xlim = c(8, 10), ylim = c(-0.2, 1.2),
              rect_colour = "#E31A1C", border_colour = "#E31A1C",
              border_linewidth = 0.8, label = "right")) +
  anno_track("bottom", height = 2.6, gap = 0.24,
    anno_zoom(xlim = c(6, 8), ylim = c(-1.2, 0.1),
              rect_colour = "#208A42", border_colour = "#208A42",
              border_linewidth = 0.8, label = "bottom")) +
  anno_track("left", height = 2.9, gap = 0.24, place = "outside",
    anno_zoom(xlim = c(3, 5), ylim = c(-0.6, 0.8),
              rect_colour = "#6E4B9E", border_colour = "#6E4B9E",
              border_linewidth = 0.8, label = "left"))
ggsave(file.path(out_dir, "anno-zoom-14-four-sides.png"), q14, width = 11.0, height = 8.0,
       dpi = 150)

## 15. default axes = TRUE (with align_panel = TRUE): axis ticks and tick labels
##     are drawn OUTSIDE the inset box (bottom x / left y, like the main plot).  The
##     plot panel still fills the track cell and stays aligned with the main
##     panel; the track reserves the extra clearance automatically.
q15 <- p1 + anno_track("right", height = 4.2, gap = 0.30,
  anno_zoom(
    xlim = c(4, 6), ylim = c(-1, 1),
    label = "axes = TRUE",
    rect_colour = "#E31A1C", rect_fill = "#E31A1C", rect_alpha = 0.12
  )
)
ggsave(file.path(out_dir, "anno-zoom-15-axes.png"), q15, width = 9.6, height = 5.0, dpi = 150)

## 16. the outside axes inherit the main plot's axis style: font size,
##     colour, face / family, angle, label margins and tick marks (length,
##     colour, line width, line type)
p16 <- p1 + theme(
  axis.text.x = element_text(colour = "#E31A1C", face = "bold", size = 11),
  axis.text.y = element_text(colour = "#1E78B4", face = "italic", size = 9),
  axis.ticks = element_line(colour = "#208A42", linewidth = 0.8,
                            linetype = 2),
  axis.ticks.length = grid::unit(4, "pt")
)
q16 <- p16 + anno_track("right", height = 4.2, gap = 0.30,
  anno_zoom(
    xlim = c(4, 6), ylim = c(-1, 1),
    axes = TRUE, label = "theme style",
    rect_colour = "#E31A1C", rect_fill = "#E31A1C", rect_alpha = 0.12
  )
)
ggsave(file.path(out_dir, "anno-zoom-16-axes-theme.png"), q16, width = 9.6, height = 5.0,
       dpi = 150)

## 17. outside axes on all four sides: the track adds its own clearance
##     (extra gap / padding row / padding column); on a left track use
##     place = "outside" so the inset's y labels sit outside the main y labels
q17 <- p1 +
  anno_track("top", height = 2.6, gap = 0.24,
    anno_zoom(xlim = c(1, 3), ylim = c(-1, 1), axes = TRUE,
              rect_colour = "#1E78B4", border_colour = "#1E78B4",
              border_linewidth = 0.8, label = "top")) +
  anno_track("right", height = 3.4, gap = 0.24,
    anno_zoom(xlim = c(8, 10), ylim = c(-0.2, 1.2), axes = TRUE,
              rect_colour = "#E31A1C", border_colour = "#E31A1C",
              border_linewidth = 0.8, label = "right")) +
  anno_track("bottom", height = 2.6, gap = 0.24,
    anno_zoom(xlim = c(6, 8), ylim = c(-1.2, 0.1), axes = TRUE,
              rect_colour = "#208A42", border_colour = "#208A42",
              border_linewidth = 0.8, label = "bottom")) +
  anno_track("left", height = 3.2, gap = 0.24, place = "outside",
    anno_zoom(xlim = c(3, 5), ylim = c(-0.6, 0.8), axes = TRUE,
              rect_colour = "#6E4B9E", border_colour = "#6E4B9E",
              border_linewidth = 0.8, label = "left"))
ggsave(file.path(out_dir, "anno-zoom-17-axes-four-sides.png"), q17, width = 11.6, height = 8.8,
       dpi = 150)
