# rwarehouse

<!-- badges: start -->
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

**Find R packages by what they do, not what they're called.**

rwarehouse brings [The Warehouse](https://rwarehouse.netlify.app) to your R
console. Describe a task in plain words, like *"estimate the serial interval"*
or *"read excel files"*, and find the R packages that have the functionality you're looking for.

The Warehouse covers more than 29,000 packages from CRAN, Bioconductor, R-universe and GitHub, including packages that are only on GitHub and would be hard to find otherwise.

## Installation

Install the development version from GitHub:

``` r
# install.packages("pak")
pak::pak("kylieainslie/rwarehouse")
```

To search offline as well (see [Two ways to search](#two-ways-to-search)),
also install [pkgmatch](https://docs.ropensci.org/pkgmatch/):

``` r
install.packages("pkgmatch")
```

## Usage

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

The results are a data frame, so you can work with them like any other:

``` r
results <- wh_search("estimate the serial interval from transmission pairs")
results[, c("package", "version", "url")]
#>        package version                                 url
#> 1     EpiEstim   3.0.0  https://mrc-ide.github.io/EpiEstim
#> 2      EpiNow2 1.9.0.9000  https://epiforecasts.io/EpiNow2/
#> ...
```

Each row has these columns:

| Column | Contents |
|---|---|
| `rank` | Position in the results (1 is the best match) |
| `package` | Package name |
| `title`, `description`, `version` | From the package's DESCRIPTION |
| `url` | The package's website or repository, or else its CRAN, Bioconductor or R-universe page |
| `warehouse_url` | The package's page on The Warehouse |
| `category` | The Warehouse category, e.g. `"epidemiology"` |
| `source` | Where The Warehouse found the package, e.g. `"cran-direct"` or `"mrc-ide"` |
| `stars` | GitHub stars, where known |

Details that aren't known for a package are `NA`.

By default only the first 10 results are printed. Use `n` to get more, or
`print()` to show more of the ones you have:

``` r
results <- wh_search("make interactive plots", n = 25)
print(results, n = 25)
```

## Two ways to search

| | `source = "warehouse"` (default) | `source = "pkgmatch"` |
|---|---|---|
| How it works | The Warehouse's AI search, using Claude to understand the task, combined with keyword search | Keyword (BM25) matching with [pkgmatch](https://docs.ropensci.org/pkgmatch/), on your computer |
| Results | Best: finds well-known packages even when they don't use your words | Good for specific terms; can miss popular packages with short descriptions |
| Needs | An internet connection | The pkgmatch package, and a one-off download of about 7 MB |
| Works offline | No | Yes, after the first download |

``` r
wh_search("household transmission of infectious disease", source = "pkgmatch")
```

If the AI search can't be reached, `wh_search()` tells you and falls back to pkgmatch.

Both sources search the same set of Warehouse packages. 

## Downloaded data

The first time you use `source = "pkgmatch"`, rwarehouse asks before
downloading The Warehouse index (about 7 MB). The index is saved in your
user cache folder (see `tools::R_user_dir("rwarehouse", "cache")`) and reused
in later sessions.

The Warehouse rebuilds the index every week. rwarehouse checks for a new
version at most once a week, and downloads it only if it has changed. If
you're offline, it keeps using the copy it has.

``` r
wh_update()       # check for a newer index now
wh_cache_clear()  # delete the downloaded index
```

To check less often, set the number of days between checks:

``` r
options(rwarehouse.update_days = 30)
```

To keep the index somewhere else, set the `RWAREHOUSE_CACHE_DIR` environment
variable, e.g. in your `.Renviron` file.

## Missing a package?

If The Warehouse doesn't know about a package, you can
[submit it](https://rwarehouse.netlify.app/submit.html). Submitted packages
are added to the website and the index after review.

## Related

- [The Warehouse](https://rwarehouse.netlify.app): the website, with
  categories, reviews and package pages.
- [pkgmatch](https://docs.ropensci.org/pkgmatch/): rOpenSci's package
  matching tool, which rwarehouse uses for offline search.

## License

MIT © Kylie Ainslie and Claire Miller
