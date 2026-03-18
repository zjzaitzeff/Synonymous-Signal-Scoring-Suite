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

# INPUTS
INPUT_FILE=${1:-"inputs/syn_variants.vcf"}
OUTPUTS_FOLDER=${2:-"outputs"}
INPUTS_FOLDER="$OUTPUTS_FOLDER/inputs"
RESULTS_FOLDER="$OUTPUTS_FOLDER/results"
MOTIF_FILE=${3:-"ref/miR_Family_Info_Human.fa"}
truncate_mRNA_num=${4:-500}
CLINVAR_VCF=${5:-""}
SLURM=${6:-False}
TIME_PER_VARIANT=${7:-"00:30:00"}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"


# getting the CDS and RNA file
BG_INPUT_FILE=""

if [[ "$INPUT_FILE" == *.vcf ]]; then
    echo "bgzipping VCF"
    bgzip -c "$INPUT_FILE" > "${INPUT_FILE}.gz"
    tabix -p vcf "${INPUT_FILE}.gz"
    BG_INPUT_FILE="${INPUT_FILE}.gz"

elif [[ "$INPUT_FILE" == *.vcf.gz ]]; then
    if tabix -H "$INPUT_FILE" >/dev/null 2>&1; then
        echo "VCF already bgzipped"
        BG_INPUT_FILE="$INPUT_FILE"
    else
        echo "VCF is gzip but not bgzip — re-compressing"
        gunzip -c "$INPUT_FILE" | bgzip -c > "${INPUT_FILE}.bgz"
        tabix -p vcf "${INPUT_FILE}.bgz"
        BG_INPUT_FILE="${INPUT_FILE}.bgz"
    fi

elif [[ "$INPUT_FILE" == *.vcf.bgz ]]; then
    echo "VCF already bgzipped (.bgz)"
    BG_INPUT_FILE="$INPUT_FILE"

else
    echo "Unsupported VCF format: $INPUT_FILE" >&2
    exit 1
fi

if [[ -z "$BG_INPUT_FILE" ]]; then
    echo "FATAL: BG_INPUT_FILE not set" >&2
    exit 1
fi

#VCF to Fasta
#python vcf2fasta.py --vcf "inputs/syn_variants.vcf.gz" --fasta "ref/GCF_000001405.40_GRCh38.p14_genomic.fna" --gff "ref/GCF_000001405.40_genomic.gff" --out "outputs/inputs" --feat "mRNA,CDS" --addref --skip --force --skipscaffoldcontigs --blend --mane --byvariant
python vcf2fasta.py --vcf "$BG_INPUT_FILE" --fasta "ref/GCF_000001405.40_GRCh38.p14_genomic.fna" --gff "ref/GCF_000001405.40_genomic.gff" --out "$INPUTS_FOLDER" --feat "mRNA,CDS" --addref --skip --force --skipscaffoldcontigs --blend --mane --byvariant

# TODO
# copy single variant VCFs using this command, after changing the arguments
#python prep_single_variant_vcfs.py ./inputs/syn_variants.vcf ./outputs/inputs
python prep_single_variant_vcfs.py "$INPUT_FILE" "$INPUTS_FOLDER"

# loop through each directory in inputs
for INPUT_DIR in $INPUTS_FOLDER/*; do
    if [[ -d "$INPUT_DIR" ]]; then
        dirname=${INPUT_DIR##*/}
        OUTPUT_DIR="$OUTPUTS_FOLDER/$dirname"
        mkdir -p $OUTPUT_DIR
        mkdir -p $OUTPUT_DIR/slurm
        
        # if slurm
        if [ "$SLURM" = True ]; then
            slurm_file_path="$OUTPUT_DIR/slurm_predict_one_variant.sh"
            echo "#!/bin/bash" > "$slurm_file_path"
            echo "#SBATCH --time=$TIME_PER_VARIANT" >> "$slurm_file_path"
            echo "#SBATCH --ntasks=4" >> "$slurm_file_path"
            echo "#SBATCH --nodes=1" >> "$slurm_file_path"
            echo "#SBATCH --mem-per-cpu=8G" >> "$slurm_file_path"
            echo "#SBATCH -J \"predict-$dirname\"" >> "$slurm_file_path"
            echo "#SBATCH --output=$OUTPUT_DIR/slurm/slurm-%x.%j.out" >> "$slurm_file_path"
            echo "" >> "$slurm_file_path"
            echo "bash predict_one_variant.sh \"$INPUT_DIR\" \"$OUTPUT_DIR\" \"$MOTIF_FILE\" \"$truncate_mRNA_num\" \"$CLINVAR_VCF\"" >> "$slurm_file_path"
            sbatch "$slurm_file_path"
            echo -e "\t$slurm_file_path"
        else
            bash predict_one_variant.sh "$INPUT_DIR" "$OUTPUT_DIR" "$MOTIF_FILE" "$truncate_mRNA_num" "$CLINVAR_VCF"
        fi
    fi
done

# TODO make a master summary file at the end
echo "writing master summary"
python master_summary.py "$OUTPUTS_FOLDER" "$OUTPUTS_FOLDER/master_summary.tsv"

echo -e "\nAll done!"