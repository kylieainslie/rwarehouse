test_that("wh_search() returns a wh_results data frame", {
  httr2::local_mocked_responses(fake_warehouse(c("readxl", "openxlsx")))

  x <- wh_search("read excel files")

  expect_s3_class(x, "wh_results")
  expect_named(x, c("rank", "package"))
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