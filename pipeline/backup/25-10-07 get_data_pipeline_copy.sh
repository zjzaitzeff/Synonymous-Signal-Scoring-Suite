#!/bin/bash

# This backup was taken before making this script create other slurm scripts for each variant/directory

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
which python
python -V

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
        #inputfile creates the three kinds of files we want
        echo "Running pipeline for: $dir"
        dirname=${dir##*/}

        OUTPUT_DIR="outputs/$dirname"
        mkdir -p $OUTPUT_DIR
        echo "Output dir: $OUTPUT_DIR"

        gene_seq_file="${dir}/gene-${dirname}.fa"
        mRNA_seq_file=$(find "$dir" -maxdepth 1 -type f -name "mRNA-*.fa" ! -name "*trunc*")
        CDS_seq_file=$(find "$dir" -maxdepth 1 -type f -name "CDS-*.fa")
        echo gene file path: $gene_seq_file
        echo mRNA file path: $mRNA_seq_file
        echo CDS file path: $CDS_seq_file
        echo "Script dir: $SCRIPT_DIR"

        # truncate mRNA to the 1000 bases surrounding the variant
        # TODO make this part optional
        echo ""
        echo "Truncating mRNA to $truncate_mRNA_num bases surrounding the variant"
        python truncate_mRNA.py "$mRNA_seq_file" "$truncate_mRNA_num" "$OUTPUT_DIR"
        # get the name of the truncated mRNA file
        mRNA_seq_file_name=$(basename "$mRNA_seq_file" .fa)
        mRNA_seq_file="$OUTPUT_DIR/${mRNA_seq_file_name}_trunc${truncate_mRNA_num}.fa"
        # check if the file exists
        if [ ! -f "$mRNA_seq_file" ]; then
            echo "Error: truncated mRNA file not found: $mRNA_seq_file"
            exit 1
        fi

        # gene_seq_file scripts
        # sei (TFBS)
        # TODO test
        echo -e "\nStarting TFBS prediction with Sei"
        (
            start_tfbs=$(date +%s)
            tfbs_log="${OUTPUT_DIR}/log_TFBS.log"
            cd $SCRIPT_DIR/sei/sei-framework-main
            echo "Moved to sei dir: $(pwd)" > "../../$tfbs_log" 2>&1
            bash run-variantEffectScores.sh "../../$gene_seq_file" "hg38" "../../$OUTPUT_DIR" >> "../../$tfbs_log" 2>&1
            if [ $? -ne 0 ]; then
                echo "Error: TFBS prediction failed. See the log file: $tfbs_log" | tee -a "../../$tfbs_log"
                exit 1
            else
                cd "$SCRIPT_DIR"
                echo "Moved back to main dir: $(pwd)" >> "$tfbs_log" 2>&1
                python rename_plx.py "$OUTPUT_DIR"
                end_tfbs=$(date +%s)
                echo "TFBS prediction finished in $((end_tfbs - start_tfbs)) seconds" | tee -a "$tfbs_log"
            fi
        ) &

        # mRNA_seq_file
        # mRNA secondary structure with vienna
        echo -e "\nStarting mRNA secondary structure prediction with ViennaRNA"
        (
            start_mrna_structure=$(date +%s)
            mrna_structure_log="${OUTPUT_DIR}/log_mrna_structure.log"
            bash run_vienna.sh "$mRNA_seq_file" "$OUTPUT_DIR" >> "$mrna_structure_log" 2>&1
            if [ $? -ne 0 ]; then
                echo "Error: mRNA secondary structure prediction failed. See the log file: $mrna_structure_log"  | tee -a "$mrna_structure_log"
                exit 1
            else
                end_mrna_structure=$(date +%s)
                echo "mRNA secondary structure prediction finished in $((end_mrna_structure - start_mrna_structure)) seconds"  | tee -a "$mrna_structure_log"
            fi
        ) &

        # CDS_seq_file
        # miRNA
        # TODO test
        echo -e "\nStarting miRNA prediction with miRanda, PITA, and TargetScan"
        (
            start_mirna=$(date +%s)
            # TODO make the convertMRNAFASTATargetScan.py and convertMiRNAFASTATargetScan.py scripts the same file
            mirna_log="${OUTPUT_DIR}/log_miRNA.log"
            bash run_miRNA_prediction.sh "$MOTIF_FILE" "$CDS_seq_file" "$OUTPUT_DIR" > "$mirna_log" 2>&1
            if [ $? -ne 0 ]; then
                echo "Error: miRNA prediction failed. See the log file: $mirna_log" | tee -a "$mirna_log"
                exit 1
            else
                end_mirna=$(date +%s)
                echo "miRNA prediction finished in $((end_mirna - start_mirna)) seconds" | tee -a "$mirna_log"
            fi
        ) &

        # codon_efficiency
        # TODO test
        echo -e "\nStarting codon efficiency predictions"
        (
            start_codon_efficiency=$(date +%s)
            codon_efficiency_log="${OUTPUT_DIR}/log_codon_efficiency.log"
            echo "Predicting codon efficiency" > "$codon_efficiency_log" 2>&1
            python find_codon_efficiency.py "$CDS_seq_file" "$OUTPUT_DIR" >> "$codon_efficiency_log" 2>&1
            if [ $? -ne 0 ]; then
                echo "Error: Codon efficiency prediction failed. See the log file: $codon_efficiency_log"  | tee -a "$codon_efficiency_log"
                exit 1
            fi

            python $SCRIPT_DIR/ExtRamp.py -i "$gene_seq_file" -o "$OUTPUT_DIR/PLX_extramp.fasta" -a relative_values.csv >> "$codon_efficiency_log" 2>&1
            if [ $? -ne 0 ]; then
                echo "Error: ExtRamp prediction failed. See the log file: $codon_efficiency_log" | tee -a "$codon_efficiency_log"
                exit 1
            else
                end_codon_efficiency=$(date +%s)
                echo "Codon efficiency prediction finished in $((end_codon_efficiency - start_codon_efficiency)) seconds" | tee -a "$codon_efficiency_log"
            fi
        ) &

        # wait for all background processes to finish
        wait

        # summary
        python write_summary.py "$OUTPUT_DIR"

        exit 0
    fi
done