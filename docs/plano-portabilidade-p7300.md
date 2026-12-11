# Plano de portabilidade P7300 — estado técnico

Data da revisão: 2026-12-11.

Este documento transforma os itens marcados como pendentes em tarefas verificáveis. Não declara funcionamento sem compilação ou teste no GT-P7300.

## 1. Base Buildroot ARM32

**Decisão de versão:** usar Buildroot 2025.02.20 LTS como primeira base reproduzível, em vez de acompanhar a versão estável mais nova sem necessidade. A série 2025.02 é LTS com manutenção prevista por três anos. A versão deve ser fixada por release e checksum no ambiente de build.

**Alvo confirmado:** ARM little-endian, Cortex-A9, ARMv7-A, SMP, 1 GiB RAM. A configuração Android histórica também informa VFPv3-D16, mas não determina por si só o ABI do userland Linux.

**Ainda não fixar:** hard-float versus softfp, libc, versão do kernel e toolchain. Primeiro validar a configuração do Buildroot 2025.02.20 e verificar os binários/ABI necessários ao navegador que será reaproveitado. Não ativar NEON: o Cortex-A9 pode tê-lo opcional e não há evidência suficiente de que a unidade deste aparelho o exponha/tenha habilitado.

**Primeiro artefato de build:** rootfs mínimo de laboratório, sem kernel, sem DTB e sem imagem de flash. Objetivo: validar toolchain, BusyBox, init, rede e geração reprodutível do rootfs. Isso não é uma imagem inicializável do tablet.

## 2. Tela Samsung PLS / CMC623

**Confirmado no kernel legado P5:** saída RGB paralela Tegra; painel Samsung PLS; CMC623 com variante S.LSI/Fujitsu, PWM/backlight e sequência de alimentação própria. Há dois timings históricos (74,666667 MHz e 76 MHz) selecionados por variante.

**Portabilidade permanece pendente.** Não usar panel-simple como solução presumida. Próximas tarefas:
1. localizar e ler os drivers sec_cmc623 e cmc623_pwm_bl completos, incluindo dependências de I2C, PWM, GPIO e reguladores;
2. mapear cada GPIO e rail para a definição P5 e conferir se há driver upstream equivalente;
3. comparar o caminho RGB Tegra20 no kernel alvo com a saída RGB legada;
4. escrever binding/DTS ou driver específico somente após mapear a sequência elétrica e a revisão exata do painel;
5. validar primeiro com console e backlight controlado, sem habilitar atualização de firmware ou sequências não verificadas.

## 3. Touchscreen Melfas

**Confirmado:** driver legado melfas_ts.c; dispositivo I2C 0x48, bus 0; IRQ GPIO_TOUCH_INT; alimentação GPIO_TOUCH_EN; coordenadas X=0..799 e Y=0..1279; multitouch de até 10 contatos.

**Portabilidade permanece pendente.** O driver legado contém caminho de atualização de firmware no probe/reset quando detecta versão incompatível. Não compilar nem ativar esse caminho em um protótipo até localizar e validar o firmware exato. A primeira versão do driver portado deve ser estritamente de leitura de eventos, sem gravar firmware no controlador. Conferir também a variante do controlador e GPIO de identificação por revisão da placa.

## 4. Wi-Fi Broadcom

**A divergência histórica está explicada, mas o chip físico ainda não está provado:**
- p5-common declara bcm4330_b1;
- board-p5-sdhci.c anuncia CIS SDIO vendor 0x02d0, device 0x4329;
- o defconfig genérico contém CONFIG_BCM4329=m e também habilita BCMDHD;
- o Makefile de bcmdhd tem ramos de compilação BCM4330 e BCM4334.

Não selecionar chip por um único arquivo. A identificação final exige cruzar o módulo bcmdhd.ko, os firmwares fw_bcmdhd*.bin, nvram_net.txt, IDs SDIO e logs da ROM Android 7.1.2 já preservados. A sequência de placa histórica usa WLAN enable TEGRA_GPIO_PQ2, IRQ TEGRA_GPIO_PS0, clock blink de 32 kHz e atraso de 100 ms. Isso é referência para o driver de placa, não confirmação de compatibilidade do firmware com Linux moderno.

**Portabilidade permanece pendente:** não copiar o módulo Android antigo para um kernel diferente. Determinar se o driver upstream brcmfmac suporta a revisão real ou se será necessário portar bcmdhd; validar firmware/NVRAM e sequência SDIO/GPIO.

## 5. Imagem inicializável

**Não iniciada e bloqueada por dependências reais.** Antes de criar imagem de boot:
1. definir cadeia de boot e formato exato aceito pelo bootloader P7300;
2. resolver kernel + DTB/board data + initramfs;
3. provar que o artefato cabe no limite real da partição/forma de boot. O zImage donor de 9.867.776 bytes excede a partição boot medida em 8.388.608 bytes e não deve ser usado;
4. produzir rootfs mínimo e validar o boot sem sobrescrever Android, se existir método de boot temporário comprovado;
5. documentar procedimento de restauração testado.

Nenhuma gravação, reparticionamento ou flash está autorizado por este plano.

## Sequência de execução

1. Fixar e validar a árvore Buildroot LTS e gerar apenas o rootfs de laboratório.
2. Fechar a identificação do Wi-Fi pelos artefatos já inventariados, sem pedir uma coleta geral repetida.
3. Auditar os drivers CMC623/PWM e o Melfas, separando código de placa, firmware e dependências.
4. Selecionar a estratégia de kernel e DTB específica P5.
5. Só então preparar teste de boot não destrutivo.

## Critérios para mudar o estado de cada item

- Buildroot: configuração versionada + build limpo concluído + logs e hashes.
- LCD/CMC623: driver/sequence portado + console visível + backlight funcional no P7300.
- Melfas: eventos de toque e multitouch validados no P7300 sem atualização de firmware.
- Wi-Fi: chip/firmware/NVRAM identificados + associação e tráfego validados.
- Imagem inicializável: boot real do P7300 comprovado e procedimento de retorno disponível.

## Referências

- Buildroot downloads e releases: https://buildroot.org/download.html
- Buildroot release engineering: https://buildroot.org/downloads/manual/manual.html
- Kernel legado P5: https://github.com/figue/android_kernel_samsung_p5_decatf/tree/aosp-lollipop-stable
- Configuração p5 histórica: https://github.com/LineageOS/android_device_samsung_p5-common
- Driver Melfas legado: https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/input/touchscreen/melfas_ts.c
- Placa e painel: https://github.com/figue/android_kernel_samsung_p5_decatf/tree/aosp-lollipop-stable/arch/arm/mach-tegra