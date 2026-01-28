Based on my very crude test of TargetScan using IRGM and miR-196, this might work!

I extracted IRGM sequences from Jac and Tessa's project for human, mouse, and rat sequences (the top sequence in each .fa file, not sure if those were the right isoforms)
I then aligned the sequences using MUSCLE and put the alignments in the correct format, found in IRGM_muscle.txt.
I then extracted all miR-196 data from the miR_Family_Info.txt file, downloaded from miR Family on the site: https://www.targetscan.org/cgi-bin/targetscan/data_download.vert80.cgi
I then ran this command to get the results (from the parent folder): 
```
./targetscan_70.pl IRGM/miR-196_info.txt IRGM/IRGM_muscle.txt IRGM/IRGM_output.tsv
```

It looks like the correct location for humans is detected! Again, this was a very crude test, but it looks like it might work.
It will take a LOT of work to get TargetScan set up for CDS regions, but if it works, this may be a viable option.