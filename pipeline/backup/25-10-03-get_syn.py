# This backup was taken before I removed all the notes and comments from the top

# chrom 
#pos 
#RSID 
#REFAllele 
#AltAllele (shows up in the "Strongest SNP-Risk Allele")
#Qual = pass 
#Filter = . 
#Info = name_of_gene(MAPPED Gene),diease(Diease/trait)

#output type is .vcf

##fileformat=VCFv4.2
#CHROM	POS	ID	REF	ALT	QUAL	FILTER	INFO

#0: DATE ADDED TO CATALOG
#1: PUBMEDID
#2: FIRST AUTHOR
#3: DATE
#4: JOURNAL
#5: LINK
#6: STUDY
#7: DISEASE/TRAIT
#8: INITIAL SAMPLE SIZE
#9: REPLICATION SAMPLE SIZE
#10: REGION
#11: CHR_ID
#12: CHR_POS
#13: REPORTED GENE(S)
#14: MAPPED_GENE
#15: UPSTREAM_GENE_ID
#16: DOWNSTREAM_GENE_ID
#17: SNP_GENE_IDS
#18: UPSTREAM_GENE_DISTANCE
#19: DOWNSTREAM_GENE_DISTANCE
#20: STRONGEST SNP-RISK ALLELE
#21: SNPS
#22: MERGED
#23: SNP_ID_CURRENT
#24: CONTEXT
#25: INTERGENIC
#26: RISK ALLELE FREQUENCY
#27: P-VALUE
#28: PVALUE_MLOG
#29: P-VALUE (TEXT)
#30: OR or BETA
#31: 95% CI (TEXT)
#32: PLATFORM [SNPS PASSING QC]
#33: CNV
#34: MAPPED_TRAIT
#35: MAPPED_TRAIT_URI
#36: STUDY ACCESSION
#37: GENOTYPING TECHNOLOGY

#pass should be PASS
#The IDs should start with "rs". For example: rs738408
#When there are multiple genes, use a bar (|) to delimitate them instead of a comma and a space. This will make it easier for us to use programs to read them later.
#Sort the variants by chromosome and position, with X and Y at the end.
#Remove duplicates. For example rsID 738408 is in the file 157 times. If the genes or disease/conditions differ between duplicates, put the diseases/conditions in a set (to avoid duplicates), then write them deiminated by bars (|).

import sys
import pysam

SINGLE_LETTER_TO_NCBI = {"1": "NC_000001.11", "2": "NC_000002.12", "3": "NC_000003.12", "4": "NC_000004.12", "5": "NC_000005.10", "6": "NC_000006.12", "7": "NC_000007.14", "8": "NC_000008.11", "9": "NC_000009.12", "10": "NC_000010.11", "11": "NC_000011.10", "12": "NC_000012.12", "13": "NC_000013.11", "14": "NC_000014.9", "15": "NC_000015.10", "16": "NC_000016.10", "17": "NC_000017.11", "18": "NC_000018.10", "19": "NC_000019.10", "20": "NC_000020.11", "21": "NC_000021.9", "22": "NC_000022.11", "X": "NC_000023.11", "Y": "NC_000024.10", "12920": "NC_012920.1"}

def chrom_order(chrom):
    if chrom == "X":
        return 23
    elif chrom == "Y":
        return 24
    else:
        return int(chrom)

def get_alleles(ref_vcf, chrom, pos, rsID, risk_allele):
    vrecs = ref_vcf.fetch(chrom, pos - 1, pos)
    vrecs = [vrec for vrec in vrecs]
    if len(vrecs) == 0: 
        print(f"Warning: no dbSNP entry found for variant at {chrom}:{pos}, skipping")
        return None, None
    elif len(vrecs) > 1:
        # find the vrec with the matching rsID
        vrecs = [vrec for vrec in vrecs if vrec.id == rsID]
        if len(vrecs) == 0:
            print(f"Warning: no dbSNP entry found with rsID {rsID} for variant at {chrom}:{pos}, skipping")
            return None, None
        elif len(vrecs) > 1:
            print(f"Warning: multiple dbSNP entries found with rsID {rsID} for variant at {chrom}:{pos}, using the first one")
    vrec = vrecs[0]
    ref = vrec.ref
    alts = vrec.alts if vrec.alts is not None else []
    # assume the alt is the risk allele unless it is the ref, in which case the alt is the first alt in the dbsnp file
    alt = risk_allele
    if risk_allele == ref:
        if len(alts) == 0:
            print(f"Warning: no alt allele found for variant at {chrom}:{pos}, skipping")
            return None, None
        alt = alts[0]
    return ref, alt

input_file = "inputs/gwas_catalog_v1.0.2-associations_e115_r2025-09-15.tsv"
ref_file = "ref/GCF_000001405.40_GRCh38.p14_genomic.fna"
dbsnp_file = "ref/GCF_000001405.40.gz"
output_file = "inputs/syn_variants.vcf"

# read in the ref FASTA file
# ref_fasta = pysam.FastaFile(ref_file)
ref_vcf = pysam.VariantFile(dbsnp_file)

#syn = [CHROM,POS,ID,REF,ALT,QUAL,FILTER,INFO]
syn_dict = {}
with open(input_file, "r") as infile:
    header = infile.readline()
    for line in infile:
        line = line.strip()
        items = line.split('\t')
        variant_type = items[24]
        if "synonymous_variant" in variant_type:
            chrom = items[11]
            if ";" in chrom or "x" in chrom.lower():
                continue # skip multi allelic associations
            ncbi_chrom = SINGLE_LETTER_TO_NCBI[chrom]
            pos = items[12]
            if ";" in pos or "x" in pos.lower():
                continue # skip multi allelic associations
            pos = int(pos)
            genes = set(items[14].split(", "))
            reported_trait = items[7].replace(";", ",").replace("|", ",") # some diseases have semicolons or bars, which will mess up parsing later
            mapped_trait = items[34].replace(";", ",").replace("|", ",")
            rsID = f'rs{items[23]}'
            risk_allele = items[20][-1]
            if risk_allele == "?": # TODO can we salvage these somehow?
                continue
            ref, alt = get_alleles(ref_vcf, ncbi_chrom, pos, rsID, risk_allele)
            if ref is None or alt is None:
                continue
            if rsID not in syn_dict:
                syn_dict[rsID] = [chrom, pos, rsID, ref, alt, "PASS", ".", set([risk_allele]), set(genes), set([reported_trait]), set([mapped_trait])]
            else:
                syn_dict[rsID][7].add(risk_allele)
                syn_dict[rsID][8].update(genes)
                syn_dict[rsID][9].add(reported_trait)
                syn_dict[rsID][10].add(mapped_trait)
syn = []
for resid, values in syn_dict.items():
    chrom, pos, rsid, ref, alt, qual, fil, risk_allele, genes, reported_trait, mapped_trait = values
    gene_string = "|".join(sorted(genes))
    reported_trait_string = "|".join(sorted(reported_trait))
    mapped_trait_string = "|".join(sorted(mapped_trait))
    risk_allele_string = "|".join(sorted(risk_allele))
    info_all = f"RISK_ALLELE={risk_allele_string};GENE={gene_string};REPORTED_TRAIT={reported_trait_string};MAPPED_TRAIT={mapped_trait_string}"
    syn.append([chrom, pos, rsid, ref, alt, qual, fil, info_all])

syn.sort(key=lambda x: (chrom_order(x[0]), int(x[1])))

with open(output_file, "w") as syn_file:
    syn_file.write("##fileformat=VCFv4.2\n")
    syn_file.write("##INFO=<ID=RISK_ALLELE,Number=1,Type=String,Description=\"Risk allele for the variant (may be REF or ALT).\">\n")
    syn_file.write("##INFO=<ID=GENE,Number=1,Type=String,Description=\"Mapped gene symbols separated by vertical bars (|).\">\n")
    syn_file.write("##INFO=<ID=REPORTED_TRAIT,Number=1,Type=String,Description=\"Reported traits separated by vertical bars (|).\">\n")
    syn_file.write("##INFO=<ID=MAPPED_TRAIT,Number=1,Type=String,Description=\"Mapped traits separated by vertical bars (|).\">\n")
    syn_file.write("#CHROM\tPOS\tID\tREF\tALT\tQUAL\tFILTER\tINFO\n")
    for variant in syn:
        syn_file.write(f'{variant[0]}\t{variant[1]}\t{variant[2]}\t{variant[3]}\t{variant[4]}\t{variant[5]}\t{variant[6]}\t{variant[7]}\n')
    syn_file.close()

print(f"Wrote {len(syn)} synonymous variants to '{output_file}'")