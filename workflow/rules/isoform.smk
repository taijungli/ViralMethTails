rule isoquant_run:
    input:
        bam="results/preprocessing/{sample}.virus.sorted.bam",
        bai="results/preprocessing/{sample}.virus.sorted.bam.bai",
        ref=config["reference"]["virus_fa"]
    output:
        outdir=directory("results/isoform/{sample}/isoquant_raw")
    conda:
        "../envs/isoquant.yaml"
    threads: 8
    log:
        "logs/isoform/{sample}.isoquant.log"
    shell:
        r"""
        isoquant.py \
            --bam {input.bam} \
            --reference {input.ref} \
            --data_type nanopore \
            --threads {threads} \
            --prefix {wildcards.sample} \
            --output {output.outdir} \
            > {log} 2>&1
        """


rule isoquant_standardize:
    input:
        raw="results/isoform/{sample}/isoquant_raw"
    output:
        gtf="results/isoform/{sample}/transcripts.gtf",
        counts="results/isoform/{sample}/transcript_counts.tsv",
        tpm="results/isoform/{sample}/transcript_tpm.tsv"
    log:
        "logs/isoform/{sample}.standardize.log"
    shell:
        r"""
        (
            cp {input.raw}/{wildcards.sample}/{wildcards.sample}.transcript_models.gtf \
                {output.gtf}

            cp {input.raw}/{wildcards.sample}/{wildcards.sample}.transcript_model_counts.tsv \
                {output.counts}

            cp {input.raw}/{wildcards.sample}/{wildcards.sample}.transcript_model_tpm.tsv \
                {output.tpm}
        ) 2> {log}
        """
