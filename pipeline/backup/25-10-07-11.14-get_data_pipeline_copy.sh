#!/bin/bash

# backup before adding slurm support

#SBATCH --time=03:00:00   # walltime
#SBATCH --ntasks=32   # number of processor cores (i.e. tasks)
#SBATCH --nodes=1   # number of nodes
#SBATCH --mem-per-cpu=16384M   # memory per CPU core
#SBATCH -J "get pipeline data test"   # job name
#SBATCH --mail-user=zzaitzef@byu.edu   # email address
#SBATCH --mail-type=END
# ARG=$1
# INPUT_FILE=$2
# OUTPUT_DIR=$3
# MOTIF_FILE=$4
# ======== ENVIRONMENT SETUP ========
# Load any required BYU modules first
# module load python/3.10  # or whatever version works with your pipeline
# module load cuda/12.2    # optional if TensorFlow needs GPU

# Activate your environment (update this name)
# source ~/envs/synonymous_pipeline/bin/activate
# OR for conda:
# source ~/miniconda3/etc/profile.d/conda.sh
# conda activate sei_env

# Confirm environment
# which python
# python -V

# Ensure required packages are available
# TODO can't install stuff in a job script because no internet access
# pip install --quiet --user docopt spliceai tensorflow h5py numpy pandas

#RUN!
# cd ~/groups/fslg_RidgeLab/nobackup/archive/synonymousEffectsPipeline/sandbox/pipline_practice
INPUTS_FOLDER=outputs/inputs
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOTIF_FILE=ref/miR_Family_Info_Human.fa

truncate_mRNA_num=1000


# TODO run spliceAI out here
#   spliceai SNP
# cd $SCRIPT_DIR/spliceai
# bash spliceai_snp.sh "$gene_seq_file" "$OUTPUT_DIR"
# cd "$SCRIPT_DIR"
#uses input_file (.vcf)
#   spliceai
#python $SCRIPT_DIR/spliceai/spliceai_custom_seq_copy.py "$INPUT_FILE" "$OUTPUT_DIR"
# python $SCRIPT_DIR/spliceai/spliceai_custom_seq_copy.py ~/fsl_groups/fslg_RidgeLab/nobackup/archive/synonymousEffectsPipeline/sandbox/pipline_practice/inputs/syn_variants.vcf "$OUTPUT_DIR"


#VCF -> SpliceAI
#Gene FASTA -> TFBS
#mRNA FASTA -> miRNA, mRNA ss
#CDS -> codon efficiency
for dir in $INPUTS_FOLDER/*; do
    if [[ -d "$dir" ]]; then
        file_count=$(find "$dir" -maxdepth 1 -type f | wc -l)
        if (( file_count <= 1 )); then # TODO: we don't actually want to skip these entirely, just skip the analyses that don't have files
                echo "Skipping $dir — contains only $file_count file(s)"
                echo "-------------------------------------------"
                continue
        fi
        
        bash predict_one_variant.sh "$dir" "$MOTIF_FILE" "$truncate_mRNA_num"
        if [ $? -ne 0 ]; then
            echo "Error: Pipeline failed for directory: $dir"
            exit 1
        fi
        echo "-------------------------------------------"

        exit 0
    fi
done