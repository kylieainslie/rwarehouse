test_that("wh_search() returns a wh_results data frame", {
  httr2::local_mocked_responses(fake_warehouse(c("readxl", "openxlsx")))

  x <- wh_search("read excel files")

  expect_s3_class(x, "wh_results")
  expect_named(x, c("rank", "package", "title", "description", "version", "url",
                    "warehouse_url", "category", "source", "stars"))
  expect_equal(x$package, c("readxl", "openxlsx"))
  expect_equal(attr(x, "query"), "read excel files")
})

test_that("wh_search() returns the right number of rows", {
  httr2::local_mocked_responses(
    fake_warehouse(c("readxl", "openxlsx", "openxlsx2", "writexl",
      "xlsx", "tidyxl", "XLConnect", "RODBC", "gdata", "xlsx2dfs")))
  y <- wh_search("read excel files", n=5)
  expect_equal(nrow(y), 5)

  z <- wh_search("read excel files", n=12)
  expect_equal(nrow(z), 10)
  expect_false(anyNA(z$package))
})

test_that("wh_search() returns package details when the website sends them", {
  httr2::local_mocked_responses(fake_warehouse_details(list(
    list(package = "readxl", title = "Read Excel Files", description = "Import excel files.",
         version = "1.4.3", url = "https://readxl.tidyverse.org",
         warehouse_url = "https://rwarehouse.netlify.app/packages/readxl",
         category = "tidyverse", source = "tidyverse", stars = 756),
    list(package = "mystery", title = NULL, description = NULL, version = NULL, url = NULL,
         warehouse_url = "https://rwarehouse.netlify.app/packages/mystery",
         category = NULL, source = "r-forge", stars = NULL)
  )))

  x <- wh_search("read excel files")

  expect_equal(x$title, c("Read Excel Files", NA))
  expect_equal(x$url, c("https://readxl.tidyverse.org", NA))
  expect_equal(x$stars, c(756L, NA))
  expect_type(x$stars, "integer")
})

test_that("wh_search() still gives Warehouse links when details are missing", {
  httr2::local_mocked_responses(fake_warehouse(c("readxl", "data.table")))
  x <- wh_search("read excel files")
  expect_true(all(is.na(x$title)))
  expect_equal(x$warehouse_url, c("https://rwarehouse.netlify.app/packages/readxl",
                                  "https://rwarehouse.netlify.app/packages/data.table"))
})

test_that("wh_search() asks the website for details", {
  sent <- NULL
  httr2::local_mocked_responses(function(req) {
    sent <<- req$body$data
    httr2::response_json(body = list(packages = list("readxl")))
  })
  wh_search("read excel files")
  expect_true(sent$details)
})

test_that("wh_search() copes with no results", {
  httr2::local_mocked_responses(fake_warehouse(character()))
  x <- wh_search("nothing matches this")
  expect_equal(nrow(x), 0)
  expect_true("package" %in% names(x))
})
