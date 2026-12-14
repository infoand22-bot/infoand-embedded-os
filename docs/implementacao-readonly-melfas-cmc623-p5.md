# Portabilidade de entrada e display — implementação segura P5

**Alvo:** Samsung GT-P7300 / p5, Tegra20, ARM32  
**Base-alvo:** Linux 6.12.y + Buildroot  
**Estado:** especificação de implementação baseada na árvore legada; ainda não é driver nem DTS compilado.

## 1. Barramentos e sinais confirmados

Fonte: `figue/android_kernel_samsung_p5_decatf`, branch `aosp-lollipop-stable`.

| Dispositivo | Barramento legado | Endereço | Linhas / sinais |
|---|---:|---:|---|
| Touch Melfas | I²C 0 (controlador Tegra) | 0x48 | SDA PC5, SCL PC4; IRQ PX6; enable PJ2 |
| CMC623 | I²C-GPIO 10 | 0x38 | SDA PZ3, SCL PC6 |
| PMIC TPS658621 | I²C 4 | 0x74 | Controlador Tegra |

**Importante:** CMC623 não está no I²C 0. O barramento 10 é criado por `i2c-gpio` no código legado. Em Device Tree, não presumir que o número Linux do adaptador será 10: o nó deve descrever o controlador GPIO-I²C e o dispositivo filho; o número dinâmico do adaptador é detalhe de runtime.

## 2. Melfas — protocolo de eventos que pode ser portado

O driver legado `drivers/input/touchscreen/melfas_ts.c` lê cinco bytes a partir do registrador `0x10` (constante `TS_READ_START_ADDR`). O pacote normal é interpretado assim:

- `touchState = (buf[0] >> 4) & 1`
- `reportID = buf[0] & 0x0f`
- `rawY = ((buf[1] & 0x0f) << 8) | buf[2]`
- `rawX = ((buf[1] & 0xf0) << 4) | buf[3]`
- `strength = buf[4]`
- slot multitouch = `reportID - 1`; IDs válidos de 1 a 10.
- Eventos especiais: ID 0x0f (ESD), 0x0e (toque anormal), 0x0d (limpar referência), 0x0c (ruído/TA); não reportar como dedos.
- A compilação legada usa `COOD_ROTATE_270`: `x = rawX`, `y = max_x - rawY`, com max_x=799. A transformação final e a orientação devem ser conferidas contra o evdev real antes de fixar o binding.

### Requisitos obrigatórios do driver novo

1. Usar I²C regmap ou transferências I²C com validação estrita do tamanho/retorno.
2. Usar GPIO descriptors para enable e IRQ obtido pelo firmware node.
3. Usar IRQ threaded; reportar slots via input-mt.
4. Limitar coordenadas a X=0..799 e Y=0..1279, após confirmar orientação da unidade.
5. Tratar falha I²C com contagem limitada e recuperação segura; nunca fazer loop ocupado ou reset repetitivo infinito.
6. Suspender/resumir sem comandos de diagnóstico.
7. O probe deve apenas inicializar recursos e registrar input. Não deve tentar atualizar firmware.

### Bloqueio de segurança

O driver legado inclui:
- `firmware_update()` chamado durante o probe;
- downloader MCS8000 com rotinas ISP/ISC que apagam/programam flash;
- sysfs `fw_dev` com operação de gravação;
- comandos de debug que escrevem registradores;
- testes de fábrica que escrevem comandos no controlador.

**Tudo isso deve ficar fora do driver Linux inicial.** O novo driver deve ser somente leitura para aquisição de eventos, além dos sinais GPIO necessários à alimentação/reset documentados e revisados. Nenhuma rotina ISP/ISC, erase, program, firmware update, debug-write ou factory-test pode ser compilada ou chamada.

O código legado reconhece variantes Melfas e Iljin através de touch ID. Não fixar `compatible` específico para MMS114/MMS134 ou presumir que o CI seja uma dessas famílias sem identificação elétrica/ID da placa.

## 3. CMC623 — cadeia de display confirmada

- Dispositivo I²C de 7 bits: `0x38`.
- Barramento legado: GPIO-I²C 10, SDA=PZ3, SCL=PC6.
- Painel declarado no tuning: `SEC_LTN089AL03`.
- Entrada/saída de imagem: 800×1280.
- RGB paralelo Tegra, 24 bits, MSB, RED_BLUE, dithering ordenado.
- H/V sync negativos.
- Variante S.LSI: 74.666667 MHz; HSync 16; VSync 3; HBP 90; VBP 12; HFP 48; VFP 4.
- Variante Fujitsu: 76 MHz; HSync 16; VSync 8; HBP 90; VBP 30; HFP 48; VFP 10.
- Seleção legada: parâmetro de boot `CMC623F`; não escolher variante no DTS sem identificação do painel real.

Sinais legados:
- IMA_SLEEP=PW0; IMA_BYPASS=PZ4; IMA_PWREN=PQ4; IMA_N_RST=PN4;
- LVDS_N_SHDN=PC1; MLCD_ON1=PX0; MLCD_ON=PD0 (revisões <6: PI4);
- BL_RESET=PR5 (revisões <9: PK4).

### Bloqueios antes de criar o nó de painel

- Identificar a revisão do tablet e a variante CMC623 instalada.
- Traduzir os sinais Tegra para GPIO specifiers do controlador upstream, com pinmux conferido.
- Extrair e revisar as sequências completas de power-on, suspend, resume e shutdown.
- Localizar a implementação física de `set_backlight_pwm()`; canal, pino, polaridade e divisor PWM ainda não estão confirmados.
- Integrar o CMC623 como bridge/processador de imagem com sequência de registradores validada; não usar `panel-simple` como substituto.
- Não copiar a seleção P4 incondicional encontrada em `cmc623_pwm_bl.c`.

## 4. Ordem de implementação

1. Criar DTS base Tegra20 P5 somente com SoC, memória e controladores comprovados; manter touch, CMC e painel desabilitados até validar pinmux/rails.
2. Implementar e compilar o driver Melfas event-only, sem código de atualização.
3. Adicionar testes unitários do parser de cinco bytes (IDs válidos, release, eventos especiais, coordenadas limite e pacote truncado).
4. Implementar CMC623 I²C com tabela de inicialização selecionada por variante identificada e estados de energia explícitos.
5. Integrar RGB DRM/KMS Tegra20 e validar o clock do modo selecionado.
6. Integrar TPS6586x reguladores e consumidores apenas após reconciliação de rails e sequência.
7. Habilitar Wi-Fi/áudio/GPU por etapas independentes; GR3D continua opcional e não pode bloquear a UI 2D.

## 5. Critério de aceite

- DTS compila com `dtbs_check` sem erros novos relevantes.
- Drivers compilam contra o commit fixado do kernel 6.12.y.
- Parser Melfas passa testes unitários sem qualquer caminho de escrita I²C.
- CMC623 não ativa painel/backlight até que variante, PWM e sequência estejam identificados.
- Primeiro boot é apenas por método temporário e reversível, com Android preservado.
- Nenhuma imagem é instalada no tablet sem autorização explícita e procedimento de recuperação comprovado.

## Fontes primárias

- [Kernel P5 legado — touchscreen Melfas](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/input/touchscreen/melfas_ts.c)
- [Kernel P5 legado — GPIO I²C](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-gpioi2c.c)
- [Kernel P5 legado — CMC623](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/video/tegra/cmc623.c)
- [Kernel P5 legado — painel](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-panel.c)
- [Kernel P5 legado — energia](https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/arch/arm/mach-tegra/board-p5-power.c)
