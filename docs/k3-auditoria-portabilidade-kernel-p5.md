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


## Inventário numérico GPIO — extração concluída nesta etapa

Fontes adicionais consultadas na mesma branch legada `aosp-lollipop-stable`:

- `arch/arm/mach-tegra/include/mach/gpio-p5.h`, blob `f8f5774226738ca1fe54bf201e931f7a0fe72fa7`.
- `arch/arm/mach-tegra/gpio-names.h`, blob `cb3c5ce29c0fbca306f767889f2e8230432df1b7`.
- `arch/arm/mach-tegra/board-p5.c`, blob `dd7bd1a99bbccca67b6fea763e1132d6f384fdb1`.

Os números abaixo são os IDs legados `TEGRA_GPIO_P<PORT><BIT>` (offsets 0–255 do controlador Tegra20), calculados a partir das definições da própria árvore de origem. No DTS moderno, usar o controlador GPIO Tegra20 e confirmar o mapeamento de offsets no binding/driver da versão fixada; não copiar IDs de outros expansores GPIO.

| Sinal | Macro legada | Offset Tegra20 | Uso / condição |
|---|---|---:|---|
| IMA_SLEEP | `GPIO_IMA_SLEEP` / PW0 | 176 | CMC623 |
| IMA_BYPASS | `GPIO_IMA_BYPASS` / PZ4 | 204 | CMC623 |
| IMA_PWREN | `GPIO_IMA_PWREN` / PQ4 | 132 | CMC623 |
| LVDS_N_SHDN | `GPIO_LVDS_N_SHDN` / PC1 | 17 | CMC623 / painel |
| MLCD_ON1 | `GPIO_MLCD_ON1` / PX0 | 184 | CMC623 |
| IMA_N_RST | `GPIO_IMA_N_RST` / PN4 | 108 | CMC623 |
| BL_RESET | `GPIO_BL_RESET` / PR5 | 141 | Revisões >= 9; revisões < 9 usam PK4 = 84 |
| MLCD_ON | `GPIO_MLCD_ON` / PD0 | 24 | Revisões >= 6; revisões < 6 usam PI4 = 68 |
| TOUCH_INT | `GPIO_TOUCH_INT` / PX6 | 190 | Entrada/IRQ Melfas |
| TOUCH_EN | `GPIO_TOUCH_EN` / PJ2 | 74 | Enable de alimentação do touch |
| TOUCH_ID | `GPIO_TOUCH_ID` / PH2 | 58 | Entrada de identificação, usada a partir da revisão 9 |

A rotina legada configura TOUCH_EN como saída alta e TOUCH_INT como entrada. O dispositivo Melfas é registrado no I²C bus 0, endereço 0x48, com máximos X=799 e Y=1279. Em revisões anteriores a 9, o campo `gpio_touch_id` é fixado em software (0, exceto variante P5KORWIFI); a leitura física de TOUCH_ID ocorre a partir da revisão 9.

### O que ainda não está autorizado a virar DTS final

- O número de revisão física do tablet em mãos não foi obtido nesta sessão. Portanto, os GPIOs alternativos de BL_RESET e MLCD_ON permanecem condicionais.
- O tipo CMC623 continua dependente de identificação da placa: o código escolhe 74,666667 MHz para S.LSI e 76 MHz para Fujitsu via parâmetro de boot `CMC623F`; não há confirmação física de qual componente está instalado.
- O DTS deve representar polaridade, estado inicial e sequência de alimentação, não apenas listar números. A tabela acima não define por si só polaridades elétricas nem tempos de power sequencing.
- O mapa de rails PMIC, clocks do painel e pinmux dos sinais ainda precisa de rastreamento completo.

## Resultado incremental

O bloqueio “mapeamento numérico dos GPIOs do painel e touchscreen” foi reduzido: os sinais acima têm origem e offset rastreados no código legado. O DTS completo continua bloqueado pelos pontos de revisão física, CMC623, polaridade/sequência e PMIC. Nenhum driver novo ou DTS foi inventado a partir de dados incompletos.


## Touchscreen — protocolo e incompatibilidade upstream esclarecidos

A análise do driver legado `drivers/input/touchscreen/melfas_ts.c` identificou um protocolo de eventos próprio do P5: leitura de 5 bytes a partir do registrador `0x10`, até 10 contatos e report IDs próprios. O código também contém caminho de atualização ISP/ISC, downloader MCS8000/MMS100 e atualização de firmware no probe. Esses caminhos foram explicitamente excluídos da estratégia de portabilidade.

No Linux 6.12.121 existem drivers Melfas MIP4 e MMS114-family, mas os protocolos e registradores não correspondem ao caminho de leitura legado identificado. Não associar o P5 a `melfas,mms114` ou `melfas,mip4_ts` sem prova do CI e do protocolo.

Especificação completa: [Protocolo e estratégia segura do touchscreen Melfas P5](k3-touchscreen-melfas-protocol-p5.md).


## Entrega de código — parser isolado do touchscreen

Foi criado `kernel/p5/melfas/p5_melfas_parser.c` com parser puro dos relatórios de 5 bytes, sem I²C/GPIO/reset/firmware, e testes para press, release, rotação 270°, slot 10, IDs especiais, IDs inválidos e coordenadas fora da faixa.

- Workflow: `.github/workflows/p5-melfas-parser.yml`.
- GitHub Actions run: `49018614557`.
- Resultado: **success**; compilação com `-Wall -Wextra -Werror -pedantic` e execução dos testes concluídas.

Esse teste valida o parser isolado. Não equivale a compilar o driver dentro do kernel nem comprova o protocolo no hardware físico. O driver I²C, DTS, binding e validação de IRQ continuam pendentes.


## Cross-validação adicional CMC623

Foi localizada e consultada uma segunda árvore Samsung P5, commit `b190cf1bf4ca0e597a51c820a323f2aa3b2c8585`. Ela confirma o CMC623 em endereço I²C `0x38`, no GPIO-I²C legado ID 10 (SDA PZ3, SCL PC6, aproximadamente 200 kHz), e fornece a sequência de sinais/tempos de energia, reset e backlight. A especificação rastreada está em [K3 — cross-validação do CMC623 e sequência do painel P5](k3-cmc623-power-sequence-p5.md).

Essa descoberta fecha o mapeamento do barramento do CMC623, mas não valida a revisão física nem a variante do painel. O driver novo ainda precisa de implementação, revisão de polaridades/rails e testes; não usar a sequência diretamente no tablet.


## Validação do driver I²C Melfas no kernel 6.12.121

O workflow `.github/workflows/p5-melfas-kernel.yml` concluiu com sucesso na execução GitHub Actions `49019999417` (2026-12-12). Todas as etapas passaram: checkout, instalação de dependências, fetch e conferência do commit fixado Linux 6.12.121, integração do driver, configuração ARM32 Tegra, compilação de `p5_melfas_i2c.o` e `p5_melfas_parser.o`, e `dt_binding_check` do binding provisório.

Isso comprova compilação do objeto e validação sintática do binding no CI. Não comprova IRQ, alimentação, protocolo, orientação ou funcionamento no hardware real. O DTS P5 e o teste físico continuam bloqueados.
