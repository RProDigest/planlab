# Package index

## Describe a problem

- [`plan_problem()`](https://rprodigest.github.io/planlab/reference/plan_problem.md)
  : Describe a planning problem
- [`constraint_hard()`](https://rprodigest.github.io/planlab/reference/constraint_hard.md)
  [`constraint_soft()`](https://rprodigest.github.io/planlab/reference/constraint_hard.md)
  : Define a hard or soft constraint

## Solve and explain

- [`solve_plan()`](https://rprodigest.github.io/planlab/reference/solve_plan.md)
  : Solve a planning problem by local search
- [`score_plan()`](https://rprodigest.github.io/planlab/reference/score_plan.md)
  : Score a plan
- [`explain_score()`](https://rprodigest.github.io/planlab/reference/explain_score.md)
  : Explain why a plan lost points
- [`plot(`*`<plan_result>`*`)`](https://rprodigest.github.io/planlab/reference/plot.plan_result.md)
  : Plot a solver run

## Search settings

- [`move_change()`](https://rprodigest.github.io/planlab/reference/moves.md)
  [`move_swap()`](https://rprodigest.github.io/planlab/reference/moves.md)
  [`move_pillar_change()`](https://rprodigest.github.io/planlab/reference/moves.md)
  [`move_ruin_recreate()`](https://rprodigest.github.io/planlab/reference/moves.md)
  [`move_custom()`](https://rprodigest.github.io/planlab/reference/moves.md)
  [`moves_default()`](https://rprodigest.github.io/planlab/reference/moves.md)
  : Moves that change a plan
- [`accept_hill()`](https://rprodigest.github.io/planlab/reference/acceptors.md)
  [`accept_late()`](https://rprodigest.github.io/planlab/reference/acceptors.md)
  [`accept_anneal()`](https://rprodigest.github.io/planlab/reference/acceptors.md)
  : Acceptors: when to take a proposed plan
- [`select_uniform()`](https://rprodigest.github.io/planlab/reference/selectors.md)
  [`select_eps_greedy()`](https://rprodigest.github.io/planlab/reference/selectors.md)
  [`select_ucb()`](https://rprodigest.github.io/planlab/reference/selectors.md)
  [`select_thompson()`](https://rprodigest.github.io/planlab/reference/selectors.md)
  [`select_pursuit()`](https://rprodigest.github.io/planlab/reference/selectors.md)
  : Selectors: which move to try next

## Example problems and data

- [`drive_test_problem()`](https://rprodigest.github.io/planlab/reference/drive_test_problem.md)
  : The drive-test roster as a planning problem
- [`dt_visits`](https://rprodigest.github.io/planlab/reference/drive_test_data.md)
  [`dt_engineers`](https://rprodigest.github.io/planlab/reference/drive_test_data.md)
  [`dt_leave`](https://rprodigest.github.io/planlab/reference/drive_test_data.md)
  [`dt_travel`](https://rprodigest.github.io/planlab/reference/drive_test_data.md)
  : Drive-test and site-visit roster data
- [`nurse_problem()`](https://rprodigest.github.io/planlab/reference/nurse_problem.md)
  : The nurse roster as a planning problem
- [`nr_shifts`](https://rprodigest.github.io/planlab/reference/nurse_data.md)
  [`nr_nurses`](https://rprodigest.github.io/planlab/reference/nurse_data.md)
  [`nr_unavailable`](https://rprodigest.github.io/planlab/reference/nurse_data.md)
  [`nr_requests`](https://rprodigest.github.io/planlab/reference/nurse_data.md)
  : Nurse roster data

## Package

- [`planlab`](https://rprodigest.github.io/planlab/reference/planlab-package.md)
  [`planlab-package`](https://rprodigest.github.io/planlab/reference/planlab-package.md)
  : planlab: Constraint-Based Planning with Adaptive Local Search
