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

## Evidência nova do armazenamento

A leitura de `board-p5-sdhci.c` e `board-p5-power.c` do kernel legado P5 confirmou:
- SDMMC1/SDHCI id 0 era o barramento SDIO do Wi-Fi Broadcom.
- SDMMC4/SDHCI id 3 era o eMMC interno: `is_8bit=1`, `built_in=1`.
- O consumidor `vcore_mmc` do controlador id 3 estava associado ao TPS6586x LDO5, 3,3 V, inicialmente desligado pelo board code.
- O DTS atual registra SDMMC4 com barramento de 8 bits, `non-removable` e `vmmc-supply=&ldo5_reg`, mas mantém `status = "disabled"`. O mesmo código legado configura o grupo RM para I2C1 e I2CP para DVC/I2C; o DTS agora associa esses estados aos controladores da tela de toque e do PMIC.

Isso identifica o controlador legado, mas não autoriza ativá-lo: o PMIC continua desabilitado no DTS e sua IRQ/topologia elétrica, pinmux e revisão da placa ainda precisam ser reconciliadas. A numeração Linux `/dev/mmcblk*` também não deve ser presumida.

## Evidência nova do PMIC

A leitura de `board-p5-power.c` e `mach/irqs.h` do kernel legado confirma:
- O PMIC é registrado no barramento I²C DVC 4, endereço `0x74` passado diretamente a `I2C_BOARD_INFO` (endereço de 7 bits; não converter para `0x34`).
- A IRQ `INT_EXTERNAL_PMU` corresponde a GIC SPI 86.
- O código legado configura `PMC_CTRL_INTR_LOW`, portanto o rascunho DTS registra `IRQ_TYPE_LEVEL_LOW`.
- A topologia dos rails de entrada do TPS6586x ainda não foi convertida para o binding Device Tree moderno. O nó PMIC permanece desabilitado: a topologia de entrada dos rails ainda não foi fechada e o caminho DT upstream não representa o PWM_ONLY/slew específico de SM0/SM1 usado pelo board code P5.

## Evidência nova do pinmux eMMC

`board-p5-pinmux.c` configura os grupos `ATB`, `GMA` e `GME` para a função `SDIO4`, pull-up e tristate normal. O DTS traduz essa configuração para o pinctrl Tegra20 e associa o estado ao nó SDMMC4. O nó continua desabilitado, portanto a configuração não é aplicada até o controlador ser habilitado.

## Próxima ação técnica

Fechar a topologia de alimentação do TPS6586x e validar a revisão física antes de ativar PMIC/eMMC. Em paralelo, extrair o mapa completo de display Tegra, CMC623, PWM, reguladores e GPIOs. Até essa reconciliação, não ativar SDMMC4, PMIC ou controlador de display no DTS.

## Estado

Comparação documental. Nenhum DTS P7300 foi criado, compilado ou testado; nenhuma configuração de PAZ00 foi aplicada ao tablet.
