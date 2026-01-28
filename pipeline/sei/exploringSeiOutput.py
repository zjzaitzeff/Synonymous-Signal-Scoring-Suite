inPath = "sei-framework-main/test_outputs/sorted.test.chromatin_profile_diffs.tsv"

# get the number of columns in the file
with open(inPath, 'r') as f:
    header = f.readline().strip().split('\t')
    num_columns = len(header)
    print(f"Number of columns in the file: {num_columns}")
# get the number of rows in the file
with open(inPath, 'r') as f:
    num_rows = sum(1 for line in f) - 1  # subtract 1 for the header row
    print(f"Number of rows in the file: {num_rows}")

# print the first 10 columns of the header
print("First 10 columns of the header:")
print(header[:10])

with open(inPath, 'r') as f:
    header = f.readline().strip().split('\t')

dataColumnNames = header[10:]

cellTypes = set()
markers = set()
ids = set()

for columnName in dataColumnNames:
    parts = columnName.split("|")
    # strip whitespace from each part
    parts = [part.strip() for part in parts]
    if "ENCODE" in parts or "Roadmap" in parts:
        if len(parts) == 4:
            cellType, marker, _, id = parts
            ids.add(id)
        elif len(parts) == 3:
            cellType, marker, _ = parts
        cellTypes.add(cellType)
        markers.add(marker)
    elif len(parts) == 3:
        cellType, marker, id = parts
        cellTypes.add(cellType)
        markers.add(marker)
        ids.add(id)
    else:
        print(f"Unexpected column name format: {columnName}")

print(f"Number of cell types: {len(cellTypes)}")
print(f"Number of markers: {len(markers)}")
print(f"Number of ids: {len(ids)}")

# print the headers to a file
with open("headers.txt", 'w') as f:
    f.write("\n".join(header))

# print the markers to a file
with open("markers.txt", 'w') as f:
    for marker in sorted(markers):
        f.write(f"{marker}\n")

# get the highest and lowest scores for each row and their corresponding columns
with open(inPath, 'r') as f:
    f.readline()  # skip the header
    for line in f:
        parts = line.strip().split('\t')
        row_id = parts[1]
        scores = list(map(float, parts[10:]))
        max_score = max(scores)
        min_score = min(scores)
        max_index = scores.index(max_score) + 10  # +10 to account for the first 10 columns
        min_index = scores.index(min_score) + 10  # +10 to account for the first 10 columns
        print(f"Max Score: {max_score} (Column: {header[max_index]}), Min Score: {min_score} (Column: {header[min_index]})")
