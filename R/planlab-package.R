#' planlab: Constraint-Based Planning with Adaptive Local Search
#'
#' Describe a planning problem with [plan_problem()]: entities to assign,
#' planning variables with their domains, and hard and soft constraints
#' written as plain R functions ([constraint_hard()], [constraint_soft()]).
#' Solve it with [solve_plan()], which improves a greedy first plan by local
#' search, optionally with a bandit that learns which move to try next. See why a plan lost
#' points with [explain_score()].
#'
#' Start with `vignette("planlab")`.
#'
#' @keywords internal
"_PACKAGE"
