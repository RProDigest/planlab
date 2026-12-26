#' Solve a planning problem by local search
#'
#' Builds a starting plan, then repeats: the selector picks a move, the
#' move proposes a neighbouring plan, the plan is scored, and the acceptor
#' decides whether to keep it. The best plan seen is returned.
#'
#' Every step re-scores the whole plan by calling all constraints, so the
#' cost of a step grows with the number of entities and the cost of your
#' constraint functions. Vectorised constraints keep this fast; problems of
#' a few hundred entities solve in seconds to minutes.
#'
#' @param problem A [plan_problem()].
#' @param moves A list of moves, see [moves].
#' @param acceptor An acceptor, see [acceptors].
#' @param selector A move selector, see [selectors]. The default is
#'   uniform, which did best on the shipped example in the package's own
#'   comparison (see the README); try [select_thompson()] or [select_ucb()]
#'   on your problem.
#' @param reward How the selector is rewarded when a move finds a plan
#'   better than the current one (moves that do not get 0):
#'   * `"per_eval"` (the default) gives `1 / e`, where `e` is the number of
#'     score evaluations the move used, so a move that costs 80 evaluations
#'     must improve 80 times as often to be picked as often as a
#'     one-evaluation move;
#'   * `"success"` gives 1 whatever the cost;
#'   * `"delta"` gives the size of the improvement divided by the largest
#'     improvement seen so far in the run (so it lies in (0, 1]), divided
#'     by `e` as for `"per_eval"`. Hard points count `hard_weight` soft
#'     points.
#' @param hard_weight For `reward = "delta"`, how many soft points one hard
#'   point is worth.
#' @param init How to build the starting plan: `"greedy"` (first fit, each
#'   entity at its best place given those before it), `"random"`, or
#'   `"given"` (use the planning-variable columns already in `entities`).
#' @param max_steps Maximum number of local-search steps.
#' @param time_limit Maximum run time in seconds.
#' @param unimproved_steps Stop after this many steps without a new best
#'   plan.
#' @param seed Optional random seed. The global random state is restored
#'   afterwards.
#' @param trace_every Record the scores every this many steps.
#' @param verbose Print progress.
#' @return An object of class `plan_result`, a list with `solution` (the
#'   best plan as a data frame), `score`, `initial_score`, `trace` (a data
#'   frame of step, current and best scores and the move tried), `moves`
#'   (a data frame of how often each move was picked, improved the plan
#'   and was accepted, and the score evaluations it used), `steps`,
#'   `evaluations`, `seconds` and `stop_reason`.
#' @examples
#' prob <- drive_test_problem()
#' res <- solve_plan(prob, max_steps = 2000, seed = 42)
#' res
#' head(res$solution)
#' @export
solve_plan <- function(problem,
                       moves = moves_default(),
                       acceptor = accept_late(),
                       selector = select_uniform(),
                       reward = c("per_eval", "success", "delta"),
                       hard_weight = 1e4,
                       init = c("greedy", "random", "given"),
                       max_steps = 10000L,
                       time_limit = Inf,
                       unimproved_steps = Inf,
                       seed = NULL,
                       trace_every = 10L,
                       verbose = FALSE) {
  check_problem(problem)
  init <- match.arg(init)
  reward <- match.arg(reward)
  if (inherits(moves, "plan_move")) moves <- list(moves)
  if (!is.list(moves) || length(moves) == 0L ||
      !all(vapply(moves, inherits, logical(1), "plan_move"))) {
    stop("`moves` must be a list of moves such as move_change().", call. = FALSE)
  }
  if (!inherits(acceptor, "plan_acceptor")) {
    stop("`acceptor` must be made with accept_late(), accept_hill() or ",
         "accept_anneal().", call. = FALSE)
  }
  if (!inherits(selector, "plan_selector")) {
    stop("`selector` must be made with a select_*() function.", call. = FALSE)
  }
  movable <- which(!problem$pinned)
  if (length(movable) == 0L) stop("Every entity is pinned; nothing to solve.",
                                  call. = FALSE)

  if (!is.null(seed)) {
    if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      old_seed <- get(".Random.seed", envir = globalenv(), inherits = FALSE)
      on.exit(assign(".Random.seed", old_seed, envir = globalenv()), add = TRUE)
    } else {
      on.exit(rm(".Random.seed", envir = globalenv()), add = TRUE)
    }
    set.seed(seed)
  }

  start <- proc.time()[["elapsed"]]
  current <- switch(init,
    greedy = construct_greedy(problem),
    random = construct_random(problem),
    given = construct_given(problem)
  )
  cur_score <- score_raw(problem, current)
  init_score <- cur_score
  best <- current
  best_score <- cur_score
  if (verbose) message("Start (", init, "): ", format(new_score(cur_score)))

  counter <- new.env(parent = emptyenv())
  counter$n <- 0
  ctx <- list(problem = problem, movable = movable, combos = value_combos(problem),
              counter = counter)
  move_names <- make.unique(vapply(moves, `[[`, character(1), "name"))
  k <- length(moves)
  picked <- improved <- accepted <- integer(k)
  evals <- numeric(k)
  max_gain <- 0
  sel_state <- selector_state(k)
  acc_state <- acceptor$init(cur_score, max_steps)

  n_trace <- if (is.finite(max_steps)) floor(max_steps / trace_every) + 1L else 1000L
  tr <- matrix(NA_real_, nrow = n_trace, ncol = 5L)
  tr_move <- character(n_trace)
  tr_i <- 0L
  record <- function(step, arm) {
    tr_i <<- tr_i + 1L
    if (tr_i > nrow(tr)) {
      tr <<- rbind(tr, matrix(NA_real_, nrow = nrow(tr), ncol = 5L))
      tr_move <<- c(tr_move, character(length(tr_move)))
    }
    tr[tr_i, ] <<- c(step, cur_score, best_score)
    tr_move[tr_i] <<- if (is.na(arm)) "start" else move_names[arm]
  }
  record(0L, NA_integer_)

  step <- 0L
  last_best <- 0L
  stop_reason <- "max_steps"
  while (step < max_steps) {
    if (best_score[[1]] >= 0 && best_score[[2]] >= 0) {
      stop_reason <- "perfect score"
      break
    }
    if (step - last_best >= unimproved_steps) {
      stop_reason <- "unimproved_steps"
      break
    }
    if (step %% 50L == 0L && proc.time()[["elapsed"]] - start > time_limit) {
      stop_reason <- "time_limit"
      break
    }
    step <- step + 1L
    arm <- selector$choose(sel_state)
    picked[arm] <- picked[arm] + 1L
    counter$n <- 0
    cand <- moves[[arm]]$fn(current, ctx)
    if (is.null(cand)) {
      evals[arm] <- evals[arm] + counter$n
      selector_update(selector, sel_state, arm, 0)
      next
    }
    cand_score <- score_raw(problem, cand)
    used <- counter$n + 1
    evals[arm] <- evals[arm] + used
    better <- score_better(cand_score, cur_score)
    if (better) improved[arm] <- improved[arm] + 1L
    credit <- 0
    if (better) {
      credit <- switch(reward,
        success = 1,
        per_eval = 1 / used,
        delta = {
          gain <- (cand_score[[1]] - cur_score[[1]]) * hard_weight +
            (cand_score[[2]] - cur_score[[2]])
          max_gain <- max(max_gain, gain)
          if (max_gain > 0) gain / max_gain / used else 1 / used
        }
      )
    }
    selector_update(selector, sel_state, arm, credit)
    if (acceptor$accept(acc_state, cand_score, cur_score, step)) {
      accepted[arm] <- accepted[arm] + 1L
      current <- cand
      cur_score <- cand_score
      if (score_better(cur_score, best_score)) {
        best <- current
        best_score <- cur_score
        last_best <- step
        if (verbose) message("Step ", step, ": ", format(new_score(best_score)),
                             " (", move_names[arm], ")")
      }
    }
    if (step %% trace_every == 0L) record(step, arm)
  }
  if (step %% trace_every != 0L) record(step, NA_integer_)
  tr <- tr[seq_len(tr_i), , drop = FALSE]
  trace <- data.frame(step = as.integer(tr[, 1]),
                      current_hard = tr[, 2], current_soft = tr[, 3],
                      best_hard = tr[, 4], best_soft = tr[, 5],
                      move = tr_move[seq_len(tr_i)], stringsAsFactors = FALSE)
  move_stats <- data.frame(
    move = move_names, picked = picked, improved = improved, accepted = accepted,
    improve_rate = ifelse(picked > 0, improved / picked, NA_real_),
    evaluations = evals,
    stringsAsFactors = FALSE
  )
  structure(
    list(solution = best, score = new_score(best_score),
         initial_score = new_score(init_score), trace = trace, moves = move_stats,
         steps = step, seconds = proc.time()[["elapsed"]] - start,
         stop_reason = stop_reason, init = init, acceptor = acceptor$name,
         selector = selector$name, reward = reward,
         evaluations = sum(evals)),
    class = "plan_result"
  )
}

#' @export
print.plan_result <- function(x, ...) {
  cat("<plan_result>\n")
  cat("  Best score:  ", format(x$score),
      if (x$score[["hard"]] >= 0) " (feasible)" else " (infeasible)", "\n", sep = "")
  cat("  Start score: ", format(x$initial_score), " (", x$init, ")\n", sep = "")
  cat("  Steps:       ", x$steps, " (", format(x$evaluations, big.mark = ","),
      " score evaluations) in ", round(x$seconds, 1), " s, stopped by ",
      x$stop_reason, "\n", sep = "")
  cat("  Search:      ", x$acceptor, ", moves chosen by ", x$selector, "\n\n",
      sep = "")
  m <- x$moves
  m$improve_rate <- round(m$improve_rate, 3)
  print(m, row.names = FALSE)
  invisible(x)
}

#' @export
as.data.frame.plan_result <- function(x, ...) x$solution

#' Plot a solver run
#'
#' Draws the best hard and soft scores over the run, and how often the
#' selector picked each move.
#'
#' @param x A `plan_result`.
#' @param ... Not used.
#' @return `x`, invisibly.
#' @examples
#' res <- solve_plan(drive_test_problem(), max_steps = 1000, seed = 1)
#' plot(res)
#' @export
plot.plan_result <- function(x, ...) {
  op <- graphics::par(mfrow = c(1, 3), mar = c(4, 4, 2.5, 1))
  on.exit(graphics::par(op))
  tr <- x$trace
  graphics::plot(tr$step, tr$best_hard, type = "s", col = "#B2182B", lwd = 2,
                 xlab = "Step", ylab = "Hard score", main = "Best hard score")
  graphics::plot(tr$step, tr$best_soft, type = "s", col = "#2166AC", lwd = 2,
                 xlab = "Step", ylab = "Soft score", main = "Best soft score")
  graphics::lines(tr$step, tr$current_soft, col = "#2166AC40")
  graphics::barplot(x$moves$picked, names.arg = x$moves$move, las = 2,
                    col = "#4D4D4D", main = "Moves picked", cex.names = 0.8)
  invisible(x)
}
