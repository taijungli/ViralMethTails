# Original MM/ML tag restoration script developed by Chen-Hsin Albert Yu.
# Integrated into the ViralMethTails Snakemake workflow by Tai-Jung Li.

tag_dict = {}

dorado_sam = snakemake.input.dorado
minimap_sam = snakemake.input.minimap
outfile = snakemake.output[0]

with open(dorado_sam) as fin:
    for line in fin:
        line = line.rstrip("\n")
        if not line or line.startswith("@"):
            continue

        ar = line.split("\t")
        if len(ar) < 12:
            continue

        read_id = ar[0]
        tags = ar[11:]

        keep_tags = {}
        for tag in tags:
            if tag.startswith("MN:"):
                keep_tags["MN"] = tag
            elif tag.startswith("MM:"):
                keep_tags["MM"] = tag
            elif tag.startswith("ML:"):
                keep_tags["ML"] = tag

        if keep_tags:
            tag_dict[read_id] = keep_tags

with open(outfile, "w") as output, open(minimap_sam) as fin:
    for line in fin:
        line = line.rstrip("\n")

        if not line:
            continue

        if line.startswith("@"):
            output.write(line + "\n")
            continue

        ar = line.split("\t")
        if len(ar) < 11:
            output.write(line + "\n")
            continue

        read_id = ar[0]
        fixed_cols = ar[:11]
        opt_cols = ar[11:]

        # Remove existing MM/ML/MN tags from minimap SAM
        opt_cols = [
            x for x in opt_cols
            if not (
                x.startswith("MM:")
                or x.startswith("ML:")
                or x.startswith("MN:")
            )
        ]

        # Append Dorado tags if available
        if read_id in tag_dict:
            for key in ["MN", "MM", "ML"]:
                if key in tag_dict[read_id]:
                    opt_cols.append(tag_dict[read_id][key])

        output.write("\t".join(fixed_cols + opt_cols) + "\n")
