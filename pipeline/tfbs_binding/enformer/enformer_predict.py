import sys
import gzip
import pandas as pd
import tensorflow as tf
from pathlib import Path
path_to_script = Path(__file__).resolve().parent
sys.path.append(str(path_to_script.parent))

from enformer import variant_centered_sequences, EnformerScoreVariantsNormalized

def split_scores_by_category(variant_scores):
    accessibility_scores = {} # DNASE, ATAC
    histone_scores = {} # ChIP with H3K*
    tf_scores = {} # other ChIP
    promoter_scores = {} # CAGE

    for name, score in variant_scores.items():
        if name.startswith("DNASE") or name.startswith("ATAC"):
            accessibility_scores[name] = score
        elif name.startswith("CAGE"):
            promoter_scores[name] = score
        elif name.startswith("CHIP"):
            if "H3K" in name or "H4K" in name:
                histone_scores[name] = score
            else:
                tf_scores[name] = score
        else:
            print(f"Warning: Unrecognized target name '{name}'")
    return accessibility_scores, histone_scores, tf_scores, promoter_scores
if __name__ == "__main__":
    input_vcf = sys.argv[1]
    output_path = sys.argv[2]

    SEQUENCE_LENGTH = 393216

    # model and transform paths
    model_path = f"{path_to_script}/model"
    transform_path = f"{path_to_script}/transform/models_enformer.finetuned.SAD.robustscaler-PCA500-robustscaler.transform.pkl"

    ref_fasta = path_to_script.parent.parent / "ref" / "hg38.fa"
    fallback_fasta = path_to_script.parent.parent.parent / "hg38.fa"
    fasta_file = str(ref_fasta if ref_fasta.exists() else fallback_fasta)
    targets_txt = f"{path_to_script}/targets_human.txt"
    df_targets = pd.read_csv(targets_txt, sep="\t")

    # determine if the first vcf variant starts with "chr"
    chr_prefix = "chr"
    f = None
    if input_vcf.endswith(".gz"):
        f = gzip.open(input_vcf, "rt")
    else:
        f = open(input_vcf, "r")
    with f:
        for line in f:
            if line.startswith("#"):
                continue
            if line.startswith("chr"):
                chr_prefix = ""

    enformer_score_variants_all = EnformerScoreVariantsNormalized(model_path, transform_path)
    vcf_data = variant_centered_sequences(input_vcf, fasta_file, sequence_length=SEQUENCE_LENGTH, gzipped=input_vcf.endswith(".gz"), chr_prefix=chr_prefix)

    scores_list = []
    for i, variant_data in enumerate(vcf_data):
        variant_scores = enformer_score_variants_all.predict_on_batch({k: v[tf.newaxis] for k,v in variant_data["inputs"].items()})[0]
        variant_scores = {f"{name}": float(score) for i, (name, score) in enumerate(zip(df_targets.description, variant_scores))}
        # get the overall max magnitude score
        max_mag_score_name = max(variant_scores, key=lambda k: abs(variant_scores[k]))
        max_mag_score = variant_scores[max_mag_score_name]

        # split scores by category
        accessibility_scores, histone_scores, tf_scores, promoter_scores = split_scores_by_category(variant_scores)
        # get the max scores per category
        max_mag_accessibility_score_name = max(accessibility_scores, key=lambda k: abs(accessibility_scores[k]))
        max_mag_accessibility_score = accessibility_scores[max_mag_accessibility_score_name]
        max_mag_histone_score_name = max(histone_scores, key=lambda k: abs(histone_scores[k]))
        max_mag_histone_score = histone_scores[max_mag_histone_score_name]
        max_mag_tf_score_name = max(tf_scores, key=lambda k: abs(tf_scores[k]))
        max_mag_tf_score = tf_scores[max_mag_tf_score_name]
        max_mag_promoter_score_name = max(promoter_scores, key=lambda k: abs(promoter_scores[k]))
        max_mag_promoter_score = promoter_scores[max_mag_promoter_score_name]

        scores_list.append({
            **variant_data["metadata"], 
            "max_mag_score": max_mag_score, "max_mag_score_name": max_mag_score_name, 
            "max_mag_accessibility_score": max_mag_accessibility_score, "max_mag_accessibility_score_name": max_mag_accessibility_score_name,
            "max_mag_histone_score": max_mag_histone_score, "max_mag_histone_score_name": max_mag_histone_score_name,
            "max_mag_tf_score": max_mag_tf_score, "max_mag_tf_score_name": max_mag_tf_score_name,
            "max_mag_promoter_score": max_mag_promoter_score, "max_mag_promoter_score_name": max_mag_promoter_score_name,
            **variant_scores
        })

    df = pd.DataFrame(scores_list)
    df.to_csv(output_path, sep="\t", index=False)
    print(f"Enformer results saved to {output_path}")