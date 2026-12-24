# Run from the package root with ggutils 0.0.5 installed.
library(ggplot2)
library(ggutils)
stopifnot(packageVersion("ggutils") == "0.0.5")
out <- "figures/validation"
dir.create(out, recursive = TRUE, showWarnings = FALSE)
save_plot <- function(p, file) {
  ggsave(file.path(out, file), plot = p, device = ragg::agg_png,
         width = 8.4, height = 4.4, units = "in", dpi = 140, bg = "white")
}
style <- theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold", size = 16, colour = "#142C40"),
        plot.subtitle = element_text(colour = "#43586B", margin = margin(b = 14)),
        panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
        strip.text = element_text(face = "bold", colour = "#243F54"),
        plot.margin = margin(15, 18, 12, 16), panel.spacing = grid::unit(1, "cm"))

# Repeated keys have different numeric values and different colours by panel.
series <- data.frame(item = rep(LETTERS[1:5], 2),
                     score = c(4, 12, 32, 60, 28, 45, 25, 12, 8, 3),
                     run = rep(c("Run 1", "Run 2"), each = 5))
p <- ggplot(series, aes(item, score, colour = run)) +
  geom_line(aes(group = run), linewidth = 0.9) +
  geom_point(size = 3) + facet_wrap(~run) +
  scale_x_discrete(breaks = c("A", "C", "E")) +
  scale_y_log10(breaks = c(3, 10, 30, 60), limits = c(2.5, 70)) +
  scale_colour_manual(values = c("#097E78", "#BB532B")) +
  anno_track("top", height = 0.7, anno_text(aes(label = score, colour = run),
                                               fontface = "bold")) +
  anno_track("bottom", height = 0.75, anno_bar(aes(value = score),
                                                max = 60, fill = "#627D95")) +
  labs(title = "Five observations per panel", x = NULL, y = "Score (log scale)",
       subtitle = "Labels and bars follow the observations even where the axis omits B and D.") +
  style + theme(legend.position = "none")
save_plot(p, "facet-alignment.png")

# Per-layer data must still be available when the same plot is drawn twice.
wave <- data.frame(t = seq(0, 10, length.out = 101))
wave$level <- sin(wave$t) + 0.12 * cos(6 * wave$t)
q <- ggplot(wave, aes(t, level)) +
  geom_line(data = wave, colour = "#284D63", linewidth = 0.6) +
  geom_point(data = wave, aes(colour = level), size = 1.5) +
  scale_colour_gradient(low = "#127C79", high = "#D16326") +
  anno_track("right", height = 4.5, gap = 0.25,
             anno_zoom(xlim = c(3.6, 5.5), ylim = c(-1.2, -0.3),
                       rect_colour = "#607A8E", connect_colour = "#607A8E",
                       border_colour = "#607A8E")) +
  labs(title = "Detail of the trough", x = "Time", y = "Level",
       subtitle = "The inset uses the same colour scale as the full series.") +
  style + theme(legend.position = "none")
invisible(ggplot_build(q))
save_plot(q, "zoom-colours.png")
stopifnot(all(vapply(q$layers, function(x) nrow(x$data) == nrow(wave), logical(1))))
