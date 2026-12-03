suppressMessages({library(data.table); library(parallel)}); options(width = 250)
orig_root <- "/home/ubuntu/copy_aside_work/processed_legacy/originals"      # published before 24 Nov: every copy
pub_root  <- "/home/ubuntu/processed_legacy_published_2026-11-24"            # newest copy only
new_root  <- "/home/ubuntu/nccs-data-core/data/processed_legacy"             # newest copy, blanks filled
tasks <- CJ(year = 1987:2011, form = c("990combined", "990pf")); k <- c("ein", "tax_period")
rd <- function(root, y, f) fread(sprintf("%s/%d/%s/core_%d_%s.csv", root, y, f, y, f), colClasses = "character", na.strings = c("", "NA"))
one <- function(i) {
  y <- tasks$year[i]; f <- tasks$form[i]
  o <- rd(orig_root, y, f); p <- rd(pub_root, y, f); n <- rd(new_root, y, f)
  stopifnot(nrow(p) == nrow(n)); setkeyv(p, k); setkeyv(n, k)
  wk <- !is.na(p$tax_period); p <- p[wk]; n <- n[!is.na(n$tax_period)]
  stopifnot(identical(p$ein, n$ein), identical(p$tax_period, n$tax_period))
  cols <- setdiff(intersect(names(p), names(n)), k)
  filled_any <- rep(FALSE, nrow(p))
  for (c in cols) filled_any <- filled_any | (is.na(p[[c]]) & !is.na(n[[c]]))
  fk <- p[filled_any, ..k]
  os <- o[fk, on = k, nomatch = NULL]
  ocols <- setdiff(intersect(names(o), cols), c("source_subsection_class", "source_file_year", "is_501c3"))
  per <- rbindlist(lapply(ocols, function(c) {
    d <- os[!is.na(get(c)), .(n = .N, u = uniqueN(get(c))), by = k][n >= 2]
    data.table(column = c, cells_two_copies = nrow(d), cells_disagree = sum(d$u > 1), keys = list(d[u > 1, paste(ein, tax_period)]))
  }))
  data.table(year = y, form = f, returns = nrow(p), returns_filled = nrow(fk),
             filled_found_in_originals = uniqueN(os, by = k),
             cells_two_copies = sum(per$cells_two_copies), cells_disagree = sum(per$cells_disagree),
             returns_with_disagreement = uniqueN(unlist(per$keys)),
             top_columns = paste(per[order(-cells_disagree)][1:4][cells_disagree > 0, sprintf("%s=%d", column, cells_disagree)], collapse = " "))
}
res <- mclapply(seq_len(nrow(tasks)), one, mc.cores = 10, mc.preschedule = FALSE)
bad <- which(!vapply(res, is.data.table, logical(1))); if (length(bad)) { print(res[bad]); stop("failed") }
r <- rbindlist(res); fwrite(r, "~/disagree_summary.csv")
print(r[, !"top_columns"], nrows = 60)
print(r[, lapply(.SD, sum), by = form, .SDcols = c("returns", "returns_filled", "filled_found_in_originals", "cells_two_copies", "cells_disagree", "returns_with_disagreement")])
print(r[returns_with_disagreement > 0, .(year, form, top_columns)], nrows = 60)
