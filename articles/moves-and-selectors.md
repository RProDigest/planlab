# Moves, acceptors and bandit move selection

Local search has three moving parts: the **moves** that propose a
neighbouring plan, the **acceptor** that decides whether to take it, and
the **selector** that decides which move to try next. This article shows
each, how to add your own move, and how to compare set-ups fairly.

``` r

library(planlab)
library(ggplot2)
```

## 1. Moves

| Move | What it does | Cost per step |
|----|----|----|
| [`move_change()`](https://rprodigest.github.io/planlab/reference/moves.md) | gives one entity a new value | 1 evaluation |
| [`move_swap()`](https://rprodigest.github.io/planlab/reference/moves.md) | swaps one variable between two entities | 1 evaluation |
| `move_swap(within = "day")` | swaps only between entities with the same `day` | 1 evaluation |
| [`move_pillar_change()`](https://rprodigest.github.io/planlab/reference/moves.md) | moves a group sharing a value (part of one nurse’s shifts) | 1 evaluation |
| [`move_ruin_recreate()`](https://rprodigest.github.io/planlab/reference/moves.md) | removes a few entities and reinserts each where it fits best | about `max_size * candidates` |
| [`move_custom()`](https://rprodigest.github.io/planlab/reference/moves.md) | your own function | yours |

[`moves_default()`](https://rprodigest.github.io/planlab/reference/moves.md)
is the first, second and fourth. Ruin and recreate is left out by
default: with whole-plan scoring it costs about 60 evaluations a step
and, on the drive-test example, lost under a time budget (see the
README).

### A custom move

A custom move receives the plan, the problem and the row numbers that
are not pinned, and returns a changed plan (or `NULL` when it cannot
move). This one takes a nurse’s whole day off, by giving all their
shifts that day to other nurses:

``` r

give_day_away <- move_custom("give day away", function(sol, problem, movable) {
  i <- sample(movable, 1)
  rows <- movable[sol$nurse[movable] == sol$nurse[i] & sol$day[movable] == sol$day[i]]
  others <- setdiff(problem$variables$nurse, sol$nurse[i])
  sol$nurse[rows] <- sample(others, length(rows), replace = TRUE)
  sol
})

nurse <- nurse_problem()
res <- solve_plan(nurse,
                  moves = c(moves_default(), list(move_swap(within = "day"),
                                                  give_day_away)),
                  max_steps = 3000, seed = 3)
res
#> <plan_result>
#>   Best score:  0hard/-33soft (feasible)
#>   Start score: 0hard/-42soft (greedy)
#>   Steps:       3000 (3,000 score evaluations) in 6.8 s, stopped by max_steps
#>   Search:      late acceptance (400), moves chosen by uniform
#> 
#>             move picked improved accepted improve_rate evaluations
#>           change    606        9       52        0.015         606
#>             swap    586        9       60        0.015         586
#>    pillar_change    600        1        4        0.002         600
#>  swap_within_day    597        0      311        0.000         597
#>    give day away    611        6       48        0.010         611
```

## 2. Acceptors

[`accept_late()`](https://rprodigest.github.io/planlab/reference/acceptors.md)
(the default) is late acceptance hill climbing: it accepts a plan no
worse than the current one, or no worse than the plan it held `length`
steps ago.
[`accept_hill()`](https://rprodigest.github.io/planlab/reference/acceptors.md)
only accepts plans that are no worse.
[`accept_anneal()`](https://rprodigest.github.io/planlab/reference/acceptors.md)
accepts worse plans with a probability that shrinks as the run cools.

``` r

dt <- drive_test_problem()
acc <- list(hill = accept_hill(), late = accept_late(400),
            anneal = accept_anneal())
acc_runs <- do.call(rbind, lapply(names(acc), function(a) {
  do.call(rbind, lapply(1:3, function(s) {
    r <- solve_plan(dt, acceptor = acc[[a]], max_steps = 3000, seed = s)
    data.frame(acceptor = a, seed = s, soft = r$score[["soft"]])
  }))
}))
aggregate(soft ~ acceptor, acc_runs, mean)
#>   acceptor      soft
#> 1   anneal -61.33333
#> 2     hill -51.50000
#> 3     late -58.33333
```

Three seeds and 3,000 steps is a small test; run longer and with more
seeds before choosing.

## 3. Selectors: letting a bandit pick the move

Each move is an arm of a multi-armed bandit. When a move finds a plan
better than the current one the selector is rewarded, and it shifts its
choices towards the moves that pay off.

| Selector | Rule |
|----|----|
| [`select_uniform()`](https://rprodigest.github.io/planlab/reference/selectors.md) | random, equal chances (default) |
| [`select_eps_greedy()`](https://rprodigest.github.io/planlab/reference/selectors.md) | best success rate, random with probability `epsilon` |
| [`select_ucb()`](https://rprodigest.github.io/planlab/reference/selectors.md) | UCB1: success rate plus an exploration bonus |
| [`select_thompson()`](https://rprodigest.github.io/planlab/reference/selectors.md) | Thompson sampling from a Beta posterior |
| [`select_pursuit()`](https://rprodigest.github.io/planlab/reference/selectors.md) | adaptive pursuit, with a floor `p_min` per move |

`reward` in
[`solve_plan()`](https://rprodigest.github.io/planlab/reference/solve_plan.md)
sets what counts as a success: `"per_eval"` (the default, success
divided by the evaluations the move used), `"success"` or `"delta"` (the
size of the improvement).

### A paired comparison

Search is random, so compare set-ups on the same seeds. This runs
uniform choice and Thompson sampling from a random nurse roster, where
there is a lot of repair to do:

``` r

moves <- list(move_change(), move_swap(), move_swap(within = "day"),
              move_pillar_change())
sel <- list(uniform = select_uniform(), Thompson = select_thompson())
runs <- list()
for (s in 1:5) for (nm in names(sel)) {
  r <- solve_plan(nurse, moves = moves, selector = sel[[nm]], reward = "success",
                  init = "random", max_steps = 3000, seed = s)
  runs[[length(runs) + 1]] <- list(selector = nm, seed = s, result = r)
}
scores <- do.call(rbind, lapply(runs, function(x) data.frame(
  selector = x$selector, seed = x$seed,
  hard = x$result$score[["hard"]], soft = x$result$score[["soft"]])))
wide <- reshape(scores, idvar = "seed", timevar = "selector", direction = "wide")
wide
#>   seed hard.uniform soft.uniform hard.Thompson soft.Thompson
#> 1    1          -92         -332           -88          -485
#> 3    2          -96         -341           -89          -318
#> 5    3          -85         -420           -90          -295
#> 7    4          -87         -389           -91          -317
#> 9    5          -97         -606           -90          -191
better <- with(wide, hard.Thompson > hard.uniform |
                 (hard.Thompson == hard.uniform & soft.Thompson > soft.uniform))
```

Thompson sampling did better on 3 of 5 seeds in this short run. The
larger benchmark in the README (10 seeds, 30 seconds each) found
Thompson better on all 10 seeds from a random start, and no difference
from the greedy start.

What the bandit learned shows in how often it picked each move:

``` r

share <- do.call(rbind, lapply(runs, function(x) data.frame(
  selector = x$selector, move = x$result$moves$move,
  share = x$result$moves$picked / x$result$steps)))
aggregate(share ~ selector + move, share, function(v) round(mean(v), 2))
#>   selector            move share
#> 1 Thompson          change  0.69
#> 2  uniform          change  0.26
#> 3 Thompson   pillar_change  0.07
#> 4  uniform   pillar_change  0.25
#> 5 Thompson            swap  0.17
#> 6  uniform            swap  0.25
#> 7 Thompson swap_within_day  0.06
#> 8  uniform swap_within_day  0.25
```

And the best hard score over the run, for one seed:

``` r

tr <- do.call(rbind, lapply(runs[1:2], function(x) {
  data.frame(selector = x$selector, step = x$result$trace$step,
             best_hard = x$result$trace$best_hard)
}))
ggplot(tr, aes(step, best_hard, colour = selector)) +
  geom_step(linewidth = 0.8) +
  scale_colour_manual(values = c(uniform = "#8A94A6", Thompson = "#0F2347")) +
  labs(x = "Step", y = "Best hard score", colour = NULL,
       title = "Nurse roster from a random start, seed 1") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "top")
```

![](moves-and-selectors_files/figure-html/trace-1.png)

## 4. When to use a bandit

- From the greedy start, which is usually already feasible, the
  benchmarks found no gain, so the default stays
  [`select_uniform()`](https://rprodigest.github.io/planlab/reference/selectors.md).
- From a random or poor start, where one move does most of the repair,
  [`select_thompson()`](https://rprodigest.github.io/planlab/reference/selectors.md)
  helped.
- A bandit can only learn from moves that sometimes succeed. If
  improving moves are very rare, it has little to go on.
