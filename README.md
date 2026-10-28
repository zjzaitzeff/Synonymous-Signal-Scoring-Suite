
Congratulations! You downloaded this off the github. This README will detail the system requirements and installation setup for the Pipeline. 

## Requirements
- [Conda](https://docs.conda.io/en/latest/miniconda.html) (Miniconda or Anaconda)
- [Docker Desktop](https://www.docker.com/products/docker-desktop/), installed and running

## Setup
Some required files are too large for GitHub, so setup involves downloading them and compiling a few tools for your machine.

All commands below start from the repository root. Before you begin, open a terminal in the repository root and run:

# Create virtual enviornment
conda env create -f environment.yml  
conda activate synonymous-effects

if the above .yml file does not work, replace it with local_env.yml.

## Download and create Uninstalled Files

Due to size issues not all the required files come with the GitHub. Please follow the following instructions to ensure you download the correct files and put them in the right places.

# human genome

cd pipeline/ref
bash download_and_extract_ref_genbank.sh
mv hg38.fa ../../
mv hg38.fa.fai ../../

# GCF files

From the main folder run:
cd pipeline/ref
bash download_and_extract_ref.sh

# Enformer variables

With virtual environment:
python -m pip install kagglehub
python download_enformer_model.py
cp <extracted_model_path>/variables/variables.data-00000-of-00001 model/variables 

# hardware-specific ViennaRNA build files and programs for PITA

In virtual environment:
cd pipeline/mRNA_binding/pita/Bin/ViennaRNA/ViennaRNA-1.6
./configure CFLAGS="-g -O2 -fgnu89-inline" --without-perl
touch RNAforester/man/RNAforester.1
make

Note: ViennaRNA must be compiled unto your computer and builds many tools this pipeline doesn't need. If there are errors it is likely the tools still works.

# hardware-specific miRanda build files

from main with the virtual enviornment:
cd pipeline/mRNA_binding/miRanda/miRanda-3.3a
./configure
make CFLAGS="-fcommon"

# Vienna

cd mRNA_secondary_structure
mkdir Vienna
cd Vienna
curl -O https://www.tbi.univie.ac.at/RNA/download/sourcecode/2_7_x/ViennaRNA-2.7.0.tar.gz
tar -zxvf ViennaRNA-2.7.0.tar.gz
cd ViennaRNA-2.7.0
./configure
make
sudo make install

# DOCKER SETUP
------------------------------------
If running the the pipeline locally doesn't work or would if you would rather use a docker image, follow the steps after installation. 
You can find information on how to install docker here: https://www.docker.com/products/docker-desktop/
------------------------------------

PIPELINE SETUP
-------------------------------------
Once docker is running run in your terminal the following commands in order from the super-synonymous-scoring-suite:
cd pipeline
docker build -t pipeline_snv .
        The step above should take around 3290.5s, but it could take longer or less time.

Once complete you can run the following examples in your terminal:

docker run --rm -v $(pwd)/../inputs_test:/pipeline/inputs_test -v $(pwd)/../more_testing:/pipeline/more_testing pipeline_snv /pipeline/inputs_test /pipeline/more_testing /pipeline/ref/miR_Family_Info_Human.fa 500
docker run --rm -v $(pwd)/../inputs_test:/pipeline/inputs_test -v $(pwd)/../outputs_test:/pipeline/outputs_test pipeline_snv /pipeline/inputs_test /pipeline/outputs_test /pipeline/ref/miR_Family_Info_Human.fa 500
------------------------------------

Important Notes
-------------------------------------
In order to generate output files onto your computer you must mount them unto the docker in the command line. Mounting should occur before "pipeline_snv" in the command line. The names "inputs_test" and "more_testing" are not hard coded into the pipeline so you can name them however you would like when you mount them. 

Ex: -v $(pwd)/../inputs_test:/pipeline/inputs_test or -v $(pwd)/../more_testing:/pipeline/more_testing


