## Annotation track legends: show.legend = TRUE on anno_rect() / anno_point()
## A legend-only layer is added to the plot, so ggplot2 draws a standard
## legend (theme position, guide_*(), merging with the plot's own legends).
suppressMessages(library(ggplot2))
library(ggutils)

out_dir <- Sys.getenv("ggutils_FIG_DIR", unset = file.path(tempdir(), "ggutils-examples"))
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

## 1. three stacked annotation layers with three different groupings:
##    blocks grouped by pathway  -> fill legend (rectangle keys)
##    points grouped by stage    -> shape legend (point keys)
##    points grouped by response -> colour legend (point keys)
d <- data.frame(
  cat = factor(paste0("C", 1:12)),
  value = c(4.2, 5.1, 4.8, 6.3, 3.9, 4.4, 5.6, 6.0, 2.8, 3.4, 4.1, 5.2),
  pathway = rep(c("Pathway A", "Pathway B", "Pathway C"), each = 4),
  stage = rep(c("Early", "Late"), times = 6),
  response = rep(c("High", "Low"), each = 6)
)

p <- ggplot(d, aes(cat, value)) +
  geom_col(width = 0.72, fill = "grey75") +
  labs(title = "Three annotation layers, three grouping legends",
       x = NULL, y = "Score")

p1 <- p +
  anno_track("top", height = 0.7,
    anno_rect(aes(fill = pathway), width = 0.86, show.legend = TRUE)) +
  anno_track("top", height = 0.8,
    anno_point(aes(shape = stage), size = 3, colour = "grey20",
               show.legend = TRUE)) +
  anno_track("bottom", height = 0.7,
    anno_point(aes(colour = response), size = 3, show.legend = TRUE))
ggsave(file.path(out_dir, "anno-legend-01-three-layers.png"), p1, width = 8.2, height = 5.2,
       dpi = 150)

## 2. the same grouping mapped to fill (blocks) and colour (points) shares
##    one standard ggplot2 legend
d2 <- data.frame(
  cat = factor(paste0("C", 1:6)),
  value = c(3, 6, 2, 8, 5, 1),
  group = rep(c("g1", "g2"), each = 3)
)
p2 <- ggplot(d2, aes(cat, value)) +
  geom_col(aes(fill = group), width = 0.7) +
  labs(title = "Same grouping on two layers merges into one legend",
       x = NULL, y = "Value") +
  anno_track("top", height = 0.6,
    anno_rect(aes(fill = group), width = 0.85, show.legend = TRUE)) +
  anno_track("bottom", height = 0.6,
    anno_point(aes(colour = group), size = 3, show.legend = TRUE))
ggsave(file.path(out_dir, "anno-legend-02-merged.png"), p2, width = 7.2, height = 4.6,
       dpi = 150)

## 3. manual colour vectors (no aes() mapping): `group` labels the keys and
##    the colour at each group's first position becomes its key colour
d3 <- data.frame(
  cat = factor(paste0("C", 1:4)),
  value = c(3, 5, 2, 4)
)
p3 <- ggplot(d3, aes(cat, value)) +
  geom_col(width = 0.7, fill = "grey75") +
  labs(title = "Legend from manual colour vectors + group labels",
       x = NULL, y = "Value") +
  anno_track("bottom", height = 0.6,
    anno_rect(
      x = c("C1", "C2", "C3", "C4"),
      group = c("g1", "g1", "g2", "g2"),
      fill = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
      colour = c("#E31A1C", "#E31A1C", "#1E78B4", "#1E78B4"),
      linewidth = 0.7, width = 0.8, show.legend = TRUE
    )
  )
ggsave(file.path(out_dir, "anno-legend-03-manual.png"), p3, width = 7.2, height = 4.6,
       dpi = 150)
