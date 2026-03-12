download <- function(checks, data_dir) {
    checks |>
        mutate(
            file = map_chr(
                url,
                \(u) {
                    url_tail <- str_extract(
                        u,
                        "IPEDS_\\d{4}-\\d{2}_(Final|Provisional).zip$"
                    )

                    file <- file.path(data_dir, url_tail)

                    # This takes a while.
                    if (!file.exists(file)) {
                        request("https://nces.ed.gov") |>
                            req_url_path(u) |>
                            req_perform(path = file)
                    }

                    return(file)
                }
            )
        )
}
