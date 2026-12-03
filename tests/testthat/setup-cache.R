# Never touch the real cache (or download the real index) during tests:
# point rwarehouse at a temporary cache folder for the whole test run.
withr::local_envvar(
  RWAREHOUSE_CACHE_DIR = withr::local_tempdir(.local_envir = teardown_env()),
  .local_envir = teardown_env()
)
