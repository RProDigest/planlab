#' Explain why a plan lost points
#'
#' Runs each constraint on a plan and reports its penalty, so you can see
#' which rules a plan breaks and by how much. When a constraint returns a
#' data frame of matches, those rows are kept, so you can see exactly which
#' entities broke the rule.
#'
#' @inheritParams score_plan
#' @return An object of class `plan_explain`, a list with:
#'   * `score`: the [score_plan()] score;
#'   * `summary`: a data frame with one row per constraint (`constraint`,
#'     `level`, `weight`, `matches`, `penalty`, `score_impact`);
#'   * `matches`: a named list of the match data frames returned by
#'     constraints (`NULL` for constraints that return a number).
#' @examples
#' prob <- drive_test_problem()
#' res <- solve_plan(prob, max_steps = 500, seed = 1)
#' explain_score(prob, res)
#' @export
explain_score <- function(problem, solution) {
  check_problem(problem)
  solution <- check_solution(problem, solution)
  rows <- vector("list", length(problem$constraints))
  matches <- vector("list", length(problem$constraints))
  names(matches) <- names(problem$constraints)
  for (k in seq_along(problem$constraints)) {
    con <- problem$constraints[[k]]
    res <- con$call(solution, problem$facts)
    pen <- penalty_value(res, con$name)
    m <- match_table(res, solution, problem)
    matches[k] <- list(m)
    n_match <- if (is.null(m)) NA_integer_ else nrow(m)
    rows[[k]] <- data.frame(
      constraint = con$name, level = con$level, weight = con$weight,
      matches = n_match, penalty = pen, score_impact = -pen * con$weight,
      stringsAsFactors = FALSE
    )
  }
  summary <- do.call(rbind, rows)
  summary <- summary[order(summary$level, summary$score_impact), , drop = FALSE]
  rownames(summary) <- NULL
  structure(
    list(score = new_score(score_raw(problem, solution)), summary = summary,
         matches = matches),
    class = "plan_explain"
  )
}

#' @export
print.plan_explain <- function(x, n = 3, ...) {
  cat("Score:", format(x$score), "\n\n")
  s <- x$summary
  s$score_impact <- round(s$score_impact, 4)
  s$penalty <- round(s$penalty, 4)
  print(s, row.names = FALSE)
  shown <- FALSE
  for (nm in s$constraint[s$penalty > 0]) {
    m <- x$matches[[nm]]
    if (is.data.frame(m) && nrow(m) > 0L) {
      if (!shown) cat("\n")
      shown <- TRUE
      cat("Breaches of '", nm, "' (", nrow(m), " in all",
          if (nrow(m) > n) paste0(", first ", n) else "", "):\n", sep = "")
      print(utils::head(m, n), row.names = FALSE)
    }
  }
  invisible(x)
}

# Turn a constraint result into a table of breaches, or NULL for a bare total.
match_table <- function(res, sol, problem) {
  if (is.data.frame(res)) return(res)
  if (is.null(res) || length(res) <= 1L && is.null(names(res))) return(NULL)
  pen <- as.numeric(res)
  if (!is.null(names(res))) {
    keep <- !is.na(pen) & pen != 0
    return(data.frame(group = names(res)[keep], penalty = pen[keep],
                      stringsAsFactors = FALSE))
  }
  if (length(res) != nrow(sol)) return(NULL)
  idx <- which(!is.na(pen) & pen != 0)
  cols <- unique(c(names(problem$entities)[1], names(problem$variables)))
  out <- sol[idx, cols, drop = FALSE]
  out$penalty <- pen[idx]
  rownames(out) <- NULL
  out
}
