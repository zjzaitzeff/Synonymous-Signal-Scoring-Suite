Matthew here, documenting my progress.
Before reading below, it is clear to me that mRNA structure prediction will probably be the slowest step of our pipeline. Most of the scripts described below are slow, not unreasonably slow, but not lightning fast.
# Installation:
I downloaded the tarball for this project [here](https://rna.urmc.rochester.edu/RNAstructureDownload.html). It's the Linux 64-bit (tarball) for "Text (Command-Line) Interfaces."
I then extracted it
```
tar -xvzf 
```
The installation instructions [here](https://rna.urmc.rochester.edu/Overview/Installation_Instructions_Linux.html) say that: 
* The different executables are available in the [exe](./exe/) folder.
* [Thermodynamic parameters should be set](https://rna.urmc.rochester.edu/Text/Thermodynamics.html). I'm assuming defaults are fine. Before running any programs, a path must be set to the folder containing the thermodynamic parameters in the terminal like so (this may be challenging but not imposible to set up in a Docker package). Don't forget to switch my netID out for yours!
```
export DATAPATH=/fslhome/cloward9/fsl_groups/fslg_RidgeLab/nobackup/archive/synonymousEffectsPipeline/sandbox/mRNA/RNAstructure/data_tables/
```
* Additional documentation for the command line is [here](https://rna.urmc.rochester.edu/Text/index.html)

# Programs Overview
RNAStructure is a collection of programs for different tasks, some of which are relevant to our project and others less so. Here are a few I think will be relevant.
## [dynalign_ii](./exe/dynalign_ii)
["Find a secondary structure common to two sequences."](https://rna.urmc.rochester.edu/Text/dynalign.html)
This seems to be pretty slow in the windows GUI and only made it a 3rd of the way in 3 hours on the command line. If it weren't so slow, it would be super helpful for comparing the difference between the secondary structures of two sequences.
[dynalign_ii-smp](./exe/dynalign_ii-smp) is for parallelization
```
# run this from the mRNA folder
./RNAstructure/exe/dynalign_ii ./inputs/COMT/dynalign_ii_config.txt 
```
## Predict a Secondary Structure
According to [this page](https://rna.urmc.rochester.edu/RNAstructureWeb/Manual/Predict1.html), the webserver combines 4 algorithms to predict secondary structure: partition, Fold, MaxExpect, and ProbKnot. Each produces a different hypothesis about what the secondary structure might look like. Descriptions of each output are available [here](https://rna.urmc.rochester.edu/tutorials/workshop/Predict.html) under part "3. Viewing the Results"
After reading them over, MaxExpect says: "the base pairs predicted in the MEA structure (MaxExpect), on average, are slightly more likely to be correct than those predicted in the MFE (Fold) structure." However, even when threaded on 4 cores, it takes just over 10 minutes on one MB-COMT sequence. MFE took about 2 minutes on the same sequence. I think we'll use MFE (Fold) since it is paralellizable and results in the minimum free energy, which is typically what scientists are looking for. Below, I have written some example commands for each of the algorithms.
### [partition](https://rna.urmc.rochester.edu/Text/partition.html)
```
export OMP_NUM_THREADS=$SLURM_CPUS_ON_NODE
./RNAstructure/exe/partition-smp ./inputs/COMT/MB-COMT-wild.fasta ./inputs/COMT/MB-COMT-wild.pfs
```
### [Fold](https://rna.urmc.rochester.edu/Text/Fold.html)
```
export OMP_NUM_THREADS=$SLURM_CPUS_ON_NODE
./RNAstructure/exe/Fold-smp ./inputs/COMT/MB-COMT-wild.fasta ./inputs/COMT/MB-COMT-wild-MFE.ct
```
### [MaxExpect](https://rna.urmc.rochester.edu/Text/MaxExpect.html)
```
# There are two ways to run this (that give the exact same output). The first one is much faster if multiple cores are available. It runs partition-smp (threaded) first and feeds the result into MaxExpect. 4 cores took just over 10 minutes as opposed to 30 minutes on one core. This first method can be run with the following three commands:
export OMP_NUM_THREADS=$SLURM_CPUS_ON_NODE
./RNAstructure/exe/partition-smp ./inputs/COMT/MB-COMT-wild.fasta ./inputs/COMT/MB-COMT-wild.pfs
./RNAstructure/exe/MaxExpect ./inputs/COMT/MB-COMT-wild.pfs ./inputs/COMT/MB-COMT-wild-MEA.ct
# The second way is to pass in the sequence directly which still appears to run the partition function, but doesn't output the .pfs file. This method is not threaded and takes more time.
./RNAstructure/exe/MaxExpect --sequence ./inputs/COMT/MB-COMT-wild.fasta ./inputs/COMT/MB-COMT-wild-MEA.ct
```