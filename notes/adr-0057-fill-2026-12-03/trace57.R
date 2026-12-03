suppressMessages(library(data.table)); options(width = 250)
rd <- function(p) fread(p, colClasses = "character", na.strings = c("", "NA"))
for (y in c(1998, 2000, 2001)) {
  op <- Sys.glob(sprintf("~/copy_aside_work/processed_merged/*/%d/990combined/core_%d_990combined.csv", y, y))[1]
  o <- rd(op); n <- rd(sprintf("~/nccs-data-core/data/processed_merged/%d/990combined/core_%d_990combined.csv", y, y))
  o <- o[!is.na(tax_period)]; n <- n[!is.na(tax_period)]
  o[, id := paste(ein, tax_period)]; n[, id := paste(ein, tax_period)]
  cat("\n####", y, "old dup ids:", sum(duplicated(o$id)), "new dup ids:", sum(duplicated(n$id)), "\n")
  o <- unique(o, by = "id"); m <- n[match(o$id, n$id)]; inb <- !is.na(m$id)
  cols <- setdiff(intersect(names(o), names(n)), c("id", "membership_dues_assessments_sec170"))
  hits <- rbindlist(lapply(cols, function(cc) { w <- which(inb & !is.na(o[[cc]]) & is.na(m[[cc]])); if (length(w)) data.table(id = o$id[w], column = cc, old = o[[cc]][w]) }))
  gone <- setdiff(names(o), names(n)); cat("columns only in old:", gone, "\n")
  if (!nrow(hits)) next
  print(hits[, .(n_columns = .N, columns = paste(head(column, 4), collapse = ","), old_values = paste(head(old, 4), collapse = ",")), by = id])
  ids <- unique(hits$id)
  keep <- intersect(c("id", "source_file_year", "form_type", "total_revenue", "total_assets_eoy", "subsection_cd", hits$column[1:3]), names(n))
  cat("new rows:\n"); print(n[id %in% ids, ..keep])
  keep_o <- intersect(keep, names(o)); cat("old rows (all copies):\n"); oo <- rd(op); oo[, id := paste(ein, tax_period)]; print(oo[id %in% ids, ..keep_o])
}
