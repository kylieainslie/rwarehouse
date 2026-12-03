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
  pkgs <- unlist(body$packages)

  # Return the first `n` names
  rtn <- pkgs[1:min(length(pkgs, n))]
  return(rtn)
}