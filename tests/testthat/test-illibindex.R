test_that("the example dictionary matches the stems in the sample corpus", {
  expect_named(illibindex::dictionaries, "immigration")
  utils::capture.output(
    dict <- process_dictionary(which = "immigration")
  )
  vocab <- unique(unlist(as.list(illibindex::corpus_ITA), use.names = FALSE))
  expect_true(all(dict$terms %in% vocab))
})

test_that("training uses the paper's defaults", {
  expect_equal(formals(train_word_embeddings)$x_max, 10)
  expect_equal(formals(train_word_embeddings)$learning_rate, 0.15)
})

test_that("train, score, save and plot work together", {
  skip_on_cran()

  small <- quanteda::tokens_subset(
    illibindex::corpus_ITA,
    year == 2018 & Speaker_party == "PD"
  )
  models <- tempfile("models")
  other_models <- tempfile("models")
  out <- tempfile("results")

  train <- function(dir, ...) {
    utils::capture.output(
      train_word_embeddings(corpus = small, num_bootstraps = 1,
                            output_dir = dir, ...)
    )
    readRDS(file.path(dir, "Italy", "model1_years", "wordvecs_PD_2018.rds"))
  }
  first <- train(models)
  slower <- train(other_models, learning_rate = 0.05)
  # learning_rate has to reach GloVe
  expect_false(identical(first, slower))

  utils::capture.output(
    results <- suppressWarnings(
      calc_cosSim(embeddings_path = models, save = TRUE, output_dir = out)
    )
  )
  average <- subset(results$immigration, word == "AVERAGE")
  expect_equal(average$Party, "PD")
  expect_true(is.finite(average$mean))

  # saved results are found again, without falling back on the demo data
  expect_no_message(saved <- plot_libVillib_wordfacet(output_dir = out))
  expect_equal(as.character(unique(saved$data$Party)), "PD")

  # a user-supplied dictionary
  climate <- data.frame(
    country = "all",
    term = c("climate", NA, NA),
    climate_liberal = c("renewable", "sustain", "protect"),
    climate_illiberal = c("hoax", "expensive", "burden")
  )
  utils::capture.output(
    custom <- suppressWarnings(
      calc_cosSim(which = "climate", dataset = list(climate = climate),
                  embeddings_path = models)
    )
  )
  expect_true("AVERAGE" %in% custom$climate$word)
})

test_that("the plots fall back on the demo data", {
  expect_message(
    plot_libVillib_wordfacet(output_dir = tempfile()),
    "demo_cossim_IT"
  )
  expect_s3_class(plot_libVillib_time(), "ggplot")
})
