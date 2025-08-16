# scRNA-seq-analysis pipeline for gene expression analysis of Parkinsonian samples 

## Usage 
### For paired ended reads 
To generate the alignment BAM file and gene-level counts for SRR19538455, run<br>
```Rscript pe_rna_seq.R --runall 1 --SRR SRR19538455```<br>
To generate the alignment BAM file and gene-level counts for all runs from SRR19538455 to SRR19538490<br>
```Rscript pe_rna_seq.R --runall 1 --SRR SRR19538455 SRR19538490 1 --i 1```<br>
To generate the alignment BAM file and gene-level counts for all alternate runs from SRR19538455 to SRR19538490<br>
```Rscript pe_rna_seq.R --runall 1 --SRR SRR19548455 SRR19548457 2 --i 1```<br>
To generatethe alignment BAM file and gene-level counts for all runs from a custom list of variable length, say [SRR1, SRR2, SRR3]<br>
```Rscript pe_rna_seq.R --runall 1 --SRR SRR1 SRR2 SRR3```<br>
To run any specific step of the pipeline for SRR19538455, say stringtie<br>
```Rscript pe_rna_seq.R --stringtie 1 --SRR SRR19538455```<br>

###  For single ended reads
To generate the alignment BAM file and gene-level counts for all runs from a custom list of variable length, say [SRR1, SRR2, SRR3]<br>
``` Rscript se_rna_seq.R --runall 1 --SRR SRR1 SRR2 SRR3```<br> 
To run any specific step of the pipeline for SRR1, say stringtie<br> 
```Rscript se_rna_seq.R --stringtie 1 --SRR SRR1```<br>  

### Generating genes and transcript counts
After generating all gtf alignment files for GSE205450 in the stringtie folder, first create lst_GSE205450.txt file by running the following command<br>
```Rscript create_lst.R GSE205450```<br>
Next, run the prepDE.py3 script to generate the csv count matrices<br>
```python3 prepDE.py3 -i lst_GSE205450.txt```<br>

### DESeq
First generate metadata for the SRR files(e.g., GSE169755 dataset) by first downloading the GSE169755_series_matrix.txt file from GEO.
```Rscript metadata.R GSE169755_series_matrix.txt```<br>
The above saves metadata in metadata.csv, now open an R workspace and run the following files<br>
```setwd("/path/to/your/working/directory")```<br>
```source("DESeq2.R")```<br>
```source("plot_generation.R")```<br>
The above steps will perform the differential expression analysis using DESeq2 and generate the diagnostic and result plots.<br>






