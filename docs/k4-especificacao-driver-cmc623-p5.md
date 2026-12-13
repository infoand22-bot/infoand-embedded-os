# K4 — especificação segura do driver CMC623 para P5

**Alvo:** Samsung GT-P7300 / P5, Tegra20  
**Base de portabilidade:** Linux 6.12.121 ARM32  
**Estado:** especificação de engenharia; ainda não é driver habilitado nem DTS final.

## Objetivo

Separar o CMC623 em três responsabilidades independentes:

1. controlador I²C/regmap para os registradores de 8 bits com valores de 16 bits;
2. gerenciamento de energia/reset do chip e do caminho do painel;
3. interface Linux backlight, usando os registradores internos CABC/PWM do CMC623.

O driver não deve depender de APIs Android antigas, framebuffer legado, early-suspend ou GPIOs globais.

## Evidências rastreadas

- Endereço I²C: `0x38`.
- Barramento legado: GPIO-I²C ID 10.
- SDA: PZ3 / offset Tegra20 203? **Não fixar o offset neste documento**; usar a macro e confirmar a enumeração no kernel Tegra20 fixado.
- SCL: PC6.
- O protocolo de escrita legado envia [registrador, byte alto, byte baixo].
- O brilho é controlado dentro do CMC623; a função histórica `set_backlight_pwm()` grava o registrador `0xB4` e, no modo CABC, também usa a PowerLUT `0x76–0x7A`.
- O código legado tem caminhos S.LSI e Fujitsu distintos e duas tabelas de timing. A variante física do P7300 disponível ainda não foi confirmada.

Fontes primárias e SHAs de blobs estão registrados em `k3-auditoria-portabilidade-kernel-p5.md` e `k3-cmc623-power-sequence-p5.md`.

## Modelo de estados

| Estado | Significado | Condição para avançar |
|---|---|---|
| OFF | sinais do painel desabilitados | rails e GPIOs descritos/validados |
| POWERED | rails e enables aplicados | tempos e polaridades confirmados |
| RESET_RELEASED | reset do CMC623 liberado | pulso e intervalo validados |
| CONFIGURED | configuração I²C aplicada | variante e sequência de registradores conhecidas |
| DISPLAY_ON | caminho RGB/painel habilitado | modo RGB e timings da variante confirmados |
| BACKLIGHT_ON | brilho habilitado | CMC623 configurado e painel ativo |

A transição deve ser serializada por mutex. Nenhuma escrita I²C é permitida antes de POWERED nem depois de iniciar a transição para OFF.

## Sequência de referência e rollback

A sequência histórica observada inclui FAILSAFEB/IMA_PWREN, BYPASSB, SLEEPB, RESETB, configuração I²C, espera antes de BL_RESET e habilitação dos sinais MLCD/LVDS. O caminho de resume difere do power-on e a ordem de alguns sinais depende da variante.

**Não converter esses passos diretamente em GPIOs ativos no driver.** Antes disso, validar revisão da placa, polaridade, pinmux, rails e tempos. A tabela de offsets é apenas referência de software legado.

Regras obrigatórias para a futura implementação:

- probe não deve alterar GPIOs, rails, reset nem registradores CMC623;
- qualquer falha durante power-on deve desfazer somente os recursos que o driver conseguiu habilitar, em ordem inversa;
- falha I²C deve manter backlight desligado e conduzir a sequência de desligamento validada, sem novas escritas após perda de alimentação;
- remove/shutdown devem ser idempotentes;
- suspend/resume fica desabilitado até validar a sequência física completa;
- não usar `pwm-backlight` genérico nem presumir que PWM2 Tegra seja a saída de brilho;
- não importar tabelas de calibração completas do kernel legado sem revisão de licença, variante e necessidade do produto.

## Contrato do driver

- I²C: `regmap` com endereço de registrador de 8 bits e valor de 16 bits em big-endian, após confirmar que a API produz exatamente a transação de três bytes usada pelo chip.
- GPIOs: descriptors via firmware node; sem números globais.
- Alimentação: reguladores nomeados no binding somente depois de reconciliar o mapa TPS6586x e os consumidores reais.
- Backlight: `backlight_device` com escala Linux normalizada e conversão documentada para a escala histórica 0–1600; limite e curva ainda precisam ser validados.
- Variante: propriedade explícita de hardware somente se a identificação física puder ser obtida de forma confiável; nunca inferir pelo modelo comercial ou por uma frequência padrão.
- Device Tree: binding próprio para o CMC623 e painel P5; não usar `panel-simple` como substituto do conversor.

## Testes necessários antes de integrar ao DTS

1. Compilação ARM32 contra o commit fixado do Linux 6.12.121.
2. Testes unitários da máquina de estados e rollback com I²C/reguladores/GPIOs simulados.
3. Teste de formato das transações I²C e endianess.
4. Validação `dt_binding_check` e `dtbs_check`.
5. Revisão estática independente dos caminhos de erro, remove e shutdown.
6. Somente depois, plano de teste de bancada com limitação de corrente e medições — sem usar o tablet como primeiro ambiente de desenvolvimento.

## Bloqueios de hardware ainda abertos

- variante CMC623 S.LSI ou Fujitsu;
- revisão física da placa e seleção dos GPIOs alternativos MLCD_ON/BL_RESET;
- rails, tensões, consumidores e dependências do TPS6586x;
- polaridades elétricas, pinmux e tempos reais;
- associação do controlador RGB e clock final à variante de painel;
- método de boot/partições e limite de tamanho do kernel.

**Critério de saída K4:** especificação revisada, driver compilável com testes automatizados, binding validado e nenhuma operação de energia/I²C executada no tablet. Isso ainda não autoriza boot ou flash.
