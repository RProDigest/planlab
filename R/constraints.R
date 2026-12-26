#' Define a hard or soft constraint
#'
#' A constraint is a plain R function that looks at a plan and returns how
#' badly the plan breaks the rule. Hard constraints must reach zero for the
#' plan to be feasible. Soft constraints express preferences and are traded
#' off against each other by their weights.
#'
#' The function is called as `fn(sol, facts)`, where `sol` is a data frame
#' with one row per planning entity (the entity columns plus one column for
#' each planning variable) and `facts` is the `facts` list given to
#' [plan_problem()]. A function with a single argument is called as
#' `fn(sol)`.
#'
#' It may return, from fastest to most detailed:
#' * a single non-negative number, the total penalty;
#' * a numeric or logical vector with one value per row of `sol`, the
#'   penalty of each entity. [explain_score()] lists the entities with a
#'   non-zero penalty;
#' * a named numeric vector, one penalty per group (for example per
#'   engineer and day). [explain_score()] lists the groups by name;
#' * a data frame of "matches", one row per breach. If it has a column
#'   named `penalty` that column is summed, otherwise each row counts as 1.
#'   Building data frames is slow in R, so prefer vectors in constraints
#'   that run on large plans.
#'
#' The penalty is multiplied by `weight` and subtracted from the hard or
#' soft score.
#'
#' During construction and ruin-and-recreate moves the function may receive
#' only some of the entities (those assigned so far). Write constraints so
#' they work on any subset of rows, which vectorised code usually does.
#'
#' @param name A short, unique name used in score breakdowns.
#' @param fn A function of `(sol, facts)` or `(sol)`.
#' @param weight A positive number multiplying the penalty.
#' @return An object of class `plan_constraint`.
#' @examples
#' # No engineer may work more than 8 hours on one day
#' max_hours <- constraint_hard("max 8 hours a day", function(sol, facts) {
#'   load <- rowsum(sol$hours, paste(sol$engineer, sol$day))
#'   sum(pmax(load - 8, 0))
#' })
#' max_hours
#' @export
constraint_hard <- function(name, fn, weight = 1) {
  new_constraint(name, fn, weight, "hard")
}

#' @rdname constraint_hard
#' @export
constraint_soft <- function(name, fn, weight = 1) {
  new_constraint(name, fn, weight, "soft")
}

new_constraint <- function(name, fn, weight, level) {
  if (!is.character(name) || length(name) != 1L || is.na(name) || !nzchar(name)) {
    stop("`name` must be a single non-empty string.", call. = FALSE)
  }
  if (!is.function(fn)) {
    stop("`fn` must be a function.", call. = FALSE)
  }
  if (!is.numeric(weight) || length(weight) != 1L || !is.finite(weight) || weight <= 0) {
    stop("`weight` must be a single positive number.", call. = FALSE)
  }
  nargs <- length(formals(fn))
  has_dots <- "..." %in% names(formals(fn))
  call_fn <- if (nargs >= 2L || has_dots) fn else function(sol, facts) fn(sol)
  structure(
    list(name = name, fn = fn, call = call_fn, weight = weight, level = level),
    class = "plan_constraint"
  )
}

#' @export
print.plan_constraint <- function(x, ...) {
  cat("<plan_constraint> ", x$level, ": ", x$name,
      " (weight ", format(x$weight), ")\n", sep = "")
  invisible(x)
}

# Turn whatever a constraint returned into one non-negative number.
penalty_value <- function(res, name) {
  if (is.data.frame(res)) {
    if ("penalty" %in% names(res)) {
      res <- res$penalty
    } else {
      return(nrow(res))
    }
  }
  if (is.null(res) || length(res) == 0L) return(0)
  if (!is.numeric(res) && !is.logical(res)) {
    stop("Constraint '", name, "' must return a number, a logical vector ",
         "or a data frame.", call. = FALSE)
  }
  p <- sum(as.numeric(res), na.rm = TRUE)
  if (!is.finite(p)) {
    stop("Constraint '", name, "' returned a non-finite penalty.", call. = FALSE)
  }
  if (p < 0) {
    stop("Constraint '", name, "' returned a negative penalty (", p,
         "). Return how much the rule is broken, as a positive number.",
         call. = FALSE)
  }
  p
}
