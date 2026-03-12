replace_ys <- function(q, ys) {
    sub("\\{ys\\}", ys, q)
}

get_metadata <- function(checks_access, query) {
    d <- checks_access[!checks_access[["exists"]], ] |>
        mutate(ys = sprintf("%02i", year %% 1000)) |>
        mutate(
            metadata = pmap(
                list(year, ys, access),
                \(yr, ys, a_con) {
                    dbGetQuery(a_con, replace_ys(query, ys)) |>
                        as_tibble() |>
                        mutate(year = yr) |>
                        # make the names to be regular snake case
                        janitor::clean_names()
                }
            )
        )

    d[["metadata"]] |>
        bind_rows() |>
        # make sure there aren't any weird trailing spaces
        mutate(across(where(is.character), str_squish))
}

get_table_metadata <- function(checks_access) {
    query <- "
        SELECT
            TableNumber,
            TableName,
            TableTitle,
            Survey,
            Description
        FROM Tables{ys}
    "

    tables_short <- get_metadata(checks_access, query) |>
        filter(table_name != "EFxxxxCP") |>
        mutate(
            # remove any year identifier from the file names.
            short_name = table_name |>
                str_remove("\\d{4}$") |>
                str_replace("\\d{4}", "_") |>
                str_replace("_\\d{2}", "_") |>
                str_replace_all("_+", "_") |>
                str_remove("_$") |>
                str_to_upper()
        )

    tables_short[!is.na(tables_short[["table_name"]]), ]
}

get_variable_metadata <- function(checks_access) {
    query <- "
        SELECT
            TableName,
            VarNumber,
            VarName,
            VarTitle,
            LongDescription
        FROM VarTable{ys}
    "

    variables <- get_metadata(checks_access, query)

    return(variables)
}

get_value_sets_metadata <- function(checks_access) {
    query <- "
        SELECT
            TableName,
            VarNumber,
            VarName,
            CodeValue,
            ValueLabel
        FROM ValueSets{ys}
    "

    value_sets <- get_metadata(checks_access, query)

    return(value_sets)
}
