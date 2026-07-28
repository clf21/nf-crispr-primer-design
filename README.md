# pfizer-opensource/nf-crispr-primer-design

> **Version 2.0.0 Update**: This version includes major dependency updates with security fixes and updated bioinformatics tools. See [CHANGELOG.md](CHANGELOG.md) for details on breaking changes.

## HPC Setup Instructions

### Prerequisites

Before setting up the pipeline on HPC, ensure you have:

1. **Java 17** - Required for Nextflow
2. **Nextflow 24.04.4+** - Pipeline workflow manager
3. **Apptainer/Singularity** - Container runtime (typically pre-installed on HPC)
4. **SLURM** - Job scheduler (or equivalent)
5. **Network access** - For downloading reference genomes

#### Installing Java 17 (using SDKMAN)

```bash
# Install SDKMAN
curl -s "https://get.sdkman.io" | bash
source "$HOME/.sdkman/bin/sdkman-init.sh"

# Install Java 17
sdk install java 17.0.11-tem
sdk use java 17.0.11-tem

# Verify
java -version  # Should show 17.0.11
```

#### Installing Nextflow

```bash
# Create bin directory
mkdir -p $HOME/bin
cd $HOME/bin

# Download Nextflow
wget -qO- https://get.nextflow.io | bash
chmod +x nextflow

# Add to PATH (add to ~/.bashrc for persistence)
export PATH=$HOME/bin:$PATH

# Verify
nextflow -version  # Should show 24.04.4 or later
```

### Building the Singularity Container

The pipeline requires a Singularity container with all bioinformatics tools. Build it on your HPC system:

```bash
# Clone the repository
cd $HOME
git clone https://github.com/clf21/nf-crispr-primer-design.git
cd nf-crispr-primer-design

# Navigate to container directory
cd images

# Build the Singularity container (takes ~20-30 minutes)
apptainer build --force --ignore-fakeroot-command \
  crispr-primer-design_v1.0.3.sif \
  crispr-primer-design.def

# Verify the container
apptainer exec crispr-primer-design_v1.0.3.sif CRISPR_primer_design --version
# Should output: 1.0.3

apptainer exec crispr-primer-design_v1.0.3.sif bowtie2 --version
# Should output: version 2.5.5

apptainer exec crispr-primer-design_v1.0.3.sif samtools --version
# Should output: samtools 1.24

apptainer exec crispr-primer-design_v1.0.3.sif bedtools --version
# Should output: bedtools v2.30.0
```

**Container includes:**
- CRISPR_primer_design v1.0.3 (with primer3-py v2.3.0)
- Bowtie2 v2.5.5
- Samtools v1.24
- Bedtools v2.30.0
- Alpine Linux 3.23 base

### Setting Up Reference Genomes

The pipeline requires a reference genome with bowtie2 index:

```bash
# Create reference directory
mkdir -p $HOME/references/GRCh38
cd $HOME/references/GRCh38

# Download reference genome (example for GRCh38)
# Option 1: Use the pipeline's deploy workflow
cd $HOME/nf-crispr-primer-design
nextflow run deploy.nf \
  -profile singularity \
  --genome GRCh38 \
  --outdir $HOME/references/

# Option 2: Manual download and indexing
# Download FASTA
wget ftp://ftp.ensembl.org/pub/release-110/fasta/homo_sapiens/dna/Homo_sapiens.GRCh38.dna.primary_assembly.fa.gz
gunzip Homo_sapiens.GRCh38.dna.primary_assembly.fa.gz
mv Homo_sapiens.GRCh38.dna.primary_assembly.fa genome.fa

# Build bowtie2 index (takes ~1-2 hours for human genome)
apptainer exec $HOME/nf-crispr-primer-design/images/crispr-primer-design_v1.0.3.sif \
  bowtie2-build genome.fa genome

# Create samtools index
apptainer exec $HOME/nf-crispr-primer-design/images/crispr-primer-design_v1.0.3.sif \
  samtools faidx genome.fa

# Verify index files exist
ls -lh genome*.bt2  # Should see 6 bowtie2 index files
```

### Running on HPC with SLURM

#### 1. Create SLURM Configuration

Create a configuration file `hpc_slurm.config`:

```groovy
process {
    executor = 'slurm'
    queue = 'normal'  // Change to your HPC partition name
    memory = '16.GB'
    cpus = 4
    time = '2h'
    
    withLabel: image_crispr_primer_design {
        container = "/path/to/your/crispr-primer-design_v1.0.3.sif"
    }
}

singularity {
    enabled = true
    autoMounts = true
    // Bind mount for reference genome access
    runOptions = '--bind /path/to/your/home:/path/to/your/home'
}
```

**Important Configuration Notes:**
- Replace `/path/to/your/crispr-primer-design_v1.0.3.sif` with actual path
- Replace `/path/to/your/home` with your HPC home directory path (e.g., `/data/user/home/username`)
- Update `queue` to match your SLURM partition name (check with `sinfo`)
- The `runOptions` bind mount is **critical** for accessing reference genomes

#### 2. Prepare Input File

Create a tab-delimited guide file (`guides.txt`):

```tsv
guide_id	guide_seq
BRCA1_exon2_g1	GCAGCGCTCATGGTGGGACT
TP53_exon5_g1	GACTCCAGTGGTAATCTACT
HPRT1_control	AATTATGGGGATTACTAGGA
```

#### 3. Run the Pipeline

```bash
# Navigate to your working directory
cd $HOME/crispr_projects/my_experiment

# Run pipeline with SLURM config
nextflow run $HOME/nf-crispr-primer-design \
  -profile singularity \
  -c $HOME/hpc_slurm.config \
  --input guides.txt \
  --genome GRCh38 \
  --prefix my_guides \
  --outdir results

# Monitor SLURM jobs
watch -n 5 squeue -u $USER

# Check Nextflow progress
tail -f .nextflow.log
```

#### 4. Resume Failed Runs

Nextflow supports resuming from the last successful step:

```bash
nextflow run $HOME/nf-crispr-primer-design \
  -profile singularity \
  -c $HOME/hpc_slurm.config \
  --input guides.txt \
  --genome GRCh38 \
  --prefix my_guides \
  --outdir results \
  -resume  # Resume from last checkpoint
```

### Output Files

Results will be in the `--outdir` directory:

- `{prefix}_CRISPR_primers.txt` - Designed primer sequences
- `{prefix}_amplicons.yaml` - Amplicon definitions (for NGS pipeline)
- `{prefix}_primers.bed` - BED file for genome browser visualization
- `pipeline_info/` - Execution reports and logs

### Troubleshooting

**Issue: "No such file or directory" for reference genome**
- Solution: Ensure bind mounts are configured in `singularity.runOptions`
- Check that reference paths are absolute, not relative

**Issue: SLURM jobs fail with memory errors**
- Solution: Increase `memory` in the config (e.g., `memory = '32.GB'`)

**Issue: Guides don't align**
- Check that guide sequences match your reference genome version
- Multi-mapping guides (align to >1 location) will be reported in warnings

**Issue: Container build fails**
- Ensure you have write access to the build directory
- Use `--ignore-fakeroot-command` flag
- Check network connectivity for downloading tools

### Performance Tuning

For large guide sets (>100 guides):

```groovy
process {
    executor = 'slurm'
    queue = 'normal'
    memory = '32.GB'  // Increase for large genomes
    cpus = 8          // More CPUs for alignment
    time = '4h'       // Longer timeout
}
```

## Introduction

**pfizer-opensource/nf-crispr-primer-design** is a bioinformatics pipeline that designs primers
for sequencing CRISPR-edited target sites. The pipeline takes CRISPR guide sequences as
input, finds their location in a reference genome, and then designs primers to amplify
the edited region. In addition to outputing target-specific primers, the pipeline can
also generate primers with NGS adapter sequences added on. This pipeline is a companion
to the **pfizer-opensource/nf-gene-editing-ngs** pipeline, and produces an `amplicons.yaml` file
that is compatible with that gene editing NGS analysis pipeline.

## Usage

> [!NOTE]
> If you are new to Nextflow and nf-core, please refer to [this page](https://nf-co.re/docs/usage/installation) on how to set-up Nextflow.

The only required input file is a tab-delimited text file with guide identifiers and
guide sequences. The input data should look like this:

`guides.txt`:

```tsv
guide_id	guide_seq
HPRT-ctrl	AATTATGGGGATTACTAGGA
```

Each row represents a CRISPR guide, and a primer pair will be designed for that guide.

You will also need to tell the pipeline which reference genome to use for the primer
design and a prefix string to use for naming the output files.

Now, you can run the pipeline using:

<!-- TODO nf-core: update the following command to include all required parameters for a minimal example -->

```bash
nextflow run pfizer-opensource/nf-crispr-primer-design \
   -profile <docker/singularity/.../institute> \
   --input guides.txt \
   --genome GRCh38 \
   --prefix my_guides \
   --outdir <OUTDIR>
```

> [!WARNING]
> Please provide pipeline parameters via the CLI or Nextflow `-params-file` option. Custom config files including those provided by the `-c` Nextflow option can be used to provide any configuration _**except for parameters**_; see [docs](https://nf-co.re/docs/usage/getting_started/configuration#custom-configuration-files).

## Credits

pfizer-opensource/nf-crispr-primer-design was originally written by Jason Arroyo.

## Contributions and Support

If you would like to contribute to this pipeline, please see the [contributing guidelines](.github/CONTRIBUTING.md).

## Citations

An extensive list of references for the tools used by the pipeline can be found in the [`CITATIONS.md`](CITATIONS.md) file.

This pipeline uses code and infrastructure developed and maintained by the [nf-core](https://nf-co.re) community, reused here under the [MIT license](https://github.com/nf-core/tools/blob/main/LICENSE).

> **The nf-core framework for community-curated bioinformatics pipelines.**
>
> Philip Ewels, Alexander Peltzer, Sven Fillinger, Harshil Patel, Johannes Alneberg, Andreas Wilm, Maxime Ulysse Garcia, Paolo Di Tommaso & Sven Nahnsen.
>
> _Nat Biotechnol._ 2020 Feb 13. doi: [10.1038/s41587-020-0439-x](https://dx.doi.org/10.1038/s41587-020-0439-x).
