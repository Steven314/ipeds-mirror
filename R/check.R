check_ipeds <- function() {
    ipeds_url <- "https://nces.ed.gov"

    resp <- request(ipeds_url) |>
        req_url_path("ipeds/use-the-data/download-access-database") |>
        req_cache(tempdir()) |>
        req_perform()

    resp_html <- resp |>
        resp_body_html()

    resp_table <- resp_html |>
        html_element("table") |>
        html_table() |>
        pivot_longer(
            names_to = "type",
            values_to = "name",
            cols = c(`Database Name`, `Documentation`)
        ) |>
        mutate(year = as.numeric(str_sub(name, 1, 4)))

    resp_href <- resp_html |>
        html_element("table") |>
        html_elements("a") |>
        html_attr("href")

    resp_good <- bind_cols(
        resp_table,
        url = resp_href
    ) |>
        filter(type == "Database Name") |>
        select(year, version = `Release Type`, url) |>
        arrange(year)

    return(resp_good)
}

check_db <- function(duck) {
    duck |>
        tbl("metadata") |>
        collect()
}

check_downloads <- function(data_dir) {
    tibble(file = list.files(data_dir, full.names = TRUE)) |>
        mutate(
            year = str_extract(file, "\\d{4}") |>
                as.numeric(),
            version = if_else(
                str_detect(file, "Provisional"),
                "Provisional",
                "Final"
            )
        )
}

check <- function(data_dir, duck) {
    check_ipeds() |>
        left_join(
            check_downloads(data_dir),
            by = join_by(year, version)
        ) |>
        left_join(
            check_db(duck),
            by = join_by(year, version)
        ) |>
        mutate(exists = replace_na(exists, FALSE)) |>
        arrange(year)
}
