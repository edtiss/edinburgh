# Powderhall path, step 3: re-make the scenario tables from od_results.csv WITHOUT re-routing.
# Change `uptake` and re-source to try other assumptions in seconds.
suppressPackageStartupMessages({library(dplyr); library(tibble)})
d <- "E:/emtis/Documents/R code/powderhall/data"
if (exists("PH_DIR")) d <- PH_DIR
cycle_max_km <- 5.2; cyclist_max_km <- 10
# Average weekday cyclists a day on the Leith Walk lane counter at the Omni Centre (Cycling Scotland data,
# the same counter as the Picardy Place page on your site). Mean of the 262 weekdays of 2024, the year the
# model's flows are uplifted to. Other years' weekday means: 2022 = 882, 2023 = 1,239, 2025 = 1,675.
counter_daily <- 1663
uptake <- c(current_cyclists_only = 0, theoretical_full_takeup = 1)

od   <- read.csv(file.path(d, "od_results.csv"))
cyc  <- od |> filter(bike > 0, sl_km <= cyclist_max_km)
pool <- od |> filter(car > 0, sl_km <= cycle_max_km)

total_now   <- sum(cyc$bike)
on_path_now <- sum(cyc$bike[cyc$uses_path])
pool_total  <- sum(pool$car)
pool_on     <- sum(pool$car[pool$uses_path])

cal <- read.csv(file.path(d, "calibration_model.csv"))
factor <- if (is.na(counter_daily)) NA_real_ else counter_daily / cal$modelled_counter_reading
cat(sprintf("Census model puts %.0f commuters on the busiest link at the Leith Walk counter (a counter would read about %.0f a weekday).\n",
            cal$busiest_link_commuters, cal$modelled_counter_reading))
cat(if (is.na(factor)) "No counter figure set yet, so no uplift is applied.\n" else sprintf("Counter average %.0f, so uplift factor = %.2f\n", counter_daily, factor))
out <- tibble(scenario = names(uptake), uptake = uptake) |>
  mutate(commuters_on_path_per_day = on_path_now + uptake * pool_on,
         trips_on_path_per_weekday = 2 * commuters_on_path_per_day,
         share_of_all_cycle_commuters_in_area = on_path_now / total_now,
         uplift_factor = factor,
         trips_on_path_per_weekday_calibrated = trips_on_path_per_weekday * factor)
cat(sprintf("Existing cycle commuters in the routed pairs: %.0f; of these %.0f (%.0f%%) would use the path\n",
            total_now, on_path_now, 100 * on_path_now / total_now))
cat(sprintf("Cyclable car commuters in the routed pairs: %.0f; %.0f (%.0f%%) have the path as their best route\n",
            pool_total, pool_on, 100 * pool_on / pool_total))
print(out)
write.csv(out, file.path(d, "path_summary_scenarios.csv"), row.names = FALSE)
