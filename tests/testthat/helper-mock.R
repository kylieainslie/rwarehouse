fake_warehouse <- function(packages) {
  function(req) {
    httr2::response_json(body = list(packages = as.list(packages)))
  }
}