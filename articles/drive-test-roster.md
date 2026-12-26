# Case study: a week of drive tests and site visits

A radio network optimisation team has a week of field work to share
among its engineers: LTE and NR optimisation checks, passive
intermodulation (PIM) hunts and drive tests at sites across four
regions. This article plans the week with planlab, reads why the plan
lost points, and re-plans mid-week when an engineer is off sick.

> **Scope.** The data are made up (`data-raw/drive_test.R` in the
> package sources). The point is the workflow, not the numbers.

``` r

library(planlab)
library(ggplot2)
```

## 1. The work and the team

``` r

str(dt_visits)
#> 'data.frame':    60 obs. of  7 variables:
#>  $ visit   : chr  "V01" "V02" "V03" "V04" ...
#>  $ site    : chr  "S832" "S732" "S393" "S656" ...
#>  $ region  : chr  "Central" "South" "East" "North" ...
#>  $ skill   : chr  "NR" "LTE" "LTE" "PIM" ...
#>  $ hours   : num  3 3 3 4 2 2 4 4 3 6 ...
#>  $ due_day : int  2 4 2 2 2 4 2 5 3 4 ...
#>  $ priority: int  2 3 2 1 1 1 2 1 2 2 ...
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
dt_travel
#>         North Central South East
#> North       0       1     2    2
#> Central     1       0     1    1
#> South       2       1     0    2
#> East        2       1     2    0
```

Each visit needs one skill, takes 2 to 6 hours and has a due day. Each
engineer has a home region and a set of skills, and five engineer-days
are leave (`dt_leave`).

## 2. The rules

[`drive_test_problem()`](https://rprodigest.github.io/planlab/reference/drive_test_problem.md)
turns the data into a planning problem. Every visit gets an `engineer`
and a `day`.

| Rule | Kind | Penalty |
|----|----|----|
| skill match | hard | each visit given to an engineer without the skill |
| on leave | hard | each visit on an engineer’s leave day |
| max hours a day | hard | hours over 8 per engineer-day |
| travel | soft | travel hours from home region to site |
| late visit | soft, weight 2 | days late times priority |
| fair workload | soft, weight 0.5 | distance of each engineer’s week from the average |

``` r

prob <- drive_test_problem()
prob
#> <plan_problem>
#>   Entities:   60
#>   Variable:    engineer (8 values)
#>   Variable:    day (5 values)
#>   Constraints: 3 hard, 3 soft
```

## 3. Plan the week

``` r

res <- solve_plan(prob, max_steps = 20000, seed = 2026)
res
#> <plan_result>
#>   Best score:  0hard/-43.5soft (feasible)
#>   Start score: 0hard/-61.25soft (greedy)
#>   Steps:       20000 (20,000 score evaluations) in 8.2 s, stopped by max_steps
#>   Search:      late acceptance (400), moves chosen by uniform
#> 
#>           move picked improved accepted improve_rate evaluations
#>         change   6675      110      678        0.016        6675
#>           swap   6593       44      313        0.007        6593
#>  pillar_change   6732       16       87        0.002        6732
```

``` r

plot(res)
```

![](drive-test-roster_files/figure-html/trace-1.png)

## 4. Why did the plan lose points?

``` r

ex <- explain_score(prob, res)
ex
#> Score: 0hard/-43.5soft 
#> 
#>       constraint level weight matches penalty score_impact
#>      skill match  hard    1.0       0       0          0.0
#>         on leave  hard    1.0       0       0          0.0
#>  max hours a day  hard    1.0       0       0          0.0
#>           travel  soft    1.0      23      31        -31.0
#>       late visit  soft    2.0       4       4         -8.0
#>    fair workload  soft    0.5      NA       9         -4.5
#> 
#> Breaches of 'travel' (23 in all, first 3):
#>  visit engineer day penalty
#>    V04      E08   2       2
#>    V07      E07   2       1
#>    V08      E04   3       1
#> Breaches of 'late visit' (4 in all, first 3):
#>  visit engineer day penalty
#>    V05      E05   3       1
#>    V13      E07   4       1
#>    V18      E01   5       1
```

All hard rules hold. Most of the remaining cost is travel, which is
expected: some skills are held by few engineers, so some visits must go
out of region.

## 5. The week at a glance

``` r

sol <- res$solution
load <- aggregate(hours ~ engineer + day, sol, sum)
visits <- aggregate(visit ~ engineer + day, sol, length)
week <- merge(load, visits)
week$day <- factor(c("Mon", "Tue", "Wed", "Thu", "Fri")[week$day],
                   levels = c("Mon", "Tue", "Wed", "Thu", "Fri"))
leave <- dt_leave
leave$day <- factor(c("Mon", "Tue", "Wed", "Thu", "Fri")[leave$day],
                    levels = levels(week$day))

ggplot(week, aes(day, engineer)) +
  geom_tile(aes(fill = hours), colour = "white", linewidth = 1) +
  geom_text(aes(label = paste0(hours, "h\n", visit, ifelse(visit == 1, " visit", " visits"))), size = 3,
            colour = "white", lineheight = 0.9) +
  geom_tile(data = leave, fill = "#F5B841", colour = "white", linewidth = 1) +
  geom_text(data = leave, label = "leave", size = 3, colour = "#0F2347") +
  scale_fill_gradient(low = "#8FA3C7", high = "#0F2347", limits = c(0, 8)) +
  scale_y_discrete(limits = rev) +
  labs(x = NULL, y = NULL, fill = "Hours",
       title = "Hours and visits per engineer and day") +
  theme_minimal(base_size = 12) +
  theme(panel.grid = element_blank())
```

![](drive-test-roster_files/figure-html/week-1.png)

## 6. Re-plan mid-week

On Tuesday morning engineer E03 calls in sick for the rest of the week.
Monday’s visits are done and must not move. Pin them, add the leave, and
solve again starting from the current plan:

``` r

current <- res$solution
current$done <- current$day == 1
leave2 <- rbind(dt_leave, data.frame(engineer = "E03", day = 2:5))

p2 <- drive_test_problem(visits = current, leave = leave2)
p2 <- plan_problem(p2$entities, p2$variables, p2$constraints, p2$facts,
                   pinned = "done")
score_plan(p2, current)
#> -5hard/-43.5soft (infeasible)
```

The current plan now breaks the leave rule on each of E03’s visits after
Monday. Which acceptor to use matters here, because the search starts
from an infeasible plan. With a long late-acceptance memory, the early,
infeasible scores stay in the memory for hundreds of steps, and the
search accepts almost any soft score while it repairs the hard ones.
Plain hill climbing changes least but can get stuck with a hard rule
still broken. A short memory sits between the two:

``` r

acc <- list("hill climbing" = accept_hill(),
            "late acceptance, 50" = accept_late(50),
            "late acceptance, 400" = accept_late(400))
replans <- lapply(acc, function(a) {
  solve_plan(p2, init = "given", acceptor = a, max_steps = 10000, seed = 1)
})
data.frame(
  acceptor = names(acc),
  score = vapply(replans, function(r) format(r$score), ""),
  visits_moved = vapply(replans, function(r) {
    sum(r$solution$engineer != current$engineer | r$solution$day != current$day)
  }, 0),
  row.names = NULL
)
#>               acceptor             score visits_moved
#> 1        hill climbing -1hard/-41.25soft           28
#> 2  late acceptance, 50   0hard/-63.5soft           37
#> 3 late acceptance, 400 0hard/-151.75soft           47
```

Checking one re-plan against the rules that matter on the day:

``` r

best <- replans[["late acceptance, 50"]]
moved <- best$solution$engineer != current$engineer | best$solution$day != current$day
c(monday_visits_moved = sum(moved & current$done),
  e03_visits_after_monday = sum(best$solution$engineer == "E03" & best$solution$day > 1))
#>     monday_visits_moved e03_visits_after_monday 
#>                       0                       0
```

Pinned visits never move. Two cautions: the fair-workload rule now
counts E03’s short week against the plan, and planlab has no rule yet
that penalises moving a visit, so add a soft constraint comparing with
the old plan if keeping changes small matters.
