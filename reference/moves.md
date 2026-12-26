# Moves that change a plan

A move takes the current plan and proposes a neighbouring one. The
solver keeps a set of moves and, at each step, a selector (see
[`select_thompson()`](https://rprodigest.github.io/planlab/reference/selectors.md))
picks which one to try.

## Usage

``` r
move_change(variables = NULL)

move_swap(variables = NULL, within = NULL)

move_pillar_change(variables = NULL, sub = TRUE)

move_ruin_recreate(min_size = 2L, max_size = 4L, candidates = 20L)

move_custom(name, fn)

moves_default()
```

## Arguments

- variables:

  Names of the planning variables the move may change. `NULL` means all
  of them.

- within:

  For `move_swap()`, optional name of an entity column; only entities
  with the same value in it are swapped.

- sub:

  For `move_pillar_change()`, move a random non-empty part of the pillar
  instead of all of it.

- min_size, max_size:

  For `move_ruin_recreate()`, how many entities to remove.

- candidates:

  For `move_ruin_recreate()`, how many value combinations to try for
  each removed entity.

- name:

  A name for the move, shown in results.

- fn:

  For `move_custom()`, a function `fn(sol, problem, movable)` returning
  a changed plan, or `NULL` when no move is possible. `movable` holds
  the row numbers that are not pinned.

## Value

An object of class `plan_move`.

## Details

- `move_change()` gives one entity a new value for one variable (move
  visit 12 to Thursday).

- `move_swap()` swaps the values of one variable between two entities
  (two visits trade engineers). With `within`, both entities must share
  the value of that entity column, for example two shifts on the same
  day, which keeps day-level rules intact.

- `move_pillar_change()` takes the entities that share a value (all of
  one engineer's visits, or a random part of them when `sub = TRUE`) and
  gives them all a new value.

- `move_ruin_recreate()` removes a few entities from the plan and puts
  them back one at a time where they score best. Each step costs about
  `max_size * candidates` score evaluations instead of one, but it can
  escape local optima that the small moves cannot.

- `move_custom()` wraps your own function.

- `moves_default()` returns change, swap and pillar change. Ruin and
  recreate is left out by default because, with whole-plan scoring, its
  extra evaluations cost more time than it saves on the shipped example;
  add it with `c(moves_default(), list(move_ruin_recreate()))`.

Pinned entities are never moved.

## Examples

``` r
moves_default()
#> [[1]]
#> <plan_move> change 
#> 
#> [[2]]
#> <plan_move> swap 
#> 
#> [[3]]
#> <plan_move> pillar_change 
#> 
# A custom move: send one visit to a random day
my_move <- move_custom("random day", function(sol, problem, movable) {
  i <- sample(movable, 1)
  sol$day[i] <- sample(problem$variables$day, 1)
  sol
})
```
