# planlab: Constraint-Based Planning with Adaptive Local Search

Describe a planning problem with
[`plan_problem()`](https://rprodigest.github.io/planlab/reference/plan_problem.md):
entities to assign, planning variables with their domains, and hard and
soft constraints written as plain R functions
([`constraint_hard()`](https://rprodigest.github.io/planlab/reference/constraint_hard.md),
[`constraint_soft()`](https://rprodigest.github.io/planlab/reference/constraint_hard.md)).
Solve it with
[`solve_plan()`](https://rprodigest.github.io/planlab/reference/solve_plan.md),
which improves a greedy first plan by local search, optionally with a
bandit that learns which move to try next. See why a plan lost points
with
[`explain_score()`](https://rprodigest.github.io/planlab/reference/explain_score.md).

## Details

Start with
[`vignette("planlab")`](https://rprodigest.github.io/planlab/articles/planlab.md).

## Author

**Maintainer**: Mubanga Nsofu <RProDigest@protonmail.com> \[copyright
holder\]
