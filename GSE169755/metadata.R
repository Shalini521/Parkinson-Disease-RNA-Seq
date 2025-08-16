#!/usr/bin/env Rscript

# Load required libraries
suppressMessages(library(dplyr))
suppressMessages(library(readr))

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 1) {
  stop("Usage: Rscript metadata.R <GSE_series_matrix.txt>")
}
file_path <- args[1]

# Step 1: Collect files from stringtie/ and build query
files <- list.files("stringtie")
files <- sub("\\.\\w+$", "", files)   # remove extension
query <- paste(files, collapse = " OR ")

# Step 2: Run esearch + efetch to fetch runinfo.csv
system(
  paste0("esearch -db sra -query '", query,
         "' | efetch -format runinfo > runinfo.csv")
)

# Step 3: Parse the GEO series_matrix file
lines <- readLines(file_path)
titles_line <- grep("^!Sample_title", lines, value = TRUE)
geo_line <- grep("^!Sample_geo_accession", lines, value = TRUE)

titles <- strsplit(titles_line, "\t")[[1]][-1]
geo_accessions <- strsplit(geo_line, "\t")[[1]][-1]

# Clean quotes
titles <- gsub("^\"|\"$", "", titles)
geo_accessions <- gsub("^\"|\"$", "", geo_accessions)

sample_dict <- setNames(titles, geo_accessions)

# Step 4: Load runinfo.csv
runinfo <- read_csv("runinfo.csv", show_col_types = FALSE)

runs <- runinfo$Run
samples <- runinfo$SampleName

# Step 5: Map conditions
conditions <- sapply(samples, function(s) {
  cond <- sample_dict[[s]]
  if (grepl("CTRL", cond, ignore.case = TRUE)) {
    return("Control")
  } else {
    return("Disease")
  }
})

# Step 6: Write output
df <- data.frame(ID = runs, SampleName = samples, Condition = conditions)
write_csv(df, "metadata.csv")

cat("Data has been written to metadata.csv\n")

# Step 7: Cleanup
unlink("runinfo.csv")
