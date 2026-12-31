# ViralMethTails

**An integrated nanopore direct RNA sequencing pipeline for viral
RNA modification, poly(A) tail, and isoform analysis.**

ViralMethTails is a modular Snakemake workflow designed for the
reproducible analysis of nanopore direct RNA sequencing (DRS) data.
The workflow integrates read preprocessing, RNA modification analysis,
poly(A) tail estimation, and transcript isoform detection.

The current implementation includes an HBV test dataset.

## Workflow Overview

![ViralMethTails workflow](docs/workflow.png)


### A. Preprocessing

- Basecalling using Dorado
- BAM-to-FASTQ conversion using samtools
- Read alignment using minimap2
- BAM sorting and indexing

### B. RNA Modification Analysis

- Restoration of MM, ML, and MN tags
- Site-level modification summaries using Modkit
- Read-level modification call extraction
- Confidence-based filtering and per-read summarization

### C. Poly(A) Tail Profiling

- Signal-based poly(A) tail estimation using Dorado
- Extraction of poly(A) length information from BAM files

### D. Isoform Detection

- Transcript model reconstruction using IsoQuant
- Transcript model count and TPM estimation
- Standardization of output filenames

## Software Requirements

| Software | Version |
|----------|---------|
| Snakemake | 8.30.0 |
| Dorado | 0.8.1 |
| samtools | 1.20 |
| minimap2 | 2.28 |
| Modkit | 0.2.8 |
| IsoQuant | 3.5.0 |

### Dorado Models

- Basecalling model: `rna004_130bps_sup@v5.1.0`
- Modification model: `rna004_130bps_sup@v5.1.0_m6A_DRACH@v1`

The workflow was tested on a Linux system with NVIDIA GPUs.

## Installation

### 1. Obtain the workflow

Clone or download the ViralMethTails repository and enter its
root directory.

### 2. Create the Snakemake environment

```bash
conda env create -f workflow/envs/snakemake.yaml
conda activate hbv_m6a
```

The individual analysis environments are automatically managed
by Snakemake.

### 3. Install Dorado

Download Dorado v0.8.1 and the corresponding RNA004 basecalling
and modification models.

Official repository:
https://github.com/nanoporetech/dorado

### 4. Install Modkit

Download Modkit from the official `v0.2.8-rc1` release.

https://github.com/nanoporetech/modkit/releases/tag/v0.2.8-rc1

The executable distributed with this release reports
`mod_kit 0.2.8`.

### 5. Configure software paths

Create a local configuration file:

```bash
cp config/config.example.yaml config/config.yaml
```

Edit `config/config.yaml` to specify the installation paths
of Dorado, its model, and Modkit.

## Input Data

The repository includes a small HBV test dataset:

- `data/pod5/vAln.pod5`
- `data/reference/HBV-ayw-J02203-pgRNA-dualEpsilon.fa`
- `data/reference/HBV-ayw-J02203-pgRNA-dualEpsilon.fa.fai`

Sample identifiers and POD5 file paths are defined in:

```text
config/samples.tsv
```

Additional samples can be specified using the same sample sheet format.

## Running the Workflow

Run all commands from the repository root directory.

### Dry-run

```bash
snakemake \
    --snakefile workflow/Snakefile \
    --cores 8 \
    --use-conda \
    --resources dorado_job=1 \
    --dry-run \
    --printshellcmds
```

### Execute the workflow

```bash
snakemake \
    --snakefile workflow/Snakefile \
    --cores 8 \
    --use-conda \
    --resources dorado_job=1 \
    --printshellcmds
```

The `dorado_job` resource limits concurrent Dorado jobs within
the workflow. Ensure that sufficient GPU memory is available
before execution.

## Output Files

Results are organized into four directories:

| Directory | Main outputs |
|-----------|--------------|
| `results/preprocessing/` | Basecalled reads, FASTQ files, sorted BAM and BAI |
| `results/modification/` | Modification-tagged BAM, bedMethyl, bedGraph, read-level calls, filtered summaries |
| `results/polya/` | Poly(A) BAM and tail-length TSV |
| `results/isoform/` | Transcript GTF, transcript model counts and TPM |

Execution logs are stored in `logs/`.

The confidence-filtered read-level summary applies a call-confidence
threshold of 0.80. The resulting counts represent qualifying calls
per read and should not be interpreted as counts of modified bases
alone.

The current IsoQuant configuration performs transcript model
discovery without a reference GTF annotation.

## Repository Structure

```text
ViralMethTails/
├── config/
│   ├── config.example.yaml
│   └── samples.tsv
├── data/
│   ├── pod5/
│   └── reference/
├── workflow/
│   ├── Snakefile
│   ├── envs/
│   ├── rules/
│   └── scripts/
├── docs/
├── README.md
└── .gitignore
```

Local configuration, generated results, logs, and Snakemake
environments are excluded from version control.

## Testing and Reproducibility

The workflow was tested using the included HBV dataset.
Independent executions in separate working directories produced
identical primary tabular outputs and identical GTF records
after excluding header comments.

## Authors and Contributions

- **Tai-Jung (Debbie) Li — Lead Developer and Maintainer.**
  Snakemake workflow development, pipeline optimization,
  software integration, reproducibility validation,
  and repository preparation.

- **Kevin Tsai** — Development of the original analysis scripts
  and establishment of the foundational analytical workflow.

- **Chen-Hsin Albert Yu** — Development of the original Python
  script for MM/ML tag restoration.

**Affiliation (Tai-Jung Li and Kevin Tsai):** Institute of Biomedical Sciences (IBMS),
Academia Sinica, Taipei, Taiwan.

## Associated Publication

ViralMethTails was developed to support a study on viral RNA
modification and poly(A) tail profiling using nanopore direct
RNA sequencing, with the associated manuscript currently
under review.

Full citation information will be provided upon publication.

## License

Software licensing details will be finalized prior to the official release.
