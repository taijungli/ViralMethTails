rule dorado_basecall:
    input:
        lambda wildcards: SAMPLES_DF.loc[wildcards.sample, "pod5"]
    output:
        bam="results/preprocessing/{sample}.basecall.bam"
    log:
        "logs/preprocessing/{sample}.basecall.log"
    resources:
        dorado_job=1
    shell:
        r"""
        {config[dorado][bin]} basecaller \
            {config[dorado][model]} \
            {input} \
            --modified-bases {config[dorado][modified_bases]} \
            > {output.bam} 2> {log}
        """


rule bam_to_fastq:
    input:
        "results/preprocessing/{sample}.basecall.bam"
    output:
        "results/preprocessing/{sample}.fastq"
    conda:
        "../envs/preprocessing.yaml"
    log:
        "logs/preprocessing/{sample}.bam_to_fastq.log"
    shell:
        r"""
        samtools bam2fq {input} > {output} 2> {log}
        """


rule align_virus:
    input:
        fq="results/preprocessing/{sample}.fastq",
        ref=config["reference"]["virus_fa"]
    output:
        bam="results/preprocessing/{sample}.virus.bam"
    conda:
        "../envs/preprocessing.yaml"
    threads:
        config["minimap2"]["threads"]
    log:
        "logs/preprocessing/{sample}.align.log"
    shell:
        r"""
        (
            minimap2 -t {threads} -ax splice -uf \
                -k{config[minimap2][k]} \
                {input.ref} {input.fq} | \
            samtools view -b -S -F 2324 -q 1 -h \
                -o {output.bam}
        ) 2> {log}
        """


rule sort_index_virus_bam:
    input:
        "results/preprocessing/{sample}.virus.bam"
    output:
        bam="results/preprocessing/{sample}.virus.sorted.bam",
        bai="results/preprocessing/{sample}.virus.sorted.bam.bai"
    conda:
        "../envs/preprocessing.yaml"
    log:
        "logs/preprocessing/{sample}.sort_index.log"
    shell:
        r"""
        samtools sort {input} -o {output.bam} 2> {log}
        samtools index {output.bam} 2>> {log}
        """
