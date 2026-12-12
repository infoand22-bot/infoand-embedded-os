# Auditoria inicial de suporte upstream para o P5

Data: 2026-12-12.

## Objetivo

Separar o que o kernel Linux upstream já oferece para Tegra20 do que ainda depende de portabilidade específica do Samsung GT-P7300/P5. Esta auditoria é documental; não cria DTS, não compila kernel e não testa hardware.

## Display Tegra20 RGB

O kernel upstream possui driver DRM Tegra para saída RGB. O código `drivers/gpu/drm/tegra/rgb.c` calcula o clock de pixel e documenta a limitação do Tegra20: existe um único clock dedicado ao display, e a frequência solicitada pode precisar ser aproximada pelo divisor.

Referência:
- https://kernel.googlesource.com/pub/scm/linux/kernel/git/torvalds/linux/%2B/4dbe5ea929ac5a5b8dc21787d0e79fc55a0ea9ac/drivers/gpu/drm/tegra/rgb.c

**Implicação para P5:** a saída RGB do SoC tem um caminho upstream reutilizável, mas isso não resolve a eletrônica externa do P7300. O painel PLS usa CMC623, PWM/backlight e sequência própria de alimentação. O DTS PAZ00 não é modelo de placa para copiar: descreve outro painel e outra cadeia de alimentação.

Referência comparativa:
- https://kunit.googlesource.com/linux/%2B/refs/heads/torvalds/master/arch/arm/boot/dts/tegra20-paz00.dts

## Touchscreen Melfas

O driver upstream `drivers/input/touchscreen/mms114.c` contempla as famílias MMS114, MMS134S, MMS136, MMS152 e MMS345L. A lista de compatibilidade não permite concluir que o controlador encontrado no P5 seja um desses modelos.

Referência:
- https://linux.googlesource.com/linux/kernel/git/torvalds/linux/%2B/2d5667b6c3d7adf0f8551bbac7c707fb87155611/drivers/input/touchscreen/mms114.c

**Implicação para P5:** antes de usar o driver upstream, identificar o modelo exato do CI/controlador e comparar protocolo, resolução, IRQ, reset e alimentação com o driver legado. Não declarar `compatible = "melfas,mms114"` por aproximação. O driver legado P5 contém código de atualização de firmware; qualquer portabilidade própria deve excluir gravação/atualização de firmware.

## DTS de placa

A árvore upstream consultada contém `tegra20-paz00.dts`, mas ela identifica Compal PAZ00/Toshiba AC100, não Samsung P5. Ela demonstra a sintaxe de recursos Tegra20 (RGB, PWM, I²C, SDHCI e reguladores), não fornece configuração válida para o GT-P7300.

Não foi localizado nesta auditoria um DTS upstream específico e validado para GT-P7300/P5. Isso não prova inexistência de trabalho externo à árvore principal.

## CMC623

A auditoria não identificou ainda um driver upstream diretamente reutilizável para o CMC623 do P5. Manter a cadeia CMC623 como item específico de portabilidade até verificar o código completo do kernel legado e os subsistemas upstream de I²C, reguladores, GPIO e backlight. Não substituir por `panel-simple` sem provar equivalência elétrica e sequência de energia.

## Decisões desta etapa

1. Reutilizar o driver DRM Tegra RGB upstream como candidato para o controlador de display, sujeito à validação do clock e da configuração de placa.
2. Não reutilizar DTS PAZ00 como base de placa; consultar apenas a estrutura Tegra20 genérica e bindings.
3. Não selecionar o driver MMS114 antes da identificação exata do controlador touchscreen.
4. Manter CMC623, rails, GPIOs, timings e sequência de energia como trabalho específico do P5.
5. Não criar DTB P5 experimental até fechar o mapa de recursos do kernel legado.

## Próxima tarefa verificável

Extrair do kernel legado P5 os dados de placa necessários ao display e touchscreen e montar uma tabela de correspondência com os bindings/drivers upstream: controlador, endereço/bus, IRQ, GPIOs, reguladores, clocks, sequência de power-on/off e parâmetros de painel. Só depois escrever o primeiro DTS P5 compilável para validação estática.

Nenhum comando de flash ou alteração no tablet faz parte desta etapa.

## Extração direta dos arquivos de placa P5 do kernel legado

Fonte consultada: `figue/android_kernel_samsung_p5_decatf`, branch `aosp-lollipop-stable`. Os valores abaixo são dados de código legado, ainda sujeitos à confirmação da revisão física e à comparação com a placa real.

### Display e CMC623

- Resolução de framebuffer e modo legado: 800 × 1280, 32 bpp.
- Saída Tegra: RGB paralelo, 24 bits, alinhamento MSB, ordem RED/BLUE, dithering ordenado.
- Sincronismos: H/V negativos.
- Variante S.LSI: pixel clock 74.666.667 Hz; HSync 16, VSync 3; H back porch 90, V back porch 12; H front porch 48, V front porch 4.
- Variante Fujitsu: pixel clock 76.000.000 Hz; HSync 16, VSync 8; H back porch 90, V back porch 30; H front porch 48, V front porch 10.
- O código seleciona a variante Fujitsu quando o parâmetro de boot `CMC623F` ativa `cmc623_current_type=1`; caso contrário usa S.LSI.
- CMC623: I²C bus 10 (I²C por GPIO), endereço 0x38, nome de dispositivo `image_convertor`.
- Bus 10: SCL = `GPIO_IMAGE_I2C_SCL` (Tegra PC6); SDA = `GPIO_IMAGE_I2C_SDA` (Tegra PZ3).
- O kernel legado registra também `sec_cmc623` e `cmc623_pwm_bl` como dispositivos de plataforma.

### Sinais CMC623 / painel

Macros encontrados em `gpio-p5.h` e usados por `cmc623.c`:
- IMA_SLEEP = Tegra PW0.
- IMA_BYPASS = Tegra PZ4.
- IMA_PWREN = Tegra PQ4.
- IMA_N_RST = Tegra PN4.
- LVDS_N_SHDN = Tegra PC1.
- MLCD_ON1 = Tegra PX0.
- MLCD_ON = Tegra PD0; em revisão `system_rev < 6`, o código troca para Tegra PI4.
- BL_RESET = Tegra PR5; em revisão `system_rev < 9`, o código troca para Tegra PK4.

Esses sinais são sequência de controle do circuito de imagem/painel, não devem ser convertidos automaticamente em polaridades/estados de DTS sem auditar cada transição e dependência elétrica.

### Touchscreen

- Driver legado: `melfas_ts.c`, cliente I²C `melfas-ts`, bus 0, endereço 0x48.
- IRQ: `GPIO_TOUCH_INT` = Tegra PX6.
- Enable: `GPIO_TOUCH_EN` = Tegra PJ2.
- SCL/SDA de touch: Tegra PC4 / PC5.
- Coordenadas: X 0–799, Y 0–1279; pressão/largura até 255.
- Touch ID: Tegra PH2 em revisões a partir de 0x9; revisões anteriores usam valor fixo no código (com exceção de variante regional).

**Bloqueio de segurança confirmado:** o probe do driver legado lê versões e pode executar `firmware_update()`; os caminhos de atualização distinguem painel Melfas e Iljin. Portanto, o hardware não deve ser identificado apenas pelo nome do driver. A futura implementação Linux deve ser somente leitura/eventos, sem firmware downloader, sem ISP/ISC e sem gravação no controlador.

### Arquivos de origem

- [board-p5-panel.c](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-panel.c)
- [board-p5-gpioi2c.c](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-gpioi2c.c)
- [board-p5.c](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5.c)
- [gpio-p5.h](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/include/mach/gpio-p5.h)
- [cmc623.c](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/video/tegra/cmc623.c)
- [melfas_ts.c](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/input/touchscreen/melfas_ts.c)

### Próxima etapa após esta extração

Converter este inventário em tabela de bindings upstream: Tegra RGB/DRM, PWM, I²C-GPIO, reguladores TPS6586x e touchscreen somente após confirmar o CI Melfas/Iljin. Antes de escrever o DTS, auditar integralmente a sequência CMC623 de power-on, suspend, resume e shutdown, incluindo as diferenças por revisão de placa.

## Sequência CMC623 observada no código legado

A leitura de `cmc623_pre_resume()`, `__cmc623_resume()`, `lcd_power_off()` e `cmc623_shutdown()` confirma que a inicialização não é apenas ligar um backlight PWM:

1. Coloca reset, alimentação do CMC623, bypass, sleep, shutdown do painel, MLCD_ON/MLCD_ON1 e BL_RESET em nível baixo.
2. Aguarda 200 ms antes de habilitar as linhas MLCD_ON e MLCD_ON1.
3. A variante Fujitsu e a variante S.LSI usam ordens e intervalos diferentes para liberar BYPASS, SLEEP e PWREN.
4. O reset do CMC623 é pulsado; o código espera aproximadamente 5–6 ms após o nível baixo e mais 5–6 ms após liberar o reset.
5. Depois escreve a tabela de inicialização correspondente à variante, aplica a configuração de imagem e só então libera LVDS_N_SHDN e agenda o backlight.
6. O caminho de shutdown desliga BL_RESET, coloca SLEEP/BYPASS/PWREN e LVDS_N_SHDN em baixo, desabilita MLCD_ON1 e MLCD_ON e aguarda o intervalo definido no código.

O código contém caminhos distintos para resume normal e para `lcd_power_on/off`, além de comentários e blocos condicionais antigos. Não consolidar esses caminhos numa sequência única por suposição. Antes de um driver novo, comparar todos os caminhos ativos de init, suspend, resume, shutdown e as diferenças por variante/revisão.

**Decisão:** ainda não gerar DTS com `panel-simple`, `pwm-backlight` genérico ou reguladores fixos presumidos. Primeiro representar a sequência completa por estados e transições, validar a origem elétrica de cada rail e identificar o PWM real usado pelo backlight. O código legado é referência de comportamento, não prova de que cada GPIO/tempo pode ser copiado diretamente para o kernel moderno.
