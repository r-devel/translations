# Get the translators' credits of a Weblate project (or of one component) for a
# time period, with the Weblate API. Saves three files in the working directory:
#
# - .md: a Markdown list, by language, e.g. to paste in a GitHub issue
# - .html: the same list, to share in the R Contributors Zulip's #translation
#   channel
# - _commit-messages.txt: `git add` and `git commit` for each language, to
#   create a pull request with one commit per language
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

# Checking if the Weblate Token is set:
# Sys.getenv() reads the variable from .Renviron, and returns "" if it is not
# there. Stop here, because all the API requests below need the token.
if (Sys.getenv("WEBLATE_TOKEN") == "") {
  stop(
    "WEBLATE_TOKEN is not set."
  )
}

# Get the credits from the Weblate API -----------------------------------------

# Returns the credits as an R list, as they come from the API:
# one element for each language, e.g.
# list(
#   list(French = list(translator 1, translator 2, ...)),
#   list(German = list(translator 1, ...))
# )
# where each translator is a list with full_name, username, email and
# change_count (the number of changes in the period).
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

  # GET request to the API:
  # - query: the period, added to the URL as ?start=...&end=...
  # - Authorization header: the token, so that Weblate knows who is asking
  #   (the credits are not public, because they include the emails)
  resp <- httr::GET(
    complete_url,
    query = list(start = start_date, end = end_date),
    httr::add_headers(
      Authorization = paste("Token", Sys.getenv("WEBLATE_TOKEN"))
    )
  )

  # stop with an error if the request failed (e.g. wrong token)
  httr::stop_for_status(resp)

  # convert the answer (JSON) to an R list
  httr::content(resp)
}

# Format the credits as Markdown -----------------------------------------------

# One line for each translator, e.g.
# "- Beatriz Milz (beatrizmilz) <email> - 13"
format_translator <- function(translator, include_email = TRUE) {
  name <- translator$full_name
  # fall back to the username when there is no full name
  if (is.null(name) || name == "") {
    name <- translator$username
  }
  # the email between < >, or nothing if include_email is FALSE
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

  # sort the languages by name (alphabetically)
  by_language <- by_language[order(names(by_language))]

  # purrr::imap_chr() runs the function for each language, with the list of
  # translators as the first argument and the name of the language as the
  # second, and returns one text (section) for each language
  sections <- purrr::imap_chr(by_language, function(translators, language) {
    # number of changes of each translator, to sort them (most changes first)
    n_changes <- purrr::map_dbl(translators, "change_count")
    translators <- translators[order(n_changes, decreasing = TRUE)]
    # "### French", an empty line, and then one line for each translator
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

  # join the sections, with an empty line between them
  paste(sections, collapse = "\n\n")
}

# Run --------------------------------------------------------------------------

credits_raw <- fetch_credits_raw(project, component, start_date, end_date)

# Name used in the title and in the file names,
# e.g. "r-project" or "the-r-project-recommended-packages/nlme-r-files"
project_label <- if (is.null(component)) {
  project
} else {
  paste0(project, "/", component)
}

# The whole text: a title line, and then the sections by language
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

# Save file -------------------------------------------------------------

# e.g. "contributors-weblate_r-project_2026-09-03_2026-12-11.md"
# (the "/" between project and component becomes "_", because "/" can't be
# part of a file name)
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

# markdown::mark_html() converts the Markdown text to a full HTML page
# (pandoc is not needed)
markdown::mark_html(
  text = credits_markdown,
  output = name_file_html,
  meta = list(title = "Weblate credits")
)
