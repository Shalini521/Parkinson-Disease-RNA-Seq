#!/usr/bin/env Rscript

# Pipeline for RNA Seq processing of Parkinsonian Tissue Data
# Tools Used:
#   - FastQC
#   - Trimmomatic
#   - Hisat2
#   - Samtools
#   - StringTie
# Above generates counts.txt.
#
# To Run:
#   $ Rscript se_rna_seq.R --runall

suppressPackageStartupMessages(library(argparse))

# ---- Argument Parser ----
parser <- ArgumentParser(description = "RNA Seq Pipeline (Single-End)")

parser$add_argument("--fastqc", help="Run FastQC", default=FALSE)
parser$add_argument("--trimmomatic", help="Run Trimmomatic", default=FALSE)
parser$add_argument("--hisat2", help="Run Hisat2", default=FALSE)
parser$add_argument("--samtools", help="Run Samtools", default=FALSE)
parser$add_argument("--stringtie", help="Run StringTie", default=FALSE)
parser$add_argument("--runall", help="Run all steps", default=FALSE)
parser$add_argument("--SRR", nargs="+", help="List of SRRs to run pipeline on")

args <- parser$parse_args()
srr_list <- args$SRR

# ---- Directories ----
input_dir     <- "se_data/"
fastq_dir     <- "fastq/"
trim_dir      <- "trim3/"
hisat_dir     <- "hisat23/"
stringtie_dir <- "stringtie2/"
ref_genome    <- "hg38/hg38"

# ---- Pipeline Execution ----
for (SRR in srr_list) {
  if (!identical(args$runall, FALSE)) {
    args$fastqc      <- FALSE
    args$trimmomatic <- TRUE
    args$hisat2      <- TRUE
    args$samtools    <- TRUE
    args$stringtie   <- TRUE
    
    cat("******************************************\n")
    cat(sprintf("RUNNING COMPLETE ANALYSIS ON %s\n", SRR))
    cat("******************************************\n")
  }

  # ---- FASTQC ----
  if (!identical(args$fastqc, FALSE)) {
    start_time <- Sys.time()
    cat(sprintf("Running FastQC on single-end reads of SRR:%s\n", SRR))
    system(sprintf("fastqc %s%s.fastq.gz -o %s", input_dir, SRR, fastq_dir))
    cat(sprintf("FastQC completed in %.2f seconds\n", as.numeric(Sys.time()-start_time, units="secs")))
    cat("******************************************\n")
  }

  # ---- TRIMMOMATIC ----
  if (!identical(args$trimmomatic, FALSE)) {
    start_time <- Sys.time()
    cat(sprintf("Running Trimmomatic on single-end reads of SRR:%s\n", SRR))
    system(sprintf("java -Xmx27g -jar trimmomatic-0.39.jar SE -threads 16 %s%s.fastq.gz %s%s_trim.fastq.gz ILLUMINACLIP:adapters/TruSeq3-SE.fa:2:30:10 MINLEN:50 SLIDINGWINDOW:4:20",
                   input_dir, SRR, trim_dir, SRR))
    cat(sprintf("Trimmomatic completed in %.2f seconds\n", as.numeric(Sys.time()-start_time, units="secs")))
    cat("******************************************\n")
  }

  # ---- HISAT2 ----
  if (!identical(args$hisat2, FALSE)) {
    start_time <- Sys.time()
    cat(sprintf("Running Hisat2 on single-end reads of %s\n", SRR))
    system(sprintf("hisat2 --phred33 --dta -x %s -U %s%s_trim.fastq.gz -S %s%s_alignment.sam -p 12",
                   ref_genome, trim_dir, SRR, hisat_dir, SRR))
    cat(sprintf("Hisat2 completed in %.2f seconds\n", as.numeric(Sys.time()-start_time, units="secs")))
    cat("******************************************\n")
  }

  # ---- SAMTOOLS ----
  if (!identical(args$samtools, FALSE)) {
    start_time <- Sys.time()
    cat(sprintf("Running Samtools on Hisat2 output of SRR:%s\n", SRR))
    system(sprintf("samtools sort -o %s%s_alignment.bam %s%s_alignment.sam", hisat_dir, SRR, hisat_dir, SRR))
    system(sprintf("samtools index %s/%s_alignment.bam", hisat_dir, SRR))
    cat("Samtools completed\n")
    cat("******************************************\n")
  }

  # ---- STRINGTIE ----
  if (!identical(args$stringtie, FALSE)) {
    new_line <- sprintf("%s %s%s.gtf", SRR, stringtie_dir, SRR)
    write(new_line, file="lst.txt", append=TRUE)
    start_time <- Sys.time()
    cat(sprintf("Running StringTie on %s\n", SRR))
    system(sprintf("stringtie -p 8 -e -G hg38.knownGene.gtf %s%s_alignment.bam -o %s%s.gtf",
                   hisat_dir, SRR, stringtie_dir, SRR))
    cat(sprintf("StringTie completed in %.2f seconds\n", as.numeric(Sys.time()-start_time, units="secs")))
    cat("******************************************\n")
  }

  if (!identical(args$runall, FALSE)) {
    cat("COMPLETED WITH ENTIRE ANALYSIS PIPELINE\n")
    cat("******************************************\n")
    start_time <- Sys.time()
    cat(sprintf("Cleaning up unnecessary files for %s\n", SRR))
    system(sprintf("rm -rf %s && mkdir %s", trim_dir, trim_dir))
    system(sprintf("rm -rf %s && mkdir %s", hisat_dir, hisat_dir))
    cat(sprintf("Cleanup completed in %.2f seconds\n", as.numeric(Sys.time()-start_time, units="secs")))
    cat("******************************************\n")
  }
}
