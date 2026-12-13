# Predicting final mathematics grades after period 2
# Arin | Data Analysis Using R
# Run Rscript analysis.R from the project root with R 4.x.
# Optional local input: the course version of math-raw.csv.

# 1. Read the public course data, preferring the same CSV when available locally.
file_path <- "math-raw.csv"
if (!file.exists(file_path)) {
  file_path <- "https://raw.githubusercontent.com/Ruqyai/Course-DS/master/math-raw.csv"
}
data <- read.csv(file_path, na.strings = c("", "NA", "NaN", "?"),
                 stringsAsFactors = FALSE, strip.white = TRUE)
stopifnot(all(c("G1", "G2", "G3", "failures") %in% names(data)),
          !anyNA(data$G3), all(data$G3 %in% 0:20))
data$sex[data$sex == "Female"] <- "F"
data$sex[data$sex == "Male"] <- "M"
data <- unique(data)
cat(nrow(data), "rows,", sum(is.na(data)), "missing entries in",
    sum(!complete.cases(data)), "rows\n")

# 2. Split before filling any gaps. Keep scores of zero as observed outcomes.
set.seed(42)
train_id <- sample.int(nrow(data), floor(0.8 * nrow(data)))
in_train <- seq_len(nrow(data)) %in% train_id

for (column in c("age", "absences", "G1")) {
  x <- data[[column]]
  data[[column]][is.na(x)] <- round(mean(x[in_train], na.rm = TRUE))
}
for (column in c("school", "sex", "address", "failures", "freetime")) {
  x <- data[[column]]
  most_common <- names(which.max(table(x[in_train])))
  if (is.numeric(x)) most_common <- as.integer(most_common)
  data[[column]][is.na(x)] <- most_common
}
stopifnot(!anyNA(data), !anyDuplicated(data),
          all(data$G1 %in% 0:20), all(data$G2 %in% 0:20))
cat(sum(in_train), "training rows and", sum(!in_train), "test rows\n")

# 3. Represent period 2 and the change between periods on a 20-point scale.
# The target stays in grade points. The previous grade is the simple forecast.
features <- data.frame(
  second = data$G2 / 20,
  change = data$G2 / 20 - data$G1 / 20,
  failures = data$failures
)
model_train <- features[in_train, ]
model_train$G3 <- data$G3[in_train]
model <- lm(G3 ~ second + change + failures, data = model_train)

actual <- data$G3[!in_train]
baseline <- data$G2[!in_train]
raw_prediction <- predict(model, newdata = features[!in_train, ])
prediction <- pmin(20, pmax(0, raw_prediction))
stopifnot(length(prediction) == length(actual), all(is.finite(prediction)))

# 4. Use the same test records for both forecasts.
evaluate <- function(y, predicted) {
  error <- y - predicted
  c(MAE = mean(abs(error)), RMSE = sqrt(mean(error^2)),
    R2 = 1 - sum(error^2) / sum((y - mean(y))^2))
}
scores <- rbind("Use G2 unchanged" = evaluate(actual, baseline),
                "Linear regression" = evaluate(actual, prediction))
print(round(scores, 3))

# 5. Diagnostic only. Final grades are known after prediction.
zero <- actual == 0
error <- actual - prediction
squared_error <- error^2
by_grade <- data.frame(
  Final_grade = c("Zero", "Above zero"),
  Cases = c(sum(zero), sum(!zero)),
  MAE = c(mean(abs(error[zero])), mean(abs(error[!zero]))),
  SSE = c(sum(squared_error[zero]), sum(squared_error[!zero]))
)
by_grade$Case_share_pct <- 100 * by_grade$Cases / length(actual)
by_grade$SSE_share_pct <- 100 * by_grade$SSE / sum(squared_error)
print(by_grade, row.names = FALSE, digits = 4)
stopifnot(sum(by_grade$Cases) == length(actual),
          isTRUE(all.equal(sum(by_grade$SSE), sum(squared_error))))

# 6. Publish aggregate outputs only.
dir.create("results", showWarnings = FALSE)
metrics <- data.frame(Method = rownames(scores), round(scores, 6), row.names = NULL)
write.csv(metrics, "results/metrics.csv", row.names = FALSE)
write.csv(by_grade, "results/error_by_grade.csv", row.names = FALSE)

draw_error_share <- function(groups) {
  png("results/error-share.png", width = 1680, height = 760, res = 160, bg = "#F5F6F2")
  on.exit(dev.off())
  par(mar = rep(0, 4), family = "sans", xaxs = "i", yaxs = "i")
  plot.new()
  plot.window(xlim = c(0, 100), ylim = c(0, 46))
  ink <- "#142E39"
  accent <- "#F9B451"
  other <- "#186A70"
  text(5, 40, "Where did the largest errors occur?", adj = 0, font = 2,
       cex = 1.57, col = ink)
  text(5, 35.4, "Linear regression on 79 test records", adj = 0,
       cex = 1.02, col = ink)
  bar <- function(y, label, pct) {
    split <- 5 + 0.9 * pct
    text(5, y + 5.25, label, adj = 0, col = ink, cex = 1.04, font = 2)
    rect(5, y - 2.8, split, y + 2.8, col = accent, border = NA)
    rect(split, y - 2.8, 95, y + 2.8, col = other, border = NA)
    text((5 + split) / 2, y, sprintf("%.1f%%", pct), font = 2,
         col = ink, cex = 1.02)
    text((95 + split) / 2, y, sprintf("%.1f%%", 100 - pct), font = 2,
         col = "white", cex = 1.02)
  }
  bar(25, "Share of test records", groups$Case_share_pct[1])
  bar(12.7, "Share of total squared error", groups$SSE_share_pct[1])
  points(c(6, 48), c(4.2, 4.2), pch = 15, cex = 1.4, col = c(accent, other))
  text(8.4, 4.2, sprintf("Final grade of zero (n = %d)", groups$Cases[1]),
       adj = 0, cex = 0.93, col = ink)
  text(50.4, 4.2, sprintf("Final grade above zero (n = %d)", groups$Cases[2]),
       adj = 0, cex = 0.93, col = ink)
}
draw_error_share(by_grade)
