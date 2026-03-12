# IPEDS Mirror

This project is a set of [R](https://www.r-project.org/) scripts that will automatically download, unzip, and mirror the [Access database files](https://nces.ed.gov/ipeds/use-the-data/download-access-database) from [IPEDS](https://nces.ed.gov/ipeds/) to a [DuckDB](https://duckdb.org/) database.

## Why

Doing time series analysis with IPEDS data can be annoying.
You have to download a file for each year you need.
That can turn into multiple files per year if you are utilizing variables that are not stored in the same datafile.
If you instead download the Access database files, you then have these large files that are not in a very flexible format.

[DuckDB](https://duckdb.org/) is a SQL database that is very [flexible](https://duckdb.org/docs/current/clients/overview), compatible with most popular programming languages.

