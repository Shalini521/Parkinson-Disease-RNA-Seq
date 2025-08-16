args <- commandArgs(trailingOnly = TRUE)

GSE <- args[1]              
stringtie_dir <- args[2]   
files <- list.files(stringtie_dir)
output_file <- paste0("lst_", GSE, ".txt")
lines <- paste0(tools::file_path_sans_ext(files), " ", file.path(stringtie_dir, files))
writeLines(lines, output_file)
cat("List file created:", output_file, "\n")