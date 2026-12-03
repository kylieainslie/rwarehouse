# The Warehouse pkgmatch index
#
# The warehouse repo publishes a BM25 index of all Warehouse packages every
# week as assets on its `pkgmatch-index` GitHub release:
#   - warehouse-bm25.Rds  (~4 MB) the index, in pkgmatch's format
#   - warehouse-bm25.json (<1 KB) metadata: md5, build date, pkgmatch version
#
# wh_index() returns the index, fetching it as needed (same idea as
# pkgmatch's own cache.R):
#   1. memory: already loaded this session -> return it (instant)
#   2. disk:   cached in wh_cache_path() -> read it (~1 s)
#   3. web:    not cached yet -> download it once (asks first if interactive)
# Once the cached copy is more than a week old, the small metadata file is
# checked and the index is only downloaded again if it has changed.

.wh_cache <- new.env(parent = emptyenv())

wh_index_file <- "warehouse-bm25.Rds"
wh_meta_file <- "warehouse-bm25.json"
wh_release_url <- "https://github.com/kylieainslie/warehouse/releases/download/pkgmatch-index/"

#' Folder where rwarehouse caches downloaded data
#'
#' Uses the `RWAREHOUSE_CACHE_DIR` environment variable if set, otherwise
#' the standard user cache folder from [tools::R_user_dir()].
#' @noRd
wh_cache_path <- function() {
  path <- Sys.getenv("RWAREHOUSE_CACHE_DIR")
  if (!nzchar(path)) {
    path <- tools::R_user_dir("rwarehouse", which = "cache")
  }
  dir.create(path, recursive = TRUE, showWarnings = FALSE)
  path
}

#' User agent sent with every request
#' @noRd
wh_user_agent <- function() {
  paste0("rwarehouse/", utils::packageVersion("rwarehouse"))
}

#' Download one file from the pkgmatch-index release into the cache
#' @return Path to the downloaded file
#' @noRd
wh_download <- function(file) {
  dest <- file.path(wh_cache_path(), file)
  # Download to a temporary name first, so an interrupted download never
  # replaces a good cached copy with a broken one
  tmp <- paste0(dest, ".part")
  on.exit(unlink(tmp), add = TRUE)

  resp <- request(paste0(wh_release_url, file)) |>
    req_user_agent(wh_user_agent()) |>
    req_timeout(120) |>
    req_perform()
  writeBin(resp_body_raw(resp), tmp)

  if (!file.rename(tmp, dest)) {
    cli::cli_abort("Couldn't save the download to {.path {dest}}.")
  }
  dest
}

#' Metadata (md5, dates) of the currently published index
#' @noRd
wh_remote_meta <- function() {
  request(paste0(wh_release_url, wh_meta_file)) |>
    req_user_agent(wh_user_agent()) |>
    req_timeout(30) |>
    req_perform() |>
    # GitHub serves release assets as application/octet-stream
    resp_body_json(check_type = FALSE)
}

#' Get the Warehouse pkgmatch index
#'
#' Returns the index used by `wh_search(source = "pkgmatch")`, loading it
#' from memory, the local cache, or the web, in that order.
#' @return A list in pkgmatch's index format (`full` and `descs_only`).
#' @noRd
wh_index <- function() {
  # 1. Memory
  if (!is.null(.wh_cache$index)) {
    return(.wh_cache$index)
  }

  path <- file.path(wh_cache_path(), wh_index_file)

  if (!file.exists(path)) {
    # 3. Web: first use
    wh_confirm_download()
    cli::cli_inform("Downloading the Warehouse index to {.path {wh_cache_path()}}...")
    tryCatch(
      wh_download(wh_index_file),
      error = function(e) {
        cli::cli_abort(c(
          "Couldn't download the Warehouse index.",
          "i" = "Check your internet connection and try again.",
          "i" = "Or use {.code source = \"warehouse\"} to search online instead."
        ), parent = e)
      }
    )
  } else if (wh_index_age(path) > getOption("rwarehouse.update_days", 7)) {
    # 2b. Disk, but old: update if a newer index has been published.
    # Offline is fine: keep using the cached copy.
    tryCatch(
      wh_refresh_index(path),
      error = function(e) {
        cli::cli_inform(c(
          "!" = "Couldn't check for a newer Warehouse index; using the cached copy.",
          "i" = "Cached copy is {round(wh_index_age(path))} days old."
        ))
      }
    )
  }

  # 2. Disk
  .wh_cache$index <- readRDS(path)
  .wh_cache$index
}

#' Days since the cached index was downloaded or last checked
#' @noRd
wh_index_age <- function(path) {
  as.numeric(difftime(Sys.time(), file.mtime(path), units = "days"))
}

#' Download the index again only if the published one differs
#' @return `TRUE` if a new index was downloaded
#' @noRd
wh_refresh_index <- function(path) {
  meta <- wh_remote_meta()
  if (identical(unname(tools::md5sum(path)), meta$md5)) {
    # Unchanged: reset the file's date so we don't check again for a week
    Sys.setFileTime(path, Sys.time())
    return(invisible(FALSE))
  }
  cli::cli_inform("Downloading the updated Warehouse index...")
  wh_download(wh_index_file)
  invisible(TRUE)
}

#' Ask before the first download in interactive sessions
#' @noRd
wh_confirm_download <- function() {
  if (!interactive()) {
    return(invisible(TRUE))
  }
  ok <- utils::askYesNo(paste0(
    "source = \"pkgmatch\" needs the Warehouse index (about 4 MB), saved to ",
    wh_cache_path(), " (safe to delete at any time). Download it now?"
  ))
  if (!isTRUE(ok)) {
    cli::cli_abort(c(
      "The Warehouse index is needed for {.code source = \"pkgmatch\"}.",
      "i" = "Use {.code source = \"warehouse\"} to search online without it."
    ))
  }
  invisible(TRUE)
}

#' Update the Warehouse index
#'
#' Checks whether a newer index of Warehouse packages has been published
#' (it is rebuilt weekly) and downloads it if so. This happens automatically
#' about once a week; use this to check straight away.
#'
#' @return `TRUE` if a new index was downloaded, `FALSE` if the cached copy
#'   was already up to date, invisibly.
#' @export
wh_update <- function() {
  path <- file.path(wh_cache_path(), wh_index_file)
  if (!file.exists(path)) {
    cli::cli_inform("Downloading the Warehouse index to {.path {wh_cache_path()}}...")
    wh_download(wh_index_file)
    updated <- TRUE
  } else {
    updated <- wh_refresh_index(path)
    if (!updated) cli::cli_inform("The Warehouse index is already up to date.")
  }
  .wh_cache$index <- NULL # reload on next use
  invisible(updated)
}

#' Delete the cached Warehouse index
#'
#' Removes the downloaded index from your computer. It will be downloaded
#' again the next time you use `wh_search(source = "pkgmatch")`.
#'
#' @return The path of the deleted cache folder, invisibly.
#' @export
wh_cache_clear <- function() {
  path <- wh_cache_path()
  unlink(path, recursive = TRUE)
  .wh_cache$index <- NULL
  cli::cli_inform("Deleted the rwarehouse cache at {.path {path}}.")
  invisible(path)
}
