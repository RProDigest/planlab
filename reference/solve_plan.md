# Solve a planning problem by local search

Builds a starting plan, then repeats: the selector picks a move, the
move proposes a neighbouring plan, the plan is scored, and the acceptor
decides whether to keep it. The best plan seen is returned.

## Usage

``` r
solve_plan(
  problem,
  moves = moves_default(),
  acceptor = accept_late(),
  selector = select_uniform(),
  reward = c("per_eval", "success", "delta"),
  hard_weight = 10000,
  init = c("greedy", "random", "given"),
  max_steps = 10000L,
  time_limit = Inf,
  unimproved_steps = Inf,
  seed = NULL,
  trace_every = 10L,
  verbose = FALSE
)
```

## Arguments

- problem:

  A
  [`plan_problem()`](https://rprodigest.github.io/planlab/reference/plan_problem.md).

- moves:

  A list of moves, see
  [moves](https://rprodigest.github.io/planlab/reference/moves.md).

- acceptor:

  An acceptor, see
  [acceptors](https://rprodigest.github.io/planlab/reference/acceptors.md).

- selector:

  A move selector, see
  [selectors](https://rprodigest.github.io/planlab/reference/selectors.md).
  The default is uniform, which did best on the shipped example in the
  package's own comparison (see the README); try
  [`select_thompson()`](https://rprodigest.github.io/planlab/reference/selectors.md)
  or
  [`select_ucb()`](https://rprodigest.github.io/planlab/reference/selectors.md)
  on your problem.

- reward:

  How the selector is rewarded when a move finds a plan better than the
  current one (moves that do not get 0):

  - `"per_eval"` (the default) gives `1 / e`, where `e` is the number of
    score evaluations the move used, so a move that costs 80 evaluations
    must improve 80 times as often to be picked as often as a
    one-evaluation move;

  - `"success"` gives 1 whatever the cost;

  - `"delta"` gives the size of the improvement divided by the largest
    improvement seen so far in the run (so it lies in (0, 1\]), divided
    by `e` as for `"per_eval"`. Hard points count `hard_weight` soft
    points.

- hard_weight:

  For `reward = "delta"`, how many soft points one hard point is worth.

- init:

  How to build the starting plan: `"greedy"` (first fit, each entity at
  its best place given those before it), `"random"`, or `"given"` (use
  the planning-variable columns already in `entities`).

- max_steps:

  Maximum number of local-search steps.

- time_limit:

  Maximum run time in seconds.

- unimproved_steps:

  Stop after this many steps without a new best plan.

- seed:

  Optional random seed. The global random state is restored afterwards.

- trace_every:

  Record the scores every this many steps.

- verbose:

  Print progress.

## Value

An object of class `plan_result`, a list with `solution` (the best plan
as a data frame), `score`, `initial_score`, `trace` (a data frame of
step, current and best scores and the move tried), `moves` (a data frame
of how often each move was picked, improved the plan and was accepted,
and the score evaluations it used), `steps`, `evaluations`, `seconds`
and `stop_reason`.

## Details

Every step re-scores the whole plan by calling all constraints, so the
cost of a step grows with the number of entities and the cost of your
constraint functions. Vectorised constraints keep this fast; problems of
a few hundred entities solve in seconds to minutes.

## Examples

``` r
prob <- drive_test_problem()
res <- solve_plan(prob, max_steps = 2000, seed = 42)
res
#> <plan_result>
#>   Best score:  0hard/-54soft (feasible)
#>   Start score: 0hard/-58.25soft (greedy)
#>   Steps:       2000 (2,000 score evaluations) in 1.2 s, stopped by max_steps
#>   Search:      late acceptance (400), moves chosen by uniform
#> 
#>           move picked improved accepted improve_rate evaluations
#>         change    657        4       61        0.006         657
#>           swap    660        2       29        0.003         660
#>  pillar_change    683        2        7        0.003         683
head(res$solution)
#>   visit site  region skill hours due_day priority engineer day
#> 1   V01 S832 Central    NR     3       2        2      E03   1
#> 2   V02 S732   South   LTE     3       4        3      E05   4
#> 3   V03 S393    East   LTE     3       2        2      E07   1
#> 4   V04 S656   North   PIM     4       2        1      E08   2
#> 5   V05 S722   South   LTE     2       2        1      E05   1
#> 6   V06 S958   South   LTE     2       4        1      E05   3
```
