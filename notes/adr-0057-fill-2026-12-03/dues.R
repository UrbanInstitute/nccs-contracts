suppressMessages(library(data.table)); options(width = 200)
k <- c("ein", "tax_period")
for (y in 2009:2011) {
  o <- fread(sprintf("/home/ubuntu/copy_aside_work/processed_legacy/originals/%d/990combined/core_%d_990combined.csv", y, y), colClasses = "character", na.strings = c("", "NA"),
             select = c(k, "program_service_revenue", "membership_dues_assessments_sec170", "total_revenue"))
  setnames(o, c("ein", "tax_period", "psr", "dues", "rev")); for (c in c("psr", "dues", "rev")) set(o, j = c, value = as.numeric(o[[c]]))
  with_dues <- unique(o[!is.na(dues)], by = k); no_dues <- unique(o[is.na(dues)], by = k)
  m <- merge(with_dues, no_dues, by = k, suffixes = c(".old", ".new"))   # .old = copy that has dues, .new = copy from a file without the dues column
  m <- m[!is.na(psr.old) & !is.na(psr.new)]
  cat("\n", y, ": returns with one copy that has dues and one that does not:", nrow(m), "\n")
  print(m[, .(returns = .N, dollars_dues = sum(dues.old), psr_same = sum(psr.new == psr.old), psr_new_equals_old_plus_dues = sum(psr.new == psr.old + dues.old), total_revenue_same = sum(rev.new == rev.old, na.rm = TRUE)), by = .(dues_is_zero = dues.old == 0)])
}
