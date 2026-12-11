# House Price Prediction & Analysis

An R-based real-estate analytics project that explores and predicts residential property prices using **1,500 listings from Delhi, Mumbai, and Bangalore**. The project combines data preprocessing, exploratory data analysis, statistical testing, supervised machine learning, clustering, association-rule mining, and Principal Component Analysis (PCA).

> The analysis is intended for learning and exploratory purposes. Model predictions are estimates based on the available dataset, not guaranteed market valuations.

## Project at a Glance

| Item | Details |
|---|---|
| Domain | Real-estate analytics |
| Language | R |
| Dataset | 1,500 property listings |
| Cities | Delhi, Mumbai, Bangalore |
| Input format | CSV |
| Main tools | R, RStudio, R Markdown |
| Analysis outputs | Cleaned CSV, model comparison CSV, PNG charts, HTML report |

## Contents

- [Overview](#overview)
- [Objectives](#objectives)
- [Dataset](#dataset)
- [Technologies and Packages](#technologies-and-packages)
- [Methodology](#methodology)
- [Machine Learning Techniques](#machine-learning-techniques)
- [Visualizations](#visualizations)
- [House Price Predictor Demo](#house-price-predictor-demo)
- [Model Results](#model-results)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Generated Outputs](#generated-outputs)
- [Limitations](#limitations)
- [Future Improvements](#future-improvements)
- [Contributors](#contributors)

## Overview

Property prices are influenced by several characteristics, including location, area, bedrooms, and bathrooms. This project analyses property listings from three major Indian cities to understand how these attributes relate to price and to compare different approaches for estimating property values.

The analysis is implemented through two alternative entry points:

- `house_price_analysis.R` — runs the standalone analysis and saves results to output folders.
- `House_Price_Analysis.Rmd` — runs the analysis in an R Markdown document and can be knitted into an HTML report.

Both use the combined dataset at `data/raw/All_Cities.csv`.

## Objectives

- Combine and standardize property listings from the three cities.
- Clean inconsistent values, convert price units, handle missing values, and filter implausible records.
- Calculate descriptive statistics and compare price distributions across cities.
- Explore relationships between price, area, bedrooms, bathrooms, and city.
- Build regression models to estimate property prices.
- Classify listings into Low, Medium, and High price bands.
- Apply clustering, association-rule mining, and PCA to explore patterns in the dataset.
- Compare model performance using appropriate evaluation metrics.

## Dataset

The combined dataset contains **1,500 listings**, with 500 listings from each city.

| Attribute | Description |
|---|---|
| `city` | City of the property: Delhi, Mumbai, or Bangalore |
| `price` | Listing price in the source data |
| `area_sqft` | Property area in square feet |
| `bedrooms` | Number of bedrooms |
| `bathrooms` | Number of bathrooms |
| `location` | Locality of the listing |
| `furnishing` | Furnishing status, where available |

### Preprocessing

The project standardizes prices to lakh rupees, converts area ranges to their mean values, extracts numeric bedroom counts from text such as `3 BHK`, and fills missing bathroom values using city-level or overall medians. Implausible records are filtered using the project's area, bedroom, bathroom, and price checks.

Derived fields include:

- `price_lakh` — standardized property price in lakh rupees.
- `city_f` — city represented as a categorical factor.
- `price_band` — Low, Medium, or High price category.
- `area_band` — Small, Mid, or Large area category.
- `bed_group` — bedroom groups such as 1BHK, 2BHK, 3BHK, and 4+BHK.

The report notes that all 1,500 listings were retained after the stated plausibility checks. The bathroom field originally contained 518 missing values, including all 500 Mumbai listings.

## Technologies and Packages

| Technology / Package | Purpose |
|---|---|
| R | Data preparation, statistics, modelling, and visualization |
| RStudio | Development environment |
| Base R Graphics | Histograms, box plots, bar charts, pie charts, and scatter plots |
| `e1071` | Support Vector Machines, skewness, and kurtosis |
| `rpart` | Regression and classification decision trees |
| `class` | K-Nearest Neighbours classification |
| `arules` | Apriori association-rule mining |
| `knitr` and `rmarkdown` | Generate the HTML analysis report |

## Methodology

The project follows this workflow:

1. Load the combined CSV dataset and inspect its structure and missing values.
2. Standardize price units and preprocess area, bedroom, and bathroom fields.
3. Generate descriptive statistics, visualizations, correlation analysis, and a chi-square test.
4. Split the data into **80% training** and **20% testing** sets using a reproducible random seed.
5. Train and evaluate regression and classification models.
6. Apply K-means, hierarchical clustering, association rules, and PCA.
7. Export cleaned data, model comparisons, charts, and the report.

### Analysis workflow

![Project workflow](assets/workflow.png)

## Machine Learning Techniques

### Supervised learning

**Regression — predict house price**
- Linear Regression
- Decision Tree Regression
- Support Vector Machine (SVM) Regression

Regression models are evaluated using RMSE, MAE, and R².

**Classification — predict price band**
- Decision Tree Classification
- K-Nearest Neighbours (KNN)
- SVM Classification

The target classes are Low, Medium, and High. Classification is evaluated using accuracy and confusion matrices. The best K for KNN was selected using a validation split.

### Unsupervised learning

- **K-means clustering:** groups listings into three clusters based on standardized numeric attributes.
- **Hierarchical clustering:** explores nested similarity patterns using Ward's method on a sample of 500 listings.
- **Association-rule mining:** uses the Apriori algorithm to identify frequent combinations of city, price band, area band, and bedroom group.
- **Principal Component Analysis:** reduces the numeric feature space and visualizes the first two principal components.

## Visualizations

The following figures are generated from the project analysis and included here as illustrative outputs.

### Exploratory data analysis

| Price distribution | Log-price distribution |
|---|---|
| ![Price distribution](assets/price_distribution.png) | ![Log price distribution](assets/log_price_distribution.png) |

| Price by city | Listings by city |
|---|---|
| ![Price by city](assets/price_by_city.png) | ![Listings by city](assets/listings_by_city.png) |

![Price band distribution](assets/price_band_distribution.png)

![Area versus price](assets/area_vs_price.png)

### Model and dimensionality-reduction outputs

| Actual vs predicted | Decision tree |
|---|---|
| ![Linear regression actual vs predicted](assets/linear_regression_actual_vs_predicted.png) | ![Decision tree](assets/decision_tree_price_band.png) |

| K selection | K-means elbow plot |
|---|---|
| ![KNN K selection](assets/knn_k_selection.png) | ![K-means elbow](assets/kmeans_elbow.png) |

| Hierarchical clustering | PCA scree plot |
|---|---|
| ![Hierarchical clustering dendrogram](assets/hierarchical_clustering_dendrogram.png) | ![PCA scree plot](assets/pca_scree_plot.png) |

![PCA plot by price band](assets/pca_by_price_band.png)

## House Price Predictor Demo

The project also includes a user-facing **House Price Predictor** interface. Users can select a city and locality, enter the number of bedrooms and property area, choose furnishing where supported, and request an estimated property price.

### Delhi example

Example inputs: **Delhi · Dwarka · 2 bedrooms · 100 m² · Unfurnished**.

### Mumbai example

Example inputs: **Mumbai · Chembur · 4 bedrooms · 200 m²**. The interface indicates that furnishing data is available only for Delhi and is therefore not used for this Mumbai estimate.

### Bangalore example

Example inputs: **Bangalore · Indiranagar · 7 bedrooms · 900 m²**. Furnishing data is only available for Delhi and is not used for this estimate.

Displayed estimate: **₹11.57 crore**, with a likely range of **₹10.07–₹13.08 crore**.

![House Price Predictor showing the Bangalore estimate](assets/predictor_bangalore.png)

![Second capture of the same Bangalore predictor output](assets/predictor_bangalore_2.png)

> **About the displayed estimates:** These are example outputs shown by the predictor interface, not guaranteed property valuations. The interface describes its prediction model as a log-price model using location, log(area), bedrooms, and a furnishing effect, fitted in R on approximately 1,490 listings. Its displayed test R² and typical error are specific to that predictor model; they should not be confused with the separate regression-model comparison results reported below.

## Model Results

The following values are taken from the project's report and its model-comparison output. Regression errors are in **lakh rupees**.

### Regression

| Model | RMSE ↓ | MAE ↓ | R² ↑ |
|---|---:|---:|---:|
| Linear Regression | 103.782 | 67.246 | 0.598 |
| Decision Tree | **101.032** | 68.300 | **0.619** |
| SVM | 106.356 | **62.976** | 0.578 |

The Decision Tree achieved the lowest RMSE and highest R². SVM achieved the lowest MAE.

### Classification

| Model | Accuracy ↑ |
|---|---:|
| Decision Tree | **0.680 (68.0%)** |
| SVM | 0.677 (67.7%) |
| KNN (K = 13) | 0.643 (64.3%) |

Decision Tree and SVM performed similarly on the test set. The report notes that the Medium price band was the hardest class to distinguish.

### Selected findings

- Mean property price: approximately **₹203.33 lakh**.
- Median property price: approximately **₹161.98 lakh**.
- Median price by city: Mumbai **₹293.01 lakh**, Delhi **₹154.81 lakh**, and Bangalore **₹92.13 lakh**.
- Correlation between price and area: **0.422**.
- Correlation between price and bedrooms: **0.405**.
- Correlation between area and bedrooms: **0.951**.

These are associations in this dataset and should not be interpreted as proof of causation.

## Project Structure

The report identifies the following main files and output locations. Adapt this tree if your repository uses a different layout.

```text
House-Price-Prediction-Analysis/
├── data/
│   ├── raw/
│   │   └── All_Cities.csv
│   └── houses_clean.csv
├── outputs/
│   ├── model_comparison.csv
│   └── *.png
├── assets/
│   ├── workflow.png
│   ├── predictor_bangalore.png
│   ├── predictor_bangalore_2.png
│   └── analysis charts (*.png)
├── house_price_analysis.R
├── house_price_prediction.R  # if included in this repository
├── model.json               # generated predictor coefficients, if included
├── House_Price_Analysis.Rmd
├── House_Price_Analysis.html
└── README.md
```

## Getting Started

### Prerequisites

- R installed on your system.
- RStudio recommended.
- The project dataset available at `data/raw/All_Cities.csv`.

### Install required packages

Run the following in the R console:

```r
install.packages(c(
  "e1071",
  "rpart",
  "class",
  "arules",
  "knitr",
  "rmarkdown"
))
```

### Run the standalone analysis

Open the project directory in RStudio and run:

```r
source("house_price_analysis.R")
```

### Generate the HTML report

Open `House_Price_Analysis.Rmd` in RStudio and select **Knit**, or run:

```r
rmarkdown::render("House_Price_Analysis.Rmd")
```

Make sure the working directory is the project root and the CSV file is present at the expected path.

## Generated Outputs

Depending on the entry point used, the project generates:

- `data/houses_clean.csv` — cleaned and derived dataset.
- `outputs/model_comparison.csv` — regression and classification model metrics.
- `outputs/*.png` — statistical charts and analysis visualizations.
- `House_Price_Analysis.html` — knitted HTML report.
- Clustering, association-rule, and PCA results.

## Limitations

- The dataset covers only 1,500 listings from three cities and may not represent the wider real-estate market.
- The models use a limited set of predictors; locality, building age, floor, amenities, and market conditions are not included.
- All Mumbai bathroom values were imputed because the source data did not provide them, limiting the usefulness of this feature.
- Area and bedrooms are highly correlated (0.951), which affects interpretation of individual regression coefficients.
- Prices are strongly right-skewed.
- Evaluation uses one train-test split, so results may vary with a different split.
- The analysis identifies associations and does not establish causal relationships.
- The dataset is static and must be updated manually before new listings can be analysed.

## Future Improvements

- Connect the analysis to a live database or property-listing API.
- Add locality, property age, floor, parking, amenities, and nearby facilities as features.
- Compare Random Forest, Gradient Boosting, Ridge, and Lasso models.
- Explore log-price modelling and k-fold cross-validation.
- Tune model hyperparameters more extensively.
- Build an interactive dashboard using Shiny.
- Develop a user-facing price estimation form and deploy the application online.
- Add time-based analysis using listings collected over multiple periods.

## Contributors

- **Yash Parashar**
- **Varenya Shivpuri**
- **Hemant Panwar**

---

**Academic Project:** R Programming (CSN341)  
**Institution:** DIT University, Dehradun
