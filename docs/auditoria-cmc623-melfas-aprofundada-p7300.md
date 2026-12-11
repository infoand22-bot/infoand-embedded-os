# Auditoria aprofundada CMC623, backlight e Melfas — P7300

Revisão estática adicional do kernel `figue/android_kernel_samsung_p5_decatf`, branch `aosp-lollipop-stable`. Nenhum código foi portado, compilado ou executado no tablet.

## CMC623: caminho real identificado

Arquivos confirmados:
- `drivers/video/tegra/cmc623.c`
- `drivers/video/tegra/cmc623.h`
- `drivers/video/tegra/cmc623_svc.c`
- `drivers/video/tegra/p5_cmc623_tune.h`
- `drivers/video/backlight/cmc623_pwm_bl.c`
- `arch/arm/mach-tegra/board-p5-panel.c`

Achados:
- O CMC623 aparece no kernel como dispositivo I²C no endereço `0x38` (constante `CMC623_DEVICE_ADDR` em `cmc623.c`).
- O controlador possui caminho de escrita/leitura I²C próprio, sequências de registradores e tabelas de ajuste de imagem específicas P5.
- `board-p5-panel.c` registra dois dispositivos separados: `sec_cmc623` e `cmc623_pwm_bl`; portanto, o processador de imagem e o backlight não são o mesmo driver.
- O backlight `cmc623_pwm_bl.c` registra `pwm-backlight`, mas delega a saída física a `set_backlight_pwm(level)`. A definição dessa função ainda não foi localizada nesta revisão.
- A placa escolhe entre CMC623 S.LSI e Fujitsu por `cmc623_current_type`; o tipo Fujitsu seleciona os timings de 76 MHz, enquanto o caminho padrão usa os timings de 74,666667 MHz.
- A inicialização do painel registra os dispositivos gráficos e move o framebuffer do bootloader; há callbacks antigos de early-suspend para apagar/reativar a tela.

Implicação: já não é correto tratar o CMC623 como dependência desconhecida ou presumir que basta ativar PWM genérico. O caminho I²C e os dois dispositivos de placa estão identificados; falta fechar a implementação física de `set_backlight_pwm`, o mapeamento do PWM/clock/GPIO e a sequência elétrica completa antes de escrever DTS/driver moderno.

## Melfas: separação segura do caminho de firmware

Arquivos confirmados:
- `drivers/input/touchscreen/melfas_ts.c`
- `drivers/input/touchscreen/mcs8000_download.c`
- `drivers/input/touchscreen/mcs8000_download.h`
- `drivers/input/touchscreen/mcs8000_download_porting.h`
- `arch/arm/mach-tegra/board-p5.c`

Achados:
- A placa registra `melfas-ts` no I²C bus 0, endereço `0x48`, com IRQ de `GPIO_TOUCH_INT`.
- A alimentação é controlada por `GPIO_TOUCH_EN`; os limites são X=799 e Y=1279; a identificação do painel touch muda conforme revisão da placa.
- O `probe` do driver chama `firmware_update()` antes de registrar o dispositivo de entrada quando a configuração de download está ativa.
- O downloader `mcs8000_download.c` contém rotinas explícitas de apagar, programar e verificar flash do controlador. Não é uma rotina inofensiva de leitura.
- O protocolo de atualização também pode controlar SCL/SDA por GPIO e alternar sinais de alimentação/reset.

Implicação: o futuro driver inicial deve conter apenas leitura de eventos e multitouch. O código de atualização deve ficar fora do build inicial (não apenas desativado por uma opção ambígua), e nenhuma rotina de erase/program pode ser chamada no probe, resume ou teste. A comunicação normal I²C deve ser mantida; não usar bit-banging de atualização.

## Estado atualizado

| Item | Resultado desta revisão | Estado |
|---|---|---|
| CMC623 I²C | Driver, endereço 0x38 e tabelas P5 localizados | Identificado; portabilidade pendente |
| Registro de placa | `sec_cmc623` e `cmc623_pwm_bl` separados | Identificado |
| Backlight físico | `set_backlight_pwm` ainda sem definição localizada | Pendente |
| Seleção do painel | S.LSI/Fujitsu e dois timings identificados | Identificado; revisão física a confirmar |
| Melfas I²C | Bus 0, 0x48, IRQ e alimentação identificados | Identificado |
| Melfas firmware | Probe pode atualizar; downloader apaga/programa flash | Bloqueio de segurança documentado |
| Driver moderno | Nenhum port escrito ou compilado | Não iniciado |

## Fontes primárias

- [CMC623 principal](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/video/tegra/cmc623.c)
- [CMC623 serviço](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/video/tegra/cmc623_svc.c)
- [Tabelas P5](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/video/tegra/p5_cmc623_tune.h)
- [Backlight PWM](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/video/backlight/cmc623_pwm_bl.c)
- [Placa/painel P5](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-panel.c)
- [Placa P5 e Melfas](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5.c)
- [Driver Melfas](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/input/touchscreen/melfas_ts.c)
- [Downloader MCS8000](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/input/touchscreen/mcs8000_download.c)

## Próxima etapa

Localizar a implementação de `set_backlight_pwm` e o PWM/clock de saída, fechar o mapa de GPIOs e reguladores do painel, e preparar um driver Melfas de leitura sem qualquer código de gravação de firmware. Só depois disso avançar para DTS e compilação de kernel.
