#' Search The Warehouse for R packages by what they do
#'
#' @param query A description of the task, e.g. `"read excel files"`.
#' @param n Maximum number of results to return.
#' @return A `wh_results` data frame with columns `rank` and `package`.
#' @export
wh_search <- function(query, n = 10) {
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
  n = min(length(pkgs), n)

  # Return the first `n` names
  rtn <- data.frame(rank = seq_len(n), package = head(pkgs, n))
  attr(rtn, "query") <- query
  class(rtn) <- c("wh_results", "data.frame")

  return(rtn)
}