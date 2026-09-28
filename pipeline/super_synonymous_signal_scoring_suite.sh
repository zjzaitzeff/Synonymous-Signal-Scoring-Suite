#!/bin/bash
#SBATCH --time=08:00:00
#SBATCH --ntasks=1
#SBATCH --nodes=1
#SBATCH --mem-per-cpu=2G
#SBATCH -J "synonymousEffectsPipeline"
#SBATCH --output=slurm-%x.%j.out
#SBATCH --mail-user=cloward9@byu.edu
#SBATCH --mail-type=END
#SBATCH --mail-type=FAIL

# VCF -> SpliceAI
# gene FASTA -> TFBS
# mRNA FASTA -> miRNA, mRNA ss
# CDS -> codon efficiency, ExtRamp

# Usage Examples:
# Human:
# bash super_synonymous_signal_scoring_suite.sh -i inputs/one_syn_var.vcf -o one_var_output -s True
# bash super_synonymous_signal_scoring_suite.sh -i inputs/ten_syn_var.vcf -o ten_var_outputs
# Snake:
# bash super_synonymous_signal_scoring_suite.sh -i inputs/snake/Extracted_SNPs_for_Matt.recode.vcf -o outputs_snake -m ref/snake/snake_motif_file.txt -g ref/snake/genomic.gff -w ref/snake/GCF_009769535.1_rThaEle1.pri_genomic.fna -e ref/snake/snake_codon_eff.csv -s True -x False
# bash predict_one_variant.sh outputs_snake/inputs/NDUFB6-NC_045543.1-60321940 outputs_snake/NDUFB6-NC_045543.1-60321940 ref/snake/snake_motif_file.txt 500 ref/snake/GCF_009769535.1_rThaEle1.pri_genomic.fna ref/snake/genomic.gff ref/snake/snake_codon_eff.csv '' ''

# parse arguments
show_help() {
    echo "Options:"
    echo "-i input file"
    echo "-o output folder"
    echo "-m Motif file"
    echo "-g GFF/GTF file"
    echo "-w Reference FASTA file"
    echo "-e Relative codon efficiency file"
    echo "-n Truncate mRNA number"
    echo "-s SLURM (True or False)"
    echo "-d DOCKER (True or False)"
    echo "-c Clinvar VCF"
    echo "-t Time per variant"
    echo "-x Disable enformer (Non-human test)"
    echo "-h Usage"
}

MOTIF_FILE="ref/miR_Family_Info_Human.fa"
truncate_mRNA_num=500
CLINVAR_VCF=""
SLURM=False
DOCKER=False
TIME_PER_VARIANT="00:30:00"
GFF="ref/GCF_000001405.40_genomic.gff"
REF_FASTA="ref/GCF_000001405.40_GRCh38.p14_genomic.fna"
EFF_FILE="ref/GRCh38_longest_isoforms-wij.csv"
USE_ENFORMER=True
while getopts "i:o:m:n:c:s:d:t:g:w:e:q:h:x" opt; do
    case ${opt} in
        i) INPUT_FILE=$OPTARG ;;
        o) OUTPUTS_FOLDER=$OPTARG ;;
        m) MOTIF_FILE=$OPTARG ;;
        n) truncate_mRNA_num=$OPTARG ;;
        c) CLINVAR_VCF=$OPTARG ;;
        s) SLURM=$OPTARG ;;
        d) DOCKER=$OPTARG ;;
        t) TIME_PER_VARIANT=$OPTARG ;;
        g) GFF=$OPTARG ;;
        w) REF_FASTA=$OPTARG ;;
        e) EFF_FILE=$OPTARG ;;
        x) USE_ENFORMER=$OPTARG ;;
        h|\?) show_help; exit 0 ;;
    esac
done

if [[ -z "$INPUT_FILE" ]]; then
    echo -e "\tA path to the <INPUT_FILE> is required.\nExiting."
    exit 2
fi
if [[ -z "$OUTPUTS_FOLDER" ]]; then
    echo -e "\tA path to the <OUTPUTS_FOLDER> is required.\nExiting."
    exit 2
else
    # remove trailing forward slash
    OUTPUTS_FOLDER="${OUTPUTS_FOLDER%/}"
fi

# INPUTS
INPUTS_FOLDER="$OUTPUTS_FOLDER/inputs"
RESULTS_FOLDER="$OUTPUTS_FOLDER"
mkdir -p "$INPUTS_FOLDER"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

####################################################################################################
# get the CDS and RNA file

# get input file directory and name
INPUT_FILE_NAME="${INPUT_FILE##*/}"
INPUT_FILE_NAME="${INPUT_FILE_NAME%.vcf.gz}"
INPUT_FILE_NAME="${INPUT_FILE_NAME%.vcf}"

# remove samples from the input VCF and replace chromosome IDs with RefSeq chromosome IDs
NEW_INPUT_FILE="${INPUTS_FOLDER}/${INPUT_FILE_NAME}-samples-removed.vcf"
CHROM_RENAME_FILE="${SCRIPT_DIR}/analysis/refseq_chrom_rename.tsv"
bcftools view -G "$INPUT_FILE" -Ou | bcftools annotate --rename-chrs "$CHROM_RENAME_FILE" -Ov -o "$NEW_INPUT_FILE"

# bgzip and index the VCF
BG_INPUT_FILE=""
if [[ "$NEW_INPUT_FILE" == *.vcf ]]; then
    bgzip -c "$NEW_INPUT_FILE" > "${NEW_INPUT_FILE}.gz"
    tabix -p vcf "${NEW_INPUT_FILE}.gz"
    BG_INPUT_FILE="${NEW_INPUT_FILE}.gz"
    echo "Bgzipped and indexed VCF"
else
    echo "Unsupported VCF format: $NEW_INPUT_FILE" >&2
    exit 1
fi

if [[ -z "$BG_INPUT_FILE" ]]; then
    echo "FATAL: BG_INPUT_FILE not set" >&2
    exit 1
fi

# VCF to Fasta
#python vcf2fasta.py --vcf "inputs/syn_variants.vcf.gz" --fasta "ref/GCF_000001405.40_GRCh38.p14_genomic.fna" --gff "ref/GCF_000001405.40_genomic.gff" --out "outputs/inputs" --feat "mRNA,CDS" --addref --skip --force --skipscaffoldcontigs --blend --mane --byvariant
echo ""
echo "Running vcf2fasta.py"
vcf2fasta_cmd=(python analysis/vcf2fasta.py --vcf "$BG_INPUT_FILE" --fasta "$REF_FASTA" --gff "$GFF" --out "$INPUTS_FOLDER" --feat "mRNA,CDS,transcript" --addref --skip --force --skipscaffoldcontigs --blend --mane --byvariant)
printf '%q ' "${vcf2fasta_cmd[@]}"
echo
"${vcf2fasta_cmd[@]}"
echo ""
python analysis/prep_single_variant_vcfs.py "$NEW_INPUT_FILE" "$INPUTS_FOLDER" "ncbi"
python analysis/prep_single_variant_vcfs.py "$NEW_INPUT_FILE" "$INPUTS_FOLDER" "chr"
echo ""

# generate a SpliceAI annotation file if not using default GFF, putting it in the INPUTS_FOLDER
SPLICEAI_ANNOTATION="$GFF"
spliceai_annotation_name="$(basename "$SPLICEAI_ANNOTATION")"
spliceai_annotation_name_lower="$(printf '%s' "$spliceai_annotation_name" | tr '[:upper:]' '[:lower:]')"

case "$spliceai_annotation_name_lower" in
    gcf_000001405.40_genomic.gff)
        SPLICEAI_ANNOTATION="splice_site/spliceai/annotations/GCF_000001405.40.txt"
        ;;
    *.gtf|*.gff|*.gff3)
        annotation_base="${spliceai_annotation_name%.*}"
        generated_spliceai_annotation="$INPUTS_FOLDER/${annotation_base}.spliceai_annotation.txt"
        ANNOTATION_GENERATOR="$SCRIPT_DIR/splice_site/spliceai/create_spliceai_annonation_from_gff.py"

        if [[ ! -s "$generated_spliceai_annotation" ]]; then
            echo "Generating SpliceAI annotation from $SPLICEAI_ANNOTATION..."
            if ! python "$ANNOTATION_GENERATOR" "$SPLICEAI_ANNOTATION" "$generated_spliceai_annotation"; then
                echo "Error: failed to generate SpliceAI annotation from $SPLICEAI_ANNOTATION." >&2
                exit 1
            fi
        else
            echo "Using existing SpliceAI annotation: $generated_spliceai_annotation"
        fi

        SPLICEAI_ANNOTATION="$generated_spliceai_annotation"
        ;;
esac

####################################################################################################
echo "Running each variant through predict_one_variant.sh"
# Initialize an empty list to track Job IDs
ALL_JOB_IDS=()

# loop through each directory in inputs
for INPUT_DIR in $INPUTS_FOLDER/*; do
    if [[ -d "$INPUT_DIR" ]]; then
        dirname=${INPUT_DIR##*/}
        OUTPUT_DIR="$OUTPUTS_FOLDER/$dirname"
        mkdir -p $OUTPUT_DIR

        # generate the command as an array to be used elsewhere
        predict_one_variant_cmd=(
            bash predict_one_variant.sh
            "$INPUT_DIR"
            "$OUTPUT_DIR"
            "$MOTIF_FILE"
            "$truncate_mRNA_num"
            "$REF_FASTA"
            "$GFF"
            "$EFF_FILE"
            "$USE_ENFORMER"
            "$CLINVAR_VCF"
            "$SPLICEAI_ANNOTATION"
        )
        
        # if slurm
        if [ "$SLURM" = True ]; then
            mkdir -p $OUTPUT_DIR/slurm
            slurm_file_path="$OUTPUT_DIR/slurm_predict_one_variant.sh"
            echo "#!/bin/bash" > "$slurm_file_path"
            echo "#SBATCH --time=$TIME_PER_VARIANT" >> "$slurm_file_path"
            echo "#SBATCH --ntasks=4" >> "$slurm_file_path"
            echo "#SBATCH --nodes=1" >> "$slurm_file_path"
            echo "#SBATCH --mem-per-cpu=8G" >> "$slurm_file_path"
            echo "#SBATCH -J \"predict-$dirname\"" >> "$slurm_file_path"
            echo "#SBATCH --output=$OUTPUT_DIR/slurm/slurm-%x.%j.out" >> "$slurm_file_path"
            echo "" >> "$slurm_file_path"
            printf '%q ' "${predict_one_variant_cmd[@]}" >> "$slurm_file_path"
            printf '\n' >> "$slurm_file_path"

            echo -e "\t$slurm_file_path"

            #keep track of slurm jobs
            JOB_ID=$(sbatch "$slurm_file_path" | awk '{print $4}')
            ALL_JOB_IDS+=($JOB_ID)
        else
            echo "predicting variant"
            printf 'Running:'
            printf ' %q' "${predict_one_variant_cmd[@]}"
            printf '\n'
            "${predict_one_variant_cmd[@]}"
            echo ""
        fi
    fi
done

#If using SLURM, wait for all captured Job IDs to finish
if [ "$SLURM" = True ] && [ ${#ALL_JOB_IDS[@]} -gt 0 ]; then
    echo "Waiting for ${#ALL_JOB_IDS[@]} variant jobs to complete..."
    
    # Convert array to comma-separated string for squeue
    ID_LIST=$(IFS=,; echo "${ALL_JOB_IDS[*]}")
    
    # This loop checks the queue every 5 seconds
    while squeue -j "$ID_LIST" -h | grep -q ' '; do
        sleep 5
    done
    echo "All jobs finished."
fi

echo "writing master summary"
python analysis/master_summary.py "$OUTPUTS_FOLDER" "$RESULTS_FOLDER/master_summary.tsv"

echo -e "\nAll done!"
