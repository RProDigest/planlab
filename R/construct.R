# Internal helpers for building and repairing plans.

# All value combinations of the planning variables, as a data frame.
value_combos <- function(problem) {
  expand.grid(problem$variables, KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
}

# Put entity i at its best value combination, scoring only the rows in
# `assigned` plus i. Ties go to a random best. Returns the updated plan.
best_insert <- function(problem, sol, assigned, i, combos, max_candidates,
                        counter = NULL) {
  vars <- names(problem$variables)
  cand <- seq_len(nrow(combos))
  if (length(cand) > max_candidates) cand <- sample(cand, max_candidates)
  if (!is.null(counter)) counter$n <- counter$n + length(cand)
  rows <- c(assigned, i)
  part <- sol[rows, , drop = FALSE]
  pos <- length(rows)
  best_score <- c(-Inf, -Inf)
  best <- integer(0)
  for (k in cand) {
    for (v in vars) part[[v]][pos] <- combos[[v]][k]
    s <- score_raw(problem, part)
    if (score_better(s, best_score)) {
      best_score <- s
      best <- k
    } else if (score_not_worse(s, best_score)) {
      best <- c(best, k)
    }
  }
  k <- if (length(best) == 1L) best else sample(best, 1L)
  for (v in vars) sol[[v]][i] <- combos[[v]][k]
  sol
}

# Fill every planning variable with random values (pinned rows keep theirs).
construct_random <- function(problem) {
  sol <- problem$entities
  n <- nrow(sol)
  for (v in names(problem$variables)) {
    vals <- problem$variables[[v]]
    x <- vals[sample.int(length(vals), n, replace = TRUE)]
    if (v %in% names(sol)) x[problem$pinned] <- sol[[v]][problem$pinned]
    sol[[v]] <- x
  }
  sol
}

# Greedy first-fit: assign entities one at a time, each to the value
# combination that scores best given the entities placed so far.
construct_greedy <- function(problem, max_candidates = 200L) {
  sol <- construct_random(problem)
  combos <- value_combos(problem)
  assigned <- which(problem$pinned)
  todo <- which(!problem$pinned)
  for (i in todo) {
    sol <- best_insert(problem, sol, assigned, i, combos, max_candidates)
    assigned <- c(assigned, i)
  }
  sol
}

construct_given <- function(problem) {
  sol <- problem$entities
  for (v in names(problem$variables)) {
    if (!v %in% names(sol) || anyNA(sol[[v]])) {
      stop("init = \"given\" needs a complete column '", v, "' in `entities`.",
           call. = FALSE)
    }
  }
  sol
}
