# Facets (facet_gridn)

## `facet_gridn()`: a per-panel `facet_grid`

`facet_grid(scales = "free_x")` frees x **per column**: panels stacked
in the same column still share one x axis, because the layout sets
`SCALE_X` to the column index.
[`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)
lays the panels out exactly the same way (rows and columns, row strips
on the right, column strips on top) but sets `SCALE_X` / `SCALE_Y` to
the **panel** index, so every cell trains its own scale, gets its own
range and its own axis.

| `scales` | freedom | x axis | y axis |
|----|----|----|----|
| `"fixed"` | shared (default) | one global axis | one global axis |
| `"free_x"` | **per panel** | one axis per panel | one global axis |
| `"free_y"` | **per panel** | one global axis | one axis per panel |
| `"free"` | **per panel** | one axis per panel | one axis per panel |
| `"free_x_bycol"` | same as [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html) | one axis per column | one global axis |
| `"free_y_byrow"` | same as [`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html) | one global axis | one axis per row |

The last two are compatibility values: `free_x_bycol` / `free_y_byrow`
are exactly the stock `free_x` / `free_y`, which is what you want when
one figure has to mix both kinds of freedom (x shared per column, y
independent per panel). `scales = "fixed"` matches
[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
pixel for pixel and can be swapped in at any time.

All examples below use `mpg` (`drv`: 3 rows x `year`: 2 columns = 6
panels):

``` r

library(patchwork)
#> Warning: package 'patchwork' was built under R version 4.5.3
d_cont <- mpg
d_disc <- mpg
d_disc$cylgrp <- factor(ifelse(d_disc$cyl == 4, "4 cyl", "6 / 8 cyl"),
                        levels = c("4 cyl", "6 / 8 cyl"))
th_n <- theme_bw(base_size = 9) +
  theme(panel.grid.minor = element_blank(),
        strip.text = element_text(size = 8),
        axis.text = element_text(size = 7),
        plot.title = element_text(size = 9))
p_cont_n <- function(scales, fn = facet_gridn) {
  ggplot(d_cont, aes(displ, hwy)) +
    geom_point(size = 1.2, alpha = 0.8) +
    fn(vars(drv), vars(year), scales = scales) +
    labs(title = scales, x = NULL, y = NULL) + th_n
}
```

### Continuous axes: the four modes side by side

``` r

(p_cont_n("fixed")  | p_cont_n("free_x")) /
  (p_cont_n("free_y") | p_cont_n("free"))
```

![continuous axes, four scales: fixed shares everything, free_x / free_y
free one direction per panel, free frees
both](facet-gridn_files/figure-html/gridn-cont-en-1.png)

continuous axes, four scales: fixed shares everything, free_x / free_y
free one direction per panel, free frees both

With `free_x` every panel carries its own tick labels underneath, with
`free_y` every panel has its own ticks on the left, and `free` has both.
The difference is measurable: on the same data the stock
`facet_grid(scales = "free_x")` produces only **2** distinct x ranges
(one per column),
[`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)
produces **6** (one per panel); `free_y` is the mirror image – 3 for
stock (one per row), 6 for
[`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md).

### Categorical x: every panel keeps only its own categories

In `mpg`, `2seater` only occurs in the `r` row and `minivan` only in the
`f` row, which makes “each panel keeps only its own categories” easy to
see:

``` r

p_catx_n <- function(fn = facet_gridn) {
  ggplot(d_cont, aes(class, hwy)) +
    geom_boxplot(fill = "grey92", linewidth = 0.3, outlier.size = 0.8) +
    fn(vars(drv), vars(year), scales = "free_x") +
    th_n + theme(axis.text.x = element_text(angle = 45, hjust = 1))
}
```

``` r

p_catx_n()
```

![facet_gridn(scales = 'free_x'): each panel's x axis lists only the
categories it
contains](facet-gridn_files/figure-html/gridn-catx-fig-en-1.png)

facet_gridn(scales = ‘free_x’): each panel’s x axis lists only the
categories it contains

``` r

p_catx_n(facet_grid)
```

![the same data with facet_grid(scales = 'free_x'): the x axis only sits
under the bottom row, and a column shares its
union](facet-gridn_files/figure-html/gridn-catx-stock-en-1.png)

the same data with facet_grid(scales = ‘free_x’): the x axis only sits
under the bottom row, and a column shares its union

Compare the two: with
[`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)
each panel’s x categories are exactly the ones that occur in that cell,
while stock uses the union of the whole column, so the 1999 cell of the
`f` column still reserves a slot for `minivan` even though it has no
data there.

### Categorical y: the same rule, other direction

``` r

p_caty_n <- function(fn = facet_gridn) {
  ggplot(d_cont, aes(hwy, class)) +
    geom_boxplot(fill = "grey92", linewidth = 0.3, outlier.size = 0.8) +
    fn(vars(year), vars(drv), scales = "free_y") +
    th_n
}
```

``` r

p_caty_n()
```

![facet_gridn(scales = 'free_y'): each panel lists only its own
categories on the left, with its own y
axis](facet-gridn_files/figure-html/gridn-caty-fig-en-1.png)

facet_gridn(scales = ‘free_y’): each panel lists only its own categories
on the left, with its own y axis

``` r

p_caty_n(facet_grid)
```

![facet_grid(scales = 'free_y'): the y axis only sits in the left-most
column, and a row shares its
union](facet-gridn_files/figure-html/gridn-caty-stock-en-1.png)

facet_grid(scales = ‘free_y’): the y axis only sits in the left-most
column, and a row shares its union

### Discrete on both axes: everything per panel

``` r

p_disc_n <- function(fn = facet_gridn) {
  ggplot(d_disc, aes(class, drv)) +
    geom_count(colour = "grey25", alpha = 0.85) +
    scale_size_area(max_size = 6) +
    fn(vars(year), vars(cylgrp), scales = "free") +
    th_n + theme(axis.text.x = element_text(angle = 45, hjust = 1))
}
```

``` r

p_disc_n()
```

![facet_gridn(scales = 'free'): both axes of every cell list only the
categories it
contains](facet-gridn_files/figure-html/gridn-disc-fig-en-1.png)

facet_gridn(scales = ‘free’): both axes of every cell list only the
categories it contains

``` r

p_disc_n(facet_grid)
```

![facet_grid(scales = 'free'): x per column, y per row, leaving unused
categories on the
axes](facet-gridn_files/figure-html/gridn-disc-stock-en-1.png)

facet_grid(scales = ‘free’): x per column, y per row, leaving unused
categories on the axes

Counted per panel, the axis labels are x **6 / 7 / 5 / 7** and y **2 / 3
/ 2 / 3** for
[`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md),
versus x **6 / 7 / 6 / 7** and y **3 / 3 / 3 / 3** for stock: the 2008
cells have no `minivan` and the 4-cylinder cells have no rear-wheel
drive, and only
[`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)
drops them from the axis.

### Panels in rows: `rows = vars(drv)`

Put the facet variable on `rows` and the layout becomes three rows of
one column; `free_y` gets easier to see, since each row draws only its
own y range:

``` r

ggplot(d_cont, aes(displ, hwy)) +
  geom_point(size = 1.2, alpha = 0.8) +
  facet_gridn(rows = vars(drv), cols = vars(year), scales = "free_y",
              space = "free_y") +
  th_n
```

![rows = vars(drv), scales = 'free_y': every panel gets its own y
axis](facet-gridn_files/figure-html/gridn-rows-en-1.png)

rows = vars(drv), scales = ‘free_y’: every panel gets its own y axis

`space = "free_y"` hands each row a height proportional to its y range;
switch back to `scales = "fixed"` for a shared axis.

### `space = "free_x"`: panel width follows its own range

``` r

ggplot(d_cont, aes(displ, hwy)) +
  geom_point(size = 1.2, alpha = 0.8) +
  facet_gridn(vars(drv), vars(year), scales = "free_x", space = "free_x") +
  th_n
```

![space = 'free_x': a wider x range gets a wider
panel](facet-gridn_files/figure-html/gridn-space-en-1.png)

space = ‘free_x’: a wider x range gets a wider panel

`r/2008` is clearly wider than `f/1999`. **Careful**: per-panel axes
make the tick labels differ in width from row to row, so column borders
can drift slightly out of alignment; keep the default `space = "fixed"`
for a strictly tabular layout.

### Compatibility values: `free_x_bycol` / `free_y_byrow`

To keep the stock “per column / per row” semantics (say x shared per
column but y independent per panel), use these two values:

``` r

p_cont_n("free_x_bycol")
```

![free_x_bycol: the x axis only sits under the bottom row and is shared
per column -- identical to facet_grid(scales =
'free_x')](facet-gridn_files/figure-html/gridn-bycol-en-1.png)

free_x_bycol: the x axis only sits under the bottom row and is shared
per column – identical to facet_grid(scales = ‘free_x’)

`free_y_byrow` is the mirror image (y only in the left-most column,
shared per row) and matches the stock `free_y`.

``` r

p_cont_n("free_y_byrow")
```

![free_y_byrow: the y axis only sits on the left-most column and is
shared per row -- identical to facet_grid(scales =
'free_y')](facet-gridn_files/figure-html/gridn-byrow-en-1.png)

free_y_byrow: the y axis only sits on the left-most column and is shared
per row – identical to facet_grid(scales = ‘free_y’)

### Combining with the cluster tree

[`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
/
[`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
read the facet’s `scales` themselves, so switching to
[`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)
makes the trees per panel as well: one tree per cell, without touching
any tree-related code. See “Cluster dendrogram on a discrete axis” below
for the examples.
