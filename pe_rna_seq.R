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
#   To run the entire pipeline, run:
#   $ Rscript pe_rna_seq.R --runall


suppressPackageStartupMessages(library(argparse))

# ---- Argument Parser ----
parser <- ArgumentParser(description = "RNA Seq Pipeline in R")

parser$add_argument("--download", help="Download FASTQ Reads", default=FALSE)
parser$add_argument("--fastqc", help="Run FastQC", default=FALSE)
parser$add_argument("--trimmomatic", help="Run Trimmomatic", default=FALSE)
parser$add_argument("--hisat2", help="Run Hisat2", default=FALSE)
parser$add_argument("--samtools", help="Run Samtools", default=FALSE)
parser$add_argument("--stringtie", help="Run StringTie", default=FALSE)
# parser$add_argument("--deseq2", help="Run DESeq2", default=FALSE)
parser$add_argument("--runall", help="Run all steps of pipeline", default=FALSE)
parser$add_argument("--SRR", nargs="+", help="List of SRRs to run pipeline on")
parser$add_argument("--i", help="Interpret SRR as <start> <end> <offset>", default=FALSE)

args <- parser$parse_args()

# ---- Directories ----
input_dir     <- "data/"
fastq_dir     <- "fastq/"
trim_dir      <- "trim/"
hisat_dir     <- "hisat2/"
stringtie_dir <- "stringtie/"
ref_genome    <- "hg38/hg38"

# ---- SRR List Handling ----
srr_list <- args$SRR
if (!identical(args$i, FALSE)) {
  srr_start <- as.integer(sub("SRR", "", srr_list[1]))
  srr_end   <- as.integer(sub("SRR", "", srr_list[2]))
  offset    <- as.integer(srr_list[3])
  srr_list  <- sprintf("SRR%d", seq(srr_start, srr_end, by=offset))
}

# ---- Pipeline Execution ----
for (SRR in srr_list) {
  if (!identical(args$runall, FALSE)) {
    args$download     <- TRUE
    args$fastqc       <- FALSE
    args$trimmomatic  <- TRUE
    args$hisat2       <- TRUE
    args$samtools     <- TRUE
    args$stringtie    <- TRUE
    
    cat("******************************************\n")
    cat(sprintf("RUNNING COMPLETE ANALYSIS ON %s\n", SRR))
    cat("******************************************\n")
  }

  # ---- DOWNLOAD ----
  if (!identical(args$download, FALSE)) {
    start_time <- Sys.time()
    cat(sprintf("Downloading Paired-end Reads of %s\n", SRR))
    system(sprintf("prefetch -p %s -O %s && fasterq-dump -pe 24 %s%s/%s.sra -O %s", 
                   SRR, input_dir, input_dir, SRR, SRR, input_dir))
    system(sprintf("rm -rf %s%s", input_dir, SRR))
    cat(sprintf("Download completed in %.2f seconds\n", as.numeric(Sys.time()-start_time, units="secs")))
    cat("******************************************\n")
  }

  # ---- FASTQC ----
  if (!identical(args$fastqc, FALSE)) {
    start_time <- Sys.time()
    cat(sprintf("Running FastQC on paired-end reads of %s\n", SRR))
    system(sprintf("fastqc %s_1.fastq %s_2.fastq -o %s", input_dir, input_dir, fastq_dir))
    cat(sprintf("FastQC completed in %.2f seconds\n", as.numeric(Sys.time()-start_time, units="secs")))
    cat("******************************************\n")
  }

  # ---- TRIMMOMATIC ----
  if (!identical(args$trimmomatic, FALSE)) {
    start_time <- Sys.time()
    cat(sprintf("Running Trimmomatic on paired-end reads of %s\n", SRR))
    system(sprintf("java -Xmx27g -jar trimmomatic-0.39.jar PE -threads 16 %s%s_1.fastq %s%s_2.fastq -baseout %s%s.fastq.gz ILLUMINACLIP:adapters/TruSeq3-PE.fa:2:30:10:8:TRUE MINLEN:36 TRAILING:3 LEADING:3 SLIDINGWINDOW:4:15",
                   input_dir, SRR, input_dir, SRR, trim_dir, SRR))
    cat(sprintf("Trimmomatic completed in %.2f seconds\n", as.numeric(Sys.time()-start_time, units="secs")))
    cat("******************************************\n")
    
    # FastQC on trimmed reads
    # cat(sprintf("Running FastQC on trimmed reads of %s\n", SRR))
    # system(sprintf("fastqc %s%s_1P.fastq.gz %s%s_1U.fastq.gz %s%s_2P.fastq.gz %s%s_2U.fastq.gz -o %s",
    #                trim_dir, SRR, trim_dir, SRR, trim_dir, SRR, trim_dir, SRR, fastq_dir))
  }

  # ---- HISAT2 ----
  if (!identical(args$hisat2, FALSE)) {
    start_time <- Sys.time()
    cat(sprintf("Running Hisat2 on %s\n", SRR))
    system(sprintf("hisat2 --phred33 --dta -x %s -1 %s%s_1P.fastq.gz -2 %s%s_2P.fastq.gz -S %s%s_alignment.sam -p 12",
                   ref_genome, trim_dir, SRR, trim_dir, SRR, hisat_dir, SRR))
    cat(sprintf("Hisat2 completed in %.2f seconds\n", as.numeric(Sys.time()-start_time, units="secs")))
  }

  # ---- SAMTOOLS ----
  if (!identical(args$samtools, FALSE)) {
    start_time <- Sys.time()
    cat(sprintf("Running Samtools on %s\n", SRR))
    system(sprintf("samtools sort -o %s%s_alignment.bam %s%s_alignment.sam", hisat_dir, SRR, hisat_dir, SRR))
    system(sprintf("samtools index %s/%s_alignment.bam", hisat_dir, SRR))
  }

  # ---- STRINGTIE ----
  if (!identical(args$stringtie, FALSE)) {
    new_line <- sprintf("%s %s%s.gtf", SRR, stringtie_dir, SRR)
    write(new_line, file="lst.txt", append=TRUE)
    system(sprintf("stringtie -p 16 -e -G hg38.knownGene.gtf %s%s_alignment.bam -o %s%s.gtf",
                   hisat_dir, SRR, stringtie_dir, SRR))
  }
}
