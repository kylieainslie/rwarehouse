# The Warehouse pkgmatch index
#
# The warehouse repo publishes a BM25 index of all Warehouse packages every
# week as assets on its `pkgmatch-index` GitHub release:
#   - warehouse-bm25.Rds  (~4 MB) the index, in pkgmatch's format
#   - warehouse-packages.Rds (~3 MB) package details (title, url, ...)
#   - warehouse-bm25.json (<1 KB) metadata: md5s, build date, pkgmatch version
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
wh_packages_file <- "warehouse-packages.Rds"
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
      wh_refresh(path, wh_index_file, "md5"),
      error = function(e) {
        cli::cli_inform(c(
          "!" = "Couldn't check for a newer Warehouse index; using the cached copy.",
          "i" = "Cached copy is {round(wh_index_age(path))} days old."
        ))
      }
    )
  }

  # 2. Disk
  .wh_cache$index <- wh_read_index(path)
  .wh_cache$index
}

#' Read the cached index, removing it if it is damaged
#'
#' A file that can't be read, or isn't an index (e.g. an error page or an
#' interrupted download), is deleted so the next search downloads a fresh copy.
#' @noRd
wh_read_index <- function(path) {
  index <- tryCatch(readRDS(path), error = function(e) NULL)
  if (!is.list(index) || !identical(names(index), c("full", "descs_only"))) {
    unlink(path)
    cli::cli_abort(c(
      "The cached Warehouse index was damaged and has been deleted.",
      "i" = "Run your search again to download a fresh copy."
    ))
  }
  index
}

#' Days since the cached index was downloaded or last checked
#' @noRd
wh_index_age <- function(path) {
  as.numeric(difftime(Sys.time(), file.mtime(path), units = "days"))
}

#' Download a cached file again only if the published one differs
#' @param path Path of the cached copy
#' @param file Release file name
#' @param md5_field Field of the metadata file holding that file's md5
#' @return `TRUE` if a new copy was downloaded
#' @noRd
wh_refresh <- function(path, file, md5_field) {
  meta <- wh_remote_meta()
  if (identical(unname(tools::md5sum(path)), meta[[md5_field]])) {
    # Unchanged: reset the file's date so we don't check again for a week
    Sys.setFileTime(path, Sys.time())
    return(invisible(FALSE))
  }
  cli::cli_inform("Downloading the updated {.file {file}}...")
  wh_download(file)
  invisible(TRUE)
}

#' Package details (title, version, url, ...) for every Warehouse package
#'
#' Cached like the index. Returns `NULL` (so results just lack details) if
#' the table can't be downloaded, e.g. offline with nothing cached.
#' @return A data frame with one row per package, or `NULL`
#' @noRd
wh_packages <- function() {
  if (!is.null(.wh_cache$packages)) {
    return(.wh_cache$packages)
  }
  path <- file.path(wh_cache_path(), wh_packages_file)
  tryCatch(
    {
      if (!file.exists(path)) {
        wh_download(wh_packages_file)
      } else if (wh_index_age(path) > getOption("rwarehouse.update_days", 7)) {
        wh_refresh(path, wh_packages_file, "packages_md5")
      }
    },
    error = function(e) NULL # offline: use the cached copy if there is one
  )
  if (!file.exists(path)) {
    return(NULL)
  }
  packages <- tryCatch(readRDS(path), error = function(e) NULL)
  if (!is.data.frame(packages) || !"package" %in% names(packages)) {
    unlink(path) # damaged: fetch again next time
    return(NULL)
  }
  .wh_cache$packages <- packages
  packages
}

#' Ask before the first download in interactive sessions
#' @noRd
wh_confirm_download <- function() {
  if (!interactive()) {
    return(invisible(TRUE))
  }
  ok <- utils::askYesNo(paste0(
    "source = \"pkgmatch\" needs the Warehouse index and package details (about 7 MB), saved to ",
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
  files <- c(md5 = wh_index_file, packages_md5 = wh_packages_file)
  updated <- vapply(names(files), function(md5_field) {
    file <- files[[md5_field]]
    path <- file.path(wh_cache_path(), file)
    if (!file.exists(path)) {
      cli::cli_inform("Downloading {.file {file}} to {.path {wh_cache_path()}}...")
      wh_download(file)
      TRUE
    } else {
      wh_refresh(path, file, md5_field)
    }
  }, logical(1))
  if (!any(updated)) cli::cli_inform("The Warehouse index is already up to date.")
  # Reload on next use
  .wh_cache$index <- NULL
  .wh_cache$packages <- NULL
  invisible(any(updated))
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
  .wh_cache$packages <- NULL
  cli::cli_inform("Deleted the rwarehouse cache at {.path {path}}.")
  invisible(path)
}
