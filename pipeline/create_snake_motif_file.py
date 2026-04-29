import os

def read_fasta_to_dict(filepath):
    fasta_dict = {}
    with open(filepath, 'r') as f:
        current_header = None
        sequence_parts = []

        for line in f:
            line = line.strip()
            
            # Skip empty lines
            if not line:
                continue
                
            if line.startswith(">"):
                # If we already have a header, save the previous sequence before moving on
                if current_header:
                    fasta_dict[current_header] = "".join(sequence_parts)
                
                # Remove '>' and set as new key
                current_header = line[1:]
                sequence_parts = []
            else:
                # Add sequence line to the list (handles multi-line sequences)
                sequence_parts.append(line)
        
        # Save the very last entry in the file
        if current_header:
            fasta_dict[current_header] = "".join(sequence_parts)
            
    return fasta_dict

def write_motif_file(output, d):
    tax_id = "35005"
    with open(output, "w") as o:
        o.write("miR family\tSeed+m8\tSpecies ID\tMiRBase ID\tMature sequence\tFamily Conservation?\tMiRBase Accession\n")
        for name, seq in d.items():
            two = name.split()
            mirID = two[0]
            mir = two[1]
            seed = seq[1:8]
            o.write(f".\t{seed}\t{tax_id}\t{mirID}\t{seq}\t-1\t{mir}\n")


if __name__ == "__main__":
    snake_motif_file = "ref/snake/miR_Family_Info_Ophiophagus_hannah.fa"
    output_file = "ref/snake/snake_motif_file.txt"
    # remove the FASTA motif file, if it exists, to update it the next time the pipeline runs
    new_fasta_motif_file = "ref/snake/snake_motif_file.fa"
    if os.path.exists(new_fasta_motif_file):
        os.remove(new_fasta_motif_file)
    sequences = read_fasta_to_dict(snake_motif_file)
    write_motif_file(output_file, sequences)