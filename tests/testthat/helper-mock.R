fake_warehouse <- function(packages) {
  function(req) {
    httr2::response_json(body = list(packages = as.list(packages)))
  }
}

# A fake Warehouse that also returns package details, like the website does
# when asked with `details = TRUE`
fake_warehouse_details <- function(results) {
  function(req) {
    httr2::response_json(body = list(
      packages = lapply(results, function(r) r$package),
      results = results
    ))
  }
}
