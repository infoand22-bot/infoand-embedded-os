# Investigação PWM e backlight CMC623 — P5

Data: 2026-12-12.

## Resultado

A investigação localizou a implementação real de `set_backlight_pwm(level)` em `drivers/video/tegra/cmc623.c`. Ela **não aciona o controlador PWM Tegra**: controla o brilho por registradores internos do CMC623 via I²C. O nível lógico 0–1600 é convertido para 0–100; os registradores CABC/PWM do CMC623 recebem os valores. O registro do dispositivo Tegra PWM2 na placa é evidência de que esse bloco está disponível, mas não prova que seja o caminho do backlight. Não criar nó `pwm-backlight` genérico.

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

4. `drivers/video/tegra/cmc623.c`
   - `set_backlight_pwm(level)` está implementada e exportada.
   - `__pwm_brightness()` limita o valor a 0–1600, converte para 0–100 (valores abaixo de 16 tornam-se 1) e escolhe o caminho CABC ou bypass.
   - O caminho CABC grava a PowerLUT nos registradores `0x76`–`0x7A` e o nível no registrador `0xB4`; o caminho bypass grava `0xB4` com `0xC000 | value`. Ambos selecionam banco 0 (`0x00 = 0`) e finalizam com `0x28 = 0`.
   - Portanto, a palavra PWM no nome da função refere-se ao controle de brilho do CMC623; não há chamada a `pwm_request()`, `pwm_config()` ou `pwm_enable()` nessa implementação.

5. `drivers/video/backlight/cmc623_pwm_bl.c`
   - O driver de backlight converte brilho lógico para uma escala até 1600 e delega o valor a `set_backlight_pwm(level)`.
   - O arquivo contém `#define CONFIG_MACH_SAMSUNG_P4 1` incondicional antes dos condicionais P4/P5. Isso força a compilação a seguir a ramificação P4 e torna a ramificação P5 inalcançável nesse arquivo, mesmo que a compilação seja para P5.
   - Os valores P4/P5 diferem nos níveis baixos: P4 usa 9 e P5 usa 60. Não copiar a tabela de brilho sem corrigir primeiro a seleção de plataforma e validar a curva física.

6. `drivers/video/backlight/tegra_pwm_bl.c`
   - É um driver legado de backlight Tegra distinto, que usa parâmetros `which_pwm`, `gpio_conf_to_sfio`, período e divisor para configurar o PWM do display controller.
   - A presença desse driver não prova que o P5 use esse caminho: o dispositivo P5 examinado registra `cmc623_pwm_bl`, não `tegra-pwm-backlight`.

## Decisões

- Implementar o brilho através do CMC623 I²C, não através do PWM Tegra, salvo nova evidência de hardware.
- Manter o controlador CMC623 e a interface Linux backlight como camadas separadas.
- Não presumir PWM2 como saída de backlight; o caminho legado de brilho confirmado é o registrador interno `0xB4` do CMC623.
- Não converter a chamada `set_backlight_pwm` em uso direto do PWM framework moderno: a implementação localizada usa I²C e registradores CMC623.
- Não importar o `cmc623_pwm_bl.c` legado sem remover a definição forçada de P4 e adaptar a seleção de plataforma.
- Não usar `pwm-backlight` genérico para contornar a ausência da sequência CMC623.
- Não criar DTS final nem fazer testes de energização no tablet nesta fase.

## Próxima tarefa verificável

Portar com segurança o caminho de brilho CMC623 (CABC e bypass), identificar as tabelas de ajuste P5 necessárias e definir uma interface Linux backlight sem importar a árvore legada inteira. Em paralelo, fechar a revisão física/variante S.LSI ou Fujitsu do painel antes de escolher os timings. A sequência de energia e o acesso I²C devem ser coordenados para impedir escrita no chip antes da inicialização ou durante suspend.
