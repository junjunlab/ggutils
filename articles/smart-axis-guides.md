# Smart axis guides

## What ggutils is

`ggutils` is a `ggplot2` extension for **everything that sits next to
the axis**.

`ggplot2` draws panels, ticks and legends beautifully, but a few
everyday situations still force you into hand-written
[`theme()`](https://ggplot2.tidyverse.org/reference/theme.html) calls,
`gtable` surgery, or simply giving up: 50 or 200 levels on a discrete
axis piling up into an unreadable block; a cluster tree that has to hang
beside a discrete axis with its leaves in the same order as the labels;
facets where every panel should be scaled to its own data.

`ggutils` collects those into a handful of `guide_*()`, `scale_*()` and
`facet_*()` functions, and it stays inside the `ggplot2` idiom — your
layers and
[`theme()`](https://ggplot2.tidyverse.org/reference/theme.html) are
untouched, only the axis and facet layer gains something.

| What you are facing | What to reach for |
|----|----|
| Crowded categorical labels, you only want a few | [`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md) with `n =` / `which =` / `nrow =` |
| The labels you kept must point back to their ticks | the leader lines of [`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md) (`connection_style`) |
| A cluster tree beside a discrete axis, leaves in label order | [`guide_axis_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md) / [`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md) / [`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md) |
| Per-panel scales, axes and trees after faceting | [`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md) |
| Hundreds of labels that will not fit on a line | [`coord_spiral()`](https://junjunlab.github.io/ggutils/reference/coord_spiral.md) / [`scale_x_spiral_axis()`](https://junjunlab.github.io/ggutils/reference/scale_spiral_axis.md) |
| The tree gets squeezed out of the facet strip | [`strip_cluster()`](https://junjunlab.github.io/ggutils/reference/strip_cluster.md) |
| You only want the layout algorithms | [`box_arrange()`](https://junjunlab.github.io/ggutils/reference/box_arrange.md) / [`smart_align()`](https://junjunlab.github.io/ggutils/reference/smart_align.md) / [`smart_stack()`](https://junjunlab.github.io/ggutils/reference/smart_stack.md) |

``` r

remotes::install_github("junjunlab/ggutils")
```

Once installed, one extra
[`guides()`](https://ggplot2.tidyverse.org/reference/guides.html) line
on any plot is enough — see the comparison in the next section.

A suggested reading order: two short sections to see “crowded” versus
“not crowded”, then a section per argument of
[`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md);
the y axis, radial coordinates, heatmap annotation and long labels each
get their own section; facets and
[`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)
come next; cluster trees and the known limitations close the document.

## The problem: crowded labels

`ggplot2` draws a tick and a label for **every** level of a discrete
axis. With many categories (50 samples, 200 features) the labels pile up
under the axis: at best they overlap and become unreadable, at worst you
delete them and lose the information. Rotating them by 90 degrees helps
a little, but long labels and many categories still run off the panel.

``` r

set.seed(2024)
df50 <- data.frame(
  sample = factor(paste0("Sample", 1:50), levels = paste0("Sample", 1:50)),
  value = round(runif(50, 10, 100), 1)
)
```

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  labs(x = NULL, y = "response", title = "Default axis: 50 labels in a pile") +
  theme_grey(base_size = 12)
```

![The default x axis with 50 discrete levels: the labels overlap and
cannot be read](smart-axis-guides_files/figure-html/motivation-1.png)

The default x axis with 50 discrete levels: the labels overlap and
cannot be read

`ggutils` provides
[`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md).
It takes over label drawing on a discrete axis and does three things:

1.  **Show only the labels you care about** (`which =` / `n =`). Every
    other tick is still connected to its meaning by a **leader line**,
    so the correspondence stays obvious.
2.  **Spread the labels over several rows (x axis) or columns (y axis)**
    outside the axis, using the page space that a default axis wastes.
3.  **Never overlap labels**: when there is not enough room it displays
    fewer labels instead of drawing a pile.

## Quick start

Add one
[`guides()`](https://ggplot2.tidyverse.org/reference/guides.html) line
to an existing plot:

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 10, nrow = 2)) +
  labs(x = NULL, y = "response", title = "guide_axis_smart(n = 10, nrow = 2)") +
  theme_grey(base_size = 12)
```

![guide_axis_smart(n = 10, nrow = 2): only 10 labels, two staggered
rows, each tied back to its
tick](smart-axis-guides_files/figure-html/quickstart-1.png)

guide_axis_smart(n = 10, nrow = 2): only 10 labels, two staggered rows,
each tied back to its tick

Only three things change: load the package, add
`guides(x = guide_axis_smart(...))`, keep the rest. Note that you do
**not** need `theme(axis.text.x = element_blank())` — the guide draws
the labels itself.

### Two ways to attach the guide

[`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md)
can go into
[`guides()`](https://ggplot2.tidyverse.org/reference/guides.html) or
into the `guide` argument of a scale (under
[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html)
the two are not equivalent, see below):

``` r

p_guides <- ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 8, nrow = 2)) +
  labs(x = NULL, y = "response", title = "Style 1: guides(x = guide_axis_smart(...))") +
  theme_grey(base_size = 12)

p_scale <- ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  scale_x_discrete(guide = guide_axis_smart(n = 8, nrow = 2)) +
  labs(x = NULL, y = "response", title = "Style 2: scale_x_discrete(guide = ...)") +
  theme_grey(base_size = 12)

p_guides
```

![Both spellings give the same plot: guides(x = ...) on top,
scale_x_discrete(guide = ...)
below](smart-axis-guides_files/figure-html/two-ways-1.png)

Both spellings give the same plot: guides(x = …) on top,
scale_x_discrete(guide = …) below

``` r

p_scale
```

![Both spellings give the same plot: guides(x = ...) on top,
scale_x_discrete(guide = ...)
below](smart-axis-guides_files/figure-html/two-ways-2.png)

Both spellings give the same plot: guides(x = …) on top,
scale_x_discrete(guide = …) below

## Parameter reference: what every argument does

The arguments fall into four groups: **which labels**, **how they are
laid out**, **how the leader lines are drawn**, and **the rest, passed
on to
[`guide_axis()`](https://ggplot2.tidyverse.org/reference/guide_axis.html)**.
In practice you only touch five of them: `which`, `n`, `nrow`,
`connection_style` and `angle`.

| Parameter | Default | Meaning |
|----|----|----|
| **Which labels** |  |  |
| `which` | `NULL` | labels to show: integer indices / label text / logical vector / function. `NULL` shows as many as fit |
| `n` | `NULL` | maximum number of labels. With `which = NULL`, `n` evenly spaced labels are picked; with `which`, the selection is truncated to `n` |
| **Layout** |  |  |
| `nrow` | `NULL` | number of parallel tracks: rows on an x axis, columns on a y axis. `NULL` is automatic: one track while everything fits, more only when labels crowd together |
| `padding` | `0.25` | minimum gap between two label boxes in a track, as a fraction of the label height; on a radial axis it is the gap along the arc |
| `gap` | `0.30` | gap between two neighbouring tracks (relative to label height) |
| `extend` | `0` | how far a label may be pushed beyond the axis range (0 to 0.5). `0` keeps every label inside the panel; larger values need enough `plot.margin` |
| `panel_width` | `NULL` | panel width (x axis) or height (y axis) in cm, assumed when estimating the number of tracks; `NULL` estimates it from the device |
| `max_nrow` | `8L` | upper bound for the automatic number of tracks |
| **Leader lines** |  |  |
| `connection` | `TRUE` | draw leader lines? |
| `connection_style` | `"diagonal"` | `"diagonal"` (short stub, diagonal, short stub – the circlize / `anno_mark()` shape), `"straight"` (one line), `"elbow"` (perpendicular plus a shelf) |
| `link_length` | `3` | length in mm of the leader between the axis and the first track; on a radial axis, the distance between the circle and the label |
| `connection_col` | `NULL` | leader colour; `NULL` takes the tick colour |
| `connection_lwd` | `0.5` | leader width |
| `connection_lty` | `1` | leader line type |
| **Ticks and text** |  |  |
| `tick` | `"all"` | `"all"` ticks, `"shown"` only the ticks of drawn labels, `"none"` no ticks |
| `angle` | `NULL` | label rotation in degrees; `NULL` inherits the theme |
| `hjust`, `vjust` | `NULL` | label justification inside its box; `NULL` centres it, which keeps the leader on the visual centre of the text |
| **Radial only** |  |  |
| `theta_side` | `"outside"` | labels outside the circle (`"outside"`) or attached to the inner ring of `coord_radial(inner.radius =)` (`"inside"`) |
| **Passed to [`guide_axis()`](https://ggplot2.tidyverse.org/reference/guide_axis.html)** |  |  |
| `title` | [`waiver()`](https://ggplot2.tidyverse.org/reference/waiver.html) | axis title |
| `minor.ticks` | `FALSE` | draw minor ticks |
| `cap` | `"none"` | axis line end style |
| `order` | `0` | drawing order among guides |
| `position` | [`waiver()`](https://ggplot2.tidyverse.org/reference/waiver.html) | axis position (top/bottom/left/right); rarely changed |
| `theme` | `NULL` | theme elements that apply to this guide only |

Four combinations that cover most plots:

``` r

# 8 genes out of 200, one track
guides(y = guide_axis_smart(which = c("TP53", "EGFR", "MYC", "KRAS",
                                      "BRCA1", "PTEN", "RB1", "ALK")))

# 50 samples, at most 10 labels, staggered over two rows
guides(x = guide_axis_smart(n = 10, nrow = 2))

# long labels, crowded: extra tracks plus longer leader lines
guides(x = guide_axis_smart(which = 1:40, nrow = 3,
                            connection_style = "diagonal", link_length = 5))

# circular heatmap: labels outside the ring, 20 genes only
guides(theta = guide_axis_smart(which = mark, theta_side = "outside"))
```

## Show only the labels you want: four forms of `which`

`which` decides which labels are displayed. It accepts four forms:

| Form | Meaning | Example |
|----|----|----|
| Integer vector | indices into the breaks of the scale | `which = seq(1, 50, by = 10)` |
| Character vector | exact match on the label text | `which = c("Sample1", "Sample25", "Sample50")` |
| Logical vector | one entry per label, `TRUE` keeps it | `which = grepl("0$", levels(sample))` |
| Function | `function(labels, positions)` returning a logical vector | `which = function(labels, positions) positions > 0.45 & positions < 0.55` |

`positions` is the **relative position** of a label inside the panel (0
to 1 along the axis). It does not depend on the data values and is handy
for position-based rules.

### Integer indices

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(which = seq(1, 50, by = 10), nrow = 2)) +
  labs(x = NULL, y = "response", title = "which = seq(1, 50, by = 10)") +
  theme_grey(base_size = 12)
```

![which = seq(1, 50, by = 10): every tenth
label](smart-axis-guides_files/figure-html/which-integer-1.png)

which = seq(1, 50, by = 10): every tenth label

### Character vector

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(
    which = c("Sample1", "Sample2", "Sample25", "Sample50"),
    nrow = 1
  )) +
  labs(x = NULL, y = "response", title = "Match label text: which = c(\"Sample1\", \"Sample2\", \"Sample25\", \"Sample50\")") +
  theme_grey(base_size = 12)
```

![Matching label text: the four labels Sample1, Sample2, Sample25 and
Sample50](smart-axis-guides_files/figure-html/which-character-1.png)

Matching label text: the four labels Sample1, Sample2, Sample25 and
Sample50

### Logical vector

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(
    which = grepl("0$", levels(df50$sample)),
    nrow = 1
  )) +
  labs(x = NULL, y = "response", title = "Logical vector: which = grepl(\"0$\", levels(sample))") +
  theme_grey(base_size = 12)
```

![A logical vector: only samples whose number ends in
0](smart-axis-guides_files/figure-html/which-logical-1.png)

A logical vector: only samples whose number ends in 0

### Function

When `which` is a function, it is called with the label texts and the
relative positions and must return a logical vector (index vectors are
also accepted). The example keeps every tenth label:

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(
    which = function(labels, positions) seq_along(labels) %% 10 == 1,
    nrow = 2
  )) +
  labs(x = NULL, y = "response", title = "Function: every tenth label") +
  theme_grey(base_size = 12)
```

![which = function(labels, positions) seq_along(labels) %% 10 == 1:
every tenth
label](smart-axis-guides_files/figure-html/which-function-1.png)

which = function(labels, positions) seq_along(labels) %% 10 == 1: every
tenth label

The function form is most useful for **position-based** selection:
`positions` runs from 0 to 1, so `positions > 0.9` keeps only the
right-hand end of the axis.

## Automatic selection: `n`

If you do not want to compute indices, just cap the number of labels:

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 5)) +
  labs(x = NULL, y = "response", title = "n = 5 (evenly spaced)") +
  theme_grey(base_size = 12)
```

![n = 5: five evenly spaced labels, one row is
enough](smart-axis-guides_files/figure-html/n-5-1.png)

n = 5: five evenly spaced labels, one row is enough

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 20)) +
  labs(x = NULL, y = "response", title = "n = 20 (rows added automatically)") +
  theme_grey(base_size = 12)
```

![n = 20: 20 labels, split over two rows when one row is not
enough](smart-axis-guides_files/figure-html/n-20-1.png)

n = 20: 20 labels, split over two rows when one row is not enough

When both `which` and `n` are given, `which` selects first and `n` then
truncates the **result** to at most `n` labels, evenly spaced (`n` is a
hard cap). With `which = NULL`, `n` picks evenly from all labels
directly.

### Automatic behaviour: what happens when you pass nothing

**How the number of tracks (rows/columns) is chosen**: one row whenever
the labels fit — they stretch along the axis, which gives short leader
lines and the closest match to the `anno_mark()` look. More tracks are
only added when the total width of the labels exceeds one row. If the
labels crowd into a small stretch of the axis, the guide splits them
over several rows even when their total width is small, using the span
of that cluster, so that long crossing diagonals are avoided. At most
`max_nrow` tracks (default `8`) are used.

With `which = NULL` and `n = NULL` the guide displays **all** labels by
default. If the total width exceeds what `max_nrow` tracks can hold, the
guide thins the labels out evenly and prints a **single** `cli` message,
for example:

``` r

set.seed(1)
df200 <- data.frame(
  feature = factor(paste0("Feature", 1:200), levels = paste0("Feature", 1:200)),
  value = runif(200)
)

ggplot(df200, aes(x = feature, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.9) +
  guides(x = guide_axis_smart()) +
  labs(x = NULL, y = "importance", title = "200 categories: automatic thinning") +
  theme_grey(base_size = 12)
#> i Only 88 of 200 labels fit into 8 tracks; 112 labels are not displayed.
#> i Set `nrow` or `which` in `guide_axis_smart()` to control this.
```

![200 categories with neither which nor n: thinning keeps the plot
readable, but fewer labels are
shown](smart-axis-guides_files/figure-html/auto-thin-1.png)

200 categories with neither which nor n: thinning keeps the plot
readable, but fewer labels are shown

To silence that message (for example when plotting in a loop), set
`options(ggutils.quiet = TRUE)`. Still, **always prefer an explicit
`n =` or `which =`** so that you decide which labels are shown, rather
than the screen size.

## Staggering over rows: `nrow`, `gap`, `padding`

`nrow` controls how many rows the x axis labels occupy below the axis;
`NULL` (the default) means automatic — **one row whenever it fits**,
more rows only when the labels crowd or overflow. `gap` is the space
between rows (default `0.30`) and `padding` the minimum space between
neighbouring label boxes in one row (default `0.25`); both are
**relative to the label height**.

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 8, nrow = 1)) +
  labs(x = NULL, y = "response", title = "n = 8, nrow = 1") +
  theme_grey(base_size = 12)
```

![nrow = 1: everything in one row, the labels must
fit](smart-axis-guides_files/figure-html/nrow-1-1.png)

nrow = 1: everything in one row, the labels must fit

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 24, nrow = 3)) +
  labs(x = NULL, y = "response", title = "n = 24, nrow = 3") +
  theme_grey(base_size = 12)
```

![nrow = 3: three staggered rows; more vertical space means more
labels](smart-axis-guides_files/figure-html/nrow-3-1.png)

nrow = 3: three staggered rows; more vertical space means more labels

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 30)) +
  labs(x = NULL, y = "response", title = "n = 30, nrow = NULL (automatic rows)") +
  theme_grey(base_size = 12)
```

![nrow = NULL: one row when it fits, otherwise rows are added
automatically](smart-axis-guides_files/figure-html/nrow-auto-1.png)

nrow = NULL: one row when it fits, otherwise rows are added
automatically

Rules of thumb:

- **Want more labels**: increase `nrow` (columns on a y axis, see
  below);
- **Rows look cramped**: increase `gap` and `padding`
  (e.g. `gap = 0.4`);
- **Labels clipped at the canvas edge**: `extend = 0` (the default)
  keeps every label box inside the panel, so this should not happen;
  only if you increase `extend` (to buy more layout freedom) do you also
  need a matching `theme(plot.margin = ...)`.

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 16, nrow = 2, gap = 0.5, padding = 0.6)) +
  labs(x = NULL, y = "response", title = "gap = 0.5, padding = 0.6") +
  theme_grey(base_size = 12)
```

![gap = 0.5, padding = 0.6: more space between rows and
boxes](smart-axis-guides_files/figure-html/tuned-1.png)

gap = 0.5, padding = 0.6: more space between rows and boxes

## Leader lines: `connection_style` and `link_length`

Whenever a label is **moved** (its position differs from its tick) the
guide draws a leader line by default (`connection = TRUE`). There are
three styles:

- `"diagonal"` (default): a short segment perpendicular to the axis,
  then a diagonal to the label’s row, then another short perpendicular
  segment. This is the classic geometry of `circlize` and
  [`ComplexHeatmap::anno_mark()`](https://rdrr.io/pkg/ComplexHeatmap/man/anno_mark.html)
  and stays readable with several rows;
- `"straight"`: one straight diagonal from the tick to the label box;
- `"elbow"`: a perpendicular segment followed by a shelf parallel to the
  axis.

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 12, nrow = 2)) +
  labs(x = NULL, y = "response", title = "connection_style = \"diagonal\" (default)") +
  theme_grey(base_size = 12)
```

![connection_style = 'diagonal' (default): short stub + diagonal + short
stub](smart-axis-guides_files/figure-html/conn-diagonal-1.png)

connection_style = ‘diagonal’ (default): short stub + diagonal + short
stub

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 12, nrow = 2, connection_style = "straight")) +
  labs(x = NULL, y = "response", title = "connection_style = \"straight\"") +
  theme_grey(base_size = 12)
```

![connection_style = 'straight': a single
diagonal](smart-axis-guides_files/figure-html/conn-straight-1.png)

connection_style = ‘straight’: a single diagonal

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 12, nrow = 2, connection_style = "elbow")) +
  labs(x = NULL, y = "response", title = "connection_style = \"elbow\"") +
  theme_grey(base_size = 12)
```

![connection_style = 'elbow': a perpendicular segment plus a
shelf](smart-axis-guides_files/figure-html/conn-elbow-1.png)

connection_style = ‘elbow’: a perpendicular segment plus a shelf

`link_length` (default `3`, in millimetres) controls the length of the
leader segment between the axis and the first row (column) of labels:
decrease it when there are many rows and the lines get dense, increase
it for roomier leader lines.

Colour, width and linetype of the lines are controlled by
`connection_col`, `connection_lwd` (default `0.5`) and `connection_lty`;
with `connection_col = NULL` (the default) the ticks’ colour is used.
Set `connection = FALSE` to turn leader lines off.

### Ticks: `tick`

`tick` controls the short tick marks next to the axis line:

- `"all"` (default): draw every tick, keeping the information that there
  are more categories;
- `"shown"`: only draw ticks for the labels that are displayed, a
  cleaner look;
- `"none"`: no ticks at all.

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 10, nrow = 2, tick = "shown")) +
  labs(x = NULL, y = "response", title = "tick = \"shown\"") +
  theme_grey(base_size = 12)
```

![tick = 'shown': ticks only for the displayed
labels](smart-axis-guides_files/figure-html/tick-shown-1.png)

tick = ‘shown’: ticks only for the displayed labels

## y axis (vertical discrete axis)

Map the discrete variable to the y axis. Note that **`nrow` means
columns on a y axis**: the labels are spread over several columns
outside the axis, and the outermost column holds the labels that are
pushed furthest out.

``` r

labs40 <- paste0("Sample", 1:40)
df40 <- data.frame(
  sample = factor(labs40, levels = rev(labs40)),
  value = round(runif(40, 10, 100), 1)
)

ggplot(df40, aes(x = value, y = sample)) +
  geom_col(fill = "#F6903D", width = 0.8) +
  guides(y = guide_axis_smart(n = 10, nrow = 2)) +
  labs(x = "response", y = NULL, title = "y axis: n = 10, nrow = 2 (2 columns)") +
  theme_grey(base_size = 12)
```

![y axis: nrow = 2 spreads the labels over 2
columns](smart-axis-guides_files/figure-html/y-axis-1.png)

y axis: nrow = 2 spreads the labels over 2 columns

``` r

ggplot(df40, aes(x = value, y = sample)) +
  geom_col(fill = "#F6903D", width = 0.8) +
  guides(y = guide_axis_smart(which = seq(1, 40, by = 4), nrow = 3)) +
  labs(x = "response", y = NULL, title = "y axis: which = seq(1, 40, by = 4), nrow = 3") +
  theme_grey(base_size = 12)
```

![y axis: nrow = 3, three columns make room for more
labels](smart-axis-guides_files/figure-html/y-axis-3-1.png)

y axis: nrow = 3, three columns make room for more labels

## Radial coordinates: `coord_radial()`

[`coord_radial()`](https://ggplot2.tidyverse.org/reference/coord_radial.html)
renames the position scales to `theta` and `r`, so the guide is attached
with `guides(theta = ...)`. On this axis `ggutils` lays the labels out
the way
[`circlize::circos.labels()`](https://rdrr.io/pkg/circlize/man/circos.labels.html)
does: the text runs along the radius and points towards the centre of
the circle (turned around on the left half), crowded labels are spread
along the arc with the `smartAlign` algorithm, and every label is tied
to its tick by a three-segment leader line (radial stub, diagonal,
radial stub).

``` r

ggplot(df50, aes(sample, value)) +
  geom_col() +
  coord_radial(theta = "x") +
  guides(theta = guide_axis_smart(which = seq(1, 50, by = 4)))
```

![coord_radial(theta = 'x'): a circular bar chart, every 4th
label](smart-axis-guides_files/figure-html/radial-x-1.png)

coord_radial(theta = ‘x’): a circular bar chart, every 4th label

``` r

ggplot(df50, aes(sample, value)) +
  geom_col() +
  coord_radial(theta = "x") +
  guides(theta = guide_axis_smart(which = 9:20))
```

![12 crowded labels: spread along the arc and connected with
three-segment leader
lines](smart-axis-guides_files/figure-html/radial-crowded-1.png)

12 crowded labels: spread along the arc and connected with three-segment
leader lines

``` r

ggplot(df50, aes(value, sample)) +
  geom_col() +
  coord_radial(theta = "y") +
  guides(theta = guide_axis_smart(n = 10))
```

![categories mapped to y with theta = 'y' work the same
way](smart-axis-guides_files/figure-html/radial-y-1.png)

categories mapped to y with theta = ‘y’ work the same way

``` r

ggplot(df50, aes(sample, value)) +
  geom_col() +
  coord_radial(theta = "x", start = -0.5 * pi, end = 0.5 * pi) +
  guides(theta = guide_axis_smart(which = 9:20))
```

![a half circle (start/end) is laid out the same
way](smart-axis-guides_files/figure-html/radial-half-1.png)

a half circle (start/end) is laid out the same way

### Circular heatmaps: labels outside or inside

With the bundled data (300 genes x 8 samples) the `theta` axis is the
gene axis:

``` r

data(airway_heatmap)
ggplot(airway_sample_z, aes(gene, sample, fill = z_sample)) +
  geom_tile() +
  coord_radial(theta = "x", inner.radius = 0.2) +
  guides(theta = guide_axis_smart(which = airway_heatmap$mark)) +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)")
```

![circular heatmap with the labels outside: the crowded gene cluster
spreads along the outer
arc](smart-axis-guides_files/figure-html/radial-heat-outside-1.png)

circular heatmap with the labels outside: the crowded gene cluster
spreads along the outer arc

With a large inner radius the labels can go inside the hole
(`theta_side = "inside"`), attached to the inner radius:

``` r

ggplot(airway_sample_z, aes(gene, sample, fill = z_sample)) +
  geom_tile() +
  coord_radial(theta = "x", inner.radius = 0.62) +
  guides(theta = guide_axis_smart(
    which = airway_heatmap$mark, theta_side = "inside"
  )) +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)")
#> Only 18 of 20 labels fit around the ring; 2 were dropped. Use `which` / `n` or
#> a larger device.
```

![circular heatmap with the labels inside: theta_side = 'inside',
attached to the inner
radius](smart-axis-guides_files/figure-html/radial-heat-inside-1.png)

circular heatmap with the labels inside: theta_side = ‘inside’, attached
to the inner radius

### Facets: one circle per panel

With
[`facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html)
/
[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
every panel is its own circle and lays its labels out independently:

``` r

d_facet <- data.frame(
  panel = rep(c("A", "B", "C", "D"), each = 20),
  cat   = factor(rep(paste0("g", 1:20), 4), levels = paste0("g", 1:20)),
  value = round(runif(80, 5, 100), 1)
)
ggplot(d_facet, aes(cat, value)) +
  geom_col(fill = "#3b82f6") +
  coord_radial(theta = "x") +
  guides(theta = guide_axis_smart(which = seq(1, 20, by = 2))) +
  facet_wrap(~panel)
```

![facet_wrap + coord_radial: one circle per panel, every 2nd
label](smart-axis-guides_files/figure-html/radial-facet-wrap-1.png)

facet_wrap + coord_radial: one circle per panel, every 2nd label

``` r

d_free <- data.frame(
  panel = c(rep("A", 20), rep("B", 30)),
  cat   = factor(c(paste0("a", 1:20), paste0("b", 1:30))),
  value = round(runif(50, 5, 100), 1)
)
ggplot(d_free, aes(cat, value)) +
  geom_col(fill = "#f97316") +
  coord_radial(theta = "x") +
  guides(theta = guide_axis_smart(which = 1:6)) +
  facet_wrap(~panel, scales = "free_x")
```

![facet_wrap + free_x: each panel labels its own first 6
categories](smart-axis-guides_files/figure-html/radial-facet-free-1.png)

facet_wrap + free_x: each panel labels its own first 6 categories

``` r

d_crowd <- data.frame(
  panel = rep(c("set1", "set2"), each = 40),
  gene  = factor(rep(paste0("gene", 1:40), 2)),
  value = round(runif(80, 5, 100), 1)
)
ggplot(d_crowd, aes(gene, value)) +
  geom_col(fill = "#8b5cf6") +
  coord_radial(theta = "x") +
  guides(theta = guide_axis_smart(which = c(5:16, 25:30))) +
  facet_wrap(~panel)
```

![a crowded cluster in every panel: spread independently per
panel](smart-axis-guides_files/figure-html/radial-facet-crowded-1.png)

a crowded cluster in every panel: spread independently per panel

For a faceted circular heatmap add `scales = "free_x"`: each panel then
uses its own gene scale, so the ring is complete and the labels only
land on the genes that panel actually contains:

``` r

ggplot(airway_sample_z, aes(gene, sample, fill = z_sample)) +
  geom_tile() +
  coord_radial(theta = "x", inner.radius = 0.3) +
  guides(theta = guide_axis_smart(which = unlist(airway_heatmap$mark_by_set))) +
  facet_wrap(~gene_set, ncol = 2, scales = "free_x") +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)")
```

![faceted circular heatmap + free_x: complete rings, each panel labels
its own 4
genes](smart-axis-guides_files/figure-html/radial-facet-heat-1.png)

faceted circular heatmap + free_x: complete rings, each panel labels its
own 4 genes

> Without `scales = "free_x"` the panels share one `theta` scale: half
> of each ring stays empty and the 8 genes picked by `which` are
> labelled in both panels.

Radial labels inherit the theme’s axis text style (`axis.text.x` /
`axis.text.y`: size, colour, family, …) exactly like the stock axis
labels.

## Local annotations and heatmap labels (anno_mark style)

The `"diagonal"` geometry matches `circlize` and
[`ComplexHeatmap::anno_mark()`](https://rdrr.io/pkg/ComplexHeatmap/man/anno_mark.html)
exactly: short stub, diagonal, short stub, text. Together with the track
strategy (“one row when it fits, clustered labels split into tracks”)
this is ideal for **labelling only a few categories of interest**.

### Labels that sit in one stretch of the axis: automatic tracks

If the labels selected by `which` only occupy a small stretch of the
axis, the guide splits them over several rows with vertical staggering,
and every label still connects to its own tick:

``` r

set.seed(5)
labs60 <- paste0("Sample", 1:60)
df60 <- data.frame(
  sample = factor(labs60, levels = labs60),
  value = round(runif(60, 10, 100), 1)
)

ggplot(df60, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(which = 24:35)) +
  labs(x = NULL, y = "response", title = "which = 24:35 (several rows)") +
  theme_grey(base_size = 12)
```

![only labels 24-35 of 60 categories: split over several rows
automatically](smart-axis-guides_files/figure-html/anno-cluster-1.png)

only labels 24-35 of 60 categories: split over several rows
automatically

To force the single-row, pure `anno_mark` look (labels stretched along
the axis, longer leader lines), write `nrow = 1`:

``` r

ggplot(df60, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(which = 24:35, nrow = 1)) +
  labs(x = NULL, y = "response", title = "which = 24:35, nrow = 1 (anno_mark style)") +
  theme_grey(base_size = 12)
#> ! The requested nrow = 1 is probably too small for 12 labels: some of them will
#>   not be drawn.
#> i Increase `nrow`, or select fewer labels with `which` / `n`.
```

![the same labels with nrow = 1: stretched along the axis, longer leader
lines](smart-axis-guides_files/figure-html/anno-cluster-nrow1-1.png)

the same labels with nrow = 1: stretched along the axis, longer leader
lines

### Heatmap labels: `sec.axis` + `dup_axis()`

“Label only a few rows and hide the rest” is the typical `anno_mark()`
use case. Switch the main axis off, duplicate it with
[`dup_axis()`](https://ggplot2.tidyverse.org/reference/sec_axis.html),
and attach the smart guide to the copy.

This section uses the data set bundled with the package,
**`airway_heatmap`**: real RNA-seq from GEO
([GSE52778](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE52778);
human airway smooth muscle cells, four cell lines with and without
dexamethasone). The data is already processed — expressed genes only,
`log2(CPM + 1)`, the 300 most variable genes; heatmap examples below use
per-sample z-scores (each sample standardised across the genes), ordered
by hierarchical clustering (see
[`?airway_heatmap`](https://junjunlab.github.io/ggutils/reference/airway_heatmap.md)
for the exact steps) — so the chunks below load it and plot immediately.

To make the leader lines and the vertical distribution of the labels
visible, the heatmap shows **300 genes** and labels 20 of them (12
neighbouring genes from the top response cluster plus 8 scattered
genes):

``` r

## bundled data: 300 genes x 8 samples, per-sample z-scores for the heat maps
data(airway_heatmap, package = "ggutils")
df_gene <- airway_sample_z
mark    <- airway_heatmap$mark
```

``` r

ggplot(df_gene, aes(x = sample, y = gene, fill = z_sample)) +
  geom_tile() +
  scale_y_discrete(
    guide = guide_none(),
    sec.axis = dup_axis(
      guide = guide_axis_smart(which = mark)
    )
  ) +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)") +
  labs(x = NULL, y = NULL, title = "airway RNA-seq (GEO GSE52778), 300 genes") +
  theme_grey(base_size = 9) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
```

![real data (GEO GSE52778), a tall 300-gene heatmap: only 20 genes are
labelled, showing how the leader lines and the vertical label spacing
are allocated](smart-axis-guides_files/figure-html/anno-heatmap-1.png)

real data (GEO GSE52778), a tall 300-gene heatmap: only 20 genes are
labelled, showing how the leader lines and the vertical label spacing
are allocated

When the heatmap is faceted, every panel holds different data and lays
out its own labels. Here the genes are split into an “up” and a “down”
panel, and each panel labels only its four strongest responders (panel
heights follow the number of genes):

``` r

## the four strongest responders of each gene set are precomputed in the data
mark_facet <- unlist(airway_heatmap$mark_by_set, use.names = FALSE)

ggplot(df_gene, aes(x = sample, y = gene, fill = z_sample)) +
  geom_tile() +
  facet_grid(gene_set ~ ., scales = "free_y", space = "free_y", switch = "y") +
  scale_y_discrete(
    position = "right",
    guide = guide_axis_smart(
      which = function(labels, positions) labels %in% mark_facet
    )
  ) +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)") +
  labs(x = NULL, y = NULL, title = "facet by gene set, 300 genes") +
  theme_grey(base_size = 9) +
  theme(panel.grid = element_blank(),
        strip.placement = "outside",
        strip.text.y.left = element_text(angle = 0),
        axis.text.x = element_text(angle = 45, hjust = 1))
```

![faceted heatmap: each panel has different data and lays out its own
labels](smart-axis-guides_files/figure-html/anno-heatmap-facet-1.png)

faceted heatmap: each panel has different data and lays out its own
labels

Key points:

- single panel: hide all labels on the main axis with
  `guide = guide_none()` and put
  [`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md)
  on the axis created by
  [`dup_axis()`](https://ggplot2.tidyverse.org/reference/sec_axis.html);
- with hundreds of rows the effect is easiest to see: labels that crowd
  into the same strip are staggered vertically and each leader line goes
  back to its own row, while isolated labels get a longer horizontal
  line;
- **facets**: each panel selects and lays out its own labels
  independently; use a function for `which`
  (`function(labels, positions)`) so that every panel only matches the
  labels that exist in it;
- [`dup_axis()`](https://ggplot2.tidyverse.org/reference/sec_axis.html)
  is not drawn per panel in a faceted plot; attach the smart guide
  directly with `scale_y_discrete(position = "right", guide = ...)`
  instead;
- `airway_heatmap` ships with the package (`data/airway_heatmap.rda`),
  so no `airway` or `SummarizedExperiment` dependency is needed at
  render time; the processing steps are documented in
  [`?airway_heatmap`](https://junjunlab.github.io/ggutils/reference/airway_heatmap.md)
  if you want to rebuild it from the original counts.

## Long labels and angles: `angle`, `hjust`, `vjust`

When the label text is long (for example “Sample12 (Treated A)”),
staggering over rows may still not be enough; rotate the labels instead.
`angle` accepts `0`, `45` and `90`; `NULL` (the default) inherits the
angle from `axis.text.x` in the theme.

``` r

trt <- rep(c("Control", "Treated A", "Treated B"), 8)
labs24 <- paste0("Sample", 1:24, " (", trt, ")")
df24 <- data.frame(
  sample = factor(labs24, levels = labs24),
  value = round(runif(24, 10, 100), 1)
)

ggplot(df24, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 12, nrow = 2)) +
  labs(x = NULL, y = "response", title = "Long labels, staggered rows: n = 12, nrow = 2") +
  theme_grey(base_size = 12)
#> ! The requested nrow = 2 is probably too small for 12 labels: some of them will
#>   not be drawn.
#> i Increase `nrow`, or select fewer labels with `which` / `n`.
```

![long labels with staggered rows (no rotation): n = 12, nrow =
2](smart-axis-guides_files/figure-html/long-rows-1.png)

long labels with staggered rows (no rotation): n = 12, nrow = 2

``` r

ggplot(df24, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 12, nrow = 1, angle = 45, hjust = 1, vjust = 1)) +
  labs(x = NULL, y = "response", title = "angle = 45, hjust = 1, vjust = 1") +
  theme_grey(base_size = 12)
#> ! The requested nrow = 1 is probably too small for 12 labels: some of them will
#>   not be drawn.
#> i Increase `nrow`, or select fewer labels with `which` / `n`.
```

![angle = 45 with nrow = 1, hjust = 1 and vjust =
1](smart-axis-guides_files/figure-html/angle-45-1.png)

angle = 45 with nrow = 1, hjust = 1 and vjust = 1

``` r

ggplot(df24, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 12, nrow = 1, angle = 90, hjust = 1, vjust = 0.5)) +
  labs(x = NULL, y = "response", title = "angle = 90, hjust = 1, vjust = 0.5") +
  theme_grey(base_size = 12)
```

![angle = 90 with hjust = 1 and vjust =
0.5](smart-axis-guides_files/figure-html/angle-90-1.png)

angle = 90 with hjust = 1 and vjust = 0.5

`hjust` / `vjust` are passed to the label text grob; with `NULL` the
guide picks a sensible value for the angle. In practice:

- `angle = 0`: leave the defaults;
- `angle = 45`: `hjust = 1, vjust = 1` (right-aligned, next to the
  tick);
- `angle = 90`: `hjust = 1, vjust = 0.5`.

## Continuous axes work too

[`guide_axis_smart()`](https://junjunlab.github.io/ggutils/reference/guide_axis_smart.md)
does not require a discrete axis. With
`scale_*_continuous(breaks = ...)` you can request many ticks and then
show only a subset, over one or several rows:

``` r

set.seed(2024)
df_curve <- data.frame(
  x = seq(0, 100, length.out = 200),
  y = sin(seq(0, 100, length.out = 200) / 12) + rnorm(200, sd = 0.15)
)

ggplot(df_curve, aes(x, y)) +
  geom_line(colour = "#5B8FF9", linewidth = 0.8) +
  scale_x_continuous(breaks = seq(0, 100, by = 2), minor_breaks = NULL) +
  guides(x = guide_axis_smart(n = 10)) +
  labs(x = NULL, y = "response", title = "Continuous axis: 51 ticks, only 10 labels") +
  theme_grey(base_size = 12)
```

![continuous axis: 51 tick labels, only 10
displayed](smart-axis-guides_files/figure-html/continuous-1.png)

continuous axis: 51 tick labels, only 10 displayed

On a continuous axis the character form of `which` matches the
**formatted** tick text (e.g. `"20"`); for position-based rules the
function form is more robust.

## Working with facets, coord_flip and themes

### facet: each panel lays out its own labels

Facetting gives every panel its own axis; the guide does its layout
independently in each panel (a narrower panel may need more rows), and
each panel only picks labels from its own breaks.

``` r

set.seed(7)
df_facet <- data.frame(
  sample = factor(paste0("Sample", 1:30), levels = paste0("Sample", 1:30)),
  value = round(runif(60, 10, 100), 1),
  group = rep(c("Group A", "Group B"), each = 30)
)

ggplot(df_facet, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  facet_wrap(~ group, scales = "free_x") +
  guides(x = guide_axis_smart(n = 6, nrow = 2)) +
  labs(x = NULL, y = "response", title = "facet_wrap: independent layout per panel") +
  theme_grey(base_size = 12)
```

![facet_wrap: each panel lays out its labels
independently](smart-axis-guides_files/figure-html/facet-1.png)

facet_wrap: each panel lays out its labels independently

#### Free scales: each panel labels only what it contains

With `scales = "free_x"` (or `free_y`) every panel carries different
categories. Write all the labels you want to mark once in `which`; each
panel only draws the ones it actually has, and labels that are **not
present in a panel are skipped silently** (no error, no warning per
panel):

``` r

set.seed(8)
df_facet_free <- data.frame(
  cat = factor(
    c(paste0("A", 1:15), paste0("B", 1:15), paste0("C", 1:15), paste0("D", 1:15)),
    levels = c(paste0("A", 1:15), paste0("B", 1:15), paste0("C", 1:15), paste0("D", 1:15))
  ),
  value = round(runif(60, 10, 100), 1),
  group = rep(c("Group A", "Group B", "Group C", "Group D"), each = 15)
)
mark_facet_free <- c("A3", "A4", "A5", "A6", "B10", "C1", "C8", "D12")

ggplot(df_facet_free, aes(cat, value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  facet_wrap(~ group, nrow = 2, scales = "free_x") +
  guides(x = guide_axis_smart(which = mark_facet_free)) +
  labs(x = NULL, y = "response",
       title = "facet_wrap + free_x: each panel labels what it has") +
  theme_grey(base_size = 11)
```

![facet_wrap + free_x: each panel labels only its own
categories](smart-axis-guides_files/figure-html/facet-free-1.png)

facet_wrap + free_x: each panel labels only its own categories

#### Crowded labels inside one panel

A run of neighbouring labels is spread over several rows *inside that
panel*; the narrower the panel, the more rows are used. Here `nrow = 3`
is forced:

``` r

df_facet_crowd <- data.frame(
  cat = factor(paste0("c", 1:20), levels = paste0("c", 1:20)),
  value = rep(c(15, 62, 23, 78, 34, 51, 44, 29), length.out = 40),
  group = rep(c("Group A", "Group B"), each = 20)
)

ggplot(df_facet_crowd, aes(cat, value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  facet_wrap(~ group, nrow = 1) +
  guides(x = guide_axis_smart(which = 3:14, nrow = 3)) +
  labs(x = NULL, y = "response",
       title = "crowded labels inside a panel: 3 rows") +
  theme_grey(base_size = 11)
```

![12 crowded labels inside a panel: spread over 3
rows](smart-axis-guides_files/figure-html/facet-crowded-1.png)

12 crowded labels inside a panel: spread over 3 rows

#### facet_grid: a shared axis is drawn once, free axes once per panel

With `facet_grid` and a shared x axis the guide is drawn once; with
`scales = "free_x"` every column gets its own:

``` r

df_facet_grid <- data.frame(
  cat = factor(c(paste0("g", 1:15), paste0("h", 1:15)),
               levels = c(paste0("g", 1:15), paste0("h", 1:15))),
  value = round(runif(30, 10, 100), 1),
  side = rep(c("left panel", "right panel"), each = 15)
)

ggplot(df_facet_grid, aes(cat, value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  facet_grid(. ~ side, scales = "free_x") +
  guides(x = guide_axis_smart(which = c("g2", "g7", "g12", "h3", "h9", "h14"))) +
  labs(x = NULL, y = "response",
       title = "facet_grid + free_x: each column labels its own") +
  theme_grey(base_size = 11)
```

![facet_grid + free_x: each column labels its own
categories](smart-axis-guides_files/figure-html/facet-grid-1.png)

facet_grid + free_x: each column labels its own categories

#### Faceted heatmap: the right-hand y axis is labelled per panel

For a faceted heatmap attach the guide with
`scale_y_discrete(position = "right")`; with `free_y` each panel labels
only the genes it contains, and a crowded run of genes is spread over
rows inside that panel:

``` r

## the real RNA-seq data bundled with the package (GEO GSE52778, 300 genes x 8 samples)
data(airway_heatmap, package = "ggutils")
df_facet_heat <- airway_sample_z
mark_wrap <- airway_heatmap$genes$gene[10:21]   # 12 neighbouring genes of the top cluster

ggplot(df_facet_heat, aes(sample, gene, fill = z_sample)) +
  geom_tile() +
  facet_wrap(~ gene_set, nrow = 1, scales = "free_y") +
  scale_y_discrete(
    position = "right",
    guide = guide_axis_smart(which = mark_wrap)
  ) +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)") +
  labs(x = NULL, y = NULL,
       title = "faceted heatmap: each panel labels its own genes") +
  theme_grey(base_size = 9) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1))
```

![faceted heatmap: the bundled real data, each panel labels its own
genes](smart-axis-guides_files/figure-html/facet-heatmap-1.png)

faceted heatmap: the bundled real data, each panel labels its own genes

#### Facet checklist

- both `facet_wrap` and `facet_grid` work; the guide lays out inside
  every panel;
- `free_x` / `free_y`: each panel draws only the labels it has, so a
  single `which` can cover all panels;
- shared scales: the axis is drawn once (`facet_grid` rows share x,
  columns share y);
- crowding: a narrower panel uses more rows automatically, or force it
  with `nrow`;
- facets +
  [`dup_axis()`](https://ggplot2.tidyverse.org/reference/sec_axis.html)
  do not work (the copy is not drawn per panel); attach the guide with
  `scale_*_discrete(position =, guide =)` instead.

### coord_flip: supported, but mapping to the y axis is recommended

[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html)
has been superseded since ggplot2 4.0; map the discrete variable to the
y axis instead (see above).

If old code still uses
[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html),
**attach the guide to the scale**: in the flipped coordinate system
`guides(x = ...)` looks up the guide by position, so it ends up on the
numeric axis at the bottom instead of the discrete axis on the left.
This spelling works:

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  scale_x_discrete(guide = guide_axis_smart(n = 10, nrow = 2)) +
  coord_flip() +
  labs(x = NULL, y = "response", title = "coord_flip: guide attached to the scale") +
  theme_grey(base_size = 12)
```

![after coord_flip(): the x labels become a vertical axis, the guide is
attached to the
scale](smart-axis-guides_files/figure-html/coord-flip-1.png)

after coord_flip(): the x labels become a vertical axis, the guide is
attached to the scale

The equivalent spelling is `guides(y = guide_axis_smart(...))` — after
flipping, the discrete axis’s guide slot moves to `y`.

### theme: text styles are inherited

Colour, size, font family and face of the labels are inherited from
`axis.text.x` / `axis.text.y`, so
[`theme()`](https://ggplot2.tidyverse.org/reference/theme.html) code
keeps working:

``` r

ggplot(df50, aes(x = sample, y = value)) +
  geom_col(fill = "#5B8FF9", width = 0.8) +
  guides(x = guide_axis_smart(n = 12, nrow = 2)) +
  labs(x = NULL, y = "response", title = "Label style inherited from the theme") +
  theme_grey(base_size = 13) +
  theme(axis.text.x = element_text(colour = "grey30", size = 9))
```

![label style inherited from axis.text.x: grey, 9
pt](smart-axis-guides_files/figure-html/theme-1.png)

label style inherited from axis.text.x: grey, 9 pt

Do **not** use `theme(axis.text.x = element_blank())` — the guide
inherits that blank element verbatim and all labels disappear.

## Known limitations and tuning advice

- **It can only pick existing ticks, never add new ones.** If a category
  is not in the scale’s breaks, `which` cannot select it — add it first
  with `scale_x_discrete(breaks = ...)`.
- **Automatic rows are on demand.** One row whenever it fits (stretched
  along the axis, closest to the `anno_mark()` look); more rows only
  when the width overflows or the labels cluster, capped at `max_nrow`
  tracks. Write `nrow = 1` explicitly for the pure single-row
  `anno_mark` look.
- **Fewer labels than requested is possible.** On a narrow panel, or
  with too few rows, the guide drops labels by priority — it never draws
  overlapping labels. To show more, add `nrow`, make the figure larger,
  or reduce `padding`/`gap`.
- **Automatic thinning when `which = NULL` and `n = NULL`.** When the
  total width exceeds what `max_nrow` tracks can hold, the guide thins
  evenly and prints one `cli` message; `options(ggutils.quiet = TRUE)`
  silences it. Always prefer explicit `n =` or `which =`.
- **The automatic number of rows depends on the device.** The same plot
  may use a different number of rows in the RStudio window and in a
  1600x900 PNG. For reproducible output write `nrow` explicitly, or tell
  the guide the panel width with `panel_width` (in cm).
- **`angle` is best combined with `nrow = 1`.** Rotated labels need more
  vertical space (the guide reserves the rotated bounding box), and
  stacking rotated labels is rarely worth it.
- **Never blank the labels with `axis.text.*`**: the guide inherits the
  blank element and draws no text; to hide labels, do not use the guide
  at all.
- **[`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html)
  is superseded**: for new code map the discrete variable to the y axis.
  In old code attach the guide to the scale
  (`scale_x_discrete(guide = ...)`) or use `guides(y = ...)`;
  `guides(x = ...)` lands on the numeric axis after flipping.
- **`plot.margin` is only needed when `extend > 0`**: with the default
  `extend = 0` labels never leave the panel and are never clipped; if
  you increase `extend`, reserve the matching margin with
  `theme(plot.margin = ...)`.
- **Custom secondary axes**:
  `sec.axis = dup_axis(guide = guide_axis_smart(...))` is verified (see
  the “Local annotations and heatmap labels” section); check more
  involved secondary axes on a small plot first.
- Performance is not a concern: label measurement happens once at build
  time, and 200 categories are interactive-fast.

## Session info

``` r

cat("ggplot2:", as.character(packageVersion("ggplot2")), "\n")
#> ggplot2: 4.0.3
cat("ggutils:", as.character(packageVersion("ggutils")), "\n")
#> ggutils: 0.0.4
cat("R:", R.version.string, "\n")
#> R: R version 4.5.1 (2025-06-13 ucrt)
```
