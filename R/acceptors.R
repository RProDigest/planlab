#' Acceptors: when to take a proposed plan
#'
#' At every step the solver proposes a new plan and the acceptor decides
#' whether to move to it.
#'
#' * `accept_hill()`: hill climbing. Accept any plan that is not worse
#'   than the current one (sideways moves are allowed, which helps on
#'   flat scores).
#' * `accept_late()`: late acceptance hill climbing (Burke and Bykov,
#'   2017). Accept a plan that is not worse than the current one, or not
#'   worse than the plan the search held `length` steps ago. A longer
#'   memory explores more before settling. Scores compare hard first,
#'   then soft, so there is no temperature to tune.
#' * `accept_anneal()`: simulated annealing on the combined score
#'   `hard * hard_weight + soft`. Worse plans are accepted with
#'   probability `exp(delta / T)`, where `T` cools geometrically from
#'   `t_start` to `t_end` over the run.
#'
#' @param length Number of past steps late acceptance remembers.
#' @param t_start,t_end Start and end temperatures. `t_start = NULL` sets
#'   it to 5% of the size of the starting soft score (at least 1).
#' @param hard_weight How many soft points one hard point is worth for
#'   annealing.
#' @return An object of class `plan_acceptor`.
#' @references Burke, E. K. and Bykov, Y. (2017). The late acceptance
#'   hill-climbing heuristic. *European Journal of Operational Research*,
#'   258(1), 70-78. \doi{10.1016/j.ejor.2016.07.012}
#' @examples
#' accept_late(length = 500)
#' @name acceptors
NULL

new_acceptor <- function(name, init, accept) {
  structure(list(name = name, init = init, accept = accept), class = "plan_acceptor")
}

#' @export
print.plan_acceptor <- function(x, ...) {
  cat("<plan_acceptor>", x$name, "\n")
  invisible(x)
}

#' @rdname acceptors
#' @export
accept_hill <- function() {
  new_acceptor(
    "hill climbing",
    init = function(score, max_steps) new.env(parent = emptyenv()),
    accept = function(state, cand, current, step) score_not_worse(cand, current)
  )
}

#' @rdname acceptors
#' @export
accept_late <- function(length = 400L) {
  if (!is.numeric(length) || length(length) != 1L || length < 1) {
    stop("`length` must be a positive whole number.", call. = FALSE)
  }
  L <- as.integer(length)
  new_acceptor(
    paste0("late acceptance (", L, ")"),
    init = function(score, max_steps) {
      st <- new.env(parent = emptyenv())
      st$hist <- matrix(rep(score, each = L), nrow = L)
      st
    },
    accept = function(state, cand, current, step) {
      v <- (step - 1L) %% L + 1L
      ok <- score_not_worse(cand, current) ||
        score_not_worse(cand, state$hist[v, ])
      new_current <- if (ok) cand else current
      state$hist[v, ] <- new_current
      ok
    }
  )
}

#' @rdname acceptors
#' @export
accept_anneal <- function(t_start = NULL, t_end = 0.01, hard_weight = 1e4) {
  new_acceptor(
    "simulated annealing",
    init = function(score, max_steps) {
      st <- new.env(parent = emptyenv())
      st$t0 <- if (is.null(t_start)) max(1, abs(score[[2]]) * 0.05) else t_start
      st$t1 <- min(t_end, st$t0)
      st$n <- if (is.finite(max_steps)) max_steps else 1e5
      st
    },
    accept = function(state, cand, current, step) {
      delta <- (cand[[1]] - current[[1]]) * hard_weight + (cand[[2]] - current[[2]])
      if (delta >= 0) return(TRUE)
      frac <- min(1, step / state$n)
      temp <- state$t0 * (state$t1 / state$t0)^frac
      stats::runif(1) < exp(delta / temp)
    }
  )
}
