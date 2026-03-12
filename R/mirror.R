mirror_table <- function(checks_access, tables, table_name) {
    needed <- tables[
        tables[["short_name"]] == table_name,
        c("table_name", "year")
    ]

    # extract across years
    extracted_table <- map(
        needed[["year"]],
        \(yr) {
            t <- needed[needed[["year"]] == yr, ][["table_name"]]
            a <- checks_access[checks_access[["year"]] == yr, ][["access"]][[1]]

            dbGetQuery(a, paste("select * from", t)) |>
                as_tibble() |>
                janitor::clean_names(case = "all_caps") |>
                rename_with(
                    ~ sub("UNIT_ID", "UNITID", .x),
                    .columns = any_of("UNIT_ID")
                ) |>
                mutate(year = yr, .before = 1)
        }
    ) |>
        bind_rows()
}

create_append_duckdb <- function(
    duck,
    checks_access,
    extracted_table,
    table_name
) {
    incoming_years <- checks_access[!checks_access[["exists"]], ][["year"]]

    init_append <- ifelse(
        length(incoming_years) == nrow(checks_access),
        "init",
        "append"
    )

    if (init_append == "init") {
        # create/overwrite the new table
        dbWriteTable(
            duck,
            table_name,
            extracted_table,
            overwrite = TRUE
        )
    } else {
        removal_sql <- "DELETE FROM {tbl_name} WHERE year in ({years})" |>
            str_replace_all(
                c(
                    "\\{tbl_name\\}" = table_name,
                    "\\{years\\}" = paste(incoming_years, collapse = ", ")
                )
            )

        dbExecute(duck, removal_sql)

        # insert the new years
        dbWriteTable(
            duck,
            table_name,
            extracted_table,
            append = TRUE
        )
    }
}

update_metadata_table <- function(duck, checks) {
    # once the tables have been updated, call this to update the metadata.
    ducks <- tbl(duck, "metadata") |>
        collect()

    new_metadata <- checks2 |>
        select(year, version) |>
        left_join(ducks, by = c("year", "version")) |>
        mutate(exists = TRUE)

    dbWriteTable(
        duck,
        "metadata",
        new_metadata,
        overwrite = TRUE
    )
}

mirror <- function(duck, checks, tables, variable, value_sets) {
    full_start_time <- Sys.time()

    for (table in unique(tables[["short_name"]])) {
        start_time <- Sys.time()

        extracted_table <- mirror_table(checks, tables, table)

        create_append_duckdb(duck, checks, extracted_table, table)

        end_time <- Sys.time()

        print(paste0(table, ": ", format(end_time - start_time)))
    }

    update_metadata_table(duck, checks)

    full_end_time <- Sys.time()

    print(paste0("Full Time: ", format(full_end_time - full_start_time)))
}

mirror_metadata <- function(duck, meta, name) {
    # check the years that exist
    table_exists <- tbl(
        duck,
        sql(paste0(
            "select table_name from duckdb_tables() where table_name = '",
            name,
            "'"
        ))
    ) |>
        collect() |>
        nrow() |>
        as.logical()

    if (!table_exists) {
        dbWriteTable(duck, name, meta)
    } else {
        existing <- tbl(duck, name) |>
            collect()

        joined <- existing |>
            anti_join(meta, by = c("table_name", "year")) |>
            bind_rows(meta)

        dbWriteTable(duck, name, joined, overwrite = TRUE)
    }
}
