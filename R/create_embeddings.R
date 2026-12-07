#' Train word embeddings from a corpus
#'
#' This function trains GloVe-based word embeddings for individual speakers
#' using a bootstrapping procedure on a \code{quanteda::tokens} object.
#'
#' @param corpus A tokenized quanteda corpus. Defaults to \code{corpus_ITA}.
#' @param model_name A custom name to label your saved models.
#' @param country A string indicating the country (used in folder structure).
#' @param speaker_party The docvar indicating actor name.
#' @param year_var The name of the docvar containing the year (as an integer or
#'   coercible to integer). Defaults to \code{"year"}.
#' @param num_bootstraps Number of bootstrap samples per year.
#' @param window_size The size of the context window.
#' @param drop_parties A vector of actors to exclude.
#' @param min_docs Minimum number of documents required per year.
#' @param output_dir Path to the directory for storing models (relative to working directory).
#' @param learning_rate Learning rate for GloVe optimisation. Defaults to
#'   \code{0.15}, as in the paper. Lower values (e.g. \code{0.05}) help when
#'   training stops with a "cost is too big" error.
#' @param x_max Maximum co-occurrence count for GloVe weighting. Defaults to
#'   \code{10}, as in the paper.
#' @return Saves RDS files with word embeddings; returns nothing.
#' @import quanteda
#' @importFrom text2vec GlobalVectors
#' @importFrom tools file_path_sans_ext
#' @importFrom utils data
#' @importFrom crayon blue red yellow
#' 
#' @details
#' By default the function uses \code{\link{corpus_ITA}}, a sample of Italian
#' parliamentary speeches shipped with the package. For other data, supply your
#' own tokens object.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Italian sample corpus with the default settings
#' train_word_embeddings()
#'
#' # Your own tokens object
#' train_word_embeddings(corpus = your_tokens_object, country = "Austria")
#' }

train_word_embeddings <- function(
    corpus = illibindex::corpus_ITA,
    model_name = "model1",
    country = "Italy",
    speaker_party = "Speaker_party",
    year_var = "year",
    num_bootstraps = 100,
    window_size = 10,
    drop_parties = c("RE"),
    min_docs = 50,
    output_dir = "./models_wordembeddings/",
    learning_rate = 0.15,
    x_max = 10
) {
  
  # ---- Validate corpus (tokens only) ----
  if (!inherits(corpus, "tokens")) {
    stop(
      "`corpus` must be a quanteda::tokens object.\n",
      "If you want to use a data.frame, please tokenize it first.",
      call. = FALSE
    )
  }
  
  # ---- Optional safety check ----
  if (quanteda::ndoc(corpus) == 0) {
    stop("The tokens object contains no documents.", call. = FALSE)
  }
  
  # ---- Output directory ----
  if (!is.null(output_dir)) {
    dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  }
  
  corpus_all <- corpus
  docvars(corpus_all, "actor_name") <- docvars(corpus_all, speaker_party)

  # Filter actors
  actors <- na.omit(unique(docvars(corpus_all, "actor_name")))
  actors <- actors[!(actors %in% drop_parties)]

  # Get unique years
  docvars(corpus_all, "year") <- as.integer(docvars(corpus_all, year_var))
  years <- sort(unique(docvars(corpus_all, "year")))

  # Create output directory
  dir_path <- file.path(output_dir, country, paste0(model_name, "_years"))
  if (!dir.exists(dir_path)) dir.create(dir_path, recursive = TRUE)

  set.seed(1999)

  for (name in actors) {
    corpus <- tokens_subset(corpus_all, actor_name == name)

    for (y in years) {
      cat(crayon::red("for year", y, "... "))
      corpusY <- tokens_subset(corpus, year == y)

      if (length(corpusY) < min_docs) {
        cat(crayon::red("Skipping year", y, "due to insufficient documents.\n"))
        next
      }

      # Minimal pruning
      dfm <- quanteda::dfm(corpusY)
      keep <- featnames(dfm)[quanteda::featfreq(dfm) >= 5]
      corpusY <- tokens_keep(corpusY, keep)

      # Train bootstrapped word embedding models
      bootstrapped_samples <- vector("list", num_bootstraps)
      for (i in 1:num_bootstraps) {
        cat(crayon::blue("bootstrap", i, "... "))
        bootstrapped_corpus <- sample(corpusY, replace = TRUE)
        fcm <- fcm(bootstrapped_corpus, context = "window", count = "weighted",
                   weights = 1 / (1:window_size), tri = TRUE, window = window_size)

        glove <- GlobalVectors$new(rank = 50, x_max = x_max, learning_rate = learning_rate)
        wv_main <- glove$fit_transform(fcm, n_iter = 10, convergence_tol = 0.01, n_threads = 16)
        wv_context <- glove$components
        word_vectors <- wv_main + t(wv_context)

        bootstrapped_samples[[i]] <- word_vectors
      }

      # Save model
      file_name <- paste0("wordvecs_", name, "_", y, ".rds")
      saveRDS(bootstrapped_samples, file = file.path(dir_path, file_name))
    }
  }
}
