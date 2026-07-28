# pfizer-opensource/nf-crispr-primer-design: Changelog

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## v2.0.1 - 2026-07-27

### `Fixed`

- **Improved multi-mapper handling**: Pipeline now continues when some guides have 0 or >1 alignments
  - Logs warnings for guides that don't align uniquely
  - Reports how many guides will proceed to primer design
  - Only fails if ALL guides fail to align uniquely
  - This allows mixed guide sets (some unique, some multi-mapping) to proceed with the uniquely-aligned guides
- Bumped container tool version from 1.0.0 to 1.0.1

## v2.0.0 - 2026-07-26

### `Dependencies` - **BREAKING CHANGES**

**Container Base Image:**
- Updated Alpine Linux from 3.15 to 3.23 (3.15 reached EOL on 2026-04-01)

**Bioinformatics Tools:**
- Updated Bowtie2 from 2.3.4.3 (2018) to 2.5.5 (2026)
  - Removed obsolete processor_support.h patch (no longer needed)
- Updated Samtools from 1.9 (2018) to 1.24 (2026)
  - Includes security fixes for CVE-2026-31972 and CVE-2026-31973
- Updated Bedtools from 2.30.0 to 2.31.1
- Bedops remains at 2.4.41 (already latest)

**Python Dependencies (CRISPR Primer Design Tool):**
- **SECURITY CRITICAL**: Updated PyYAML from >=5.1.2 to >=6.0.3
  - Fixes CVE-2019-20477, CVE-2020-1747, CVE-2020-14343 (arbitrary code execution vulnerabilities)
  - Breaking change: `yaml.load()` now requires explicit Loader (code already used `yaml.safe_load()`)
- Updated confuse from >=1.7.0,<2 to >=2.2.0,<3
  - Module restructuring (imports remain compatible)
  - Template behavior changes handled correctly
- Updated primer3-py from >=0.6.1,<1 to >=2.3.0,<3
  - **BREAKING**: Migrated from old API (`primer3.designPrimers()`, `primer3.setP3Globals()`) to new API (`primer3.design_primers()`)
  - All primer design calls updated to use new v2.x API with `seq_args` and `global_args` parameters

### `Fixed`

- Primer design code now compatible with primer3-py 2.x API
- Removed unnecessary Bowtie2 build patch
- All security vulnerabilities in Python dependencies patched

### `Changed`

- Pipeline now requires modern dependency versions
- Container builds on Alpine 3.23 with latest security updates
- All bioinformatics tools use current stable versions

## v1.0.1 - [Previous date]

Previous release.

## v1.0.0dev - [date]

Initial release of pfizer-opensource/nf-crispr-primer-design, created with the [nf-core](https://nf-co.re/) template.

### `Added`

### `Fixed`

### `Dependencies`

### `Deprecated`
