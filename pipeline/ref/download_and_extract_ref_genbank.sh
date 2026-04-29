# This file downloads and processes the human GCA_000001405.29 reference genome from UCSC.

if [[ -f hg38.fa && -f hg38.fa.fai ]]; then
    echo "hg38.fa and hg38.fa.fai already present. Skipping reference download, decompression, and indexing."
else
    # Download the reference genome
    echo "Downloading reference genome..."
    wget https://hgdownload.soe.ucsc.edu/goldenPath/hg38/bigZips/hg38.fa.gz
    echo "Download complete."

    # Decompress the UCSC gzip FASTA before indexing. `samtools faidx`
    echo "Decompressing reference genome..."
    gunzip -f hg38.fa.gz
    echo "Decompression complete."

    # Index the reference genome using samtools faidx
    echo "Indexing reference genome..."
    samtools faidx hg38.fa
    echo "Indexing complete."
fi

# Download the reference genome annotation (GTF file)
if [[ -f hg38.ncbiRefSeq.gtf ]]; then
    echo "hg38.ncbiRefSeq.gtf already present. Skipping annotation download."
else
    echo "Downloading reference genome annotation..."
    wget https://hgdownload.soe.ucsc.edu/goldenPath/hg38/bigZips/genes/hg38.ncbiRefSeq.gtf.gz
    echo "Download complete."
    echo "Decompressing reference genome annotation..."
    gunzip -f hg38.ncbiRefSeq.gtf.gz
    echo "Decompression complete."
fi

echo "Finished processing GeneBank reference genome files."
