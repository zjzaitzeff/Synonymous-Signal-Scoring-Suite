# This file downloads and processes the human GCF_000001405.40 reference genome using the NCBI datasets tool.

# Download the reference genome
echo "Downloading reference genome..."
./datasets download genome accession GCF_000001405.40 --include gff3,rna,cds,genome,seq-report
echo "Download complete."

# Extract the downloaded files from the ncbi_dataset.zip
echo "Unzipping downloaded files..."
unzip ncbi_dataset.zip -d ncbi_dataset
echo "Unzip complete."

# Move the extracted files to this directory
mv ncbi_dataset/ncbi_dataset/data/GCF_000001405.40/genomic.gff ./GCF_000001405.40_genomic.gff
mv ncbi_dataset/ncbi_dataset/data/GCF_000001405.40/rna.fna ./GCF_000001405.40_rna.fna
mv ncbi_dataset/ncbi_dataset/data/GCF_000001405.40/cds_from_genomic.fna ./GCF_000001405.40_cds_from_genomic.fna
mv ncbi_dataset/ncbi_dataset/data/GCF_000001405.40/GCF_000001405.40_GRCh38.p14_genomic.fna ./GCF_000001405.40_GRCh38.p14_genomic.fna
mv ncbi_dataset/ncbi_dataset/data/GCF_000001405.40/sequence_report.jsonl ./GCF_000001405.40_sequence_report.jsonl
mv ncbi_dataset/ncbi_dataset/data/dataset_catalog.json ./GCF_000001405.40_dataset_catalog.json
mv ncbi_dataset/md5sum.txt ./GCF_000001405.40_md5sum.txt

# delete the ncbi_dataset zip and directory
rm -r ncbi_dataset.zip ncbi_dataset

echo "Finished processing reference genome files."