# Auditoria aprofundada do kernel legado P5

## Resultado desta etapa

Foi auditado diretamente o código-fonte público `figue/android_kernel_samsung_p5_decatf`, branch `aosp-lollipop-stable`. O `Makefile` identifica **Linux 3.1.10**. Portanto, o material P5 é uma árvore Android antiga e altamente dependente de código de placa e platform-data; não é um kernel mainline moderno nem uma árvore pronta para Buildroot.

Fontes auditadas:
- [Makefile — versão do kernel](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/Makefile)
- [board-p5.c — inicialização de placa](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5.c)
- [board-p5-panel.c — painel e gráficos](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-panel.c)
- [board-p5-power.c — PMIC e reguladores](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-power.c)
- [melfas_ts.c — driver touchscreen](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/input/touchscreen/melfas_ts.c)
- [tegra_android_defconfig](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/configs/tegra_android_defconfig)

## Achados confirmados

### 1. Tela interna e CMC623

- Painel identificado no código como Samsung PLS LCD.
- Saída interna Tegra configurada como `TEGRA_DC_OUT_RGB`, com alinhamento MSB, ordem RED_BLUE, profundidade 24 bits e dithering ordenado.
- Área ativa declarada: 800×1280; framebuffer/marker: 1280×800, coerente com a orientação/rotação usada pelo sistema.
- Existem dois conjuntos de timing, pixel clock 74.666667 MHz e 76 MHz. A seleção de 76 MHz é feita quando `cmc623_current_type` indica a variante Fujitsu CMC623F; a outra é identificada como CMC623 S.LSI.
- A placa registra os dispositivos `cmc623_pwm_bl` e `sec_cmc623`. A tela não é apenas um painel genérico com backlight PWM: existe dependência explícita do CMC623 e de seleção de variante.
- A sequência de alimentação do painel usa GPIOs e regulador, com atraso entre habilitar o painel e liberar a etapa LVDS/backlight no código legado. Esses GPIOs/nomes precisam ser reconciliados com o esquema e revisão da placa antes de portar.

**Consequência:** não criar um DTS genérico com `panel-simple` e declarar a tela resolvida. A saída RGB, os timings por variante, o CMC623, PWM e sequência elétrica precisam ser portados ou substituídos por drivers compatíveis comprovados.

### 2. Touchscreen Melfas — detalhes adicionais

O código da placa confirma:
- I²C bus 0, endereço `0x48`, nome `melfas-ts`.
- IRQ derivada de `GPIO_TOUCH_INT`.
- Alimentação controlada por `GPIO_TOUCH_EN`.
- `max_x=799`, `max_y=1279`, pressão/largura máximas 255.
- A revisão da placa altera a leitura de identificação do painel; em revisões antigas há valor fixo e nas revisões mais novas é lido `GPIO_TOUCH_ID`.
- O driver implementa multitouch de até 10 contatos.

**Risco de firmware:** o caminho de probe do driver legado pode chamar `firmware_update()` quando detecta versão incompatível, chip vazio ou identificação divergente. Não portar/ativar esse driver sem primeiro localizar e validar os binários de firmware correspondentes e desabilitar atualização automática durante os primeiros testes. Um driver de touchscreen não deve atualizar firmware do controlador como efeito colateral de um boot de teste.

**Configuração:** o Kconfig contém `TOUCHSCREEN_MELFAS`, mas o arquivo `tegra_android_defconfig` auditado não seleciona explicitamente `CONFIG_TOUCHSCREEN_MELFAS`. Isso não prova que todas as builds P5 o deixavam desativado; prova apenas que não podemos usar esse defconfig genérico como evidência de que o touchscreen está habilitado. Precisamos localizar a configuração final usada pela ROM/build específica.

### 3. PMIC e alimentação

- PMIC `tps6586x` no endereço I²C `0x74`, IRQ `INT_EXTERNAL_PMU`.
- A árvore declara reguladores SM0, SM1, SM2 e LDO0–LDO9, com tensões e consumidores específicos.
- Há dependências nomeadas para CPU/core, LCD/PLL, MMC, touch e outros subsistemas.
- O driver de placa também controla desligamento e suspensão através do PMIC e GPIOs.

**Consequência:** não basta habilitar genericamente o driver TPS6586x. O mapa de reguladores e consumidores do P5 precisa ser preservado na configuração de placa/DTS, validando tensões e sequência antes de testar suspensão, carga ou desligamento.

### 4. Wi-Fi e Bluetooth — limite da evidência atual

- O Makefile do driver `bcmdhd` contém caminhos de compilação para BCM4330 e BCM4334.
- O `tegra_android_defconfig` ativa `CONFIG_BCMDHD` e a infraestrutura cfg80211, mas isso não identifica sozinho qual chip está fisicamente instalado no P7300 nem qual firmware/NVRAM exatos pertencem à revisão.
- O código de placa possui dispositivo Bluetooth BCM4330 em condição de compilação, mas isso também não é prova isolada da configuração de Wi-Fi instalada.

**Próxima verificação:** cruzar a configuração final da ROM e os arquivos de firmware/NVRAM já preservados com os IDs de hardware do aparelho. Não selecionar BCM4330 apenas por aparecer no código compartilhado.

## Decisão técnica atualizada

1. Tratar Linux 3.1.10 como fonte histórica de referência para recuperar os detalhes da placa, não como escolha automática do kernel final.
2. Não presumir que o driver DRM Tegra upstream, `panel-simple` ou um DTS de outra placa Tegra20 resolvam o P7300.
3. Manter a estratégia de Buildroot para o userland e investigar separadamente duas rotas de kernel: (a) portar/adaptar os dados de placa do kernel legado para uma base suportável; (b) manter temporariamente a árvore antiga apenas como plataforma de bring-up, caso a cadeia de boot e o tamanho permitam. Nenhuma rota foi ainda compilada ou validada.
4. Preservar Android 7.1.2 e o método de recuperação existente.
5. Não gerar imagem de flash nem instruções de gravação nesta etapa.

## Próxima sequência de engenharia

- Localizar a configuração de kernel efetivamente usada pela ROM P7300 e identificar a variante/revisão de placa.
- Auditar os drivers CMC623/PWM e os arquivos de firmware Melfas/Broadcom disponíveis no conjunto já inventariado.
- Auditar controladores MMC/eMMC/SD, Wi-Fi SDIO e GPIO de reset/power na inicialização de placa.
- Comparar a implementação Tegra20 RGB do kernel atual com a interface RGB legada, sem copiar timings sem validação.
- Só então criar uma configuração de kernel e Buildroot reprodutível, primeiro para compilação e análise estática, sem gravar no tablet.

## Estado

Esta auditoria é análise estática de código-fonte. Não houve compilação, teste de boot no hardware nem alteração no tablet.
