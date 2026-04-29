This folder contains the human GRCh38.p14 genome, specifically NCBI GCF_000001405.40.

It was downloaded using NCBI's datasets tool, which was downloaded 25/08/11 and is version 18.5.1.

The commands found in [download_and_extract_ref.sh](./download_and_extract_ref.sh) were used to download the important human reference files we needed and extract them.
```
./datasets download genome accession GCF_000001405.40 --include gff3,rna,cds,genome,seq-report
```

[miR_Family_Info_Human.fa](./miR_Family_Info_Human.fa) and [miR_Family_Info_Human.txt](./miR_Family_Info_Human.txt) were copied from [../../miRNA/inputs/](../../miRNA/inputs/). They were created by removing non-human motifs from a TargetScan file.

The clinvar VCF was downloaded on 25/10/15 from [here](https://ftp.ncbi.nlm.nih.gov/pub/clinvar/vcf_GRCh38/).