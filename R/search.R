#' Search The Warehouse for R packages by what they do
#'
#' @param query A description of the task, e.g. `"read excel files"`.
#' @param n Maximum number of results to return.
#' @param source one of "warehouse" or "pkgmatch"
#' @return A `wh_results` data frame with one row per package and columns:
#'   * `rank`: position in the results (1 = best match)
#'   * `package`: package name
#'   * `title`, `version`: from the package's DESCRIPTION
#'   * `url`: the package's website, repository, or CRAN / Bioconductor /
#'     R-universe page
#'   * `warehouse_url`: the package's page on The Warehouse
#'   * `category`: The Warehouse category
#'   * `source`: where The Warehouse found the package (e.g. `"cran-direct"`)
#'   * `stars`: GitHub stars, where known
#'   * `description`: from the package's DESCRIPTION (last, as it's long)
#'
#'   Details that aren't available are `NA`.
#' @export
wh_search <- function(query, n = 10, source = "warehouse") {

  pkgs = NA
  if (source == "warehouse") {
    pkgs <- tryCatch(
      {
        wh_ai_search(query)
      },
      error = function(e) {
        cli::cli_warn("AI assisted search request timed out or failed. Using pkgmatch instead.")
        # return(conditionMessage(e))
        wh_pkgmatch_search(query)
      }
    )
  } else if (source == "pkgmatch") {
    pkgs = wh_pkgmatch_search(query)
  } else {
    stop("Source must be one of 'warehouse' or 'pkgmatch'.")
  }

  # Keep the first `n` results, with the same columns whichever search was used
  pkgs <- head(pkgs, n)
  rtn <- data.frame(rank = seq_len(nrow(pkgs)), wh_details_columns(pkgs))
  attr(rtn, "query") <- query
  class(rtn) <- c("wh_results", "data.frame")

  return(rtn)
}

#' Columns returned for each package, in order
#' @noRd
wh_detail_names <- c("package", "title", "version", "url",
                     "warehouse_url", "category", "source", "stars", "description")

#' Give a data frame of results exactly the standard detail columns
#'
#' Missing columns are filled with `NA`. `warehouse_url` can always be
#' worked out from the package name, so it is filled in even without details.
#' @param pkgs Data frame with at least a `package` column
#' @noRd
wh_details_columns <- function(pkgs) {
  out <- data.frame(package = as.character(pkgs$package), stringsAsFactors = FALSE)
  for (col in setdiff(wh_detail_names, "package")) {
    out[[col]] <- if (col %in% names(pkgs)) pkgs[[col]] else rep(NA, nrow(pkgs))
  }
  missing_page <- is.na(out$warehouse_url)
  if (any(missing_page)) out$warehouse_url[missing_page] <- paste0(
    "https://rwarehouse.netlify.app/packages/",
    vapply(out$package[missing_page], utils::URLencode, character(1), reserved = TRUE)
  )
  out$stars <- suppressWarnings(as.integer(out$stars))
  for (col in setdiff(wh_detail_names, "stars")) {
    out[[col]] <- as.character(out[[col]])
  }
  out
}

#' Search The Warehouse for R packages using the warehouse AI tool
#'
#' @param query A description of the task, e.g. `"read excel files"`.
#' @return A data frame with a `package` column and, when the website
#'   provides them, the other detail columns.
#' @noRd
wh_ai_search <- function(query) {
  # Build the request (details = TRUE asks for titles, links, ... as well as names)
  req <- request("https://rwarehouse.netlify.app/api/search") |>
    req_body_json(list(query = query, details = TRUE)) |>
    req_user_agent(wh_user_agent()) |>
    req_timeout(15)

  # Perform the request
  resp <- req_perform(req)

  # Read the body
  body <- resp_body_json(resp)
  pkgs <- as.character(unlist(body$packages))

  if (is.null(body$results)) {
    # Older website versions only return names
    return(data.frame(package = pkgs, stringsAsFactors = FALSE))
  }

  # One row per result; JSON nulls (and empty values) become NA
  value <- function(x) if (length(x) == 0) NA else unlist(x)[[1]]
  details <- lapply(wh_detail_names, function(col) {
    vapply(body$results, function(r) as.character(value(r[[col]])), character(1))
  })
  names(details) <- wh_detail_names
  as.data.frame(details, stringsAsFactors = FALSE)
}

#' Search The Warehouse for R packages using pkgmatch
#'
#' @param query A description of the task, e.g. `"read excel files"`.
#' @return A data frame with a `package` column and, when the package
#'   details table is available, the other detail columns.
#' @noRd
wh_pkgmatch_search <- function(query) {
  if (!requireNamespace("pkgmatch", quietly = TRUE)) {
    cli::cli_abort(c(
      "{.code source = \"pkgmatch\"} needs the {.pkg pkgmatch} package.",
      "i" = "Install it with {.code install.packages(\"pkgmatch\")}."
    ))
  }
  # Search the Warehouse index (all Warehouse packages), not pkgmatch's own
  # CRAN data. pkgmatch returns a data frame; we only need the names.
  res <- pkgmatch::pkgmatch_similar_pkgs(query, idfs = wh_index())
  pkgs <- data.frame(package = as.character(res$package), stringsAsFactors = FALSE)

  # Add titles, links, ... from the package details table, keeping pkgmatch's order
  details <- wh_packages()
  if (is.null(details)) {
    return(pkgs)
  }
  out <- details[match(pkgs$package, details$package), , drop = FALSE]
  out$package <- pkgs$package # keep names even if a package has no details row
  rownames(out) <- NULL
  out
}
