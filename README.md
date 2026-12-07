
<!-- README.md is generated from README.Rmd. Please edit that file -->

# illibindex

<!-- badges: start -->

[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

## Overview

**illibindex** measures liberal and illiberal rhetoric in political
discourse using word embeddings and cosine similarity. The package helps
researchers quantify how political actors position themselves on policy
issues by comparing their language to predefined liberal and illiberal
vocabularies.

### Key Features

- 📚 **Example dictionary** for immigration, and support for your own
  dictionaries
- 🧠 **Word embedding training** using GloVe with bootstrap resampling
- 📊 **Cosine similarity analysis** to measure ideological positioning
- 🎯 **Working defaults** based on a small Italian sample

## Installation

Install the development version from GitHub:

``` r
# install.packages("devtools")
devtools::install_github("FraWagner/illibindex")
```

## Quick Example

``` r
library(illibindex)

# Load the demo cosine similarity results
data(demo_cossim_IT)
```

## Working with Dictionaries

The package includes the immigration dictionary as an example. It is the
default of `calc_cosSim()`:

``` r
library(illibindex)

# Load built-in dictionaries
data(dictionaries)

# The example dictionary
names(dictionaries)

# View immigration-related terms
dictionaries$immigration$term

# Liberal and illiberal words for one term
invisible(capture.output(
  immigration <- process_dictionary(dictionaries, "immigration")
))
immigration$liberal$immigra
immigration$illiberal$immigra
#> [1] "immigration"
#> [1] "immigra" "asylum"  "border"  "migrat"  "migrant" NA        NA       
#> [1] "inclusiv"    "diversity"   "acceptance"  "human_right" "humanity"   
#> [6] "inclusion"  
#> [1] "illegal"   "terror"    "threat"    "invasion"  "intrusion"
```

## Visualizing Results

Using the demo data, we can visualize how political parties position
themselves:

``` r
library(illibindex)

# Load demo results
data(demo_cossim_IT)

# Use the built-in plotting function
plot_libVillib_wordfacet()
#> No results file found at ./models_cosSim_ci/Italy/model1/results_immigration.rds. Using demo_cossim_IT.
```

<img src="man/figures/README-visualization-1.png" width="100%" />

## Understanding the Scores

**Liberal-Illiberal (LibIllib) Score:** - Calculated as:
`liberal_similarity - illiberal_similarity` - **Positive values**:
Actor’s language closer to liberal vocabulary - **Negative values**:
Actor’s language closer to illiberal vocabulary - **Near zero**: Neutral
or ambiguous positioning

**Individual Dimensions:** - `liberal`: Mean cosine similarity to
liberal terms - `illiberal`: Mean cosine similarity to illiberal terms -
`LibIllib`: The difference score (main measure of interest)

## Full Workflow

Every step has a default based on the Italian sample, so you can run the
whole workflow as it is and then swap in your own data. Training 100
bootstraps per party and year takes a while; set `num_bootstraps` lower
for a first try.

### Step 1: Prepare Your Data

``` r
# The sample corpus: a tokenized, stemmed quanteda object
data(corpus_ITA)
head(corpus_ITA)
```

Your own corpus needs to be a `quanteda::tokens` object with a document
variable for the party (`Speaker_party`) and one for the year (`year`).
Preprocess and stem it so that it contains the terms of your dictionary
(for example `immigra`). The package does not do this step; see the
[replication materials](https://doi.org/10.7910/DVN/WKNNKK).

### Step 2: Train Word Embeddings

``` r
# One set of bootstrapped GloVe embeddings per party and year
train_word_embeddings(
  corpus         = corpus_ITA,
  country        = "Italy",
  model_name     = "model1",
  output_dir     = "models_wordembeddings",
  num_bootstraps = 100,
  window_size    = 10
)
```

### Step 3: Calculate Cosine Similarity

``` r
# embeddings_path is the output_dir used in training
results <- calc_cosSim(
  country         = "Italy",
  model           = "model1",
  which           = "immigration",
  embeddings_path = "models_wordembeddings",
  save            = TRUE,
  output_dir      = "models_cosSim_ci"
)

# View results
head(results$immigration)
```

### Step 4: Plot

``` r
# Plot the results in memory ...
plot_libVillib_wordfacet(results = results)
plot_libVillib_time(results)

# ... or load the saved results from disk
plot_libVillib_wordfacet(output_dir = "models_cosSim_ci")
```

## Advanced Usage

### Custom Dictionaries

You can create your own dictionaries following the package format.
Column names give the terms (`climate_liberal` and `climate_illiberal`
belong to the term `climate`), and the words must match the stemmed
tokens in your corpus:

``` r
# Create a custom dictionary data frame
custom_dict <- data.frame(
  country = "all",
  term = c("climate", NA, NA),
  climate_liberal = c("renewable", "sustain", "protect"),
  climate_illiberal = c("hoax", "expensive", "burden"),
  stringsAsFactors = FALSE
)

# Score it with the embeddings from Step 2
climate_results <- calc_cosSim(
  which   = "climate",
  dataset = list(climate = custom_dict)
)
```

## Data Included

The package includes example data. The corpus is a small sample to keep
the package size down.

- **`dictionaries`**: Liberal and illiberal word lists for immigration
- **`corpus_ITA`**: Sample of Italian parliamentary speeches (FdI and
  PD, 2018–2022)
- **`demo_cossim_IT`**: Pre-computed cosine similarity results for that
  sample

``` r
# See what data is available
data(package = "illibindex")
```

## Citation

If you use this package in your research, please cite the paper:

> Schafer, D., Wagner, F., & Yavuz, M. (forthcoming). Measuring
> Varieties of Illiberalism: A Word Embedding Approach to Ideological
> Scaling. *Political Science Research and Methods*.

and the package:

    Wagner, F., Schafer, D., & Yavuz, M. illibindex: Creates (il)liberalism scale.
    R package version 0.0.0.9000. https://github.com/FraWagner/illibindex

## Related Work

This package implements methods for measuring ideological positioning
using word embeddings. For theoretical background and validation, see:

- [Replication data for “Measuring Varieties of Illiberalism: A Word
  Embedding Approach to Ideological
  Scaling”](https://doi.org/10.7910/DVN/WKNNKK)
- [“Opposition to Government and Back: How Illiberal Parties Shape
  Immigration Discourse and Party
  Competition”](https://www.cogitatiopress.com/politicsandgovernance/article/view/9609)

## Contributing

Contributions are welcome! Please feel free to:

- Report bugs or request features via [GitHub
  Issues](https://github.com/FraWagner/illibindex/issues)
- Submit pull requests
- Suggest improvements to the example dictionary

## License

GPL-3

------------------------------------------------------------------------
