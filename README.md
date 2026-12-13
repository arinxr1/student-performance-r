# Predicting final math grades with R

Can a regression model beat the simplest forecast, a student's most recent grade?

I compared two forecasts on **79 held-out records** from a 395-student mathematics dataset. Using the previous grade gave a lower average absolute error. Linear regression did better when the metric gave more weight to large errors.

[Explore the R notebook](student-performance.ipynb) · [Run the R script](analysis.R) · [View the evaluation metrics](results/metrics.csv)

## What changed the comparison?

| Forecast | MAE in points ↓ | RMSE in points ↓ | R² ↑ |
| --- | ---: | ---: | ---: |
| Repeat the second-period grade | **1.139** | 2.328 | 0.780 |
| Multiple linear regression | 1.226 | **2.173** | **0.808** |

Grades range from 0 to 20. Mean absolute error (MAE) counts each missed point equally. Root mean squared error (RMSE) penalizes larger misses more heavily. I would choose the metric based on how the forecast will be used.

## Where did the model struggle?

![Final grades of zero made up 13.9% of the test records and accounted for 82.2% of the regression model's total squared error.](results/error-share.png)

The **11 students with a recorded zero** had a mean absolute error of **4.05 points**, compared with **0.77 points** for the other 68. I formed these groups after making predictions. The comparison shows where errors occurred, but it cannot explain why zero grades were recorded.

[See the group counts and error calculations](results/error_by_grade.csv)

## How I built the model

1. I checked 395 records and 33 columns. The course file contained 33 missing values across 24 records. All final grades were present.
2. I standardized labels, checked for duplicates and used a fixed split of 316 training records and 79 test records (seed 42). I estimated missing predictor values using the training set only.
3. I used the second-period grade, the change since the first period and past class failures. Only grades available before the final grading period enter the model.
4. I fitted a multiple linear regression and constrained its predictions to the 0–20 grade range. I scored both forecasts on the same test records.

The model can only be used after the second period. These results come from one split and two schools. I would repeat the evaluation across cohorts before drawing broader conclusions.

## Reproduce the analysis

Use R 4.x with its standard packages. From the repository root, run

```sh
Rscript analysis.R
```

The script reads the [public course CSV](https://github.com/Ruqyai/Course-DS/blob/master/math-raw.csv) and regenerates the two summary tables and the figure in `results/`. For offline use, save that CSV as `math-raw.csv` beside the script. The [notebook](student-performance.ipynb) contains the full exploration, saved plots and the evaluation. Run it with an R kernel to reproduce the steps interactively.

## Data and attribution

I used a course adaptation of the mathematics records in P. Cortez (2008), [Student Performance](https://doi.org/10.24432/C5TG7T), UCI Machine Learning Repository, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The course version includes missing values and inconsistent category labels. The exported CSV files contain aggregate results only.

**Arin** · Data Analysis Using R · Tuwaiq Academy
