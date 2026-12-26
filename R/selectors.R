#' Selectors: which move to try next
#'
#' Each move is an arm of a multi-armed bandit. After a move is tried the
#' selector is told whether it produced a better plan than the current one
#' (reward 1) or not (reward 0), and it shifts its choices towards the moves
#' that have been paying off. This is adaptive operator selection: which
#' move works best changes during a run (big moves help early, small ones
#' late), so the selector keeps learning.
#'
#' * `select_uniform()`: pick moves at random with equal probability, the
#'   usual baseline and the default in [solve_plan()].
#' * `select_eps_greedy()`: pick the move with the best success rate,
#'   except a random one with probability `epsilon`.
#' * `select_ucb()`: UCB1, success rate plus an exploration bonus that
#'   shrinks the more a move is tried.
#' * `select_thompson()`: Thompson sampling with a Beta prior on each
#'   move's success rate.
#' * `select_pursuit()`: adaptive pursuit (Thierens, 2005). Keeps a running
#'   estimate of each move's reward and moves the choice probabilities
#'   towards the best move, but never lets any move fall below `p_min`, so
#'   rare but useful moves keep being tried.
#'
#' What counts as the reward is set by `reward` in [solve_plan()].
#'
#' `decay` below 1 makes a selector forget old results (each past count is
#' multiplied by `decay` at every step), so it can follow the change in
#' which move works. With `decay = 0.995`, results older than a few hundred
#' steps carry little weight.
#'
#' These are the same bandit rules as in the author's banditlab package;
#' planlab carries its own small versions so it has no extra dependency.
#'
#' @param epsilon Probability of a random move.
#' @param c Exploration constant for UCB1.
#' @param alpha,beta Beta prior for Thompson sampling.
#' @param decay Forgetting factor in (0, 1].
#' @param p_min Smallest probability any move keeps, for adaptive pursuit.
#'   Must be below `1 / number of moves`.
#' @param learn Learning rate of the reward estimates, for adaptive pursuit.
#' @param rate Learning rate of the probabilities, for adaptive pursuit.
#' @return An object of class `plan_selector`.
#' @references Auer, P., Cesa-Bianchi, N. and Fischer, P. (2002).
#'   Finite-time analysis of the multiarmed bandit problem. *Machine
#'   Learning*, 47, 235-256. \doi{10.1023/A:1013689704352}
#'
#'   Thierens, D. (2005). An adaptive pursuit strategy for allocating
#'   operator probabilities. In *Proceedings of GECCO 2005*, 1539-1546.
#'   \doi{10.1145/1068009.1068251}
#'
#'   Fialho, A. (2010). *Adaptive operator selection for optimization*.
#'   PhD thesis, Universite Paris Sud.
#' @examples
#' select_thompson(decay = 0.995)
#' @name selectors
NULL

new_selector <- function(name, choose, decay, update = NULL) {
  if (!is.numeric(decay) || length(decay) != 1L || decay <= 0 || decay > 1) {
    stop("`decay` must be in (0, 1].", call. = FALSE)
  }
  structure(list(name = name, choose = choose, decay = decay, update = update),
            class = "plan_selector")
}

#' @export
print.plan_selector <- function(x, ...) {
  cat("<plan_selector>", x$name,
      if (x$decay < 1) paste0("(decay ", x$decay, ")") else "", "\n")
  invisible(x)
}

# Shared bandit state: decayed pulls and successes per arm.
selector_state <- function(k) {
  st <- new.env(parent = emptyenv())
  st$n <- numeric(k)
  st$s <- numeric(k)
  st$t <- 0
  st
}

selector_update <- function(sel, st, arm, reward) {
  if (sel$decay < 1) {
    st$n <- st$n * sel$decay
    st$s <- st$s * sel$decay
  }
  st$n[arm] <- st$n[arm] + 1
  st$s[arm] <- st$s[arm] + reward
  st$t <- st$t + 1
  if (!is.null(sel$update)) sel$update(st, arm, reward)
  invisible(st)
}

#' @rdname selectors
#' @export
select_uniform <- function() {
  new_selector("uniform", function(st) sample.int(length(st$n), 1L), 1)
}

#' @rdname selectors
#' @export
select_eps_greedy <- function(epsilon = 0.1, decay = 1) {
  new_selector(paste0("epsilon-greedy (", epsilon, ")"), function(st) {
    k <- length(st$n)
    untried <- which(st$n == 0)
    if (length(untried)) return(sample1(untried))
    if (stats::runif(1) < epsilon) return(sample.int(k, 1L))
    rate <- st$s / st$n
    sample1(which(rate == max(rate)))
  }, decay)
}

#' @rdname selectors
#' @export
select_ucb <- function(c = sqrt(2), decay = 1) {
  new_selector("UCB1", function(st) {
    untried <- which(st$n < 1e-12)
    if (length(untried)) return(sample1(untried))
    total <- sum(st$n)
    ucb <- st$s / st$n + c * sqrt(log(max(total, 1)) / st$n)
    sample1(which(ucb == max(ucb)))
  }, decay)
}

#' @rdname selectors
#' @export
select_thompson <- function(alpha = 1, beta = 1, decay = 0.995) {
  new_selector("Thompson sampling", function(st) {
    draw <- stats::rbeta(length(st$n), alpha + st$s, beta + st$n - st$s)
    which.max(draw)
  }, decay)
}

#' @rdname selectors
#' @export
select_pursuit <- function(p_min = 0.1, learn = 0.1, rate = 0.1) {
  init <- function(st) {
    k <- length(st$n)
    if (p_min * k >= 1) {
      stop("`p_min` must be below 1 / number of moves (", round(1 / k, 3), ").",
           call. = FALSE)
    }
    st$q <- rep(0, k)
    st$p <- rep(1 / k, k)
  }
  new_selector(
    paste0("adaptive pursuit (p_min ", p_min, ")"),
    choose = function(st) {
      if (is.null(st$p)) init(st)
      sample.int(length(st$p), 1L, prob = st$p)
    },
    decay = 1,
    update = function(st, arm, reward) {
      if (is.null(st$p)) init(st)
      k <- length(st$p)
      st$q[arm] <- st$q[arm] + learn * (reward - st$q[arm])
      best <- which.max(st$q)
      p_max <- 1 - (k - 1) * p_min
      target <- rep(p_min, k)
      target[best] <- p_max
      st$p <- st$p + rate * (target - st$p)
    }
  )
}
