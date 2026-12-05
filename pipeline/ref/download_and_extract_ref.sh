# # This file downloads and processes the human GCF_000001405.40 reference genome using the NCBI datasets tool.

# # Download the reference genome
# echo "Downloading reference genome..."
# ./datasets download genome accession GCF_000001405.40 --include gff3,rna,cds,genome,seq-report
# echo "Download complete."

# # Extract the downloaded files from the ncbi_dataset.zip
# echo "Unzipping downloaded files..."
# unzip ncbi_dataset.zip -d ncbi_dataset
# echo "Unzip complete."

# # Move the extracted files to this directory
# mv ncbi_dataset/ncbi_dataset/data/GCF_000001405.40/genomic.gff ./GCF_000001405.40_genomic.gff
# mv ncbi_dataset/ncbi_dataset/data/GCF_000001405.40/rna.fna ./GCF_000001405.40_rna.fna
# mv ncbi_dataset/ncbi_dataset/data/GCF_000001405.40/cds_from_genomic.fna ./GCF_000001405.40_cds_from_genomic.fna
# mv ncbi_dataset/ncbi_dataset/data/GCF_000001405.40/GCF_000001405.40_GRCh38.p14_genomic.fna ./GCF_000001405.40_GRCh38.p14_genomic.fna
# mv ncbi_dataset/ncbi_dataset/data/GCF_000001405.40/sequence_report.jsonl ./GCF_000001405.40_sequence_report.jsonl
# mv ncbi_dataset/ncbi_dataset/data/dataset_catalog.json ./GCF_000001405.40_dataset_catalog.json
# mv ncbi_dataset/md5sum.txt ./GCF_000001405.40_md5sum.txt

# # delete the ncbi_dataset zip and directory
# rm -r ncbi_dataset.zip ncbi_dataset

# echo "Finished processing reference genome files."

# above is the old code that maybe worked below is the code claude recommended
#!/usr/bin/env bash
# Downloads and processes the human GCF_000001405.40 (GRCh38.p14) reference
# genome using the NCBI datasets tool.
#
# Run it from anywhere, with the synonymous-effects Conda environment active:
#   bash pipeline/ref/download_and_extract_ref.sh

# Stop at the first failed command, unset variable or failed pipe,
# instead of carrying on and producing missing or partial files.
set -euo pipefail

ACCESSION="GCF_000001405.40"
ASSEMBLY="GRCh38.p14"

# Always work in the folder this script lives in (pipeline/ref),
# whichever folder it was run from.
cd "$(dirname "$0")"

# --- Check the required tools are installed ----------------------------------
missing=()
for tool in datasets unzip; do
    command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
done
if [ "${#missing[@]}" -gt 0 ]; then
    echo "ERROR: missing required tool(s): ${missing[*]}" >&2
    echo "Activate the environment (conda activate synonymous-effects), or install them with:" >&2
    echo "  conda install -c conda-forge ncbi-datasets-cli unzip" >&2
    exit 1
fi

# --- Skip if already done ----------------------------------------------------
if [ -f "${ACCESSION}_${ASSEMBLY}_genomic.fna" ] && [ -f "${ACCESSION}_genomic.gff" ]; then
    echo "Reference files already exist in $(pwd); nothing to do."
    echo "Delete the ${ACCESSION}_* files to download them again."
    exit 0
fi

# Remove leftovers from an earlier run that was interrupted.
rm -rf ncbi_dataset.zip ncbi_dataset

# --- Download ----------------------------------------------------------------
echo "Downloading reference genome (several GB; this can take a while)..."
datasets download genome accession "$ACCESSION" \
    --include gff3,rna,cds,genome,seq-report \
    --filename ncbi_dataset.zip
echo "Download complete."

# --- Unzip -------------------------------------------------------------------
echo "Unzipping downloaded files..."
unzip -q ncbi_dataset.zip -d ncbi_dataset
echo "Unzip complete."

# --- Verify against NCBI's checksums -----------------------------------------
echo "Verifying checksums..."
(
    cd ncbi_dataset
    if command -v md5sum >/dev/null 2>&1; then
        md5sum -c --quiet md5sum.txt
    else
        # macOS has 'md5' instead of 'md5sum'.
        while read -r expected file; do
            actual="$(md5 -q "$file")"
            if [ "$actual" != "$expected" ]; then
                echo "Checksum mismatch: $file" >&2
                exit 1
            fi
        done < md5sum.txt
    fi
) || {
    echo "ERROR: the download is corrupted. Run this script again to retry." >&2
    rm -rf ncbi_dataset.zip ncbi_dataset
    exit 1
}
echo "Checksums OK."

# --- Move the files into this folder -----------------------------------------
DATA="ncbi_dataset/ncbi_dataset/data"
mv "$DATA/$ACCESSION/genomic.gff"                         "./${ACCESSION}_genomic.gff"
mv "$DATA/$ACCESSION/rna.fna"                             "./${ACCESSION}_rna.fna"
mv "$DATA/$ACCESSION/cds_from_genomic.fna"                "./${ACCESSION}_cds_from_genomic.fna"
mv "$DATA/$ACCESSION/${ACCESSION}_${ASSEMBLY}_genomic.fna" "./${ACCESSION}_${ASSEMBLY}_genomic.fna"
mv "$DATA/$ACCESSION/sequence_report.jsonl"               "./${ACCESSION}_sequence_report.jsonl"
mv "$DATA/dataset_catalog.json"                           "./${ACCESSION}_dataset_catalog.json"
mv ncbi_dataset/md5sum.txt                                "./${ACCESSION}_md5sum.txt"

# --- Clean up ----------------------------------------------------------------
rm -rf ncbi_dataset.zip ncbi_dataset

echo "Finished processing reference genome files in $(pwd):"
ls -lh "${ACCESSION}"_*