
# planlab <img src="man/figures/logo.png" align="right" height="139" alt="planlab hex sticker" />

Constraint-based planning in R: rosters, schedules and field-visit plans
solved by local search, with an optional bandit that learns which move
to try next and a score breakdown that says why a plan lost points.

You describe

- the **planning entities** (the rows that get assigned, such as
  visits),
- the **planning variables** with their allowed values (engineer, day),
- **hard constraints** that must hold and **soft constraints** to trade
  off, each written as a plain R function that returns a penalty,

and `solve_plan()` searches for a good plan. Scores read like
`-2hard/-35soft` and compare hard first. The vocabulary follows
constraint solvers such as Timefold and SolverForge.

## Installation

``` r
# install.packages("remotes")
remotes::install_github("RProDigest/planlab", build_vignettes = TRUE)
```

## Example: a week of drive tests and site visits

The package ships a made-up roster of 60 site visits (LTE and NR
optimisation checks, PIM hunts and drive tests) for 8 field engineers
over five days. Each visit needs an engineer with the right skill and a
day.

``` r
library(planlab)

prob <- drive_test_problem()
prob
#> <plan_problem>
#>   Entities:   60
#>   Variable:    engineer (8 values)
#>   Variable:    day (5 values)
#>   Constraints: 3 hard, 3 soft
```

The constraints are ordinary R. This one returns the hours each
engineer-day runs over 8:

``` r
constraint_hard("max hours a day", function(sol, facts) {
  load <- rowsum(sol$hours, paste(sol$engineer, sol$day))[, 1]
  (load - facts$max_hours)[load > facts$max_hours]
})
```

Solve it:

``` r
res <- solve_plan(prob, max_steps = 30000, seed = 2026)
res
#> <plan_result>
#>   Best score:  0hard/-35.25soft (feasible)
#>   Start score: 0hard/-61.25soft (greedy)
#>   Steps:       30000 (30,000 score evaluations) in 16.8 s, stopped by max_steps
#>   Search:      late acceptance (400), moves chosen by uniform
#> 
#>           move picked improved accepted improve_rate evaluations
#>         change   9992      141      962        0.014        9992
#>           swap   9997       61      460        0.006        9997
#>  pillar_change  10011       21      113        0.002       10011
```

See where the remaining points went:

``` r
explain_score(prob, res)
#> Score: 0hard/-35.25soft 
#> 
#>       constraint level weight matches penalty score_impact
#>      skill match  hard    1.0       0     0.0         0.00
#>         on leave  hard    1.0       0     0.0         0.00
#>  max hours a day  hard    1.0       0     0.0         0.00
#>           travel  soft    1.0      18    26.0       -26.00
#>    fair workload  soft    0.5      NA    14.5        -7.25
#>       late visit  soft    2.0       1     1.0        -2.00
#> 
#> Breaches of 'travel' (18 in all, first 3):
#>  visit engineer day penalty
#>    V04      E08   2       2
#>    V11      E04   2       1
#>    V21      E08   4       2
#> Breaches of 'late visit' (1 in all):
#>  visit engineer day penalty
#>    V53      E01   2       1
```

``` r
plot(res)
```

![](man/figures/README-plot-1.png)<!-- -->

## How the search works

1.  **Construction**: first fit places each visit where it scores best
    given those placed before it.
2.  **Local search**: at each step a **selector** picks a **move**
    (`move_change()`, `move_swap()`, `move_pillar_change()`,
    `move_ruin_recreate()` or your own `move_custom()`), the move
    proposes a neighbouring plan, and an **acceptor** decides whether to
    take it: late acceptance hill climbing by default, or hill climbing
    or simulated annealing.
3.  **Adaptive operator selection**: the selector can be a multi-armed
    bandit (Thompson sampling, UCB1, epsilon-greedy or adaptive pursuit)
    instead of the default uniform choice, rewarded per success, per
    score evaluation or by the size of the improvement. Moves that keep
    finding better plans get picked more, and a forgetting factor lets
    it follow the shift from big moves early to small moves late. These
    are the same bandit rules as in the banditlab package.

Pin entities that must not move (visits already done) with
`plan_problem(pinned = ...)` and re-plan from the current plan with
`solve_plan(init = "given")`. See `vignette("planlab")`.

## Does the bandit help?

The scripts in `bench/` run each set-up on the drive-test roster for the
same wall-clock time with several seeds. The numbers below are from one
run of each and will vary with the machine.

**First round: moves and selectors.**

Mean, best and worst soft score after 30 seconds, 4 seeds each (all
plans reached 0hard). R 4.3.3, four runs at a time on a 4-core Linux
machine. Higher (closer to 0) is better.

| Set-up                                    | Mean soft |  Best | Worst | Mean steps |
|-------------------------------------------|----------:|------:|------:|-----------:|
| uniform, 3 small moves                    |     -29.4 | -25.0 | -37.0 |     72,613 |
| UCB1, 3 small moves                       |     -33.3 | -29.8 | -39.3 |     55,963 |
| epsilon-greedy, 3 small moves             |     -34.4 | -33.0 | -36.3 |     67,438 |
| Thompson, 3 small moves                   |     -34.6 | -26.5 | -42.3 |     54,975 |
| UCB1, 4 moves                             |     -47.8 | -44.0 | -50.0 |      2,100 |
| uniform, 4 moves                          |     -47.8 | -46.5 | -49.8 |      5,238 |
| Thompson (per-evaluation reward), 4 moves |     -50.3 | -45.8 | -55.8 |      4,488 |
| Thompson, 4 moves                         |     -51.6 | -47.0 | -57.3 |      1,363 |

“3 small moves” is change, swap and pillar change; “4 moves” adds ruin
and recreate. On this small example two things stand out. Ruin and
recreate costs about 60 score evaluations a step and loses badly under a
time budget, so it is not in `moves_default()`. And none of the bandits
beat uniform selection over the three cheap moves, so `solve_plan()`
uses `select_uniform()` by default. Four seeds is a small sample, which
the second round below addresses.

**Second round: better rewards.** Bandit successes on this example are
rare (about 1 step in 100 finds a better plan), so planlab 0.1.0 adds a
size-of-improvement reward (`reward = "delta"`) and adaptive pursuit
(`select_pursuit()`), which keeps a floor of 10% on every move. Same
30-second budget, three cheap moves, 6 seeds (`bench/rewards.R`):

| Set-up                           | Mean soft |  Best | Worst | vs uniform, same seed  |
|----------------------------------|----------:|------:|------:|------------------------|
| adaptive pursuit, success reward |     -31.3 | -27.0 | -36.3 | +1.6, better on 5 of 6 |
| adaptive pursuit, delta reward   |     -32.0 | -26.3 | -39.3 | +1.0, better on 3 of 6 |
| UCB1, delta reward               |     -32.3 | -28.0 | -35.3 | +0.6, better on 2 of 6 |
| Thompson, success reward         |     -32.5 | -30.8 | -36.8 | +0.4, better on 3 of 6 |
| uniform                          |     -33.0 | -28.0 | -38.3 |                        |
| Thompson, delta reward, no decay |     -33.5 | -29.0 | -38.3 | -0.5, better on 3 of 6 |
| epsilon-greedy, delta reward     |     -35.3 | -30.8 | -42.3 | -2.3, better on 2 of 6 |

Adaptive pursuit looked best, so it was checked again on 12 fresh seeds
(`bench/pursuit_check.R`): uniform averaged -33.3 and pursuit -34.1,
each better on 6 of 12 seeds (paired Wilcoxon p = 0.88). The gaps above
are within the spread between seeds, and the first round’s gap was
smaller than it looked with only 4 seeds. On this example no bandit
beats random choice, so `select_uniform()` stays the default. The likely
reason is that the three cheap moves are about equally useful here; a
problem where one move is clearly better or worse at different stages is
where a bandit should help.

## Status

Version 0.1.0, a first working version.

- Every step re-scores the whole plan; there is no incremental scoring
  yet, so large problems are slow.
- One value per planning variable; no built-in chained variables for
  vehicle routing.

## Licence

GPL-3
