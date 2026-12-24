# Retrieve the dendrogram leaf order

Retrieve the dendrogram leaf order

## Usage

``` r
cluster_order(data, method = "complete")
```

## Arguments

- data:

  Numeric matrix or data frame with one named row per category.

- method:

  Clustering method passed to
  [`stats::hclust()`](https://rdrr.io/r/stats/hclust.html). One of
  `"ward.D"`, `"ward.D2"`, `"single"`, `"complete"`, `"average"`,
  `"mcquitty"`, `"median"` or `"centroid"`.

## Value

A character vector of labels in dendrogram leaf order.

## Examples

``` r
scores <- rbind(A = c(1, 3), B = c(9, 8), C = c(2, 4))
cluster_order(scores)
#> [1] "B" "A" "C"
cluster_order(scores, method = "average")
#> [1] "B" "A" "C"
```
