import shlex

MOTIF_ARGS = " ".join(
    f"--motif {shlex.quote(str(motif))} {int(offset)}"
    for motif, offset in config["modkit"]["motifs"]
)


rule prepare_modification_sam:
    input:
        rawbam="results/preprocessing/{sample}.basecall.bam",
        alnbam="results/preprocessing/{sample}.virus.bam"
    output:
        rawsam=temp("results/modification/{sample}.raw.sam"),
        virussam=temp("results/modification/{sample}.virus.sam")
    log:
        "logs/modification/{sample}.prepare_sam.log"
    conda:
        "../envs/analysis.yaml"
    shell:
        r"""
        samtools view -h -o {output.rawsam} \
            {input.rawbam} 2> {log}

        samtools view -h -o {output.virussam} \
            {input.alnbam} 2>> {log}
        """


rule add_mm_ml_back:
    input:
        dorado="results/modification/{sample}.raw.sam",
        minimap="results/modification/{sample}.virus.sam"
    output:
        sam="results/modification/{sample}.virus.MM.sam"
    conda:
        "../envs/analysis.yaml"
    script:
        "../scripts/merge_modification_tags.py"


rule mm_sam_to_bam:
    input:
        "results/modification/{sample}.virus.MM.sam"
    output:
        bam="results/modification/{sample}.virus.MM.bam"
    log:
        "logs/modification/{sample}.mm_sam_to_bam.log"
    conda:
        "../envs/analysis.yaml"
    shell:
        r"""
        samtools view -h -b -o {output.bam} \
            {input} 2> {log}
        """


rule sort_mm_bam:
    input:
        bam="results/modification/{sample}.virus.MM.bam"
    output:
        bam="results/modification/{sample}.virus.MM.sorted.bam",
        bai="results/modification/{sample}.virus.MM.sorted.bam.bai"
    log:
        "logs/modification/{sample}.sort_mm_bam.log"
    conda:
        "../envs/analysis.yaml"
    shell:
        r"""
        samtools sort -o {output.bam} {input.bam} 2> {log}
        samtools index {output.bam} 2>> {log}
        """


rule modkit_pileup:
    input:
        bam="results/modification/{sample}.virus.MM.sorted.bam",
        bai="results/modification/{sample}.virus.MM.sorted.bam.bai",
        ref=config["reference"]["virus_fa"],
        fai=config["reference"]["virus_fa"] + ".fai"
    output:
        bed="results/modification/{sample}.virus.methyl.bed",
        bdg="results/modification/{sample}.virus.methyl.bdg"
    params:
        motifs=MOTIF_ARGS
    threads: 4
    log:
        "logs/modification/{sample}.modkit_pileup.log"
    shell:
        r"""
        {config[modkit][bin]} pileup \
            {input.bam} \
            {output.bed} \
            --log-filepath {log} \
            --threads {threads} \
            --ref {input.ref} \
            {params.motifs}

        awk '{{print $1 "\t" $2 "\t" $3 "\t" $11}}' \
            {output.bed} > {output.bdg}
        """


rule modkit_extract_calls:
    input:
        bam="results/modification/{sample}.virus.MM.sorted.bam",
        bai="results/modification/{sample}.virus.MM.sorted.bam.bai",
        ref=config["reference"]["virus_fa"],
        fai=config["reference"]["virus_fa"] + ".fai"
    output:
        calls="results/modification/{sample}.virus.calls.tsv"
    params:
        motifs=MOTIF_ARGS
    threads: 4
    log:
        "logs/modification/{sample}.modkit_extract.log"
    shell:
        r"""
        {config[modkit][bin]} extract \
            --read-calls-path {output.calls} \
            --reference {input.ref} \
            --log-filepath {log} \
            --threads {threads} \
            --suppress-progress \
            --force \
            {params.motifs} \
            {input.bam} \
            null
        """


rule filter_modification_calls:
    input:
        calls="results/modification/{sample}.virus.calls.tsv"
    output:
        calls08="results/modification/{sample}.virus.calls.08.tsv"
    params:
        threshold=config["modkit"]["thresholds"][0]
    log:
        "logs/modification/{sample}.filter_calls.log"
    shell:
        r"""
        (
            awk -F '\t' -v threshold={params.threshold} '
                NR == 1 {{
                    for (i = 1; i <= NF; i++) {{
                        if ($i == "read_id") rid = i
                        if ($i == "call_prob") prob = i
                        if ($i == "canonical_base") base = i
                    }}

                    if (!rid || !prob || !base) {{
                        print "ERROR: Required columns not found." \
                            > "/dev/stderr"
                        exit 2
                    }}
                    next
                }}

                $(prob) + 0 >= threshold && $(base) == "A" {{
                    print $(rid)
                }}

                END {{
                    if (NR == 0) {{
                        print "ERROR: Empty read-calls file." \
                            > "/dev/stderr"
                        exit 2
                    }}
                }}
            ' {input.calls} |
            sort |
            uniq -c |
            awk '{{print $2 "\t" $1}}' |
            sort -k1
        ) > {output.calls08} 2> {log}
        """
