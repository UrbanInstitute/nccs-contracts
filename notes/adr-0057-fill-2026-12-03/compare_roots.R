suppressMessages({library(data.table); library(parallel)})
args <- commandArgs(trailingOnly = TRUE); old_root <- args[1]; new_root <- args[2]; tag <- args[3]
tasks <- CJ(year = 1987:2011, form = c("990combined", "990pf"))
one <- function(i) {
  y <- tasks$year[i]; f <- tasks$form[i]
  rel <- sprintf("%d/%s/core_%d_%s.csv", y, f, y, f)
  o <- fread(file.path(old_root, rel), colClasses = "character", na.strings = c("", "NA"))
  n <- fread(file.path(new_root, rel), colClasses = "character", na.strings = c("", "NA"))
  k <- c("ein", "tax_period")
  summary <- data.table(year = y, form = f, old_rows = nrow(o), new_rows = nrow(n),
    old_keys = uniqueN(o, by = k), new_keys = uniqueN(n, by = k),
    old_na_key = sum(is.na(o$ein) | is.na(o$tax_period)), new_na_key = sum(is.na(n$ein) | is.na(n$tax_period)),
    only_old = nrow(fsetdiff(unique(o[, ..k]), unique(n[, ..k]))),
    only_new = nrow(fsetdiff(unique(n[, ..k]), unique(o[, ..k]))),
    cols_only_old = paste(setdiff(names(o), names(n)), collapse = " "),
    cols_only_new = paste(setdiff(names(n), names(o)), collapse = " "))
  o <- unique(o, by = k); n <- unique(n, by = k)
  shared <- setdiff(intersect(names(o), names(n)), k)
  m <- merge(o[, c(k, shared), with = FALSE], n[, c(k, shared), with = FALSE], by = k, suffixes = c(".o", ".n"))
  summary[, common := nrow(m)]
  changed_row <- rep(FALSE, nrow(m))
  cols <- rbindlist(lapply(shared, function(col) {
    a <- m[[paste0(col, ".o")]]; b <- m[[paste0(col, ".n")]]
    d <- (is.na(a) != is.na(b)) | (!is.na(a) & !is.na(b) & a != b)
    changed_row <<- changed_row | d
    data.table(year = y, form = f, column = col,
      old_filled = sum(!is.na(o[[col]])), new_filled = sum(!is.na(n[[col]])),
      changed = sum(d), filled_to_empty = sum(!is.na(a) & is.na(b)), empty_to_filled = sum(is.na(a) & !is.na(b)))
  }))
  summary[, rows_with_change := sum(changed_row)]
  list(summary = summary, cols = cols)
}
res <- mclapply(seq_len(nrow(tasks)), one, mc.cores = 10, mc.preschedule = FALSE)
bad <- which(vapply(res, function(r) !is.list(r) || is.null(r$summary), logical(1)))
if (length(bad)) { print(res[bad]); stop("failed tasks: ", paste(bad, collapse = ",")) }
s <- rbindlist(lapply(res, `[[`, "summary")); cc <- rbindlist(lapply(res, `[[`, "cols"))
fwrite(s, sprintf("~/%s_summary.csv", tag)); fwrite(cc, sprintf("~/%s_columns.csv", tag))
options(width = 250)
print(s[, !c("cols_only_old", "cols_only_new")], nrows = 60)
print(unique(s[, .(form, cols_only_old, cols_only_new)]))
print(s[, lapply(.SD, sum), by = form, .SDcols = c("old_rows", "new_rows", "old_keys", "new_keys", "only_old", "only_new", "common", "rows_with_change")])
cat("\ncolumns by total changed values (common returns)\n")
print(cc[, .(changed = sum(changed), filled_to_empty = sum(filled_to_empty), empty_to_filled = sum(empty_to_filled), old_filled = sum(old_filled), new_filled = sum(new_filled)), by = .(form, column)][order(-changed)][1:40])
cat("\ncolumns whose filled count fell by more than 1 percent in a year\n")
print(cc[old_filled > 0 & new_filled < 0.99 * old_filled][order(new_filled / old_filled)][1:40])
