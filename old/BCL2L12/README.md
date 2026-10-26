I deduced that the paper "Whole-genome sequencing identifies a recurrent functional synonymous mutation in melanoma" used BCL2L12 isoform 6 in their miRanda calculation. Isoform 1 does not yeild their results.

Run the following command to get something like what they got:
```
./miranda ../inputs/BCL2L12/miR-671-5p-binding.fasta ../inputs/BCL2L12/BCL2L12-seq-isoform6.fasta -out BCL2L12/BCL2L12-isoform6-output.txt -sc 130
```

Note that I intentionally added the 130 cutoff to show that the wild type sequence gets a score of 147 while the mutant gets a score of 131