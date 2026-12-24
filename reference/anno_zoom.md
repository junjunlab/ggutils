# Zoomed inset annotation element

Adds a magnified view of a rectangular region of the main plot inside an
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md)
cell, and draws a highlight rectangle around the source region on the
main panel. `anno_zoom()` is only meant to be used as an element of
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md):
the track chooses the side, thickness, gap and panel placement, while
the element chooses the zoomed data region and how the inset looks
inside the track cell.

## Usage

``` r
anno_zoom(
  xlim = NULL,
  ylim = NULL,
  x = 0.5,
  y = 0.5,
  width = 1,
  height = 1,
  zoom_plot = NULL,
  expand = FALSE,
  clean = TRUE,
  legend = FALSE,
  theme = NULL,
  panel = NULL,
  rect = TRUE,
  rect_colour = "grey50",
  rect_linewidth = 0.6,
  rect_linetype = 2,
  rect_fill = NA,
  rect_alpha = NA,
  border = TRUE,
  border_colour = "grey30",
  border_linewidth = 0.5,
  bg = "white",
  label = NULL,
  label_size = 4,
  align_panel = TRUE,
  axes = TRUE,
  axes_size = NULL,
  connect = TRUE,
  connect_colour = "grey50",
  connect_linewidth = 0.6,
  connect_linetype = 2
)
```

## Arguments

- xlim, ylim:

  Data range to magnify as a length-2 vector (continuous axis:
  increasing numbers; discrete axis: two category names or level
  indices). `NULL` keeps the full axis range on that axis; leaving both
  `NULL` draws the whole panel as an overview inset.

- x, y:

  Centre of the zoom inset inside the track cell, in npc coordinates
  (`0.5` = centre).

- width, height:

  Size of the zoom inset as a fraction of the track cell (`1` = fill the
  cell), same convention as
  [`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md).

- zoom_plot:

  Optional custom plot for the inset (a `ggplot`, grob, `patchwork`
  composition or base `recordedplot`). When supplied it is rendered as
  given; `expand`, `clean`, `legend` and `theme` only apply to the
  automatic zoom clone.

- expand:

  If `TRUE`, allow the default ggplot2 expansion around the zoom limits;
  `FALSE` (default) fits the zoomed region exactly.

- clean:

  Remove the main plot's title, subtitle, caption and tag from the
  automatic zoom inset (`TRUE`, default).

- legend:

  Show the inset legend (`FALSE`, default; the main plot's legend is
  usually enough). Use `align_panel = FALSE` to retain it.

- theme:

  Optional
  [`ggplot2::theme()`](https://ggplot2.tidyverse.org/reference/theme.html)
  object added to the automatic zoom inset, e.g. smaller axis text.

- panel:

  Optional facet selection for this particular zoom element. Useful for
  putting several `anno_zoom()` elements with different regions into one
  [`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md):
  each element is drawn in the matching panel's track cell. Either a
  character vector of facet values (a panel matches when any facet
  variable equals one of them), or a **named** vector / list matching
  every facet variable, e.g. `c(grp = "G1", treat = "T1")` for one panel
  of a two-way
  [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html).
  Ignored on unfacetted plots; intersects with the enclosing track's
  `panel`.

- rect:

  Draw the highlight rectangle around the zoomed region on the main
  panel (`TRUE`, default).

- rect_colour, rect_linewidth, rect_linetype:

  Highlight rectangle outline colour, width and line type (defaults:
  grey50, 0.6, dashed).

- rect_fill, rect_alpha:

  Highlight rectangle fill colour and alpha (`NA` = no fill).

- border:

  Draw a border around the zoom inset cell (`TRUE`, default).

- border_colour, border_linewidth:

  Border colour and width.

- bg:

  Background colour behind the zoom inset (`NA` for transparent).

- label:

  Optional text label drawn in the top-left corner of the zoom inset.

- label_size:

  Label font size (mm, like
  [`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md)
  size).

- align_panel:

  If `TRUE` (default), suppress the inset's native ggplot axes / titles
  and zero its plot margins so the inset's data panel fills the whole
  track cell. On a right / left track the cell height equals the main
  panel height and on a top / bottom track the cell width equals the
  main panel width, so the zoomed panel lines up with the main panel
  along that axis (e.g. facet_grid zoom insets aligned with their
  sub-panels). Any `label` is drawn on top of the panel instead of
  reserving a title band. Set `FALSE` to keep the inset's native axes
  and title band (in which case `axes` is ignored).

- axes:

  If `TRUE` (default, with `align_panel = TRUE`), draw tick marks and
  tick labels just OUTSIDE the inset box (x below the box, y to its
  left), like the main plot's axes. Their font size / colour / family /
  face / angle / margins and tick length / colour / line width / line
  type are copied from the main plot's axis theme. The enclosing track
  automatically reserves the needed clearance (gap, padding row or
  column, and padding rows below upper facet rows) so the main plot's
  own x axis stays attached to its panel. Set `FALSE` to hide the
  outside axes. Ignored when `align_panel = FALSE` or when a custom
  `zoom_plot` is supplied (the custom plot keeps its own axes).

- axes_size:

  Font size (mm) of the outside axis tick labels. `NULL` (default) uses
  the main plot's axis text size; a number overrides it.

- connect:

  If `TRUE` (default), draw two dashed connector lines from the source
  rectangle's corners on the nearest edge to the corresponding corners
  of the zoom inset box (right → right edge to inset left edge, left,
  top and bottom treated the same way). The connector lines stay inside
  the main panel: they end on the panel border facing the track at the
  positions aligned with the matching edges of the zoom inset box (for a
  full-cell inset, at the panel corners on that side), so they never
  leave the main panel. Use `FALSE` to suppress the connector lines.

- connect_colour, connect_linewidth, connect_linetype:

  Colour, width and line type of the connector lines (defaults grey50,
  0.6, dashed `2`).

## Value

An annotation element to be passed to
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md).

## Details

The inset is produced by rebuilding the main plot with
[`ggplot2::coord_cartesian()`](https://ggplot2.tidyverse.org/reference/coord_cartesian.html)
set to the requested limits, so it stays a vector graphic and keeps the
plot's layers, scales and theme. By default the inset drops the main
title / subtitle / caption / tag and hides the legend (which already
exists beside the main plot) and tightens the coordinate window to the
requested range without extra expansion. Pass `zoom_plot` to supply a
custom plot for the inset instead.

On a faceted plot the inset is built for the facet panel(s) selected by
the enclosing track's `panel =` argument: the plot data (and layer data)
is subset to that panel's facet values and the facet is dropped, so the
inset shows only that panel magnified. Without `panel =` every facet
panel gets its own zoom inset and highlight box. Fixed, `free`,
discrete, continuous, flipped and log-scaled axes are handled; the
highlight rectangle of a flipped plot follows the swapped panel axes
automatically.

## See also

[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md)

Other annotation tracks:
[`anno_bar()`](https://junjunlab.github.io/ggutils/reference/anno_bar.md),
[`anno_plot()`](https://junjunlab.github.io/ggutils/reference/anno_plot.md),
[`anno_point()`](https://junjunlab.github.io/ggutils/reference/anno_point.md),
[`anno_rect()`](https://junjunlab.github.io/ggutils/reference/anno_rect.md),
[`anno_segment()`](https://junjunlab.github.io/ggutils/reference/anno_segment.md),
[`anno_text()`](https://junjunlab.github.io/ggutils/reference/anno_text.md),
[`anno_track()`](https://junjunlab.github.io/ggutils/reference/anno_track.md),
[`anno_tree()`](https://junjunlab.github.io/ggutils/reference/anno_tree.md),
[`anno_triangle()`](https://junjunlab.github.io/ggutils/reference/anno_triangle.md),
[`geom_anno_point()`](https://junjunlab.github.io/ggutils/reference/geom_anno_point.md),
[`geom_anno_rect()`](https://junjunlab.github.io/ggutils/reference/geom_anno_rect.md),
[`geom_anno_segment()`](https://junjunlab.github.io/ggutils/reference/geom_anno_segment.md),
[`geom_anno_text()`](https://junjunlab.github.io/ggutils/reference/geom_anno_text.md),
[`geom_anno_triangle()`](https://junjunlab.github.io/ggutils/reference/geom_anno_triangle.md)

## Examples

``` r
library(ggplot2)
set.seed(1)
df <- data.frame(x = seq(0, 10, length.out = 60))
df$y <- sin(df$x) + rnorm(nrow(df), 0, 0.2)
p <- ggplot(df, aes(x, y)) + geom_point() + geom_line()

## magnify x 4-6 on the right of the plot
p + anno_track("right", height = 4, gap = 0.3,
  anno_zoom(xlim = c(4, 6), ylim = c(-1, 1),
            x = 0.5, y = 0.7, width = 1, height = 0.5,
            label = "zoom x 4-6"))


## a top track can host the zoom above the panel
p + anno_track("top", height = 3, gap = 0.3,
  anno_zoom(xlim = c(4, 6), x = 0.25, y = 0.5,
            width = 0.25, height = 0.9))


## no xlim / ylim -> full-plot overview inset
p + anno_track("right", height = 4, gap = 0.3,
  anno_zoom(y = 0.7, height = 0.5, label = "overview"))


## axis ticks / labels outside the inset box, styled like the main plot
p + anno_track("right", height = 4, gap = 0.3,
  anno_zoom(xlim = c(4, 6), ylim = c(-1, 1), axes = TRUE,
            label = "axes outside"))
```
