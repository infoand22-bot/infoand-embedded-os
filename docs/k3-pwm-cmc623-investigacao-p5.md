# Investigação PWM e backlight CMC623 — P5

Data: 2026-12-12.

## Resultado

A investigação confirmou que a placa legado registra o controlador PWM Tegra de índice 2, mas **não confirmou que esse canal seja a saída física do backlight do P7300**. A função chamada pelo backlight legado, `set_backlight_pwm(level)`, continua sem definição localizada nos arquivos de placa e PWM examinados. Portanto, não criar ainda um nó `pwm-backlight` nem declarar o canal 2 como mapeamento final.

## Evidências primárias

Repositório: `figue/android_kernel_samsung_p5_decatf`, branch `aosp-lollipop-stable`.

1. `arch/arm/mach-tegra/board-p5-panel.c`
   - A lista de dispositivos gráficos inclui `tegra_pwfm2_device`, `cmc623_pwm_bl` e `sec_cmc623`.
   - O display interno é descrito como RGB paralelo, 24 bits, área ativa 800 × 1280.
   - Há duas temporizações de painel, 74,666667 MHz (S.LSI) e 76 MHz (Fujitsu).
   - O conteúdo do arquivo contém nomes e símbolos herdados de P3/P4; não usar nomes de variáveis como prova de que todo o código seja exclusivo do P5.

2. `arch/arm/mach-tegra/devices.c`
   - `tegra_pwfm2_device` é um dispositivo `tegra_pwm` com ID 2 e recurso de memória `TEGRA_PWFM2_BASE`.
   - Isso comprova o registro do bloco PWM2 na plataforma antiga, não a ligação do pino de saída ao backlight.

3. `arch/arm/mach-tegra/board-p5.c`
   - As tabelas de clock selecionam `pwm` como filho de `pll_c`.
   - Para a configuração de 74 MHz, `pll_c` aparece a 560 MHz e PWM habilitado.
   - Para a configuração de 76 MHz, `pll_c` aparece a 570 MHz, mas a entrada `pwm` está configurada a 560 MHz.
   - Não foi localizada nesse arquivo uma implementação de `set_backlight_pwm()`.

4. `drivers/video/backlight/cmc623_pwm_bl.c`
   - O driver de backlight converte brilho lógico para uma escala até 1600 e delega o valor a `set_backlight_pwm(level)`.
   - O arquivo contém `#define CONFIG_MACH_SAMSUNG_P4 1` incondicional antes dos condicionais P4/P5. Isso força a compilação a seguir a ramificação P4 e torna a ramificação P5 inalcançável nesse arquivo, mesmo que a compilação seja para P5.
   - Os valores P4/P5 diferem nos níveis baixos: P4 usa 9 e P5 usa 60. Não copiar a tabela de brilho sem corrigir primeiro a seleção de plataforma e validar a curva física.

5. `drivers/video/backlight/tegra_pwm_bl.c`
   - É um driver legado de backlight Tegra distinto, que usa parâmetros `which_pwm`, `gpio_conf_to_sfio`, período e divisor para configurar o PWM do display controller.
   - A presença desse driver não prova que o P5 use esse caminho: o dispositivo P5 examinado registra `cmc623_pwm_bl`, não `tegra-pwm-backlight`.

## Decisões

- Manter o driver CMC623 e o PWM/backlight como itens separados.
- Não presumir PWM2 como saída de backlight.
- Não converter a chamada `set_backlight_pwm` em uso direto do PWM framework moderno sem localizar a implementação, o pino, a polaridade, o período e a escala.
- Não importar o `cmc623_pwm_bl.c` legado sem remover a definição forçada de P4 e adaptar a seleção de plataforma.
- Não usar `pwm-backlight` genérico para contornar a ausência da sequência CMC623.
- Não criar DTS final nem fazer testes de energização no tablet nesta fase.

## Próxima tarefa verificável

Localizar a definição real de `set_backlight_pwm()` e cruzar o PWM selecionado com o pinmux Tegra20 do pino físico, incluindo polaridade, período, divisor e curva de brilho. Em paralelo, fechar a revisão física/variante S.LSI ou Fujitsu do painel antes de escolher os timings. Só então implementar um driver backlight moderno e uma sequência de power control CMC623 segura.
