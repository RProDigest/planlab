#' Describe a planning problem
#'
#' A planning problem has three parts, following the vocabulary used by
#' constraint solvers such as Timefold and SolverForge:
#'
#' * **planning entities**: the rows of `entities`, the things that get
#'   assigned (a visit, a shift, a lesson);
#' * **planning variables**: the columns the solver fills in for each
#'   entity, each with a domain of allowed values (an engineer, a day);
#' * **problem facts**: everything else the constraints need, which the
#'   solver never changes (skills, leave, travel times), passed as `facts`.
#'
#' @param entities A data frame, one row per planning entity. If it
#'   already has a column named like a planning variable, those values are
#'   used as the starting plan when [solve_plan()] is called with
#'   `init = "given"`, and for pinned rows.
#' @param variables A named list. Each element is a vector of the values
#'   that planning variable may take.
#' @param constraints A list of constraints made by [constraint_hard()] and
#'   [constraint_soft()].
#' @param facts A list of problem facts passed to every constraint.
#' @param pinned Optional. Either a logical vector with one value per
#'   entity, or the name of a logical column of `entities`. Pinned entities
#'   keep their given values and are never moved.
#' @return An object of class `plan_problem`.
#' @seealso [solve_plan()], [score_plan()], [explain_score()]
#' @examples
#' jobs <- data.frame(job = 1:4, hours = c(3, 5, 2, 6))
#' prob <- plan_problem(
#'   entities = jobs,
#'   variables = list(worker = c("A", "B")),
#'   constraints = list(
#'     constraint_hard("max 8 hours", function(sol) {
#'       sum(pmax(rowsum(sol$hours, sol$worker) - 8, 0))
#'     })
#'   )
#' )
#' prob
#' @export
plan_problem <- function(entities, variables, constraints, facts = list(),
                         pinned = NULL) {
  if (!is.data.frame(entities) || nrow(entities) == 0L) {
    stop("`entities` must be a data frame with at least one row.", call. = FALSE)
  }
  entities <- as.data.frame(entities, stringsAsFactors = FALSE)
  rownames(entities) <- NULL
  if (!is.list(variables) || length(variables) == 0L ||
      is.null(names(variables)) || any(!nzchar(names(variables))) ||
      anyDuplicated(names(variables))) {
    stop("`variables` must be a named list with unique names.", call. = FALSE)
  }
  for (v in names(variables)) {
    vals <- variables[[v]]
    if (is.factor(vals)) vals <- as.character(vals)
    if (!is.atomic(vals) || length(vals) == 0L || anyNA(vals)) {
      stop("Planning variable '", v, "' needs a non-empty vector of values ",
           "with no NA.", call. = FALSE)
    }
    variables[[v]] <- unique(vals)
  }
  if (inherits(constraints, "plan_constraint")) constraints <- list(constraints)
  if (!is.list(constraints) || length(constraints) == 0L ||
      !all(vapply(constraints, inherits, logical(1), "plan_constraint"))) {
    stop("`constraints` must be a list made with constraint_hard() or ",
         "constraint_soft().", call. = FALSE)
  }
  cnames <- vapply(constraints, `[[`, character(1), "name")
  if (anyDuplicated(cnames)) {
    stop("Constraint names must be unique; duplicated: ",
         paste(unique(cnames[duplicated(cnames)]), collapse = ", "), call. = FALSE)
  }
  names(constraints) <- cnames
  if (!is.list(facts)) stop("`facts` must be a list.", call. = FALSE)

  n <- nrow(entities)
  if (is.null(pinned)) {
    pinned <- rep(FALSE, n)
  } else if (is.character(pinned) && length(pinned) == 1L) {
    if (!pinned %in% names(entities)) {
      stop("Pinned column '", pinned, "' is not in `entities`.", call. = FALSE)
    }
    pinned <- entities[[pinned]]
  }
  if (!is.logical(pinned) || length(pinned) != n) {
    stop("`pinned` must be a logical vector with one value per entity.", call. = FALSE)
  }
  pinned[is.na(pinned)] <- FALSE

  for (v in names(variables)) {
    if (any(pinned) && (!v %in% names(entities) || anyNA(entities[[v]][pinned]))) {
      stop("Pinned entities need a value for planning variable '", v, "'.",
           call. = FALSE)
    }
    if (v %in% names(entities)) {
      given <- entities[[v]]
      if (is.factor(given)) entities[[v]] <- given <- as.character(given)
      bad <- !is.na(given) & !given %in% variables[[v]]
      if (any(bad)) {
        stop("Entities have values for '", v, "' outside its domain, e.g. ",
             format(given[bad][1]), ".", call. = FALSE)
      }
    }
  }

  structure(
    list(entities = entities, variables = variables, constraints = constraints,
         facts = facts, pinned = pinned),
    class = "plan_problem"
  )
}

#' @export
print.plan_problem <- function(x, ...) {
  lv <- vapply(x$constraints, `[[`, character(1), "level")
  cat("<plan_problem>\n")
  cat("  Entities:   ", nrow(x$entities),
      if (any(x$pinned)) paste0(" (", sum(x$pinned), " pinned)") else "", "\n", sep = "")
  for (v in names(x$variables)) {
    cat("  Variable:    ", v, " (", length(x$variables[[v]]), " values)\n", sep = "")
  }
  cat("  Constraints: ", sum(lv == "hard"), " hard, ", sum(lv == "soft"), " soft\n",
      sep = "")
  invisible(x)
}

# Internal: fast score as c(hard, soft), both <= 0.
score_raw <- function(problem, sol) {
  hard <- 0
  soft <- 0
  facts <- problem$facts
  for (con in problem$constraints) {
    p <- penalty_value(con$call(sol, facts), con$name) * con$weight
    if (con$level == "hard") hard <- hard - p else soft <- soft - p
  }
  c(hard = hard, soft = soft)
}

# Internal: is score a strictly better than score b?
score_better <- function(a, b, tol = 1e-9) {
  if (a[[1]] > b[[1]] + tol) return(TRUE)
  if (a[[1]] < b[[1]] - tol) return(FALSE)
  a[[2]] > b[[2]] + tol
}

# Internal: is a at least as good as b?
score_not_worse <- function(a, b, tol = 1e-9) !score_better(b, a, tol)

new_score <- function(x) {
  structure(c(hard = unname(x[[1]]), soft = unname(x[[2]])), class = "plan_score")
}

#' Score a plan
#'
#' Runs every constraint on a complete plan and returns its score. The
#' hard score is minus the weighted sum of hard penalties and the soft
#' score is minus the weighted sum of soft penalties, so `0hard/0soft` is a
#' perfect plan. Scores compare hard first, then soft.
#'
#' @param problem A [plan_problem()].
#' @param solution A data frame with the entity columns and one column for
#'   each planning variable, such as `result$solution` from [solve_plan()].
#' @return A `plan_score`: a named numeric vector with elements `hard` and
#'   `soft`.
#' @seealso [explain_score()] for the breakdown by constraint.
#' @examples
#' prob <- drive_test_problem()
#' sol <- prob$entities
#' sol$engineer <- "E01"
#' sol$day <- 1
#' score_plan(prob, sol)
#' @export
score_plan <- function(problem, solution) {
  check_problem(problem)
  solution <- check_solution(problem, solution)
  new_score(score_raw(problem, solution))
}

#' @export
format.plan_score <- function(x, ...) {
  f <- function(v) format(round(v, 4), trim = TRUE, scientific = FALSE)
  paste0(f(x[["hard"]]), "hard/", f(x[["soft"]]), "soft")
}

#' @export
print.plan_score <- function(x, ...) {
  cat(format(x), if (x[["hard"]] >= 0) "(feasible)" else "(infeasible)", "\n")
  invisible(x)
}

check_problem <- function(problem) {
  if (!inherits(problem, "plan_problem")) {
    stop("`problem` must be made with plan_problem().", call. = FALSE)
  }
  invisible(problem)
}

check_solution <- function(problem, solution) {
  if (inherits(solution, "plan_result")) solution <- solution$solution
  if (!is.data.frame(solution) || nrow(solution) != nrow(problem$entities)) {
    stop("`solution` must be a data frame with one row per entity.", call. = FALSE)
  }
  for (v in names(problem$variables)) {
    if (!v %in% names(solution)) {
      stop("`solution` has no column for planning variable '", v, "'.", call. = FALSE)
    }
    if (anyNA(solution[[v]])) {
      stop("`solution` has unassigned (NA) values for '", v, "'.", call. = FALSE)
    }
  }
  solution
}
