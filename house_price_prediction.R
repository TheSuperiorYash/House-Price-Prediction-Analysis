# House Price Prediction (Delhi, Mumbai, Bangalore)
# Run:  Rscript house_price_prediction.R   (keep All_Cities.csv in the same folder)
# Output: metrics in console, plots in plots/, coefficients in model.json

# Use this script's folder so the CSV, model output and predictor page are found
# whether the script is started from RStudio or with Rscript.
script_file <- NULL
source_file <- Filter(Negate(is.null), lapply(sys.frames(), function(frame) frame$ofile))
if (length(source_file)) script_file <- source_file[[length(source_file)]]
if (is.null(script_file)) {
  file_arg <- grep("^--file=", commandArgs(), value = TRUE)
  if (length(file_arg)) script_file <- sub("^--file=", "", file_arg[[1]])
}
if (!is.null(script_file) && file.exists(script_file)) {
  setwd(dirname(normalizePath(script_file)))
}
set.seed(42)
if (!requireNamespace("jsonlite", quietly = TRUE)) install.packages("jsonlite")
library(jsonlite)

# 1. Load ------------------------------------------------------------------
df <- read.csv("All_Cities.csv", stringsAsFactors = FALSE)
cat("Rows:", nrow(df), "\n")

# 2. Clean -----------------------------------------------------------------
# area_sqft: some rows are ranges like "1689 - 1781" -> midpoint
parse_area <- function(x) {
  sapply(strsplit(gsub(" ", "", x), "-"), function(p) mean(as.numeric(p)))
}
df$area_sqft <- parse_area(df$area_sqft)

# bedrooms: "3 BHK" or "3" -> 3
df$bedrooms <- as.numeric(gsub("[^0-9]", "", df$bedrooms))

# price: Bangalore is in lakhs (1 lakh = 100,000 INR); Delhi/Mumbai already in INR
df$price_inr <- ifelse(df$city == "Bangalore", df$price * 1e5, df$price)

# location: "Saket, New Delhi" -> "Saket"
df$location <- trimws(sub(",.*$", "", df$location))

# furnishing is only recorded for Delhi. Drop the few Delhi rows where it is blank;
# for Mumbai/Bangalore (never recorded) both furnishing dummies are 0.
df$furnishing[is.na(df$furnishing)] <- ""
df <- df[!(df$city == "Delhi" & df$furnishing == ""), ]
df$furn_semi <- as.numeric(df$furnishing == "Semi-furnished")
df$furn_full <- as.numeric(df$furnishing == "Furnished")

df$location <- factor(df$location)
df <- df[complete.cases(df[, c("price_inr", "area_sqft", "bedrooms", "location")]), ]

# 3. Explore ---------------------------------------------------------------
dir.create("plots", showWarnings = FALSE)
print(aggregate(price_inr ~ city, df, function(x) round(median(x) / 1e5, 1)))  # median, lakh

png("plots/price_by_location.png", 1000, 550)
par(mar = c(9, 4, 3, 1))
boxplot(price_inr / 1e5 ~ location, data = df, las = 2, ylab = "Price (lakh INR)",
        main = "Price by location", col = "#9ecae1")
dev.off()

png("plots/area_vs_price.png", 800, 500)
plot(df$area_sqft, df$price_inr / 1e5, col = as.integer(factor(df$city)) + 1, pch = 19,
     xlab = "Area (sq ft)", ylab = "Price (lakh INR)", main = "Area vs price")
legend("topleft", legend = levels(factor(df$city)), col = 2:4, pch = 19)
dev.off()

# 4. Train / test split ----------------------------------------------------
idx   <- sample(nrow(df), size = round(0.8 * nrow(df)))
train <- df[idx, ]
test  <- df[-idx, ]

# 5. Model -----------------------------------------------------------------
# log(price) ~ log(area) + bedrooms + furnishing + location
# "0 +" gives every location its own baseline (each location belongs to one city,
# so this also captures the city effect). Log scale: prices are right-skewed.
form  <- log(price_inr) ~ 0 + location + log(area_sqft) + bedrooms + furn_semi + furn_full
model <- lm(form, data = train)
print(summary(model))

# 6. Evaluate (back-transformed to INR) ------------------------------------
pred   <- exp(predict(model, newdata = test))
actual <- test$price_inr
rmse <- sqrt(mean((pred - actual)^2))
mae  <- mean(abs(pred - actual))
mape <- mean(abs(pred - actual) / actual) * 100
r2   <- 1 - sum((log(actual) - log(pred))^2) / sum((log(actual) - mean(log(actual)))^2)
cat(sprintf("\nTest R2 (log scale): %.3f\nRMSE: %.0f INR\nMAE: %.0f INR\nMAPE: %.1f%%\n",
            r2, rmse, mae, mape))

png("plots/actual_vs_predicted.png", 700, 700)
plot(actual / 1e5, pred / 1e5, pch = 19, col = "#3182bd",
     xlab = "Actual (lakh INR)", ylab = "Predicted (lakh INR)", main = "Actual vs predicted")
abline(0, 1, col = "red", lwd = 2)
dev.off()

# 7. Refit on all data, export coefficients for index.html ------------------
final <- lm(form, data = df)
co <- coef(final)
loc_names <- levels(df$location)
loc_co <- setNames(as.list(unname(co[paste0("location", loc_names)])), loc_names)
write_json(list(
  log_area  = unname(co["log(area_sqft)"]),
  bedrooms  = unname(co["bedrooms"]),
  semi      = unname(co["furn_semi"]),
  furnished = unname(co["furn_full"]),
  loc       = loc_co
), "model.json", auto_unbox = TRUE, digits = 10)
cat("Saved model.json\n")

# 8. Predict from R directly -----------------------------------------------
predict_price <- function(area_sqm, bedrooms, location, furnishing = "Unfurnished") {
  newd <- data.frame(area_sqft = area_sqm * 10.7639, bedrooms = bedrooms,
                     location = factor(location, levels = loc_names),
                     furn_semi = as.numeric(furnishing == "Semi-furnished"),
                     furn_full = as.numeric(furnishing == "Furnished"))
  exp(predict(final, newd))
}
cat(sprintf("Example: 100 sq m, 3 bed, Saket (Delhi), Furnished -> Rs %.2f crore\n",
            predict_price(100, 3, "Saket", "Furnished") / 1e7))

# 9. Open the house price prediction page -----------------------------------
predictor_html <- normalizePath("index.html", winslash = "/", mustWork = FALSE)
if (file.exists(predictor_html)) {
  browseURL(predictor_html)
} else {
  warning("index.html was not found in the working directory; the prediction page was not opened.")
}

