pkgs <- c("e1071", "rpart", "class", "arules")
for (p in pkgs) {
  if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
}
library(e1071)
library(rpart)
library(class)
library(arules)
SEED        <- 42
TRAIN_RATIO <- 0.8
LAKH        <- 1e5
dir.create("data",    showWarnings = FALSE)
dir.create("outputs", showWarnings = FALSE)
dir.create("figure",  showWarnings = FALSE)
rmse <- function(actual, predicted) sqrt(mean((actual - predicted)^2, na.rm = TRUE))
mae  <- function(actual, predicted) mean(abs(actual - predicted), na.rm = TRUE)
r_squared <- function(actual, predicted) {
  1 - sum((actual - predicted)^2) / sum((actual - mean(actual))^2)
}
minmax <- function(x) (x - min(x, na.rm = TRUE)) / (max(x, na.rm = TRUE) - min(x, na.rm = TRUE))
get_mode <- function(x) {
  x <- x[!is.na(x)]
  ux <- unique(x)
  ux[which.max(tabulate(match(x, ux)))]
}
accuracy <- function(actual, predicted) mean(actual == predicted)
to_num <- function(x) {
  if (is.numeric(x)) return(x)
  suppressWarnings(as.numeric(gsub("[^0-9.]", "", as.character(x))))
}
parse_area <- function(x) {
  x <- as.character(x)
  sapply(x, function(s) {
    s <- gsub("[^0-9.-]", "", s)
    parts <- suppressWarnings(as.numeric(strsplit(s, "-")[[1]]))
    parts <- parts[!is.na(parts)]
    if (length(parts) == 0) NA else mean(parts)
  }, USE.NAMES = FALSE)
}
parse_first_number <- function(x) {
  suppressWarnings(as.numeric(sub("^\\s*([0-9]+).*$", "\\1", as.character(x))))
}
input_file <- "data/raw/All_Cities.csv"
if (!file.exists(input_file)) stop("File not found: ", input_file)
houses <- read.csv(input_file, stringsAsFactors = FALSE)
required_cols <- c("city", "price", "area_sqft", "bedrooms", "bathrooms",
                   "location", "furnishing")
missing_cols <- setdiff(required_cols, names(houses))
if (length(missing_cols)) {
  stop("All_Cities.csv is missing columns: ", paste(missing_cols, collapse = ", "))
}
cat("Rows:", nrow(houses), " Columns:", ncol(houses), "\n")
str(houses)
print(colSums(is.na(houses)))
cat("\nCombined dimensions:", dim(houses), "\n")
houses$price     <- to_num(houses$price)
houses$area_sqft <- parse_area(houses$area_sqft)
houses$bedrooms  <- parse_first_number(houses$bedrooms)
houses$bathrooms <- to_num(houses$bathrooms)
houses$price_lakh <- houses$price
for (cty in unique(houses$city)) {
  idx <- houses$city == cty
  if (median(houses$price[idx], na.rm = TRUE) > 1e5) {
    houses$price_lakh[idx] <- houses$price[idx] / LAKH
  }
}
cat("\nMedian price (lakh) by city:\n")
print(tapply(houses$price_lakh, houses$city, median, na.rm = TRUE))
cat("\nMissing values before cleaning:\n")
print(colSums(is.na(houses)))
houses <- houses[complete.cases(houses[, c("price_lakh", "area_sqft", "bedrooms")]), ]
overall_med <- median(houses$bathrooms, na.rm = TRUE)
for (cty in unique(houses$city)) {
  idx <- houses$city == cty
  m <- median(houses$bathrooms[idx], na.rm = TRUE)
  if (is.na(m)) m <- overall_med
  houses$bathrooms[idx & is.na(houses$bathrooms)] <- m
}
houses <- subset(houses,
                 price_lakh > 0 &
                 area_sqft >= 200 & area_sqft <= 10000 &
                 bedrooms >= 1 & bedrooms <= 10 &
                 bathrooms >= 1 & bathrooms <= 10)
houses$city_f <- factor(houses$city)
cat("\nRows after cleaning:", nrow(houses), "\n")
print(table(houses$city))
price_breaks <- quantile(houses$price_lakh, probs = c(0, 1/3, 2/3, 1))
houses$price_band <- cut(houses$price_lakh, breaks = price_breaks,
                         labels = c("Low", "Medium", "High"), include.lowest = TRUE)
area_breaks <- quantile(houses$area_sqft, probs = c(0, 1/3, 2/3, 1))
houses$area_band <- cut(houses$area_sqft, breaks = area_breaks,
                        labels = c("Small", "Mid", "Large"), include.lowest = TRUE)
houses$bed_group <- cut(houses$bedrooms, breaks = c(0, 1, 2, 3, Inf),
                        labels = c("1BHK", "2BHK", "3BHK", "4+BHK"))
num_cols <- c("area_sqft", "bedrooms", "bathrooms", "price_lakh")
houses_z  <- as.data.frame(scale(houses[, num_cols]))
houses_mm <- as.data.frame(lapply(houses[, num_cols], minmax))
cat("\nZ-score check (mean ~ 0, sd = 1):\n")
print(round(sapply(houses_z, function(v) c(mean = mean(v), sd = sd(v))), 3))
cat("Min-max check (range 0 to 1):\n")
print(sapply(houses_mm, range))
write.csv(houses, "data/houses_clean.csv", row.names = FALSE)
price <- houses$price_lakh
cat("\n--- Central tendency ---\n")
cat("Mean:", mean(price), " Median:", median(price), " Mode:", get_mode(round(price)), "\n")
cat("\n--- Dispersion ---\n")
cat("Variance:", var(price), " SD:", sd(price),
    " Range:", range(price), " IQR:", IQR(price), "\n")
cat("\n--- Shape ---\n")
cat("Skewness:", skewness(price), " Kurtosis:", kurtosis(price), "\n")
cat("\n--- Percentiles and five-point summary ---\n")
print(quantile(price, probs = c(0.10, 0.25, 0.50, 0.75, 0.90)))
print(fivenum(price))
print(summary(price))
cat("\n--- Summary by city ---\n")
print(tapply(price, houses$city, summary))
png("outputs/hist_price.png", 800, 600)
hist(price, breaks = 50, col = "steelblue", main = "Distribution of House Price",
     xlab = "Price (lakh)")
dev.off()
png("outputs/hist_log_price.png", 800, 600)
hist(log(price), breaks = 50, col = "darkseagreen", main = "Distribution of log(Price)",
     xlab = "log(Price in lakh)")
dev.off()
png("outputs/boxplot_price_city.png", 800, 600)
boxplot(price ~ houses$city, col = c("tomato", "gold", "skyblue"),
        main = "Price by City", xlab = "City", ylab = "Price (lakh)", outline = TRUE)
dev.off()
png("outputs/bar_city_count.png", 800, 600)
barplot(table(houses$city), col = "orange", main = "Listings per City", ylab = "Count")
dev.off()
png("outputs/pie_price_band.png", 800, 600)
pie(table(houses$price_band), main = "Share of Price Bands",
    col = c("lightgreen", "khaki", "salmon"))
dev.off()
png("outputs/scatter_area_price.png", 800, 600)
plot(houses$area_sqft, price, pch = 20, col = rgb(0, 0, 1, 0.3),
     xlab = "Area (sq ft)", ylab = "Price (lakh)", main = "Area vs Price")
abline(lm(price ~ houses$area_sqft), col = "red", lwd = 2)
dev.off()
cat("\n--- Two-way table: price band x city ---\n")
tab_band_city <- table(houses$price_band, houses$city)
print(tab_band_city)
print(round(prop.table(tab_band_city, margin = 2), 3))
cat("\n--- Covariance matrix ---\n")
print(round(cov(houses[, num_cols]), 2))
cat("\n--- Correlation matrix ---\n")
print(round(cor(houses[, num_cols]), 3))
cat("\n--- Chi-square test: price band vs city ---\n")
chi <- chisq.test(tab_band_city)
print(chi)
cat("H0: price band is independent of city. p-value < 0.05 => reject H0.\n")
set.seed(SEED)
n         <- nrow(houses)
train_idx <- sample(seq_len(n), size = floor(TRAIN_RATIO * n))
train     <- houses[train_idx, ]
test      <- houses[-train_idx, ]
cat("\nTrain rows:", nrow(train), " Test rows:", nrow(test), "\n")
results <- data.frame(Model = character(), Task = character(),
                      RMSE = numeric(), MAE = numeric(), R2 = numeric(),
                      Accuracy = numeric(), stringsAsFactors = FALSE)
add_reg <- function(res, name, actual, pred) {
  if (length(actual) != length(pred)) {
    stop("Regression actual and predicted values must have the same length for ", name)
  }
  rbind(res, data.frame(Model = name, Task = "Regression",
                        RMSE = rmse(actual, pred), MAE = mae(actual, pred),
                        R2 = r_squared(actual, pred), Accuracy = NA))
}
add_cls <- function(res, name, actual, pred) {
  if (length(actual) != length(pred)) {
    stop("Classification actual and predicted values must have the same length for ", name)
  }
  rbind(res, data.frame(Model = name, Task = "Classification",
                        RMSE = NA, MAE = NA, R2 = NA,
                        Accuracy = accuracy(actual, pred)))
}
lm_model <- lm(price_lakh ~ area_sqft + bedrooms + bathrooms + city_f, data = train)
print(summary(lm_model))
lm_pred  <- predict(lm_model, newdata = test)
results  <- add_reg(results, "Linear Regression", test$price_lakh, lm_pred)
png("outputs/lm_actual_vs_pred.png", 800, 600)
plot(test$price_lakh, lm_pred, pch = 20, col = rgb(0, 0, 1, 0.3),
     xlab = "Actual (lakh)", ylab = "Predicted (lakh)", main = "Linear Regression: Actual vs Predicted")
abline(0, 1, col = "red", lwd = 2)
dev.off()
tree_reg <- rpart(price_lakh ~ area_sqft + bedrooms + bathrooms + city_f,
                  data = train, method = "anova")
tree_reg_pred <- predict(tree_reg, newdata = test)
results <- add_reg(results, "Decision Tree", test$price_lakh, tree_reg_pred)
tree_cls <- rpart(price_band ~ area_sqft + bedrooms + bathrooms + city_f,
                  data = train, method = "class")
tree_cls_pred <- predict(tree_cls, newdata = test, type = "class")
results <- add_cls(results, "Decision Tree", test$price_band, tree_cls_pred)
cat("\nDecision tree confusion matrix:\n")
print(table(Actual = test$price_band, Predicted = tree_cls_pred))
png("outputs/decision_tree.png", 1000, 700)
plot(tree_cls, uniform = TRUE, margin = 0.1, main = "Decision Tree (price band)")
text(tree_cls, use.n = TRUE, cex = 0.7)
dev.off()
X <- model.matrix(~ area_sqft + bedrooms + bathrooms + city_f - 1, data = houses)
X_train <- X[train_idx, ]
X_test  <- X[-train_idx, ]
X_train_s <- scale(X_train)
X_test_s  <- scale(X_test, center = attr(X_train_s, "scaled:center"),
                   scale = attr(X_train_s, "scaled:scale"))
k_values <- seq(1, 25, by = 2)
k_acc <- numeric(length(k_values))
for (i in seq_along(k_values)) {
  pred <- knn(X_train_s, X_test_s, cl = train$price_band, k = k_values[i])
  k_acc[i] <- accuracy(test$price_band, pred)
}
best_k <- k_values[which.max(k_acc)]
cat("\nBest K:", best_k, " Accuracy:", max(k_acc), "\n")
png("outputs/knn_k_vs_accuracy.png", 800, 600)
plot(k_values, k_acc, type = "b", pch = 19, xlab = "K", ylab = "Accuracy",
     main = "KNN: choosing K")
dev.off()
knn_pred <- knn(X_train_s, X_test_s, cl = train$price_band, k = best_k)
results  <- add_cls(results, paste0("KNN (K=", best_k, ")"), test$price_band, knn_pred)
print(table(Actual = test$price_band, Predicted = knn_pred))
svm_reg_candidates <- train[complete.cases(
  train[, c("price_lakh", "area_sqft", "bedrooms", "bathrooms", "city_f")]
), ]
svm_reg_train <- svm_reg_candidates[
  sample(nrow(svm_reg_candidates), min(3000, nrow(svm_reg_candidates))),
]
svm_reg <- svm(price_lakh ~ area_sqft + bedrooms + bathrooms + city_f,
               data = svm_reg_train, kernel = "radial", type = "eps-regression",
               na.action = na.omit)
svm_reg_test_idx <- which(complete.cases(
  test[, c("price_lakh", "area_sqft", "bedrooms", "bathrooms", "city_f")]
))
svm_reg_pred <- predict(svm_reg,
                        newdata = test[svm_reg_test_idx, , drop = FALSE],
                        na.action = na.pass)
results <- add_reg(results, "SVM", test$price_lakh[svm_reg_test_idx], svm_reg_pred)
svm_cls_candidates <- train[complete.cases(
  train[, c("price_band", "area_sqft", "bedrooms", "bathrooms", "city_f")]
), ]
svm_cls_train <- svm_cls_candidates[
  sample(nrow(svm_cls_candidates), min(3000, nrow(svm_cls_candidates))),
]
svm_cls <- svm(price_band ~ area_sqft + bedrooms + bathrooms + city_f,
               data = svm_cls_train, kernel = "radial", type = "C-classification",
               na.action = na.omit)
svm_cls_test_idx <- which(complete.cases(
  test[, c("price_band", "area_sqft", "bedrooms", "bathrooms", "city_f")]
))
svm_cls_pred <- predict(svm_cls,
                        newdata = test[svm_cls_test_idx, , drop = FALSE],
                        na.action = na.pass)
results <- add_cls(results, "SVM", test$price_band[svm_cls_test_idx], svm_cls_pred)
cat("\nSVM classification confusion matrix (complete test rows):\n")
print(table(Actual = test$price_band[svm_cls_test_idx], Predicted = svm_cls_pred))
cat("\n================ MODEL COMPARISON ================\n")
results[, c("RMSE", "MAE", "R2", "Accuracy")] <-
  round(results[, c("RMSE", "MAE", "R2", "Accuracy")], 3)
print(results)
write.csv(results, "outputs/model_comparison.csv", row.names = FALSE)
km_data <- scale(houses[, num_cols])
set.seed(SEED)
wss <- numeric(8)
for (k in 1:8) wss[k] <- kmeans(km_data, centers = k, nstart = 10)$tot.withinss
png("outputs/kmeans_elbow.png", 800, 600)
plot(1:8, wss, type = "b", pch = 19, xlab = "Number of clusters (K)",
     ylab = "Total within-cluster SS", main = "Elbow Plot")
dev.off()
set.seed(SEED)
km <- kmeans(km_data, centers = 3, nstart = 25)
houses$cluster <- factor(km$cluster)
cat("\nCluster sizes:\n"); print(table(houses$cluster))
cat("\nAverage values per cluster:\n")
cluster_means <- aggregate(houses[, num_cols],
                           by = list(cluster = houses$cluster), FUN = mean)
cluster_means[, num_cols] <- round(cluster_means[, num_cols], 2)
print(cluster_means)
cat("\nCluster x city:\n"); print(table(houses$cluster, houses$city))
set.seed(SEED)
h_idx <- sample(nrow(km_data), 500)
d  <- dist(km_data[h_idx, ])
hc <- hclust(d, method = "ward.D2")
hc_groups <- cutree(hc, k = 3)
png("outputs/dendrogram.png", 1200, 700)
plot(hc, labels = FALSE, main = "Hierarchical Clustering (Ward)", xlab = "", sub = "")
rect.hclust(hc, k = 3, border = 2:4)
dev.off()
cat("\nHierarchical groups x city (500-row sample):\n")
print(table(hc_groups, houses$city[h_idx]))
tx_df <- data.frame(city = houses$city_f,
                    price_band = houses$price_band,
                    area_band = houses$area_band,
                    bedrooms = houses$bed_group)
trans <- as(tx_df, "transactions")
cat("\n--- Frequent item sets ---\n")
itemsets <- apriori(trans, parameter = list(supp = 0.05, target = "frequent itemsets"))
inspect(head(sort(itemsets, by = "support"), 10))
cat("\n--- Association rules ---\n")
rules <- apriori(trans, parameter = list(supp = 0.05, conf = 0.6))
if (length(rules) > 0) inspect(head(sort(rules, by = "lift"), 10))
pca <- prcomp(houses[, num_cols], scale. = TRUE)
print(summary(pca))
png("outputs/pca_scree.png", 800, 600)
screeplot(pca, type = "lines", main = "PCA Scree Plot")
dev.off()
band_col <- c(Low = "green3", Medium = "orange", High = "red")[as.character(houses$price_band)]
png("outputs/pca_pc1_pc2.png", 800, 600)
plot(pca$x[, 1], pca$x[, 2], pch = 20, col = adjustcolor(band_col, alpha.f = 0.4),
     xlab = "PC1", ylab = "PC2", main = "PCA: PC1 vs PC2 by price band")
legend("topright", legend = c("Low", "Medium", "High"),
       col = c("green3", "orange", "red"), pch = 20)
dev.off()
cat("\nDone. Plots are in outputs/, cleaned data in data/, comparison in outputs/model_comparison.csv\n")
