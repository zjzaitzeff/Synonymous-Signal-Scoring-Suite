# Backup before adding system arguments

from pathlib import Path
import pysam

def get_variant_to_traits(variant_vcf_file):
    variant_vcf = pysam.VariantFile(variant_vcf_file)
    variant_to_traits = {}
    for record in variant_vcf:
        gene = record.info.get('GENE', "")
        genes = gene.split("|")
        for gene in genes:
            variant_id = f"{gene}-{record.chrom}-{record.pos}"
            risk_allele = record.info.get('RISK_ALLELE', "")
            reported_traits = record.info.get('REPORTED_TRAIT', "")
            if isinstance(reported_traits, tuple) or isinstance(reported_traits, list):
                reported_traits = ",".join(reported_traits)
            mapped_traits = record.info.get('MAPPED_TRAIT', "")
            if isinstance(mapped_traits, tuple) or isinstance(mapped_traits, list):
                mapped_traits = ",".join(mapped_traits)
            variant_to_traits[variant_id] = {
                "rs_id": record.id,
                "risk_allele": risk_allele,
                "gene": gene,
                "reported_traits": reported_traits,
                "mapped_traits": mapped_traits
            }
    return variant_to_traits

def get_variant_to_clinvar_significance(clinvar_vcf, variant_to_traits):
    variant_to_clinvar_significance = {}
    for variant_id, traits in variant_to_traits.items():
        gene = traits["gene"]
        rs_id = traits["rs_id"]
        risk_allele = traits["risk_allele"]
        chrom = variant_id.split("-")[-2]
        pos = int(variant_id.split("-")[-1])
        clinvar_records = clinvar_vcf.fetch(chrom, pos - 1, pos)
        clinvar_records = [record for record in clinvar_records]
        significances = set()
        for record in clinvar_records:
            clinvar_rs_id = record.info.get("RS")
            if clinvar_rs_id:
                if isinstance(clinvar_rs_id, (list, tuple)):
                    clinvar_rs_id = [f"rs{id}" for id in clinvar_rs_id]
                else:
                    clinvar_rs_id = f"rs{clinvar_rs_id}"
            if clinvar_rs_id and rs_id in clinvar_rs_id:
                sig = record.info.get("CLNSIG")
                if sig:
                    if isinstance(sig, (list, tuple)):
                        significances.update(sig)
                    else:
                        significances.add(sig)
        if significances:
            variant_to_clinvar_significance[variant_id] = ",".join(significances)
        else:
            variant_to_clinvar_significance[variant_id] = "NA"
    return variant_to_clinvar_significance

if __name__ == "__main__":
    input_folder = Path("./outputs")
    output = "./outputs/master_summary_v3.tsv"
    summary_files = list(input_folder.glob("*/summary.tsv"))
    summary_paths = [str(f) for f in summary_files]
    variant_to_results = {}
    num_files_processed = 0

    # for getting the traits associated with each variant
    variant_vcf_file = "inputs/syn_variants.vcf"
    variant_to_traits = get_variant_to_traits(variant_vcf_file)

    # for getting clinvar variant significance
    clinvar_vcf_file = "ref/clinvar.vcf.gz"
    clinvar_vcf = pysam.VariantFile(clinvar_vcf_file)
    variant_to_clinvar_significance = get_variant_to_clinvar_significance(clinvar_vcf, variant_to_traits)

    for file in summary_paths:
        lines = []
        with open(file, 'r') as f:
            lines = f.readlines()
            prediction_results = lines[1].strip().split("\t")
            variant = prediction_results[0]
            variant_to_results[variant] = "\t".join(prediction_results[1:])
            num_files_processed += 1
        if num_files_processed % 100 == 0:
            print(f"{num_files_processed} files processed...")
    with open(output, 'w') as outf:
        outf.write("variant\tchrom\tpos\trs_id\tgene\trisk_allele\treported_traits\tmapped_traits\tclinvar_significance\tTargetScan\tPITA\tmiRanda\tmiRNA two tool agreement\tmiRNA three tool agreement\tsei\tspliceAI\tVienna\tCodon Efficiency\tExtRamp\n")
        for variant, result in variant_to_results.items():
            chrom = variant.split("-")[-2]
            pos = variant.split("-")[-1]
            significance = variant_to_clinvar_significance.get(variant, "NA")
            if variant not in variant_to_traits: # TODO find a better fix for this- caused by gene name in GFF being different than input VCF
                # find the correct variant with a different gene name
                matching_variants = [v for v in variant_to_traits if v.endswith(f"{chrom}-{pos}")]
                if len(matching_variants) == 1:
                    variant = matching_variants[0]
                elif len(matching_variants) > 1:
                    if variant.startswith("OR2I1"):
                        # TODO this is hardcoded and needs a better solution
                        variant = 'OR2I1P-6-29556180'
                    else:
                        print(f"Warning: multiple matching variants found for {variant}, using the first one")
                        variant = matching_variants[0]
                else:
                    print(f"Warning: no matching variant found for {variant}. Results will be incomplete")
            rs_id = variant_to_traits.get(variant, {}).get("rs_id", "NA")
            gene = variant_to_traits.get(variant, {}).get("gene", "NA")
            risk_allele = variant_to_traits.get(variant, {}).get("risk_allele", "NA")
            reported_traits = variant_to_traits.get(variant, {}).get("reported_traits", "NA")
            mapped_traits = variant_to_traits.get(variant, {}).get("mapped_traits", "NA")
            outf.write(f'{variant}\t{chrom}\t{pos}\t{rs_id}\t{gene}\t{risk_allele}\t{reported_traits}\t{mapped_traits}\t{significance}\t{result}\n')

    print(f"Wrote master summary to '{output}'")