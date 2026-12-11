# Comparação de device tree Tegra20 — P7300 versus PAZ00

Data: 2026-12-11.

## Resultado da pesquisa

A árvore upstream contém suporte Tegra20 e exemplos de placas como Compal PAZ00 (`tegra20-paz00.dts`). A pesquisa não localizou um device tree upstream específico e validado para Samsung GT-P7300/P5. Isso não prova que nunca exista trabalho comunitário fora da árvore principal; significa que não temos uma descrição upstream P7300 pronta para usar.

Referência de exemplo: https://kernel.googlesource.com/pub/scm/linux/kernel/git/bpf/bpf-next/+/66435063c5f31caa70ecadb3de4fe4d17b141b51/arch/arm/boot/dts/tegra20-paz00.dts

## Por que não copiar PAZ00

O DTS PAZ00 descreve outra placa Tegra20 e outro caminho de display: painel Samsung LTN101NT05 com interface LVDS/DDC e backlight PWM genérico. O P7300/P5, conforme a auditoria do kernel legado deste projeto, usa painel Samsung PLS com saída RGB paralela Tegra, CMC623, seleção de variante S.LSI/Fujitsu, PWM/backlight e sequência própria de alimentação.

Portanto, o DTS PAZ00 serve apenas como referência de sintaxe e de como declarar recursos comuns Tegra20. Não usar seus GPIOs, reguladores, painel, timings, áudio, Wi-Fi, clocks ou mapeamento de memória no P7300.

## Regras para criar um futuro DTS P5

- Partir dos endereços/interrupts/clocks/reset do SoC Tegra20 upstream, não copiar dados de placa PAZ00.
- Transcrever GPIOs, reguladores, I²C, SDHCI e sequência de energia somente depois de conferir os arquivos P5 e revisão física.
- Representar o painel P5 e o CMC623 corretamente; não declarar `simple-panel` genérico como substituto sem validar a eletrônica.
- Não ativar GR2D/GR3D no DTS até conferir recursos, clocks e resets do P5.
- Compilar o DTB e validar estaticamente antes de qualquer teste; boot real exige plano de retorno separado.

## Próxima ação técnica

A próxima tarefa é extrair do código legado P5 o mapa completo de recursos usados pelo display controller Tegra, CMC623, PWM, reguladores e GPIOs, e confrontá-lo com os bindings/drivers upstream. Até essa reconciliação, não existe base segura para publicar um `tegra20-p7300.dts` funcional.

## Estado

Comparação documental. Nenhum DTS P7300 foi criado, compilado ou testado; nenhuma configuração de PAZ00 foi aplicada ao tablet.
