#' Moves that change a plan
#'
#' A move takes the current plan and proposes a neighbouring one. The
#' solver keeps a set of moves and, at each step, a selector (see
#' [select_thompson()]) picks which one to try.
#'
#' * `move_change()` gives one entity a new value for one variable
#'   (move visit 12 to Thursday).
#' * `move_swap()` swaps the values of one variable between two entities
#'   (two visits trade engineers). With `within`, both entities must share
#'   the value of that entity column, for example two shifts on the same
#'   day, which keeps day-level rules intact.
#' * `move_pillar_change()` takes the entities that share a value (all of
#'   one engineer's visits, or a random part of them when `sub = TRUE`) and
#'   gives them all a new value.
#' * `move_ruin_recreate()` removes a few entities from the plan and puts
#'   them back one at a time where they score best. Each step costs
#'   about `max_size * candidates` score evaluations instead of one, but it
#'   can escape local optima that the small moves cannot.
#' * `move_custom()` wraps your own function.
#' * `moves_default()` returns change, swap and pillar change. Ruin and
#'   recreate is left out by default because, with whole-plan scoring, its
#'   extra evaluations cost more time than it saves on the shipped example;
#'   add it with `c(moves_default(), list(move_ruin_recreate()))`.
#'
#' Pinned entities are never moved.
#'
#' @param variables Names of the planning variables the move may change.
#'   `NULL` means all of them.
#' @param within For `move_swap()`, optional name of an entity column; only
#'   entities with the same value in it are swapped.
#' @param sub For `move_pillar_change()`, move a random non-empty part of
#'   the pillar instead of all of it.
#' @param min_size,max_size For `move_ruin_recreate()`, how many entities
#'   to remove.
#' @param candidates For `move_ruin_recreate()`, how many value
#'   combinations to try for each removed entity.
#' @param name A name for the move, shown in results.
#' @param fn For `move_custom()`, a function `fn(sol, problem, movable)`
#'   returning a changed plan, or `NULL` when no move is possible.
#'   `movable` holds the row numbers that are not pinned.
#' @return An object of class `plan_move`.
#' @examples
#' moves_default()
#' # A custom move: send one visit to a random day
#' my_move <- move_custom("random day", function(sol, problem, movable) {
#'   i <- sample(movable, 1)
#'   sol$day[i] <- sample(problem$variables$day, 1)
#'   sol
#' })
#' @name moves
NULL

new_move <- function(name, fn) {
  structure(list(name = name, fn = fn), class = "plan_move")
}

#' @export
print.plan_move <- function(x, ...) {
  cat("<plan_move>", x$name, "\n")
  invisible(x)
}

pick_vars <- function(ctx, variables) {
  vars <- if (is.null(variables)) names(ctx$problem$variables) else variables
  bad <- setdiff(vars, names(ctx$problem$variables))
  if (length(bad)) stop("Unknown planning variable: ", bad[1], call. = FALSE)
  vars
}

sample1 <- function(x) x[sample.int(length(x), 1L)]

#' @rdname moves
#' @export
move_change <- function(variables = NULL) {
  new_move("change", function(sol, ctx) {
    vars <- pick_vars(ctx, variables)
    v <- sample1(vars)
    i <- sample1(ctx$movable)
    dom <- ctx$problem$variables[[v]]
    dom <- dom[dom != sol[[v]][i]]
    if (length(dom) == 0L) return(NULL)
    sol[[v]][i] <- sample1(dom)
    sol
  })
}

#' @rdname moves
#' @export
move_swap <- function(variables = NULL, within = NULL) {
  if (!is.null(within) && (!is.character(within) || length(within) != 1L)) {
    stop("`within` must be the name of one entity column.", call. = FALSE)
  }
  name <- if (is.null(within)) "swap" else paste0("swap_within_", within)
  new_move(name, function(sol, ctx) {
    if (length(ctx$movable) < 2L) return(NULL)
    vars <- pick_vars(ctx, variables)
    v <- sample1(vars)
    x <- sol[[v]]
    if (!is.null(within)) {
      if (!within %in% names(sol)) {
        stop("Column '", within, "' given as `within` is not in the plan.",
             call. = FALSE)
      }
      g <- sol[[within]]
      i <- sample1(ctx$movable)
      pool <- ctx$movable[g[ctx$movable] == g[i] & x[ctx$movable] != x[i]]
      if (length(pool) == 0L) return(NULL)
      ij <- c(i, sample1(pool))
    } else {
      ij <- ctx$movable[sample.int(length(ctx$movable), 2L)]
      if (x[ij[1]] == x[ij[2]]) {
        # try a few times to find two entities with different values
        for (t in 1:5) {
          ij <- ctx$movable[sample.int(length(ctx$movable), 2L)]
          if (x[ij[1]] != x[ij[2]]) break
        }
        if (x[ij[1]] == x[ij[2]]) return(NULL)
      }
    }
    sol[[v]][ij] <- x[rev(ij)]
    sol
  })
}

#' @rdname moves
#' @export
move_pillar_change <- function(variables = NULL, sub = TRUE) {
  new_move("pillar_change", function(sol, ctx) {
    vars <- pick_vars(ctx, variables)
    v <- sample1(vars)
    x <- sol[[v]]
    from <- x[sample1(ctx$movable)]
    pillar <- ctx$movable[x[ctx$movable] == from]
    if (sub && length(pillar) > 1L) {
      pillar <- pillar[sample.int(length(pillar), sample.int(length(pillar), 1L))]
    }
    dom <- ctx$problem$variables[[v]]
    dom <- dom[dom != from]
    if (length(dom) == 0L) return(NULL)
    sol[[v]][pillar] <- sample1(dom)
    sol
  })
}

#' @rdname moves
#' @export
move_ruin_recreate <- function(min_size = 2L, max_size = 4L, candidates = 20L) {
  stopifnot(min_size >= 1, max_size >= min_size, candidates >= 1)
  new_move("ruin_recreate", function(sol, ctx) {
    m <- length(ctx$movable)
    k <- min(m, sample(seq(min_size, max_size), 1L))
    ruined <- ctx$movable[sample.int(m, k)]
    keep <- setdiff(seq_len(nrow(sol)), ruined)
    for (i in ruined) {
      sol <- best_insert(ctx$problem, sol, keep, i, ctx$combos, candidates,
                         ctx$counter)
      keep <- c(keep, i)
    }
    sol
  })
}

#' @rdname moves
#' @export
move_custom <- function(name, fn) {
  if (!is.function(fn)) stop("`fn` must be a function.", call. = FALSE)
  new_move(name, function(sol, ctx) fn(sol, ctx$problem, ctx$movable))
}

#' @rdname moves
#' @export
moves_default <- function() {
  list(move_change(), move_swap(), move_pillar_change())
}
