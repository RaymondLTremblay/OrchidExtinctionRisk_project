# =============================================================================
# 00b_clear_cache.R
#
# PURPOSE: Clear all cached files before a fresh pipeline run.
#
# USAGE -- three ways to call this:
#
#   1. Default (asks for confirmation in interactive sessions):
#        source("R/00b_clear_cache.R")
#        # then at the prompt, run:  clear_cache()
#
#   2. Skip confirmation (use when you are sure):
#        source("R/00b_clear_cache.R")
#        clear_cache(confirm = FALSE)
#
#   3. Command line (no prompt):
#        Rscript R/00b_clear_cache.R
#
# SAFE: Only deletes files inside cache/. Never touches data/, R/, output/.
# =============================================================================

clear_cache <- function(cache_dir = "cache", confirm = TRUE) {

  if (!dir.exists(cache_dir)) {
    message("Cache directory '", cache_dir, "' does not exist -- nothing to clear.")
    return(invisible(NULL))
  }

  cache_files <- list.files(cache_dir, full.names = TRUE, all.files = TRUE)

  if (length(cache_files) == 0) {
    message("Cache is already empty.")
    return(invisible(NULL))
  }

  cat(sprintf("Found %d file(s) in %s/:\n", length(cache_files), cache_dir))
  cat(paste(" -", basename(cache_files), collapse = "\n"), "\n\n")

  if (confirm) {
    cat("To delete all cache files, run:  clear_cache(confirm = FALSE)\n")
    return(invisible(NULL))
  }

  results <- file.remove(cache_files)
  n_ok    <- sum(results)
  n_fail  <- sum(!results)

  cat(sprintf("  Deleted:  %d file(s)\n", n_ok))
  if (n_fail > 0) {
    cat(sprintf("  Failed:   %d file(s)\n", n_fail))
    cat(paste(" -", basename(cache_files[!results]), collapse = "\n"), "\n")
  }

  remaining <- list.files(cache_dir, full.names = TRUE, all.files = TRUE)
  if (length(remaining) == 0) {
    message("Cache cleared successfully. Ready for a fresh run.")
  } else {
    message(sprintf("Warning: %d file(s) remain in cache/:", length(remaining)))
    cat(paste(" -", basename(remaining), collapse = "\n"), "\n")
  }

  invisible(results)
}

# When run via Rscript (non-interactive), clear immediately without prompting
if (!interactive()) {
  clear_cache(confirm = FALSE)
} else {
  message("clear_cache() is ready.")
  message("  Run  clear_cache()               to preview what will be deleted.")
  message("  Run  clear_cache(confirm = FALSE) to delete immediately.")
}
