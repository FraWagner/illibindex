#' Plot Average Similarity Over Time by Party
#'
#' @param results A results object from \code{calc_cosSim()}. Defaults to the
#'   packaged Italian sample, \code{\link{demo_cossim_IT}}.
#' @param which The name of the policy dimension to plot (e.g. \code{"immigration"}).
#' @param dimension Which dimension to plot. Only the \code{"AVERAGE"} rows are
#'   plotted, and \code{calc_cosSim()} computes these for \code{"LibIllib"}
#'   (default) only.
#'
#' @return A ggplot object.
#' @export
#' @examples
#' plot_libVillib_time()
#' @importFrom ggplot2 ggplot aes geom_line geom_ribbon geom_hline theme_bw theme
#'   element_text scale_x_continuous labs
#' @importFrom dplyr filter group_by summarise mutate
plot_libVillib_time <- function(
    results = illibindex::demo_cossim_IT,
    which = "immigration",
    dimension = "LibIllib"
) {
  # Only the LibIllib score has AVERAGE rows
  dimension <- match.arg(dimension, "LibIllib")

  # Accept either a list (output of calc_cosSim) or a plain data frame
  if (is.list(results) && !is.data.frame(results)) {
    df <- results[[which]]
    if (is.null(df)) {
      stop("`results` has no element named '", which, "'.", call. = FALSE)
    }
  } else {
    df <- results
  }

  # Rename mean/lowerci/upperci if coming straight from calc_cosSim
  if ("mean" %in% names(df)) {
    df <- df %>%
      dplyr::rename(Similarity = "mean", lower = "lowerci", upper = "upperci")
  }

  plot_data <- df %>%
    dplyr::filter(
      dimension == !!dimension,
      word == "AVERAGE",
      !is.na(Similarity)
    ) %>%
    dplyr::mutate(Time = as.integer(.data$Time))

  plot_data %>%
    ggplot2::ggplot(ggplot2::aes(
      x = .data$Time, y = Similarity,
      colour = Party, fill = Party, group = Party
    )) +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), alpha = 0.15, colour = NA) +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::geom_hline(yintercept = 0, linetype = "dashed", colour = "grey60") +
    ggplot2::scale_x_continuous(breaks = scales::pretty_breaks()) +
    ggplot2::labs(
      x = "Year", y = "Lib-Illib score",
      title = paste("Average", which, "score over time"),
      colour = "Party", fill = "Party"
    ) +
    ggplot2::theme_bw() +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
}


#' Plot Similarity Scores for Words in a Political Context
#' 
#' @param country Character string specifying the country.
#' @param model Character string specifying the model identifier.
#' @param results Optional. A results object from calc_cosSim(). If NULL,
#'   will attempt to load from file or use demo_cossim_IT as fallback.
#' @param use_demo Logical. If TRUE and no results file found, use demo_cossim_IT.
#'   Default is TRUE.
#' @param which Name of the dictionary whose saved results should be loaded when
#'   \code{results} is NULL.
#' @param output_dir The \code{output_dir} used in \code{calc_cosSim(save = TRUE)},
#'   searched when \code{results} is NULL.
#'
#' @details Scores and interval bounds are averaged across all time periods in
#'   the results. Use \code{\link{plot_libVillib_time}()} for change over time.
#'
#' @return A ggplot object.
#' @examples
#' # Falls back on the Italian sample if you have no saved results
#' plot_libVillib_wordfacet()
#'
#' @export
#' @importFrom ggplot2 ggplot aes geom_point geom_linerange geom_hline facet_wrap theme_bw theme element_text position_dodge
#' @importFrom dplyr mutate %>% group_by summarise
#' @importFrom stats sd
#' @importFrom forcats fct_relevel fct_reorder
plot_libVillib_wordfacet <- function(
    country = "Italy", 
    model = "model1",
    results = NULL,
    use_demo = TRUE,
    which = "immigration",
    output_dir = "./models_cosSim_ci"
) {

  # If results not provided, try to load from file or use demo
  if (is.null(results)) {
    dir_path <- file.path(output_dir, country, model)
    # calc_cosSim() writes .rds; .RData files are also accepted
    rds_file <- file.path(dir_path, paste0("results_", which, ".rds"))
    rdata_file <- file.path(dir_path, paste0("results_", which, ".RData"))

    if (file.exists(rds_file)) {
      df_results <- readRDS(rds_file)[[1]]
    } else if (file.exists(rdata_file)) {
      env <- new.env()
      objs <- load(rdata_file, envir = env)
      df_results <- get(objs[1], envir = env)
    } else if (use_demo) {
      message("No results file found at ", rds_file, ". Using demo_cossim_IT.")
      df_results <- illibindex::demo_cossim_IT[[1]]
    } else {
      stop("No results file found at ", rds_file, " and use_demo = FALSE.",
           call. = FALSE)
    }
  } else {
    # Use provided results
    if (is.list(results) && !is.data.frame(results)) {
      df_results <- results[[1]]
    } else {
      df_results <- results
    }
  }
  
  # Ensure consistent column names
  if (!all(c("Similarity", "dimension", "Policy", "Party", "Time", "word") %in% names(df_results))) {
    # Try to rename if columns exist but have different names
    if (all(c("mean", "sd", "lowerci", "upperci", "dimension", "Policy", "Party", "Time", "word") %in% names(df_results))) {
      colnames(df_results)[colnames(df_results) == "mean"] <- "Similarity"
      colnames(df_results)[colnames(df_results) == "lowerci"] <- "lower"
      colnames(df_results)[colnames(df_results) == "upperci"] <- "upper"
    } else {
      stop("Results data frame does not have expected column names.")
    }
  }
  
  # Filter and aggregate data
  plot_data <- df_results %>%
    dplyr::filter(dimension == "LibIllib") %>%
    dplyr::group_by(Party, word) %>%
    dplyr::summarise(
      Similarity = mean(Similarity, na.rm = TRUE),
      lower = mean(lower, na.rm = TRUE),
      upper = mean(upper, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    mutate(
      word = as.factor(word),
      word = fct_relevel(word, "AVERAGE"),
      word = fct_reorder(word, as.numeric(word == "AVERAGE"), .desc = TRUE)
    )
  
  # Generate the plot
  plot <- plot_data %>%
    ggplot(aes(x = reorder(Party, Similarity), y = Similarity, color = Party)) +
    geom_point(position = position_dodge(width = 0.4)) +
    geom_linerange(aes(ymin = lower, ymax = upper), position = position_dodge(width = 0.4)) +
    geom_hline(yintercept = 0, linetype = "dashed", color = "grey80") +
    facet_wrap(~word) +
    theme_bw() +
    theme(axis.text.x = element_text(angle = 45, hjust = 1))
  
  return(plot)
}