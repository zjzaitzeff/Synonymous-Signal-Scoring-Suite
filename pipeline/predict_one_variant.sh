#!/bin/bash
#supposedly the code below fixes spliceai
# source syn_var_env/bin/activate
export CUDA_VISIBLE_DEVICES=""
#bash predict_one_variant.sh /Users/zkjz/Desktop/Coding/Bioinformatics/pipeline_docker_prac/inputs_test /Users/zkjz/Desktop/Coding/Bioinformatics/pipeline_docker_prac/outputs_test ref/miR_Family_Info_Human.fa 500

#dir of variant
INPUT_DIR="${1%/}"
#dir where you want it go
OUTPUT_DIR="${2%/}"
# ref/miR_Family_Info_Human.fa
MOTIF_FILE=$3
# 500
truncate_mRNA_num=$4
# REF_FASTA file
REF_FASTA=$5
# GFF/GTF file
GFF=$6
# Efficiency File
EFF_FILE=$7
# Enfomer
USE_ENFORMER=$8
# can leave blank
CLINVAR_VCF=$9
# SpliceAI annotation file or built-in annotation name
SPLICEAI_ANNOTATION=${10:-$GFF}

# remove trailing slashes if they exist
INPUT_DIR="${INPUT_DIR%/}"
OUTPUT_DIR="${OUTPUT_DIR%/}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$OUTPUT_DIR"
LOG_DIR="$OUTPUT_DIR/logs"
mkdir -p "$LOG_DIR"

echo "Running pipeline for: $INPUT_DIR"

dirname=${INPUT_DIR##*/}
single_var_vcf_file_chr="${INPUT_DIR}/${dirname}-chr.vcf"
single_var_vcf_file_ncbi="${INPUT_DIR}/${dirname}-ncbi.vcf"
SPLICEAI_ANNOTATION_OUTPUT_DIR="$(dirname "$INPUT_DIR")"
# get mRNA files that start with mRNA OR transcript
shopt -s nullglob
mRNA_candidates=("$INPUT_DIR"/mRNA-*.fa "$INPUT_DIR"/transcript-*.fa)
for candidate in "${mRNA_candidates[@]}"; do
    if [[ -f "$candidate" && "$candidate" != *trunc* ]]; then
        mRNA_seq_file="$candidate"
        break
    fi
done
shopt -u nullglob
CDS_seq_file=$(find "$INPUT_DIR" -maxdepth 1 -type f -name "CDS-*.fa")

mRNA_file_found=False
if [[ -n "$mRNA_seq_file" ]]; then
    mRNA_file_found=True
fi
cds_file_found=False
if [[ -n "$CDS_seq_file" ]]; then
    cds_file_found=True
fi

if [[ "$mRNA_file_found" == "True" ]]; then
    # truncate mRNA to 500 bases surrounding the variant
    # TODO make this part optional
    echo "Truncating mRNA to $truncate_mRNA_num bases surrounding the variant"
    python analysis/truncate_mRNA.py "$mRNA_seq_file" "$truncate_mRNA_num" "$OUTPUT_DIR"
    # get the name of the truncated mRNA file
    mRNA_seq_file_name=$(basename "$mRNA_seq_file" .fa)
    mRNA_seq_file="$OUTPUT_DIR/${mRNA_seq_file_name}_trunc${truncate_mRNA_num}.fa"
    # check if the file exists
    if [ ! -f "$mRNA_seq_file" ]; then
        echo "Error: truncated mRNA file not found: $mRNA_seq_file"
        exit 1
    fi
fi

echo -e "\nsingle variant vcf file paths:\n\t'$single_var_vcf_file_ncbi'\n\t'$single_var_vcf_file_chr'"
echo "mRNA file path: '$mRNA_seq_file'"
echo "CDS file path: '$CDS_seq_file'"
echo "Script dir: '$SCRIPT_DIR'"

# copy the chr single variant VCF to the output directory
cp "$single_var_vcf_file_chr" "$OUTPUT_DIR/"
single_var_vcf_file_chr="$OUTPUT_DIR/$(basename "$single_var_vcf_file_chr")"

# single_var_vcf_file scripts
echo -e "\nStarting splice site prediction with SpliceAI"
(
    start_spliceai=$(date +%s)
    spliceai_log="${LOG_DIR}/log_SpliceAI.log"
    spliceai_gff="$SPLICEAI_ANNOTATION"
    bash splice_site/spliceai/spliceai_snp.sh "$single_var_vcf_file_ncbi" "$OUTPUT_DIR/PLX_spliceai_output.vcf" "$REF_FASTA" "$spliceai_gff" "$SPLICEAI_ANNOTATION_OUTPUT_DIR" > "$spliceai_log" 2>&1

    if [ $? -ne 0 ]; then
        echo "Error: SpliceAI prediction failed. See the log file: $spliceai_log" | tee -a "$spliceai_log"
        exit 1
    else
        end_spliceai=$(date +%s)
        echo "SpliceAI prediction finished in $((end_spliceai - start_spliceai)) seconds" | tee -a "$spliceai_log"
        cd "$SCRIPT_DIR"
    fi
) &

# Enformer (TFBS)
if [[ "$USE_ENFORMER" =~ ^[Tt]rue$ ]]; then
    echo -e "Starting TFBS prediction with Enformer"
    (
        start_tfbs=$(date +%s)
        tfbs_log="${LOG_DIR}/log_TFBS.log"
        python tfbs_binding/enformer/enformer_predict.py "$single_var_vcf_file_chr" "$OUTPUT_DIR/PLX_enformer.tsv" > "$tfbs_log" 2>&1
        if [ $? -ne 0 ]; then
            echo "Error: TFBS prediction failed. See the log file: $tfbs_log" | tee -a "$tfbs_log"
            exit 1
        else
            end_tfbs=$(date +%s)
            echo "TFBS prediction finished in $((end_tfbs - start_tfbs)) seconds" | tee -a "$tfbs_log"
        fi
    ) &
else
    echo -e "Skipping Enformer TFBS prediction (USE_ENFORMER=False)"
fi

# mRNA_seq_file
if [[ "$mRNA_file_found" == "True" ]]; then
    # miRNA
    echo -e "Starting miRNA prediction with miRanda, PITA, and TargetScan"
    (
        start_mirna=$(date +%s)
        # TODO make the convertMRNAFASTATargetScan.py and convertMiRNAFASTATargetScan.py scripts the same file
        mirna_log="${LOG_DIR}/log_miRNA.log"
        bash mRNA_binding/run_miRNA_prediction.sh "$MOTIF_FILE" "$mRNA_seq_file" "$OUTPUT_DIR" > "$mirna_log" 2>&1
        if [ $? -ne 0 ]; then
            echo "Error: miRNA prediction failed. See the log file: $mirna_log" | tee -a "$mirna_log"
            exit 1
        else
            end_mirna=$(date +%s)
            echo "miRNA prediction finished in $((end_mirna - start_mirna)) seconds" | tee -a "$mirna_log"
        fi
    ) &

    # mRNA secondary structure with vienna
    echo -e "Starting mRNA secondary structure prediction with ViennaRNA"
    (
        start_mrna_structure=$(date +%s)
        mrna_structure_log="${LOG_DIR}/log_mrna_structure.log"
        bash mRNA_secondary_structure/run_vienna.sh "$mRNA_seq_file" "$OUTPUT_DIR" > "$mrna_structure_log" 2>&1
        if [ $? -ne 0 ]; then
            echo "Error: mRNA secondary structure prediction failed. See the log file: $mrna_structure_log"  | tee -a "$mrna_structure_log"
            exit 1
        else
            end_mrna_structure=$(date +%s)
            echo "mRNA secondary structure prediction finished in $((end_mrna_structure - start_mrna_structure)) seconds"  | tee -a "$mrna_structure_log"
        fi
    ) &
else
    echo "Skipping miRNA and mRNA secondary structure tests since no mRNA file was generated by vcf2fasta.py"
fi


# CDS_seq_file
if [[ "$cds_file_found" == "True" ]]; then
    # codon_efficiency
    echo -e "Starting codon efficiency predictions"
    (
        start_codon_efficiency=$(date +%s)
        codon_efficiency_log="${LOG_DIR}/log_codon_efficiency.log"
        echo "Predicting codon efficiency" > "$codon_efficiency_log" 2>&1
        # check if the CDS file exists
        if [ ! -f "$CDS_seq_file" ]; then
            echo "No CDS file found. Skipping." | tee -a "$codon_efficiency_log"
            exit 1
        fi

        python codon_efficiency_ramp_presence/find_codon_efficiency.py "$CDS_seq_file" "$OUTPUT_DIR" "$EFF_FILE" >> "$codon_efficiency_log" 2>&1
        if [ $? -ne 0 ]; then
            echo "Error: Codon efficiency prediction failed. See the log file: $codon_efficiency_log" | tee -a "$codon_efficiency_log"
        fi

        echo "" >> "$codon_efficiency_log" 2>&1
        python codon_efficiency_ramp_presence/ExtRamp.py -v -i "$CDS_seq_file" -o "$OUTPUT_DIR/PLX_extramp.fasta" -a "$EFF_FILE" >> "$codon_efficiency_log" 2>&1
        if [ $? -ne 0 ]; then
            echo "Error: ExtRamp prediction failed. See the log file: $codon_efficiency_log" | tee -a "$codon_efficiency_log"
            exit 1
        else
            end_codon_efficiency=$(date +%s)
            echo "Codon efficiency prediction finished in $((end_codon_efficiency - start_codon_efficiency)) seconds" | tee -a "$codon_efficiency_log"
        fi
    ) &
else
    echo "Skipping codon efficiency test since no CDS file was generated by vcf2fasta.py"
fi
echo ""

# wait for all background processes to finish
wait
echo ""

# summary
echo "Writing results summary for '$OUTPUT_DIR'..."
python analysis/write_summary.py "$OUTPUT_DIR" "$CLINVAR_VCF"

exit 0
