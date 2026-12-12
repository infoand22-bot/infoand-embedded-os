# K3 — auditoria de portabilidade do painel e entrada P5

**Projeto:** InfoAND Embedded OS  
**Alvo:** Samsung GT-P7300 / p5, Tegra 2 T20  
**Branch:** `kernel/p5-porting-k3`  
**Data:** 2026-12-12  
**Escopo:** revisão estática de fontes; não houve build P5 nem operação no tablet.

## Resultado da revisão

A fonte de referência foi consultada diretamente em `figue/android_kernel_samsung_p5_decatf`, branch `aosp-lollipop-stable`. Os SHAs dos arquivos efetivamente inspecionados:

| Arquivo | Blob SHA |
|---|---|
| `arch/arm/mach-tegra/board-p5-panel.c` | `b17b99e3141f7f4fabd6ab9c981f54c944fa76d3` |
| `arch/arm/mach-tegra/board-p5.c` | `dd7bd1a99bbccca67b6fea763e1132d6f384fdb1` |
| `arch/arm/mach-tegra/board-p5-power.c` | `debb162a12896a5da885a4c0bb4c324fa307989f` |
| `drivers/video/tegra/cmc623.c` | `052d7257285ca77fb592624b538db60a040e17ef` |
| `drivers/video/backlight/cmc623_pwm_bl.c` | `b718318784e2eb03fd5ce5c23e86b9e5ca51a0ff` |
| `arch/arm/mach-tegra/gpio-names.h` | `cb3c5ce29c0fbca306f767889f2e8230432df1b7` |

O commit histórico de referência da branch precisa ser novamente resolvido e registrado antes de portar código. SHA de blob de arquivo não substitui SHA do commit.

## Correção importante: backlight CMC623

A auditoria anterior dizia que a implementação de `set_backlight_pwm` ainda não havia sido localizada. Isso foi corrigido nesta revisão:

- `cmc623_pwm_bl.c` chama `set_backlight_pwm(level)`.
- A função está implementada e exportada em `drivers/video/tegra/cmc623.c`.
- O caminho de brilho chama `__pwm_brightness()`, que controla os registradores PWM/CABC do próprio CMC623 via I²C.
- Portanto, o nome `cmc623_pwm_bl` não prova que a saída de brilho seja um canal PWM Tegra independente. A integração moderna deve representar o CMC623 e sua interface de brilho sem duplicar o controle em `pwm-backlight`.

Ainda falta identificar e rastrear todos os GPIOs, rails e clocks reais do circuito. Não escrever um binding/driver moderno com números presumidos.

## Painel

Confirmado na fonte da placa:

- Saída interna: Tegra DC RGB paralelo.
- Painel: Samsung PLS.
- Área ativa legada: 800 × 1280; framebuffer apresentado pelo tablet: 1280 × 800.
- Interface: 24 bits, MSB, ordem RED/BLUE e ordered dithering.
- Duas variantes condicionadas ao tipo CMC623:
  - S.LSI: pixel clock 74,666667 MHz.
  - Fujitsu: pixel clock 76 MHz.
- O código seleciona os timings por `cmc623_current_type`; não selecionar uma variante sem identificar a revisão física/circuito.

O driver DRM Tegra upstream é candidato para o controlador RGB, mas o painel externo e o CMC623 exigem portabilidade específica.

## Touchscreen

Confirmado em `board-p5.c`:

- Dispositivo I²C `melfas-ts`, endereço `0x48`, bus 0.
- IRQ ligado a `GPIO_TOUCH_INT`.
- Alimentação ligada a `GPIO_TOUCH_EN`.
- Coordenadas máximas X=799 e Y=1279.
- Existe seleção de revisão via sinal `GPIO_TOUCH_ID`.

O nome comercial/modelo exato do CI e o protocolo de eventos ainda precisam ser confirmados. O driver legado inclui rotinas de atualização de firmware e o downloader MCS8000 contém operações de apagar/programar flash. **Essas rotinas não podem entrar no driver Linux novo.** O primeiro port deve ser estritamente leitura de eventos e input multitouch, sem ISP/ISC, erase, program ou firmware update.

## PMIC e alimentação

A placa registra TPS6586x/TPS658621 no I²C e declara diversos rails consumidores. A existência do PMIC no kernel legado não basta para copiar um mapa de reguladores para DTS: precisamos correlacionar nome do rail, tensão, consumidores, estado boot-on/always-on e dependências de sequência.

Não habilitar suspend/resume nem desligamento do painel antes de validar as dependências elétricas.

## Plano de implementação do kernel

Base escolhida: Linux 6.12.y ARM32, com release e commit fixos pelo workflow de baseline já existente. O artefato genérico Tegra20 é apenas teste da cadeia de compilação; não é kernel P5.

Ordem de trabalho:

1. Registrar o commit exato do donor P5 e extrair do código legado os valores numéricos de GPIOs, IRQs, buses, endereços, clocks e rails, incluindo os arquivos de definição transitivos.
2. Comparar cada recurso com os bindings e drivers presentes na árvore Linux 6.12.121.
3. Preparar DTS P5 mínimo com SoC, clocks, pinctrl, I²C, PMIC e armazenamento somente quando os valores estiverem rastreados a fonte.
4. Validar o DTS com `dtc` e `make dtbs_check`; corrigir warnings e erros.
5. Compilar `zImage` e DTB P5 ARM32 em CI, guardar config, hashes, tamanho e manifesto.
6. Fazer revisão independente do bootloader, partições e método de boot temporário reversível. O limite histórico conhecido da partição boot é 8 MiB; não presumir que um kernel moderno caiba.
7. Só depois discutir teste de boot não destrutivo. Android 7.1.2 permanece intacto.

## Bloqueios que continuam reais

- Revisão física P5 e variante CMC623 (S.LSI/Fujitsu) não confirmadas.
- Mapeamento numérico completo dos GPIOs CMC623 e touchscreen ainda não consolidado.
- Implementação upstream/bridge do CMC623 não criada.
- Driver Melfas Linux moderno e seguro ainda não criado.
- DTS P5 não existe/ não foi validado.
- Wi-Fi, áudio, bateria, suspensão, sensores e USB precisam de portabilidade e validação.
- Bootloader, partições e caminho de boot reversível ainda não foram fechados.

## Critério de saída K3

K3 não será considerada concluída até existir um inventário rastreável, DTS P5 validado, kernel/DTB ARM32 compilados, hashes e tamanhos conferidos, e análise de compatibilidade com o bootloader. Nenhuma gravação/flash no tablet está autorizada nesta fase.
