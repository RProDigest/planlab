# Writing your own problem: an exam timetable

This article builds a planning problem from nothing: a small exam
timetable. It shows the four things a constraint can return, how each
one shows up in the score breakdown, and how weights change the plan.

``` r

library(planlab)
```

## 1. The data

Fourteen exams must each get a time slot (six slots over three days, a
morning and an afternoon each) and a room. Some pairs of exams share
students, so they must not sit at the same time. The data are made up.

``` r

set.seed(11)
exams <- data.frame(
  exam = sprintf("X%02d", 1:14),
  students = sample(c(25, 40, 60, 90, 120), 14, replace = TRUE)
)
rooms <- c(Hall = 150, Lab = 100, Seminar = 40)

# Pairs of exams that share students
pairs <- t(combn(exams$exam, 2))
clash <- data.frame(a = pairs[, 1], b = pairs[, 2])
clash <- clash[sample(nrow(clash), 22), ]
rownames(clash) <- NULL

head(exams)
#>   exam students
#> 1  X01       40
#> 2  X02       40
#> 3  X03       25
#> 4  X04       25
#> 5  X05      120
#> 6  X06       90
head(clash)
#>     a   b
#> 1 X05 X08
#> 2 X04 X08
#> 3 X05 X06
#> 4 X04 X07
#> 5 X01 X07
#> 6 X07 X11
```

The **planning entities** are the exams. The **planning variables** are
`slot` (1 to 6) and `room`. Everything else, the room sizes and the
clash list, are **problem facts**.

## 2. Four kinds of constraint result

A constraint is a function of the plan `sol` and the `facts`. What it
returns decides how much the breakdown can tell you.

**A logical or numeric vector, one value per entity.** Fast, and the
breakdown lists the exams that broke the rule. Room too small:

``` r

too_small <- constraint_hard("room big enough", function(sol, facts) {
  sol$students > facts$rooms[sol$room]
})
```

**A named vector, one value per group.** The breakdown lists the groups.
Two exams in the same room at the same time:

``` r

double_booked <- constraint_hard("one exam per room and slot", function(sol, facts) {
  n <- table(paste(sol$room, "slot", sol$slot))
  (n - 1)[n > 1]
})
```

**A data frame of matches.** The most flexible, and the slowest, because
R builds data frames slowly. Use it when a breach involves several
entities, like a pair of clashing exams:

``` r

pair_slots <- function(sol, facts) {
  s <- stats::setNames(sol$slot, sol$exam)
  cl <- facts$clash[facts$clash$a %in% sol$exam & facts$clash$b %in% sol$exam, ]
  cl$slot_a <- s[cl$a]
  cl$slot_b <- s[cl$b]
  cl
}
same_time <- constraint_hard("no shared students at once", function(sol, facts) {
  cl <- pair_slots(sol, facts)
  cl[cl$slot_a == cl$slot_b, c("a", "b", "slot_a"), drop = FALSE]
})
back_to_back <- constraint_soft("no back-to-back on a day", function(sol, facts) {
  cl <- pair_slots(sol, facts)
  same_day <- (cl$slot_a + 1) %/% 2 == (cl$slot_b + 1) %/% 2
  cl[same_day & cl$slot_a != cl$slot_b, c("a", "b", "slot_a", "slot_b"), drop = FALSE]
})
```

**A single number.** Only the total is reported. Big exams should come
early, so the cost is students times slot, scaled down:

``` r

big_early <- constraint_soft("big exams early", function(sol, facts) {
  sum(sol$students[sol$students >= 90] * (sol$slot[sol$students >= 90] - 1)) / 100
})
```

Each constraint must work on any subset of the rows, because the greedy
start places exams one at a time. All of these do: they only look at the
rows they are given.

## 3. The problem and a first plan

``` r

timetable <- plan_problem(
  entities = exams,
  variables = list(slot = 1:6, room = names(rooms)),
  constraints = list(too_small, double_booked, same_time, back_to_back, big_early),
  facts = list(rooms = rooms, clash = clash)
)
timetable
#> <plan_problem>
#>   Entities:   14
#>   Variable:    slot (6 values)
#>   Variable:    room (3 values)
#>   Constraints: 3 hard, 2 soft

res <- solve_plan(timetable, max_steps = 4000, seed = 1)
res
#> <plan_result>
#>   Best score:  0hard/-16.3soft (feasible)
#>   Start score: -1hard/-20.3soft (greedy)
#>   Steps:       4000 (3,999 score evaluations) in 2 s, stopped by max_steps
#>   Search:      late acceptance (400), moves chosen by uniform
#> 
#>           move picked improved accepted improve_rate evaluations
#>         change   1331       16      151        0.012        1331
#>           swap   1310       22      100        0.017        1309
#>  pillar_change   1359        6       55        0.004        1359
```

## 4. Reading the breakdown

``` r

explain_score(timetable, res)
#> Score: 0hard/-16.3soft 
#> 
#>                  constraint level weight matches penalty score_impact
#>             room big enough  hard      1       0     0.0          0.0
#>  one exam per room and slot  hard      1       0     0.0          0.0
#>  no shared students at once  hard      1       0     0.0          0.0
#>             big exams early  soft      1      NA    15.3        -15.3
#>    no back-to-back on a day  soft      1       1     1.0         -1.0
#> 
#> Breaches of 'no back-to-back on a day' (1 in all):
#>    a   b slot_a slot_b
#>  X01 X09      4      3
```

The `matches` column counts the rows a constraint returned (or the
`TRUE` values); it is `NA` for constraints that return a single number.
Below the table, each breached rule lists its rows, so you can see which
pair of exams sits back to back.

The plan itself:

``` r

plan <- res$solution[order(res$solution$slot, res$solution$room), ]
plan$when <- paste0("Day ", (plan$slot + 1) %/% 2,
                    ifelse(plan$slot %% 2 == 1, " am", " pm"))
plan[, c("when", "room", "exam", "students")]
#>        when    room exam students
#> 8  Day 1 am    Hall  X08      120
#> 6  Day 1 am     Lab  X06       90
#> 13 Day 1 pm    Hall  X13      120
#> 7  Day 1 pm     Lab  X07       90
#> 14 Day 1 pm Seminar  X14       40
#> 9  Day 2 am    Hall  X09      120
#> 3  Day 2 am Seminar  X03       25
#> 10 Day 2 pm     Lab  X10       60
#> 1  Day 2 pm Seminar  X01       40
#> 5  Day 3 am    Hall  X05      120
#> 12 Day 3 am     Lab  X12       60
#> 11 Day 3 pm    Hall  X11      120
#> 2  Day 3 pm     Lab  X02       40
#> 4  Day 3 pm Seminar  X04       25
```

## 5. Changing a weight

Weights trade soft goals against each other. Here back-to-back exams are
made five times as costly. The search now pays five points for every
back-to-back pair, so it will give up some of the big-exams-early goal
to remove one where it can:

``` r

timetable2 <- plan_problem(
  entities = exams,
  variables = list(slot = 1:6, room = names(rooms)),
  constraints = list(
    too_small, double_booked, same_time,
    constraint_soft("no back-to-back on a day", back_to_back$fn, weight = 5),
    big_early
  ),
  facts = list(rooms = rooms, clash = clash)
)
res2 <- solve_plan(timetable2, max_steps = 4000, seed = 1)
explain_score(timetable2, res2)$summary
#>                   constraint level weight matches penalty score_impact
#> 1            room big enough  hard      1       0     0.0          0.0
#> 2 one exam per room and slot  hard      1       0     0.0          0.0
#> 3 no shared students at once  hard      1       0     0.0          0.0
#> 4            big exams early  soft      1      NA    12.9        -12.9
#> 5   no back-to-back on a day  soft      5       1     1.0         -5.0
```

Each run is random, so compare weightings over a few seeds before
drawing conclusions; the next article shows how.

## 6. Checklist for your own constraints

- Return how badly the rule is broken, as a non-negative number. planlab
  makes it negative in the score.
- Prefer vectors over data frames in rules that run on large plans.
- Work on any subset of rows.
- Keep anything the solver never changes in `facts`, not in global
  variables, so the problem is self-contained.
- Check a rule by hand on a plan you know is bad with
  [`explain_score()`](https://rprodigest.github.io/planlab/reference/explain_score.md)
  before you solve.
