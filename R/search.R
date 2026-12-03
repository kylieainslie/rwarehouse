#' Search The Warehouse for R packages by what they do
#'
#' @param query A description of the task, e.g. `"read excel files"`.
#' @param n Maximum number of results to return.
#' @param source one of "warehouse" or "pkgmatch"
#' @return A `wh_results` data frame with columns `rank` and `package`.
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

  # Return the first `n` names
  n = min(length(pkgs), n)
  rtn <- data.frame(rank = seq_len(n), package = head(pkgs, n))
  attr(rtn, "query") <- query
  class(rtn) <- c("wh_results", "data.frame")

  return(rtn)
}


#' Search The Warehouse for R packages using the warehouse AI tool
#'
#' @param query A description of the task, e.g. `"read excel files"`.
#' @noRd
wh_ai_search <- function(query) {
  # Build the request
  req <- request("https://rwarehouse.netlify.app/api/search") |>
    req_body_json(list(query = query)) |>
    req_user_agent(paste0("rwarehouse/",utils::packageVersion("rwarehouse"))) |>
    req_timeout(15)

  # Perform the request
  resp <- req_perform(req)

  # Read the body and pull out the package names
  body <- resp_body_json(resp)
  pkgs <- as.character(unlist(body$packages))
  return(pkgs)
}

#' Search The Warehouse for R packages using pkgmatch
#'
#' @param query A description of the task, e.g. `"read excel files"`.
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
  pkgs <- as.character(res$package)
  return(pkgs)
}
