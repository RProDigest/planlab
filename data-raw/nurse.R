# Builds the synthetic four-week nurse roster data shipped with planlab.
# Run from the package root: Rscript data-raw/nurse.R
# All names and figures are made up.
set.seed(27)

days <- 1:28                      # day 1 is a Monday
weekend <- (days - 1) %% 7 >= 5
shift_types <- c("E", "L", "N")   # early, late, night

demand <- function(shift, we) {
  if (shift == "N") 2L else if (we) 3L else 4L
}
rows <- list()
for (d in days) for (s in shift_types) {
  k <- demand(s, weekend[d])
  rows[[length(rows) + 1L]] <- data.frame(
    day = d, weekday = c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")[(d - 1) %% 7 + 1],
    shift = s, slot = seq_len(k),
    needs_head = s != "N" & seq_len(k) == 1L,
    stringsAsFactors = FALSE
  )
}
nr_shifts <- do.call(rbind, rows)
nr_shifts$shift_id <- sprintf("D%02d-%s-%d", nr_shifts$day, nr_shifts$shift, nr_shifts$slot)
nr_shifts <- nr_shifts[, c("shift_id", "day", "weekday", "shift", "slot", "needs_head")]

nr_nurses <- data.frame(
  nurse = sprintf("N%02d", 1:18),
  head = c(rep(TRUE, 5), rep(FALSE, 13)),
  contract = c(rep("full", 12), rep("part", 6))[c(1:4, 13, 5:12, 14:18)],
  stringsAsFactors = FALSE
)
nr_nurses$min_shifts <- ifelse(nr_nurses$contract == "full", 14L, 6L)
nr_nurses$max_shifts <- ifelse(nr_nurses$contract == "full", 18L, 10L)

# Days each nurse cannot work at all (hard)
nr_unavailable <- do.call(rbind, lapply(nr_nurses$nurse, function(n) {
  data.frame(nurse = n, day = sort(sample(days, sample(1:3, 1))), stringsAsFactors = FALSE)
}))

# Shifts nurses would rather not work (soft)
nr_requests <- data.frame(
  nurse = sample(nr_nurses$nurse, 40, replace = TRUE),
  day = sample(days, 40, replace = TRUE),
  shift = sample(shift_types, 40, replace = TRUE),
  stringsAsFactors = FALSE
)
nr_requests <- unique(nr_requests)

save(nr_shifts, file = "data/nr_shifts.rda", compress = "xz")
save(nr_nurses, file = "data/nr_nurses.rda", compress = "xz")
save(nr_unavailable, file = "data/nr_unavailable.rda", compress = "xz")
save(nr_requests, file = "data/nr_requests.rda", compress = "xz")
