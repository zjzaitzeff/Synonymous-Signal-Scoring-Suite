# Notes by Matthew Cloward
1. I downloaded the 64 bit version of PITA from [here](https://web.archive.org/web/20231218021120/https://genie.weizmann.ac.il/pubs/mir07/mir07_exe.html). Additional documentation (very little) is also available on that page.

2. I then unzipped it (tar -xvfz pita_prediction.tar.gz) and ran make install

3. I changed line 201 in [join.pl](./lib/join.pl) from
```
if(defined(@fill_lines) and $#fill_lines>=0)
```
to
```
if(@fill_lines and $#fill_lines>=0)
```
since the old line is no longer accepted since Perl 5.22.

4. I made edits to most of the pearl scripts in the lib folder. Instead of replacing EXE_BASE_DIR with the absolute path to the directory, I replaced it with "$scriptDir" and at the top of each modified file, I put the following code:
```
use Cwd 'abs_path';
use File::Basename;
my $scriptDir = dirname(abs_path($0));
```
This code gets the path of the folder containing the file, making it so each file can require the other lib files regardless of the current working directory. A few files needed a modified version of this fix, such as [pita_prediction.pl](./pita_prediction.pl) and [RNAddG_compute.pl](./lib/RNAddG_compute.pl), which needed the updated paths formated slightly differently.
This fix renders the Makefile unnecessary, except to run the following two lines, which I have already done. As such, I have deleted the Makefile to avoid confusion.
```
chmod -R 755 lib Bin pita_prediction.pl; \
chmod 775 known_mirs;
```


You can test the script with their example data:
```
./pita_prediction.pl -utr input_utr.fa -mir input_microRNAs.fa -prefix example -gxp
```
Or on my data for BCL2L12:
```
./pita_prediction.pl -utr ../inputs/BCL2L12/BCL2L12-seq-isoform6.fasta -mir ../inputs/BCL2L12/miR-671-5p-binding.fasta -prefix ../outputs/BCL2L12/
```
or for SOD1
```
./pita_prediction.pl -utr ../inputs/SOD1/sod1.fa -mir ../inputs/miR.fa -prefix SOD1/sod1
```