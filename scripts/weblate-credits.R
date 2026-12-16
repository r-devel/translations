# Get the translators' credits of a Weblate project for a time period, with the
# Weblate API, and format them as a Markdown list, by language, e.g. to paste
# in a GitHub issue or in an email to R Core.
#
# This is the same information as "Reports" > "Credits" in the Weblate
# interface (https://translate.rx.studio/projects/r-project/#reports).
#
# This needs a Weblate API token. Copy your token from
# https://translate.rx.studio/accounts/profile/#api and save it as
# WEBLATE_TOKEN in your .Renviron file (e.g. with usethis::edit_r_environ()),
# then restart R.
#
# Run from the root of the repository.
# Uses packages httr, purrr, markdown

# Parameters: change before running ------------------------------------------

project <- "r-project" # or "the-r-project-recommended-packages"
# a single component (e.g. "nlme-r-files"), or NULL for the whole project
component <- NULL
start_date <- "2026-09-03" # e.g. the date of the last patch
end_date <- as.character(Sys.Date()) # or the day that the components were locked


# include the translators' emails, as in the report from the Weblate interface?
# (set to FALSE for a public list, e.g. a GitHub issue)
include_email <- TRUE

# Optional: path to the clone where you applied the patch with `git apply`
# (e.g. "~/Documents/r-svn"), to print the git commands with one commit per
# language. NULL to skip.
repo_path <- NULL

# Checking if the Weblate Token is set:
if (Sys.getenv("WEBLATE_TOKEN") == "") {
  stop(
    "WEBLATE_TOKEN is not set."
  )
}

# Get the credits from the Weblate API -----------------------------------------

fetch_credits_raw <- function(project, component, start_date, end_date) {
  # API endpoint for this project or component, e.g.
  # https://translate.rx.studio/api/projects/r-project/credits/
  # https://translate.rx.studio/api/components/the-r-project-recommended-packages/nlme-r-files/credits/
  complete_url <- if (is.null(component)) {
    paste0("https://translate.rx.studio/api/projects/", project, "/credits/")
  } else {
    paste0(
      "https://translate.rx.studio/api/components/",
      project,
      "/",
      component,
      "/credits/"
    )
  }

  resp <- httr::GET(
    complete_url,
    query = list(start = start_date, end = end_date),
    httr::add_headers(
      Authorization = paste("Token", Sys.getenv("WEBLATE_TOKEN"))
    )
  )

  # stop with an error if the request failed (e.g. wrong token)
  httr::stop_for_status(resp)

  httr::content(resp)
}

# Format the credits as Markdown -----------------------------------------------

# One line for each translator
format_translator <- function(translator, include_email = TRUE) {
  name <- translator$full_name
  # fall back to the username when there is no full name
  if (is.null(name) || name == "") {
    name <- translator$username
  }
  email <- if (include_email) paste0(" <", translator$email, ">") else ""
  paste0(
    "- ",
    name,
    " (",
    translator$username,
    ")",
    email,
    " - ",
    translator$change_count
  )
}

# One section for each language, with the translators sorted by the number of
# changes (most changes first), and the languages sorted alphabetically
format_credits_markdown <- function(credits_raw, include_email = TRUE) {
  # merge the list of single-language elements into one named list:
  # list(French = list(...), German = list(...), ...)
  by_language <- purrr::list_flatten(credits_raw)

  if (length(by_language) == 0) {
    return("No translations in this period.")
  }

  by_language <- by_language[order(names(by_language))]

  sections <- purrr::imap_chr(by_language, function(translators, language) {
    n_changes <- purrr::map_dbl(translators, "change_count")
    translators <- translators[order(n_changes, decreasing = TRUE)]
    paste0(
      "### ",
      language,
      "\n\n",
      paste(
        purrr::map_chr(translators, format_translator, include_email),
        collapse = "\n"
      )
    )
  })

  paste(sections, collapse = "\n\n")
}

# Run --------------------------------------------------------------------------

credits_raw <- fetch_credits_raw(project, component, start_date, end_date)

# e.g. "r-project" or "the-r-project-recommended-packages/nlme-r-files"
project_label <- if (is.null(component)) project else paste0(project, "/", component)

credits_markdown <- paste0(
  "Translators in `",
  project_label,
  "`, from ",
  start_date,
  " to ",
  end_date,
  " (number of changes in Weblate):\n\n",
  format_credits_markdown(credits_raw, include_email)
)

content_markdown <- cat(credits_markdown, "\n")
content_markdown

# Save file -------------------------------------------------------------

name_file <- paste0(
  "contributors-weblate_",
  sub("/", "_", project_label),
  "_",
  start_date,
  "_",
  end_date,
  ".md"
)

writeLines(credits_markdown, name_file)

# Convert to HTML -----------------------------------------------------------
# To share in the R Contributors Zulip's #translation channel.
# Same name as the .md file, with .html at the end. Uses package markdown.

name_file_html <- sub("\\.md$", ".html", name_file)

markdown::mark_html(
  text = credits_markdown,
  output = name_file_html,
  meta = list(title = "Weblate credits")
)
