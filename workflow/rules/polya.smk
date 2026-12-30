rule dorado_polya:
    input:
        lambda wildcards: SAMPLES_DF.loc[wildcards.sample, "pod5"]
    output:
        bam="results/polya/{sample}.polyA.bam",
        tsv="results/polya/{sample}.polyA.tsv"
    log:
        "logs/polya/{sample}.log"
    conda:
        "../envs/preprocessing.yaml"
    resources:
        dorado_job=1
    shell:
        r"""
        {config[dorado][bin]} basecaller \
            {config[dorado][model]} \
            {input} \
            --estimate-poly-a \
            > {output.bam} 2> {log}

        samtools view {output.bam} |
        awk '
            {{
                pt = ""

                for (i = 12; i <= NF; ++i) {{
                    if ($i ~ /^pt:i:/) {{
                        split($i, tag, ":")
                        pt = tag[3]
                    }}
                }}

                print $1 "\t" $3 "\t" pt
            }}
        ' |
        uniq |
        sort -k1 > {output.tsv}
        """
