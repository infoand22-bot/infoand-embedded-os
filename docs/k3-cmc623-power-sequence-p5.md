# K3 — cross-validation do CMC623 e sequência do painel P5

Data: 2026-12-12  
Objetivo: consolidar evidência adicional para a futura portabilidade Linux 6.12; não é DTS nem driver pronto.

## Fonte adicional localizada

Foi localizada uma segunda árvore de kernel Samsung com implementação específica P5:

- Repositório: `CyanogenMod/android_kernel_samsung_p4`
- Commit de referência: `b190cf1bf4ca0e597a51c820a323f2aa3b2c8585`
- Defconfig: `arch/arm/configs/samsung_p5_defconfig`
- Arquivos P5 consultados:
  - `arch/arm/mach-tegra/board-p5-panel.c`
  - `arch/arm/mach-tegra/board-p5.c`
  - `arch/arm/mach-tegra/board-p5-gpioi2c.c`
  - `arch/arm/mach-tegra/include/mach/gpio-p5.h`
  - `drivers/video/tegra/cmc623.c`
  - `drivers/video/tegra/p5_cmc623_tune.h`

É uma fonte histórica de kernel Android/Samsung, não uma implementação compatível diretamente com Linux 6.12. Foi usada para conferir ligações elétricas, protocolo e sequência; nenhum arquivo legado foi copiado para o kernel novo.

## Ligação I²C do CMC623 — confirmada

O CMC623 aparece como dispositivo `image_convertor`, endereço I²C de 7 bits `0x38`, no barramento GPIO-I²C 10.

- SDA: `GPIO_IMAGE_I2C_SDA = TEGRA_GPIO_PZ3`.
- SCL: `GPIO_IMAGE_I2C_SCL = TEGRA_GPIO_PC6`.
- `i2c-gpio` ID 10.
- `udelay = 1`, declarado no código legado como aproximadamente 200 kHz.
- O dispositivo é registrado com `i2c_register_board_info(10, ...)`.

Isso corrige a lacuna anterior sobre o barramento e endereço do controlador. O binding moderno deve representar o controlador GPIO-I²C com os GPIOs corretos e o dispositivo filho em `0x38`; o número lógico de barramento Linux não deve ser fixado como ABI.

## Sinais do CMC623 e painel

Os GPIOs são definidos em `gpio-p5.h` e selecionados em `alloc_cmc623_gpio()`:

| Sinal | GPIO Tegra20 | Offset legado |
|---|---|---:|
| IMA_SLEEP | PW0 | 176 |
| IMA_BYPASS | PZ4 | 204 |
| IMA_PWREN / FAILSAFEB | PQ4 | 132 |
| IMA_N_RST / RESETB | PN4 | 108 |
| LVDS_N_SHDN | PC1 | 17 |
| MLCD_ON1 | PX0 | 184 |
| MLCD_ON | PD0 | 24; PI4 / 68 em revisões abaixo de 6 |
| BL_RESET | PR5 | 141; PK4 / 84 em revisões abaixo de 9 |

O touchscreen Melfas usa outro conjunto de sinais; não confundir o I²C GPIO 10 do CMC623 com o touchscreen no I²C hardware 0.

## Sequência observada no código legado

O driver separa a configuração dos GPIOs da ativação funcional:

1. `panel_gpio_init()` solicita MLCD_ON, MLCD_ON1, LVDS_N_SHDN e BL_RESET, configurando-os inicialmente como saída alta.
2. `cmc623_gpio_init()` solicita IMA_PWREN, IMA_N_RST, IMA_BYPASS e IMA_SLEEP, também configurando inicialmente como saída alta.
3. `lcd_power_on()` habilita FAILSAFEB, BYPASSB e SLEEPB com intervalos de 1 ms; aplica RESETB baixo por 5 ms e depois alto; aguarda novamente; programa os registradores I²C do CMC623; aguarda 130 ms antes de liberar BL_RESET.
4. O caminho de resume faz primeiro MLCD_ON e MLCD_ON1, aguarda 200 ms e então libera os sinais internos do CMC623. A ordem entre BYPASSB, SLEEPB e FAILSAFEB varia conforme o tipo S.LSI/Fujitsu.
5. O caminho de suspend baixa BL_RESET, aguarda 200 ms, baixa SLEEPB e BYPASSB, depois FAILSAFEB, LVDS_N_SHDN, MLCD_ON1 e MLCD_ON, respeitando os intervalos registrados no driver.

Os tempos acima são extraídos do código antigo. Não são autorização para executar essa sequência no aparelho nem substituem medições e validação de rails, polaridade, pinmux e revisão.

## Variantes do painel

A placa antiga seleciona o timing de acordo com `cmc623_current_type`:

- S.LSI: pixel clock 74.666667 MHz; H sync 16, V sync 3, H back porch 90, V back porch 12, H front porch 48, V front porch 4.
- Fujitsu: pixel clock 76 MHz; H sync 16, V sync 8, H back porch 90, V back porch 30, H front porch 48, V front porch 10.
- Ambas declaram área ativa 800 × 1280, polaridades negativas de H/V sync, saída RGB de 24 bits.

O parâmetro de boot legado `CMC623F` força a seleção Fujitsu. A presença desse parâmetro no código não identifica qual componente está fisicamente instalado no tablet atual.

## Implicações para o port moderno

- O dispositivo CMC623 deve ser um cliente I²C em 0x38 no controlador GPIO-I²C correto.
- O driver deve obter GPIOs por descriptors, regularizar erros e aplicar sequência com `gpiod`, `regulator`, `pinctrl` e delays apropriados; não usar números globais nem copiar chamadas `gpio_request()` antigas.
- O estado inicial dos GPIOs precisa ser revisto para evitar glitches durante probe. O legado configura vários sinais altos antes da sequência de energia; isso não deve ser replicado sem validação elétrica.
- O driver deve impedir I²C antes de power-on e durante suspend; tratar falha parcial com rollback seguro.
- Não declarar timings finais no DTS até identificar variante física e revisar o controlador Tegra DC moderno.
- Não adicionar `pwm-backlight` genérico: o caminho de brilho confirmado escreve nos registradores do próprio CMC623, incluindo `0xB4`.

## Próxima tarefa

Preparar uma especificação de estados e rollback do CMC623, depois um driver mínimo separado para GPIO/energia/I²C/backlight e testes estáticos. A sequência ainda não será ligada ao DTS nem acionada no tablet até fechar variante e rails.
