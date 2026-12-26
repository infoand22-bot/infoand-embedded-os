# Auditoria LCD/backlight e Melfas — Samsung GT-P7300

Auditoria baseada no kernel comunitário P5 e no port atual para Linux 6.12.121.
A implementação continua sem homologação física no tablet.

## Touchscreen Melfas — port atual

Arquivos atuais:
- `kernel/p5/melfas/p5_melfas_i2c.c`
- `kernel/p5/melfas/p5_melfas_parser.c`
- `kernel/p5/melfas/samsung,p5-melfas.yaml`

O port atual:
- usa I2C e input-multitouch com 10 slots;
- lê somente os relatórios de cinco bytes;
- não executa firmware update, ISP/ISC, reset ou configuração por escrita;
- controla apenas o GPIO de alimentação PJ2, ativo em nível alto, desligando-o no cleanup;
- valida IDs, coordenadas e relatórios especiais.

### Rotação e resolução

O driver legado define `COOD_ROTATE_270`. O board code informa `max_x=799` e `max_y=1279`; o evento legado inverte Y com `max_x - raw_y`. O parser atual reproduz essa transformação:

- X resultante: 0–1279;
- Y resultante: 0–799;
- Device Tree: `touchscreen-size-x = <1280>`, `touchscreen-size-y = <800>`.

Foi adicionado teste C de host para contato, transformação de coordenadas, IDs especiais e limites. O CI executa esse teste junto às verificações do shell.
O workflow dedicado de compilação ARM32 do Melfas e validação do binding passou (run #14); os testes do parser passaram (run #24). Isso comprova compilação e lógica do parser, não a operação no tablet.

## CMC623, LCD e backlight

Arquivos atuais do transporte:
- `kernel/p5/cmc623/p5_cmc623_i2c.c`
- `kernel/p5/cmc623/p5_cmc623_protocol.c`
- binding `samsung,p5-cmc623.yaml`

O transporte I2C e o protocolo estão separados do controle de painel. Isso ainda não equivale a um display funcional.

Pendências:
- portar e validar a sequência de energia/reset do CMC623 e do painel;
- identificar a revisão real da placa: GPIOs `MLCD_ON` e `BL_RESET` variam por revisão;
- resolver o PWM/backlight. O driver legado chama `set_backlight_pwm(level)`, função externa de placa;
- confirmar a variante CMC623 e os timings de painel correspondentes;
- habilitar o controlador Tegra DC somente depois de fechar painel, sequência e revisão.

O nó do controlador de display permanece desabilitado no DTS.

## PMIC e ativação do eMMC

O TPS6586x foi mapeado no endereço legado `0x74`, com IRQ GIC SPI 86 ativo em nível baixo. O PMIC continua desabilitado porque a topologia de entrada dos rails não está fechada e o caminho upstream não representa o PWM_ONLY/slew específicos de SM0/SM1.

O eMMC SDMMC4 também permanece desabilitado até resolver a ativação segura do PMIC/LDO5. Não gerar ROM flashável enquanto esses nós estiverem desabilitados.

## Segurança e validação

- O caminho de atualização de firmware do driver legado não foi portado.
- O workflow dedicado CMC623 passou na compilação dos dois objetos de transporte e no binding (run #7); os testes de protocolo passaram (run #12).
- O driver Melfas moderno não grava firmware nem configura o controlador durante o probe.
- A sequência elétrica de alimentação, IRQ, painel, backlight, suspend/resume e a revisão da placa ainda precisam de teste físico.
- O instalador continua bloqueado por `INSTALLATION-STATUS: NOT YET CLEARED FOR FLASHING`; exige caminhos reais de boot/system e confirmação digitada.

## Fontes legadas

- https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/video/backlight/cmc623_pwm_bl.c
- https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/input/touchscreen/melfas_ts.c
- https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/include/linux/melfas_ts.h
- https://github.com/figue/android_kernel_samsung_p5_decatf/tree/aosp-lollipop-stable/arch/arm/mach-tegra
