
<!-- README.md is generated from README.Rmd. Please edit that file -->

# rwarehouse <img src="man/figures/logo.png" align="right" height="139" alt="rwarehouse hex logo showing a box with a W on one side and a magnifying glass on the other" />

<!-- badges: start -->

[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

**Find R packages by what they do, not what they’re called.**

rwarehouse brings [The Warehouse](https://rwarehouse.netlify.app) to
your R console. Describe a task in plain words, like *“estimate the
serial interval”* or *“read excel files”*, and find the R packages that
have the functionality you’re looking for.

The Warehouse covers more than 29,000 packages from CRAN, Bioconductor,
R-universe and GitHub, including packages that are only on GitHub and
would be hard to find otherwise.

## Installation

You can install the development version of rwarehouse from
[GitHub](https://github.com/) with:

``` r
# install.packages("pak")
pak::pak("kylieainslie/rwarehouse")
```

## Example

This is a basic example which shows you how to solve a common problem:

``` r
library(rwarehouse)
wh_search("estimate the serial interval from transmission pairs", n = 5)
#> ── The Warehouse: 5 results for "estimate the serial interval from transmission pairs"
#> 1. EpiEstim: Estimate Time Varying Reproduction Numbers from Epidemic Curves
#> 2. EpiNow2: Estimate and Forecast Real-Time Infection Dynamics
#> 3. epiparameter: Classes and Helper Functions for Working with Epidemiological Parameters
#> 4. R0: Estimation of R0 and Real-Time Reproduction Number from Epidemics
#> 5. fitdistrplus: Help to Fit of a Parametric Distribution to Non-Censored or Censored Data
```

`n` sets how many results you get (10 by default). To print more rows of
a result you already have, use `print(results, n = 25)`.

The results are a data frame, so you can work with them like any other:

``` r
results <- wh_search("estimate the serial interval from transmission pairs")
results[, c("package", "version", "url")]
#>        package    version                                url
#> 1     EpiEstim      3.0.0 https://mrc-ide.github.io/EpiEstim
#> 2      EpiNow2 1.9.0.9000   https://epiforecasts.io/EpiNow2/
#> ...
```

Printing the results shows a short summary. To see every column:

``` r
as.data.frame(results)  # print the full data frame
View(results)           # or browse it as a spreadsheet in RStudio or Positron
```

Each row has:

| Column             | Contents                                             |
|--------------------|------------------------------------------------------|
| `rank`             | Position in the results (1 is the best match)        |
| `package`          | Package name                                         |
| `title`, `version` | From the package’s DESCRIPTION                       |
| `url`              | The package’s website or repository                  |
| `warehouse_url`    | The package’s page on The Warehouse                  |
| `category`         | The Warehouse category, e.g. `"epidemiology"`        |
| `source`           | Where the package comes from, e.g. `"cran-direct"`   |
| `stars`            | GitHub stars, where known                            |
| `description`      | The package’s full description, from its DESCRIPTION |

Anything that isn’t known for a package is `NA`.

## Searching offline

`wh_search()` uses The Warehouse’s online search by default. To search
on your own computer instead, install
[pkgmatch](https://docs.ropensci.org/pkgmatch/) and use
`source = "pkgmatch"`:

``` r
install.packages("pkgmatch")

wh_search("household transmission of infectious disease", source = "pkgmatch")
```

|  | `source = "warehouse"` (default) | `source = "pkgmatch"` |
|----|----|----|
| Results | Best: understands what you mean, even if packages use different words | Good for specific terms; can miss popular packages |
| Needs | An internet connection | pkgmatch, and a one-off download of about 7 MB |
| Works offline | No | Yes, after the first download |

Both search the same Warehouse packages. If the online search can’t be
reached, `wh_search()` tells you and uses pkgmatch instead.

The first time you use pkgmatch, rwarehouse asks before downloading The
Warehouse’s package index. It keeps the index on your computer and
checks for a new version about once a week. To manage it yourself:

``` r
wh_update()       # check for a newer index now
wh_cache_clear()  # delete the downloaded index
```

## Missing a package?

If The Warehouse doesn’t know about a package, you can [submit
it](https://rwarehouse.netlify.app/submit.html). It’s added after a
quick review, and then shows up in rwarehouse too.

## Settings

- `options(rwarehouse.update_days = 30)`: check for a new index less
  often (default: every 7 days).
- `RWAREHOUSE_CACHE_DIR` environment variable (e.g. in your
  `.Renviron`): keep the index in a different folder. By default it’s in
  `tools::R_user_dir("rwarehouse", "cache")`.

## Related

- [The Warehouse](https://rwarehouse.netlify.app): the website, with
  categories, reviews and package pages.
- [pkgmatch](https://docs.ropensci.org/pkgmatch/): rOpenSci’s package
  matching tool, used for offline search.

## Development

``` r
devtools::test()    # run the tests (no internet needed)
devtools::check()   # full R CMD check
```

- Online search calls The Warehouse’s search API,
  `https://rwarehouse.netlify.app/api/search`.
- The offline index is rebuilt weekly by [The
  Warehouse](https://github.com/kylieainslie/warehouse) and published on
  its [`pkgmatch-index`
  release](https://github.com/kylieainslie/warehouse/releases/tag/pkgmatch-index).

Bug reports and ideas are welcome in
[issues](https://github.com/kylieainslie/rwarehouse/issues).

## License

MIT © Kylie Ainslie and Claire Miller
