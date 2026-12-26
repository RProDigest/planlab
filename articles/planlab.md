# Planning with planlab

planlab solves planning problems such as rosters, schedules and
field-visit plans. You describe what gets assigned, the rules a plan
must follow and the goals it should do well on, all as ordinary R, and
the solver searches for a good plan and tells you why it lost the points
it lost.

``` r

library(planlab)
```

## The vocabulary

A planning problem has three parts.

- **Planning entities** are the rows that get assigned: here, site
  visits.
- **Planning variables** are the columns the solver fills in for each
  entity, each with a domain of allowed values: here, which `engineer`
  and which `day`.
- **Problem facts** are everything else the rules need and the solver
  never changes: skills, leave, travel times.

Rules come in two kinds. **Hard constraints** must be met for a plan to
be usable. **Soft constraints** are goals to trade off. Each constraint
returns a penalty, and the score is written like `-2hard/-35soft`: minus
the hard penalties, then minus the weighted soft penalties. Scores
compare hard first, so any plan with `0hard` beats any plan without it.

## The example: a week of drive tests and site visits

The package ships a small, made-up roster: 60 visits for 8 field
engineers over five days.

``` r

head(dt_visits)
#>   visit site  region skill hours due_day priority
#> 1   V01 S832 Central    NR     3       2        2
#> 2   V02 S732   South   LTE     3       4        3
#> 3   V03 S393    East   LTE     3       2        2
#> 4   V04 S656   North   PIM     4       2        1
#> 5   V05 S722   South   LTE     2       2        1
#> 6   V06 S958   South   LTE     2       4        1
dt_engineers
#>   engineer home_region   LTE    NR   PIM    DT
#> 1      E01       North  TRUE  TRUE FALSE  TRUE
#> 2      E02       North  TRUE FALSE  TRUE  TRUE
#> 3      E03     Central  TRUE  TRUE FALSE  TRUE
#> 4      E04     Central  TRUE  TRUE  TRUE FALSE
#> 5      E05       South  TRUE FALSE  TRUE  TRUE
#> 6      E06       South FALSE  TRUE  TRUE  TRUE
#> 7      E07        East  TRUE  TRUE FALSE  TRUE
#> 8      E08        East  TRUE FALSE  TRUE FALSE
dt_leave
#>   engineer day
#> 1      E02   1
#> 2      E02   2
#> 3      E05   5
#> 4      E07   3
#> 5      E08   1
```

## Writing constraints

A constraint is a function of the plan `sol` (a data frame with the
entity columns plus the planning variables) and the `facts` list. It
returns how badly the plan breaks the rule. Here is a whole problem
written from scratch with three of the rules:

``` r

skill_ok <- as.matrix(dt_engineers[, c("LTE", "NR", "PIM", "DT")])
rownames(skill_ok) <- dt_engineers$engineer

small <- plan_problem(
  entities = dt_visits,
  variables = list(engineer = dt_engineers$engineer, day = 1:5),
  facts = list(skill_ok = skill_ok),
  constraints = list(
    # one value per visit: TRUE where the engineer lacks the skill
    constraint_hard("skill match", function(sol, facts) {
      !facts$skill_ok[cbind(sol$engineer, sol$skill)]
    }),
    # one value per engineer-day: hours over 8
    constraint_hard("max 8 hours a day", function(sol, facts) {
      load <- rowsum(sol$hours, paste(sol$engineer, sol$day))[, 1]
      (load - 8)[load > 8]
    }),
    # one value per visit: days late, times priority
    constraint_soft("late visit", function(sol, facts) {
      pmax(sol$day - sol$due_day, 0) * sol$priority
    }, weight = 2)
  )
)
small
#> <plan_problem>
#>   Entities:   60
#>   Variable:    engineer (8 values)
#>   Variable:    day (5 values)
#>   Constraints: 2 hard, 1 soft
```

What a constraint returns decides what the score breakdown can show:

- a **vector with one value per entity** lets the breakdown list the
  entities that broke the rule;
- a **named vector** (for example per engineer and day) lists the
  groups;
- a **data frame** of breaches is kept as it is (this is the slowest
  kind, because R is slow at building data frames);
- a **single number** gives only the total.

Constraints must work on any subset of rows, because the greedy start
builds the plan one entity at a time. Vectorised code like the above
does.

[`drive_test_problem()`](https://rprodigest.github.io/planlab/reference/drive_test_problem.md)
builds the full example with three more rules (leave, travel from the
home region, and a fair share of hours).

``` r

prob <- drive_test_problem()
prob
#> <plan_problem>
#>   Entities:   60
#>   Variable:    engineer (8 values)
#>   Variable:    day (5 values)
#>   Constraints: 3 hard, 3 soft
```

## Solving

``` r

res <- solve_plan(prob, max_steps = 4000, seed = 2026)
res
#> <plan_result>
#>   Best score:  0hard/-56.25soft (feasible)
#>   Start score: 0hard/-61.25soft (greedy)
#>   Steps:       4000 (4,000 score evaluations) in 2 s, stopped by max_steps
#>   Search:      late acceptance (400), moves chosen by uniform
#> 
#>           move picked improved accepted improve_rate evaluations
#>         change   1324       25      126        0.019        1324
#>           swap   1333        9       62        0.007        1333
#>  pillar_change   1343        3       22        0.002        1343
```

This is a short run to keep the vignette quick to build; real use needs
tens of thousands of steps or a `time_limit`.

The solver builds a starting plan by first fit (each visit goes where it
scores best given the visits placed before it), then improves it by
local search. The table shows each move: how often it was picked, how
often it found a better plan, and how often the acceptor took it.

`res$solution` is the plan:

``` r

head(res$solution[, c("visit", "region", "skill", "hours", "engineer", "day")])
#>   visit  region skill hours engineer day
#> 1   V01 Central    NR     3      E03   1
#> 2   V02   South   LTE     3      E07   4
#> 3   V03    East   LTE     3      E03   1
#> 4   V04   North   PIM     4      E08   2
#> 5   V05   South   LTE     2      E05   1
#> 6   V06   South   LTE     2      E05   4
```

``` r

plot(res)
```

![](planlab_files/figure-html/unnamed-chunk-7-1.png)

## Why did the plan lose points?

``` r

explain_score(prob, res)
#> Score: 0hard/-56.25soft 
#> 
#>       constraint level weight matches penalty score_impact
#>      skill match  hard    1.0       0     0.0         0.00
#>         on leave  hard    1.0       0     0.0         0.00
#>  max hours a day  hard    1.0       0     0.0         0.00
#>           travel  soft    1.0      25    35.0       -35.00
#>    fair workload  soft    0.5      NA    22.5       -11.25
#>       late visit  soft    2.0       3     5.0       -10.00
#> 
#> Breaches of 'travel' (25 in all, first 3):
#>  visit engineer day penalty
#>    V02      E07   4       2
#>    V03      E03   1       1
#>    V04      E08   2       2
#> Breaches of 'late visit' (3 in all):
#>  visit engineer day penalty
#>    V44      E08   2       2
#>    V53      E06   3       2
#>    V56      E05   2       1
```

Each row is a constraint with its penalty and its effect on the score,
and for the constraints that return per-entity or per-group values you
see which visits or engineer-days are to blame.

## Moves, acceptors and selectors

Three pieces decide how the search runs.

**Moves** propose a neighbouring plan:
[`move_change()`](https://rprodigest.github.io/planlab/reference/moves.md)
gives one visit a new engineer or day,
[`move_swap()`](https://rprodigest.github.io/planlab/reference/moves.md)
swaps two visits’ values,
[`move_pillar_change()`](https://rprodigest.github.io/planlab/reference/moves.md)
moves a group of visits that share a value (part or all of one
engineer’s week) and
[`move_ruin_recreate()`](https://rprodigest.github.io/planlab/reference/moves.md)
pulls a few visits out and puts them back where they fit best.
[`move_custom()`](https://rprodigest.github.io/planlab/reference/moves.md)
takes your own function.

**Acceptors** decide whether to take the proposal.
[`accept_late()`](https://rprodigest.github.io/planlab/reference/acceptors.md)
(the default) is late acceptance hill climbing, which accepts a plan
that is no worse than the plan from a fixed number of steps ago, so it
can walk through worse plans without a temperature to tune.
[`accept_hill()`](https://rprodigest.github.io/planlab/reference/acceptors.md)
and
[`accept_anneal()`](https://rprodigest.github.io/planlab/reference/acceptors.md)
are the alternatives.

**Selectors** decide which move to try next. Each move is an arm of a
multi-armed bandit and is rewarded when it finds a better plan, so the
selector shifts towards the moves that are paying off. This is called
adaptive operator selection.
[`select_thompson()`](https://rprodigest.github.io/planlab/reference/selectors.md),
[`select_ucb()`](https://rprodigest.github.io/planlab/reference/selectors.md),
[`select_eps_greedy()`](https://rprodigest.github.io/planlab/reference/selectors.md)
and
[`select_pursuit()`](https://rprodigest.github.io/planlab/reference/selectors.md)
are bandits;
[`select_uniform()`](https://rprodigest.github.io/planlab/reference/selectors.md),
the default, picks at random. In the package’s own comparison on this
example (see the README), no bandit did better than random choice, so
test one on your own problem before relying on it.

``` r

res_ucb <- solve_plan(
  prob,
  moves = list(move_change("day"), move_change("engineer"), move_swap()),
  acceptor = accept_late(length = 200),
  selector = select_ucb(),
  max_steps = 4000, seed = 2026
)
res_ucb$moves
#>       move picked improved accepted improve_rate evaluations
#> 1   change   1192       10      169  0.008389262        1192
#> 2 change.1   1616       41       95  0.025371287        1616
#> 3     swap   1192       10       70  0.008389262        1192
```

Ruin and recreate costs many score evaluations per step. With
`reward = "per_eval"` (the default) a move’s reward is divided by the
evaluations it used, so an expensive move must improve the plan far more
often to be picked as often as a cheap one. `reward = "delta"` also
weighs each success by how much it improved the plan.

``` r

res_ap <- solve_plan(prob, selector = select_pursuit(p_min = 0.1),
                     reward = "delta", max_steps = 4000, seed = 2026)
res_ap$moves
#>            move picked improved accepted improve_rate evaluations
#> 1        change   2812       31      253  0.011024182        2812
#> 2          swap    548        3       27  0.005474453         548
#> 3 pillar_change    640        3        7  0.004687500         640
```

## A larger example

[`nurse_problem()`](https://rprodigest.github.io/planlab/reference/nurse_problem.md)
is a four-week nurse roster with 264 shift slots and 18 nurses. A swap
restricted to shifts on the same day suits it, because it never breaks
the one-shift-a-day rule:

``` r

nurse <- nurse_problem()
nurse
#> <plan_problem>
#>   Entities:   264
#>   Variable:    nurse (18 values)
#>   Constraints: 4 hard, 4 soft
res_n <- solve_plan(nurse,
                    moves = list(move_change(), move_swap(within = "day")),
                    max_steps = 1500, seed = 1)
res_n$score
#> 0hard/-24soft (feasible)
```

In the package’s benchmark on this problem, Thompson sampling beat
uniform move choice on every seed when the search started from a random
plan, but made no difference from the greedy start.

## Re-planning with pinned visits

Plans change mid-week. Suppose Monday’s visits are done and engineer E03
is off sick from Tuesday. Pin Monday, add the leave and solve again from
the current plan:

``` r

week <- res$solution
week$done <- week$day == 1
leave2 <- rbind(dt_leave, data.frame(engineer = "E03", day = 2:5))

replan <- drive_test_problem(visits = week, leave = leave2)
replan <- plan_problem(replan$entities, replan$variables,
                       replan$constraints, replan$facts, pinned = "done")
score_plan(replan, week)
#> -4hard/-56.25soft (infeasible)

res2 <- solve_plan(replan, init = "given", max_steps = 3000, seed = 1)
res2$score
#> -1hard/-143.25soft (infeasible)
all(res2$solution$engineer[week$done] == week$engineer[week$done])
#> [1] TRUE
```

## Limits of this version

- Every step re-scores the whole plan, so the time per step grows with
  the number of entities and the cost of the constraints. There is no
  incremental scoring yet.
- Each entity takes one value per variable, and every variable must be
  assigned. Chained variables for vehicle routing (visit order) are not
  built in, though a custom move and a constraint over an order column
  can express small routing problems.
