# Auditoria do painel P7300: extração do kernel legado

Data da auditoria: 2026-12-11

## Fonte examinada

Repositório de referência: [figue/android_kernel_samsung_p5_decatf](https://github.com/figue/android_kernel_samsung_p5_decatf), branch `aosp-lollipop-stable`.

Arquivos consultados:
- [board-p5-panel.c](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-panel.c)
- [board-p5.c](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5.c)
- [board-p5-power.c](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-power.c)
- [gpio-p5.h](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/include/mach/gpio-p5.h)
- [p5-gpio.c](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/p5-gpio.c)
- [cmc623.c](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/video/tegra/cmc623.c)
- [p5_cmc623_tune.h](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/video/tegra/p5_cmc623_tune.h)
- [cmc623_pwm_bl.c](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/video/backlight/cmc623_pwm_bl.c)

## Dados confirmados no código

### Controlador e painel

- O display principal é registrado como controlador Tegra DC `tegradc`, instância 0.
- A saída é RGB paralelo (`TEGRA_DC_OUT_RGB`), 24 bits, alinhamento MSB e ordem RED_BLUE.
- A identificação de painel declarada no driver CMC623 é `SEC_LTN089AL03`.
- A tabela de ajuste CMC623 declara entrada/saída de imagem de 800 × 1280.
- O CMC623 usa endereço I²C de 7 bits `0x38`.
- O driver seleciona tabelas de calibração próprias para P5 (`p5_cmc623_tune.h`).

### Temporizações alternativas

O código possui duas variantes; não se deve escolher uma por suposição:

| Variante | Pixel clock | H sync | V sync | H back porch | V back porch | H front porch | V front porch |
|---|---:|---:|---:|---:|---:|---:|---:|
| S.LSI | 74.666667 MHz | 16 | 3 | 90 | 12 | 48 | 4 |
| Fujitsu CMC623F | 76 MHz | 16 | 8 | 90 | 30 | 48 | 10 |

Ambas declaram área ativa 800 × 1280 e polaridade negativa de H/V sync. A seleção Fujitsu é acionada no kernel legado pelo parâmetro de boot `CMC623F`. O mesmo código seleciona tabelas de clocks distintas. Isso é evidência de duas configurações reais, não autorização para escolher uma sem identificar a revisão/unidade do tablet.

### Sinais GPIO identificados

O cabeçalho P5 mapeia os seguintes sinais:

| Sinal | GPIO Tegra |
|---|---|
| `GPIO_LVDS_N_SHDN` | `TEGRA_GPIO_PC1` |
| `GPIO_IMAGE_I2C_SCL` | `TEGRA_GPIO_PC6` |
| `GPIO_IMAGE_I2C_SDA` | `TEGRA_GPIO_PZ3` |
| `GPIO_MLCD_ON` | `TEGRA_GPIO_PD0` |
| `GPIO_MLCD_ON1` | `TEGRA_GPIO_PX0` |
| `GPIO_IMA_N_RST` | `TEGRA_GPIO_PN4` |
| `GPIO_IMA_BYPASS` | `TEGRA_GPIO_PZ4` |
| `GPIO_IMA_SLEEP` | `TEGRA_GPIO_PW0` |
| `GPIO_IMA_PWREN` | `TEGRA_GPIO_PQ4` |
| `GPIO_BL_RESET` | `TEGRA_GPIO_PR5` |

O driver CMC623 solicita e configura esses sinais como saídas, e executa uma sequência própria de reset, alimentação, bypass/sleep e habilitação da interface. Essa sequência não pode ser substituída por um simples nó `panel-simple`.

### PMIC e reguladores

O código registra o TPS6586x no barramento I²C 4, endereço `0x74`. A tabela de reguladores relaciona, entre outros:
- LDO3: 3,3 V, inclui consumidor `avdd_lvds`.
- LDO4: 1,8 V, inclui `avdd_osc` e `avdd_hdmi_pll`.
- LDO7: 3,3 V, inclui `avdd_hdmi`.
- LDO9: 2,85 V, inclui `avdd_2v85`.

Esses dados são do mapa do PMIC legado. Ainda falta provar, por esquema/medições e pela sequência completa de drivers, quais trilhos são efetivamente necessários para cada fase de ligar/desligar o painel P7300.

## Problemas e lacunas detectados

1. **A função de PWM ainda não foi localizada.** O driver `cmc623_pwm_bl.c` chama uma função externa `set_backlight_pwm(level)`; a implementação não foi encontrada nos arquivos consultados. A tabela de clocks configura o clock `pwm`, mas isso não prova o pino de saída, canal PWM, divisor, polaridade ou duty cycle.
2. **Não importar cegamente o driver de backlight.** `cmc623_pwm_bl.c` define incondicionalmente `CONFIG_MACH_SAMSUNG_P4` antes dos condicionais. Isso pode selecionar a ramificação P4 mesmo quando a compilação é P5. É necessário corrigir a seleção de plataforma na portabilidade.
3. **Há tratamento suspeito de erro de regulador em `board-p5-panel.c`.** O código testa `if (!reg)` após `regulator_get()`; erros do subsistema são normalmente retornados como ponteiros `ERR_PTR`. Não reproduzir essa lógica. A portabilidade deve usar `IS_ERR_OR_NULL()` e verificar o retorno de cada operação.
4. **Código com nomenclatura misturada.** Apesar dos caminhos `board-p5-*`, há símbolos e comentários `p3_*` e `p4_*`. O nome do arquivo não basta para provar que cada trecho é exclusivo do P7300; cada GPIO e cada sequência deve ser cruzado com a tabela P5 e com a revisão física.
5. **Dependência de kernel antigo.** O driver usa `early_suspend`, APIs legadas de framebuffer e interfaces proprietárias Tegra. Não é um driver pronto para copiar para o kernel moderno/Buildroot.

## Decisão de portabilidade

- Não criar ainda um DTS final nem declarar o LCD funcional.
- Não usar `panel-simple` para contornar o CMC623.
- Preservar o caminho 2D por framebuffer/DRM sem exigir aceleração 3D.
- Separar em etapas: (1) identificação exata da variante CMC623 e do painel; (2) clocks e pinmux; (3) reguladores e GPIOs; (4) driver CMC623 ou substituto mínimo; (5) PWM/backlight; (6) validação com logs e medição.
- Não gravar kernel, DTB ou partições no tablet durante esta fase.

## Próximos pontos de investigação

1. Localizar a implementação real de `set_backlight_pwm()` e a associação do canal PWM ao pino físico.
2. Extrair a sequência completa de energia/reset do CMC623 e reconciliar as revisões de hardware.
3. Identificar qual variante (S.LSI 74,666667 MHz ou Fujitsu 76 MHz) corresponde ao GT-P7300 disponível.
4. Cruzar o resultado com o Device Tree upstream Tegra20 e verificar se os recursos necessários podem ser descritos sem reproduzir os hacks do kernel Android.
