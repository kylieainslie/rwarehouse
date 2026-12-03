#' Print search results from The Warehouse
#'
#' @param x A `wh_results` object returned by [wh_search()].
#' @param n Number of results to show.
#' @param ... Ignored.
#' @return `x`, invisibly.
#' @export
print.wh_results <- function(x, n = 10, ...) {
  # After subsetting (e.g. x[, c("package", "url")]) the results may lack the
  # columns or query this method needs: show them as an ordinary data frame
  if (!all(c("rank", "package") %in% names(x)) || is.null(attr(x, "query"))) {
    print(structure(x, class = "data.frame"), ...)
    return(invisible(x))
  }

  query <- attr(x, "query")
  total <- nrow(x)
  cli::cli_h1("The Warehouse: {total} result{?s} for {.val {query}}")

  if (total == 0) {
    cli::cli_alert_info("No packages found. Try describing the task in other words.")
    return(invisible(x))
  }

  shown <- head(x[order(x$rank), , drop = FALSE], n)
  # cli treats {braces} as code, so escape them in package names and titles
  escape <- function(s) gsub("}", "}}", gsub("{", "{{", s, fixed = TRUE), fixed = TRUE)
  title <- if ("title" %in% names(shown)) shown$title else NA
  items <- paste0(
    "{.strong ", escape(shown$package), "}",
    ifelse(is.na(title), "", paste0(": ", escape(title)))
  )
  cli::cli_ol(items)

  if (nrow(shown) < total) {
    cli::cli_alert_info("{total - nrow(shown)} more result{?s}. Use {.code print(x, n = {total})} to see all.")
  }

  invisible(x)
}
