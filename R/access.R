access_connection <- function(year, version, file) {
    ys <- stringr::str_pad(
        (year + 1) %% 1000,
        2,
        "left",
        "0"
    )

    # In the 2020-21 ZIP, the access file is nested for some reason.
    access_filename <- paste0(
        if (year == 2020) "IPEDS_2020-21_Final/",
        "IPEDS",
        year,
        ys,
        ".accdb"
    )

    # unzip if needed
    unzip(
        zipfile = file,
        files = access_filename,
        exdir = tempdir(),
        overwrite = FALSE,
        # junkpaths = TRUE
    )

    DBI::dbConnect(
        odbc::odbc(),
        .connection_string = paste0(
            "Driver={Microsoft Access Driver (*.mdb, *.accdb)};",
            "DBQ=",
            file.path(tempdir(), access_filename)
        )
    )
}

open_access_connections <- function(checks) {
    checks |>
        mutate(
            access = pmap(
                list(
                    year, version, file, exists
                ),
                \(yr, vr, fi, ex) {
                    if (!ex) {
                        con <- access_connection(yr, vr, fi)

                        return(con)
                    } else {
                        return(NULL)
                    }
                }
            )
        )
}
