# Cluster trees

## Cluster dendrogram on a discrete axis

[`guide_axis_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
adds a hierarchical clustering dendrogram to an x or y discrete axis;
the companion
[`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
/
[`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
reorder the categories into dendrogram leaf order. The key point: the
companion scale sets `limits` to the clustered order, so **both the axis
labels and the data in the plot are reordered together** and the tree
stays aligned with the data – there is no “labels changed but cells
stayed put” mismatch.

``` r

set.seed(1)
mat <- matrix(rnorm(12 * 4), nrow = 12,
              dimnames = list(paste0("g", 1:12), paste0("s", 1:4)))
long <- as.data.frame(as.table(mat))
names(long) <- c("gene", "sample", "value")
```

A rectangular dendrogram on the y axis (`type = "rectangle"`, the
default); `method` selects the clustering method, `height` is the
overall tree height in centimetres, and `col` sets the line colour:

``` r

ggplot(long, aes(sample, gene, fill = value)) +
  geom_tile() +
  scale_y_cluster(mat, method = "average", height = 1.4, col = "#2c7fb8") +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b", midpoint = 0) +
  theme_minimal(base_size = 11)
```

![Rectangular cluster tree on the y axis; genes are reordered by
clustering](guide-axis-cluster_files/figure-html/cluster-tree-y-en-1.png)

Rectangular cluster tree on the y axis; genes are reordered by
clustering

The triangular tree (`type = "triangle"`) converges to a single vertex
at every merge, drawn like `plot(as.dendrogram(hc), type = "triangle")`:

``` r

ggplot(long, aes(gene, sample, fill = value)) +
  geom_tile() +
  scale_x_cluster(mat, method = "ward.D2", height = 1.4,
                  col = "#b2182b", type = "triangle") +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b", midpoint = 0) +
  theme_minimal(base_size = 11)
```

![Triangular cluster tree on the x
axis](guide-axis-cluster_files/figure-html/cluster-tree-triangle-en-1.png)

Triangular cluster tree on the x axis

### `method`: a different linkage, a different tree

`method` goes straight to
[`stats::hclust()`](https://rdrr.io/r/stats/hclust.html). The two
figures above use `average` and `ward.D2`; switch to `"single"`
(nearest-neighbour chaining) and the tree collapses into a chain, with
the leaves re-ordered as well:

``` r

ggplot(long, aes(sample, gene, fill = value)) +
  geom_tile() +
  scale_y_cluster(mat, method = "single", height = 1.4, col = "#7b3294") +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0) +
  theme_minimal(base_size = 11)
```

![method = 'single': chaining gives a visibly different tree from
average /
ward.D2](guide-axis-cluster_files/figure-html/cluster-method-single-en-1.png)

method = ‘single’: chaining gives a visibly different tree from average
/ ward.D2

### A tree on both axes

[`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
clusters the columns,
[`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
the rows; the two trees stay out of each other’s way and both axes are
re-ordered:

``` r

ggplot(long, aes(gene, sample, fill = value)) +
  geom_tile() +
  scale_x_cluster(position = "top", height = 1.1) +
  scale_y_cluster(position = "left", height = 1.1) +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0) +
  theme_minimal(base_size = 11)
```

![x tree on top, y tree on the left: rows and columns both in cluster
order](guide-axis-cluster_files/figure-html/cluster-both-axes-en-1.png)

x tree on top, y tree on the left: rows and columns both in cluster
order

To get just the clustered order without the companion scale, use
[`cluster_order()`](https://junjunlab.github.io/ggutils/reference/cluster_order.md),
e.g. `scale_y_discrete(limits = cluster_order(mat))`.

### `position`: move the tree, not the labels

`position` decides **which side the tree is drawn on**; the labels never
move:

| axis | `position` | tree | labels |
|----|----|----|----|
| x | `"bottom"` (default) | outside the labels, by the `gene` title | still at the bottom |
| x | `"top"` | above the panel; with facets, **under the strip** | still at the bottom |
| y | `"left"` (default) | left of the labels | still on the left |
| y | `"right"` | at the end of the panel row | still on the left |

``` r

tile_x <- function(pos) {
  ggplot(long, aes(gene, sample, fill = value)) +
    geom_tile() +
    scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                         midpoint = 0) +
    scale_x_cluster(position = pos, height = 1) +
    theme_minimal(base_size = 11)
}
tile_y <- function(pos) {
  ggplot(long, aes(sample, gene, fill = value)) +
    geom_tile() +
    scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                         midpoint = 0) +
    scale_y_cluster(position = pos, height = 1) +
    theme_minimal(base_size = 11)
}
```

x tree on top, labels still at the bottom:

``` r

tile_x("top")
```

![position = 'top': tree above the panel, x labels stay at the
bottom](guide-axis-cluster_files/figure-html/cluster-pos-top-en-1.png)

position = ‘top’: tree above the panel, x labels stay at the bottom

y tree on the left, left of the labels:

``` r

tile_y("left")
```

![position = 'left': tree left of the y
labels](guide-axis-cluster_files/figure-html/cluster-pos-left-en-1.png)

position = ‘left’: tree left of the y labels

y tree on the right, at the end of the panel row:

``` r

tile_y("right")
```

![position = 'right': tree to the right of the
panel](guide-axis-cluster_files/figure-html/cluster-pos-right-en-1.png)

position = ‘right’: tree to the right of the panel

The tree can leave the labels because it no longer goes through a
secondary axis: it is drawn straight into the final gtable, the only
place that knows the geometry of every panel. That is also why
[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
works – row facets own the y axis and column facets own the x axis, so
each tree lands under its own strip.

### No matrix needed

None of the examples above pass a matrix:
[`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
/
[`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
derive it at draw time from the plot’s own data – the focal axis becomes
the rows, the other positional axis the columns, and the first numeric
aesthetic (`fill`, `colour`, `size`, …) the value. To cluster on another
column, say `value =`:

``` r

ggplot(d, aes(gene, sample, fill = zscore, size = pct)) +
  geom_point() +
  scale_x_cluster(value = "zscore")   # defaults to the first numeric aesthetic
```

Changing `value =` changes the tree as well. The dot plot below carries
both `fill` (expression) and `size` (fraction expressed); clustering on
one or the other gives different trees:

``` r

set.seed(7)
d_val <- expand.grid(gene = paste0("g", 1:12), sample = paste0("s", 1:6))
d_val$zscore <- stats::rnorm(nrow(d_val))
d_val$pct <- stats::runif(nrow(d_val), 0, 1)
p_val <- function(v) {
  ggplot(d_val, aes(gene, sample, fill = zscore, size = pct)) +
    geom_point(shape = 21, colour = "grey25") +
    scale_x_cluster(value = v, height = 1.1) +
    scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b") +
    labs(title = paste0("value = \"", v, "\"")) +
    theme_bw(base_size = 10)
}
wrap_plots(p_val("zscore"), p_val("pct"), nrow = 1)
```

![One dot plot, clustered on fill (left) and on size (right): the trees
differ](guide-axis-cluster_files/figure-html/cluster-value-demo-en-1.png)

One dot plot, clustered on fill (left) and on size (right): the trees
differ

### Facets: one tree per panel

A single-cell dot plot is usually faceted by cell type, and every panel
holds a different gene set. Hand `scales` to the facet and the tree is
recomputed per panel automatically – no `free = TRUE` needed:

``` r

data(pbmc3k_dotplot)
d4 <- droplevels(pbmc3k_dotplot[pbmc3k_dotplot$celltype %in%
                                  c("Naive CD4 T", "CD14+ Mono", "NK", "B"), ])
d4$cluster_id <- factor(d4$cluster_id)      # cluster id on y: 0 / 1 / 3 / 6
top_of <- function(x, k) head(x$gene[order(-x$avg_exp_scaled)], k)

dot_layers <- function() {
  list(
    geom_point(aes(size = pct_expressed, fill = avg_exp_scaled),
               shape = 21, colour = "black", stroke = 0.25),
    scale_fill_gradient2(low = "#2166ac", mid = "#f7f7f7", high = "#b2182b"),
    theme_bw(base_size = 10),
    theme(axis.text.x = element_text(angle = 45, hjust = 1),
          panel.grid.minor = element_blank())
  )
}

genes_by_ct <- lapply(split(d4, d4$celltype), top_of, k = 4)
d_panel <- do.call(rbind, lapply(names(genes_by_ct), function(ct) {
  x <- d4[d4$gene %in% genes_by_ct[[ct]], ]
  x$panel <- ct
  x
}))
d_panel$panel <- factor(d_panel$panel, levels = names(genes_by_ct))
```

``` r

ggplot(d_panel, aes(gene, cluster_id)) + dot_layers() +
  facet_wrap(~ panel, scales = "free_x") +
  scale_x_cluster(position = "top", height = 0.9) +
  theme(aspect.ratio = 1)
```

![facet_wrap(scales = 'free_x'): one x tree per panel, tucked under its
own
strip](guide-axis-cluster_files/figure-html/cluster-dot-facet-en-1.png)

facet_wrap(scales = ‘free_x’): one x tree per panel, tucked under its
own strip

### The four `scales` modes: when the tree is recomputed

[`facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html)
/
[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
`scales` are picked up automatically; whether the tree is recomputed per
panel depends only on whether that axis is free:

| `scales`   | x axis    | y axis    | x tree                  | y tree            |
|------------|-----------|-----------|-------------------------|-------------------|
| `"fixed"`  | shared    | shared    | one tree for all panels | one per axis      |
| `"free_x"` | per panel | shared    | one per panel column    | one per axis      |
| `"free_y"` | shared    | per panel | one tree for all panels | one per panel row |
| `"free"`   | per panel | per panel | one per panel column    | one per panel row |

``` r

sets <- list("All four" = c("Naive CD4 T", "CD14+ Mono", "NK", "B"),
             "T + Mono" = c("Naive CD4 T", "CD14+ Mono"),
             "NK + B"   = c("NK", "B"))
d_xy <- do.call(rbind, lapply(names(sets), function(p) {
  x <- d4[d4$celltype %in% sets[[p]] & d4$gene %in% genes_by_ct[[sets[[p]][1]]], ]
  x$panel <- p
  x
}))
d_xy$panel <- factor(d_xy$panel, levels = names(sets))
```

By default the tree is inserted **between the strip and the panel**,
with a small gap to the strip (`options(ggutils.tree_gap = 0.14)`,
centimetres). Add `strip_side` to move it outside the strip instead:

``` r

scale_x_cluster(position = "top", strip_side = "above")
```

``` r

ggplot(d_xy, aes(gene, cluster_id)) + dot_layers() +
  facet_wrap(~ panel, nrow = 1, scales = "free_x") +
  scale_x_cluster(position = "top", height = 0.9, strip_side = "above") +
  theme(aspect.ratio = 1)
```

![strip_side = 'above': the tree moves outside the strip, which stays
flush with the
panel](guide-axis-cluster_files/figure-html/cluster-strip-above-en-1.png)

strip_side = ‘above’: the tree moves outside the strip, which stays
flush with the panel

`free_x`: each panel has its own gene set, so each x tree is computed on
its own, while the y axis stays shared:

``` r

ggplot(d_xy, aes(gene, cluster_id)) + dot_layers() +
  facet_wrap(~ panel, scales = "free_x") +
  scale_x_cluster(position = "top", height = 0.9)
```

![scales = 'free_x': per-panel x
trees](guide-axis-cluster_files/figure-html/cluster-scales-freex-en-1.png)

scales = ‘free_x’: per-panel x trees

`free_y`: x shared, y per panel, and the y tree becomes one per panel as
well, hugging its own cluster labels:

``` r

ggplot(d_xy, aes(gene, cluster_id)) + dot_layers() +
  facet_wrap(~ panel, scales = "free_y") +
  scale_x_cluster(position = "top", height = 0.9) +
  scale_y_cluster(position = "left", height = 0.9)
```

![scales = 'free_y': shared x tree, per-panel y
trees](guide-axis-cluster_files/figure-html/cluster-scales-freey-en-1.png)

scales = ‘free_y’: shared x tree, per-panel y trees

Freeing both directions *and* adding a y tree squeezes the panels very
thin; usually keep one direction. See the acceptance report in the
package for the full comparison.

### Multi-row facets: each row owns its own strip

With `nrow = 2` the trees are inserted row by row, so the second row’s
trees never bleed into the first:

``` r

## four panels of two cell types each (= two clusters), same size, to show the layout
sets2 <- list("T + Mono"  = c("Naive CD4 T", "CD14+ Mono"),
              "NK + B"    = c("NK", "B"),
              "Mono + B"  = c("CD14+ Mono", "B"),
              "T + NK"    = c("Naive CD4 T", "NK"))
d_grid <- do.call(rbind, lapply(names(sets2), function(p) {
  x <- d4[d4$celltype %in% sets2[[p]] & d4$gene %in% genes_by_ct[[sets2[[p]][1]]], ]
  x$panel <- p
  x
}))
d_grid$panel <- factor(d_grid$panel, levels = names(sets2))
```

``` r

ggplot(d_grid, aes(gene, cluster_id)) + dot_layers() +
  facet_wrap(~ panel, scales = "free", nrow = 2) +
  scale_x_cluster(position = "top", height = 0.8)
```

![facet_wrap(nrow = 2): the 4 x trees land under their own panel's
strip](guide-axis-cluster_files/figure-html/cluster-nrow2-fig-en-1.png)

facet_wrap(nrow = 2): the 4 x trees land under their own panel’s strip

### `facet_grid()`: rows own y, columns own x

In
[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
the row facet decides y and the column facet decides x, so the **x tree
sits under the column strip and the y tree on the left of each row**.
Add two categorical columns and build a 2x2: `grp` splits the clusters
in two (rows) and `prog` splits the genes into two marker sets
(columns):

``` r

prog_a <- unique(unlist(lapply(c("Naive CD4 T", "CD14+ Mono"),
                               function(ct) top_of(d4[d4$celltype == ct, ], 3))))
prog_b <- unique(unlist(lapply(c("NK", "B"),
                               function(ct) top_of(d4[d4$celltype == ct, ], 3))))
d_fg <- d4[d4$gene %in% c(prog_a, prog_b), ]
d_fg$grp <- factor(ifelse(as.character(d_fg$cluster_id) %in% c("0", "1"),
                          "c0 / c1", "c3 / c6"), levels = c("c0 / c1", "c3 / c6"))
d_fg$prog <- factor(ifelse(d_fg$gene %in% prog_a, "T / Mono", "NK / B"),
                    levels = c("T / Mono", "NK / B"))
```

``` r

ggplot(d_fg, aes(gene, cluster_id)) + dot_layers() +
  facet_grid(grp ~ prog, scales = "fixed", drop = FALSE) +
  scale_x_cluster(position = "top", height = 0.8) +
  scale_y_cluster(position = "left", height = 0.8)
```

![facet_grid(grp ~ prog): x tree under the column strip, y tree left of
each
row](guide-axis-cluster_files/figure-html/cluster-grid-fig-en-1.png)

facet_grid(grp ~ prog): x tree under the column strip, y tree left of
each row

Two things to keep in mind: `drop = FALSE` is there **to make `fixed`
visible** – a discrete y axis drops empty levels per panel by default,
and once it does, `fixed` and `free_y` look identical; without dropping,
`fixed` tiles all clusters into every panel. And **the number of y trees
does not change with `free` inside
[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)**,
because the row itself is the y facet, so every row always has one y
axis – `fixed` vs `free_y` only changes how many leaves a tree has.

### An RNA-seq heatmap: faceted by gene set, one y tree per panel

Real RNA-seq heatmaps are usually split by gene set (up / down), and
each facet holds entirely different genes – the textbook case for
per-panel trees. The bundled `airway_heatmap` (dexamethasone-treated
human airway smooth muscle cells, 300 variable genes x 8 samples) is
used below. The data already carries a The bundled matrix is a per-gene
row z-score; below every sample is **standardised again across the 300
genes** ([`scale()`](https://rdrr.io/r/base/scale.html) works
column-wise), giving `z_sample`, so `fill = z_sample` with
`scale_fill_gradient2(midpoint = 0)` draws the standard red/blue
heatmap.

Below: the 18 strongest genes of each set, faceted by `gene_set` with
`scales = "free_y"` so every panel lays out only its own genes – and
therefore gets its own y tree. The sample axis gets one x tree, which
clusters the treatment and control samples into two branches:

``` r

data(airway_heatmap, package = "ggutils")
gs <- airway_heatmap$genes
top_set <- do.call(rbind, lapply(split(gs, gs$gene_set), function(d) {
  head(d[order(-abs(d$delta)), ], 18)
}))
d_hm <- droplevels(airway_sample_z[airway_sample_z$gene %in% top_set$gene, ])
```

``` r

ggplot(d_hm, aes(sample, gene, fill = z_sample)) +
  geom_tile() +
  facet_wrap(~ gene_set, scales = "free_y", nrow = 1) +
  scale_x_cluster(position = "top", height = 0.8, col = "grey25") +
  scale_y_cluster(position = "left", height = 1.2, col = "grey25") +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)") +
  theme_bw(base_size = 9) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        panel.grid = element_blank())
```

![Airway heatmap faceted by gene set: one y tree per panel plus a sample
x tree on
top](guide-axis-cluster_files/figure-html/cluster-heat-facet-en-1.png)

Airway heatmap faceted by gene set: one y tree per panel plus a sample x
tree on top

With `fixed` the two panels share one gene axis and each wastes a large
empty block; `free_y` plus a per-panel tree is what this “different
genes per facet” data asks for. The x axis is shared, so the sample tree
is drawn once and lines up with both panels.

### Radial coordinates: ring trees on the theta axis, arc tree on the r axis

Around a circle there is no “row above the panel” to put a tree in, so
on a
[`coord_radial()`](https://ggplot2.tidyverse.org/reference/coord_radial.html)
theta axis
[`scale_x_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
draws a **ring dendrogram**: leaves sit on a ring, every merge is an arc
at another radius joined to its children by radial stubs
(`type = "triangle"` uses straight chords to the merge point instead).
The labels keep their normal
[`guide_axis_theta()`](https://ggplot2.tidyverse.org/reference/guide_axis_theta.html)
look.

`position` decides which side the ring tree goes to:

| `position` | tree drawn | notes |
|----|----|----|
| `"bottom"` (default) | **inside the hole** | leaves on the inner circle, merges towards the centre; needs `inner.radius > 0`, a pie without a hole is skipped |
| `"top"` | **outside the circle** | leaves on the outer circle, merges outwards; `ring_gap` is measured from the labels and the panel is padded automatically |

Ring tree inside the hole (a donut heat map):

``` r

data(airway_heatmap, package = "ggutils")
d_ring <- droplevels(
  airway_sample_z[airway_sample_z$gene %in% unique(airway_sample_z$gene)[1:30], ]
)
ggplot(d_ring, aes(gene, sample, fill = z_sample)) +
  geom_tile() +
  coord_radial(theta = "x", inner.radius = 0.55) +
  scale_x_cluster(method = "ward.D2", height = 1.1) +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)") +
  theme_grey(base_size = 8) +
  theme(plot.margin = margin(0.6, 0.6, 0.6, 0.6, "cm"),
        legend.position = "bottom") +
  labs(x = NULL, y = NULL)
```

![coord_radial(inner.radius = 0.55) + position = 'bottom': tree inside
the hole, merges towards the
centre](guide-axis-cluster_files/figure-html/cluster-ring-inner-en-1.png)

coord_radial(inner.radius = 0.55) + position = ‘bottom’: tree inside the
hole, merges towards the centre

`position = "top"` puts the same tree outside the circle; the leaf ring
starts after the labels and the panel gets extra room automatically:

``` r

ggplot(d_ring, aes(gene, sample, fill = z_sample)) +
  geom_tile() +
  coord_radial(theta = "x") +
  scale_x_cluster(method = "ward.D2", height = 1, position = "top") +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)") +
  theme_grey(base_size = 8) +
  theme(plot.margin = margin(0.8, 0.8, 0.8, 0.8, "cm"),
        legend.position = "bottom") +
  labs(x = NULL, y = NULL)
```

![coord_radial() + position = 'top': tree outside the circle, merges
outwards](guide-axis-cluster_files/figure-html/cluster-ring-outer-en-1.png)

coord_radial() + position = ‘top’: tree outside the circle, merges
outwards

Facets work like the cartesian ones – one tree per panel, clustered from
that panel’s own genes when the theta scale is free (`free_x` / `free`):

``` r

d_ring2 <- droplevels(
  airway_sample_z[airway_sample_z$gene %in% unique(airway_sample_z$gene)[1:60], ]
)
ggplot(d_ring2, aes(gene, sample, fill = z_sample)) +
  geom_tile() +
  facet_wrap(~ gene_set, scales = "free_x") +
  coord_radial(theta = "x", inner.radius = 0.45) +
  scale_x_cluster(method = "ward.D2", height = 0.8) +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)") +
  theme_grey(base_size = 7) +
  theme(plot.margin = margin(0.4, 0.4, 0.4, 0.4, "cm"),
        legend.position = "bottom") +
  labs(x = NULL, y = NULL)
```

![facet_wrap(scales = 'free_x') + coord_radial: one inner ring tree per
panel](guide-axis-cluster_files/figure-html/cluster-ring-facet-en-1.png)

facet_wrap(scales = ‘free_x’) + coord_radial: one inner ring tree per
panel

#### Arc tree on the r (y) axis

On a full circle the r axis is just a column of labels, so
[`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
draws **no** tree there. With a partial arc (`start` / `end`) ggplot2
puts the sample labels on a radial ray, and
[`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
then draws an **arc-shaped wedge tree** at the other end of the arc –
the side without labels:

- leaf position -\> radius: every sample lines up with its own ring;
- merge height -\> angle: `height` sets the angular width
  (`min(pi/3, 0.30 * height)` radians);
- equal-height branches are concentric arcs and the leaf stubs hug the
  tiles, so the whole tree is made of arcs.

``` r

d_ring_y <- droplevels(
  airway_sample_z[airway_sample_z$gene %in% unique(airway_sample_z$gene)[1:16], ]
)
ggplot(d_ring_y, aes(gene, sample, fill = z_sample)) +
  geom_tile() +
  coord_radial(theta = "x", start = -0.5 * pi, end = 0.5 * pi,
               inner.radius = 0.55) +
  scale_y_cluster(method = "ward.D2", height = 1.6) +
  scale_fill_gradient2(low = "#2166ac", mid = "white", high = "#b2182b",
                       midpoint = 0, name = "z-score (sample)") +
  theme_grey(base_size = 8) +
  theme(plot.margin = margin(0.6, 0.6, 0.6, 0.6, "cm"),
        legend.position = "bottom") +
  labs(x = NULL, y = NULL)
```

![180 degree arc + scale_y_cluster(): arc tree at the label-free end of
the arc](guide-axis-cluster_files/figure-html/cluster-ring-y-en-1.png)

180 degree arc + scale_y_cluster(): arc tree at the label-free end of
the arc

90/270 degree arcs work the same way, only `start` / `end` change, and
the r-axis tree can be combined with an x tree on the same plot.

### Facet scales: the trees follow the facet

The previous sections all used
[`facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html).
Switching to
[`facet_grid()`](https://ggplot2.tidyverse.org/reference/facet_grid.html)
or
[`facet_gridn()`](https://junjunlab.github.io/ggutils/reference/facet_gridn.md)
needs no `free = TRUE`: `scale_*_cluster()` reads the facet’s `scales`
directly, and whether the tree is per panel depends only on whether that
axis is free (the six `scales` values of both facets are tabulated in
the *Facets (facet_gridn)* article).

`facet_gridn(scales = "free_x")` is per panel, so every cell gets its
own x tree:

``` r

ggplot(d_xy, aes(gene, cluster_id)) + dot_layers() +
  facet_gridn(cols = vars(panel), scales = "free_x") +
  scale_x_cluster(position = "top", height = 0.9) +
  theme(aspect.ratio = 1)
```

![facet_gridn(scales = 'free_x'): every panel gets its own x axis and
its own x
tree](guide-axis-cluster_files/figure-html/cluster-gridn-fig-en-1.png)

facet_gridn(scales = ‘free_x’): every panel gets its own x axis and its
own x tree

Switch to `scales = "free"` and add
[`scale_y_cluster()`](https://junjunlab.github.io/ggutils/reference/guide_axis_cluster.md)
to get one x tree and one y tree **per cell**:

``` r

ggplot(d_xy, aes(gene, cluster_id)) + dot_layers() +
  facet_gridn(cols = vars(panel), scales = "free") +
  scale_x_cluster(position = "top", height = 0.9) +
  scale_y_cluster(position = "left", height = 0.9) +
  theme(aspect.ratio = 1)
```

![facet_gridn(scales = 'free'): per-panel x and y
trees](guide-axis-cluster_files/figure-html/cluster-gridn-both-en-1.png)

facet_gridn(scales = ‘free’): per-panel x and y trees

### Limits of the cluster tree

- **`position` only moves the tree.** To move the labels as well, use
  the usual `scale_x_discrete(position = "top")`; the two do not affect
  each other.
- **No tree when the facets map categories one to one.** A panel left
  with a single category (e.g. faceting by a cell type that is
  one-to-one with the cluster) has nothing to cluster and the tree is
  left blank.
- **Freeing both directions and drawing both trees flattens the
  panels**, because every y axis needs a column of its own. To see x and
  y at once, reduce `height` first, or keep a single direction.
- **An explicit matrix cannot be reordered per panel**: the tree falls
  back to a conservative “merge adjacent groups only” shape, which may
  look different from [`hclust()`](https://rdrr.io/r/stats/hclust.html).
- **On a short canvas the panels collapse to zero height.** The tree row
  is a fixed height (`height` in cm), so with several panel rows on a
  small device (e.g. two rows in 4 inches) the fixed rows eat the
  `1null` panel rows and only the trees and axis text remain. Increase
  `fig.height` (leave 2-3 cm per panel row), use fewer panel rows, or
  lower `height`.
