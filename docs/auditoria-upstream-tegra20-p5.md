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
