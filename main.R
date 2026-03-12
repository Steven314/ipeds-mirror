library(tidyverse)
library(httr2)
library(rvest)
library(duckdb)

duck <- dbConnect(duckdb(), "mirror.duckdb")

# init a table
dbExecute(
    duck,
    'CREATE TABLE IF NOT EXISTS metadata ("year" INTEGER, "version" VARCHAR, exists BOOL)'
)

common::source.all("R", isolate = FALSE)

data_dir <- "data"

# check for the available datasets, what is downloaded, and what is mirrored.
checks <- check(data_dir, duck)

# if everything is already good, exit.
if (all(checks[["exists"]])) {
    print("Everything already looks good.")
    quit(save = "no", status = 0)
}

# download any missing files.
checks1 <- download(checks, data_dir)

# all of the unzipped files are over 10GB together.
checks2 <- open_access_connections(checks1)


# these contain only the years that are needed to fill in.
tables <- get_table_metadata(checks2)
variables <- get_variable_metadata(checks2)
value_sets <- get_value_sets_metadata(checks2)


# extract all the tables
mirror(duck, checks2, tables)

metadata <- list(
    "tables" = tables,
    "variables" = variables,
    "value_sets" = value_sets
)

for (i in seq_along(metadata)) {
    name <- names(metadata)[i]
    data <- metadata[[i]]

    mirror_metadata(duck, data, name)
}

# close DB connections

## DuckDB
dbDisconnect(duck)

## Access
for (a in checks2[["access"]]) {
    dbDisconnect(a)
}

# remove the unzipped access files in the temp dir.
temp_files <- list.files(tempdir(), full.names = TRUE, recursive = TRUE)
file.remove(temp_files[str_detect(temp_files, "IPEDS")])
