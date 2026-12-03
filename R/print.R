#' Print search results from The Warehouse
#'
#' @param x A `wh_results` object returned by [wh_search()].
#' @param n Number of results to show.
#' @param ... Ignored.
#' @return `x`, invisibly.
#' @export
print.wh_results <- function(x, n = 10, ...) {
  query <- attr(x, "query")
  total <- nrow(x)
  cli::cli_h1("The Warehouse: {total} result{?s} for {.val {query}}")

  if (total == 0) {
    cli::cli_alert_info("No packages found. Try describing the task in other words.")
    return(invisible(x))
  }

  shown <- head(x[order(x$rank), , drop = FALSE], n)
  cli::cli_ol(shown$package)

  if (nrow(shown) < total) {
    cli::cli_alert_info("{total - nrow(shown)} more result{?s}. Use {.code print(x, n = {total})} to see all.")
  }

  invisible(x)
}
