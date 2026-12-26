# Case study: a four-week nurse roster

Nurse rostering is a classic planning problem: shifts every day and
night, staff on different contracts, rules about rest, and requests that
pull in different directions. This article rosters four weeks for a ward
of 18 nurses.

> **Scope.** The data are made up (`data-raw/nurse.R` in the package
> sources). They follow the usual shape of nurse rostering benchmarks
> but are much smaller and simpler than real wards.

``` r

library(planlab)
library(ggplot2)
```

## 1. Shifts and staff

``` r

head(nr_shifts)
#>   shift_id day weekday shift slot needs_head
#> 1  D01-E-1   1     Mon     E    1       TRUE
#> 2  D01-E-2   1     Mon     E    2      FALSE
#> 3  D01-E-3   1     Mon     E    3      FALSE
#> 4  D01-E-4   1     Mon     E    4      FALSE
#> 5  D01-L-1   1     Mon     L    1       TRUE
#> 6  D01-L-2   1     Mon     L    2      FALSE
table(nr_shifts$shift, nr_shifts$weekday %in% c("Sat", "Sun"),
      dnn = c("shift", "weekend"))
#>      weekend
#> shift FALSE TRUE
#>     E    80   24
#>     L    80   24
#>     N    40   16
head(nr_nurses)
#>   nurse  head contract min_shifts max_shifts
#> 1   N01  TRUE     full         14         18
#> 2   N02  TRUE     full         14         18
#> 3   N03  TRUE     full         14         18
#> 4   N04  TRUE     full         14         18
#> 5   N05  TRUE     part          6         10
#> 6   N06 FALSE     full         14         18
```

There are 264 slots to fill: four nurses on early and late shifts on
weekdays, three at weekends, and two on every night. One early and one
late slot each day needs a head nurse. Full-time nurses work 14 to 18
shifts in the four weeks, part-time nurses 6 to 10.

## 2. The rules

| Rule | Kind | Penalty |
|----|----|----|
| one shift a day | hard | each extra shift on the same day |
| rest after night | hard | each early shift the morning after a night |
| head nurse | hard | each head-nurse slot without one |
| unavailable | hard | each shift on a day the nurse cannot work |
| contract shifts | soft, weight 5 | shifts above the maximum or below the minimum |
| consecutive days | soft | days in a row beyond five |
| shift requests | soft, weight 2 | each shift a nurse asked not to work |
| split weekends | soft | weekends with only one of the two days worked |

``` r

nurse <- nurse_problem()
nurse
#> <plan_problem>
#>   Entities:   264
#>   Variable:    nurse (18 values)
#>   Constraints: 4 hard, 4 soft
```

## 3. Roster

A swap restricted to shifts on the same day keeps the one-shift-a-day
rule intact, so it is a good move for this problem:

``` r

moves <- list(move_change(), move_swap(), move_swap(within = "day"),
              move_pillar_change())
res <- solve_plan(nurse, moves = moves, max_steps = 15000, seed = 7)
res
#> <plan_result>
#>   Best score:  0hard/-21soft (feasible)
#>   Start score: 0hard/-31soft (greedy)
#>   Steps:       15000 (15,000 score evaluations) in 18.4 s, stopped by max_steps
#>   Search:      late acceptance (400), moves chosen by uniform
#> 
#>             move picked improved accepted improve_rate evaluations
#>           change   3781       30      310        0.008        3781
#>             swap   3785       22      292        0.006        3785
#>  swap_within_day   3703       11     1940        0.003        3703
#>    pillar_change   3731        5       22        0.001        3731
explain_score(nurse, res)
#> Score: 0hard/-21soft 
#> 
#>        constraint level weight matches penalty score_impact
#>   one shift a day  hard      1       0       0            0
#>  rest after night  hard      1       0       0            0
#>        head nurse  hard      1       0       0            0
#>       unavailable  hard      1       0       0            0
#>    split weekends  soft      1      12      14          -14
#>  consecutive days  soft      1       3       5           -5
#>    shift requests  soft      2       1       1           -2
#>   contract shifts  soft      5       0       0            0
#> 
#> Breaches of 'split weekends' (12 in all, first 3):
#>  group penalty
#>    N01       1
#>    N02       1
#>    N03       1
#> Breaches of 'consecutive days' (3 in all):
#>  group penalty
#>    N01       2
#>    N04       1
#>    N10       2
#> Breaches of 'shift requests' (1 in all):
#>  shift_id nurse penalty
#>   D09-L-4   N04       1
```

## 4. The roster at a glance

``` r

sol <- res$solution
sol$shift <- factor(sol$shift, levels = c("E", "L", "N"),
                    labels = c("Early", "Late", "Night"))
off <- nr_unavailable

ggplot(sol, aes(day, nurse)) +
  geom_tile(aes(fill = shift), colour = "white", linewidth = 0.6) +
  geom_point(data = off, aes(day, nurse), shape = 4, size = 2,
             colour = "#B2182B") +
  geom_vline(xintercept = c(7.5, 14.5, 21.5), colour = "grey70") +
  scale_fill_manual(values = c(Early = "#F5B841", Late = "#8FA3C7",
                               Night = "#0F2347")) +
  scale_x_continuous(breaks = seq(1, 28, by = 7), expand = c(0, 0)) +
  scale_y_discrete(limits = rev) +
  labs(x = "Day (weeks start on Monday)", y = NULL, fill = NULL,
       title = "Four-week roster", subtitle = "x marks a day the nurse cannot work") +
  theme_minimal(base_size = 11) +
  theme(panel.grid = element_blank(), legend.position = "top")
```

![](nurse-roster_files/figure-html/roster-1.png)

## 5. Did everyone get their contract?

``` r

n <- table(factor(res$solution$nurse, levels = nr_nurses$nurse))
contracts <- data.frame(nr_nurses[, c("nurse", "contract", "min_shifts", "max_shifts")],
                        shifts = as.integer(n))
contracts$within <- contracts$shifts >= contracts$min_shifts &
  contracts$shifts <= contracts$max_shifts
contracts
#>    nurse contract min_shifts max_shifts shifts within
#> 1    N01     full         14         18     18   TRUE
#> 2    N02     full         14         18     18   TRUE
#> 3    N03     full         14         18     18   TRUE
#> 4    N04     full         14         18     18   TRUE
#> 5    N05     part          6         10     10   TRUE
#> 6    N06     full         14         18     16   TRUE
#> 7    N07     full         14         18     17   TRUE
#> 8    N08     full         14         18     16   TRUE
#> 9    N09     full         14         18     18   TRUE
#> 10   N10     full         14         18     18   TRUE
#> 11   N11     full         14         18     17   TRUE
#> 12   N12     full         14         18     18   TRUE
#> 13   N13     full         14         18     15   TRUE
#> 14   N14     part          6         10      9   TRUE
#> 15   N15     part          6         10      9   TRUE
#> 16   N16     part          6         10      9   TRUE
#> 17   N17     part          6         10     10   TRUE
#> 18   N18     part          6         10     10   TRUE
```

## 6. Starting from a poor plan

The greedy start used above is already feasible. When the search starts
from a random roster, there is far more repair to do, and the move that
fixes most breaches (change) is worth more than the others. That is
where a bandit selector helps. One seed, as an illustration:

``` r

r_uni <- solve_plan(nurse, moves = moves, selector = select_uniform(),
                    reward = "success", init = "random", max_steps = 6000, seed = 1)
r_ts <- solve_plan(nurse, moves = moves, selector = select_thompson(),
                   reward = "success", init = "random", max_steps = 6000, seed = 1)
rbind(uniform = unclass(r_uni$score), Thompson = unclass(r_ts$score))
#>          hard soft
#> uniform   -79 -483
#> Thompson  -80 -256
```

One seed proves nothing either way; the README’s benchmark repeats this
over 10 seeds with equal time and a paired test.
