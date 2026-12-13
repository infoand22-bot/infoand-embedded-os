# K3 — protocolo do touchscreen Melfas P5 e estratégia de driver seguro

**Alvo:** Samsung GT-P7300 / P5, Tegra20  
**Kernel-alvo:** Linux 6.12.121 ARM32  
**Escopo:** análise estática do driver legado e comparação com drivers upstream; sem acesso ao barramento físico.

## Fontes fixadas

Kernel legado `figue/android_kernel_samsung_p5_decatf`, branch `aosp-lollipop-stable`:

| Arquivo | Blob SHA |
|---|---|
| `drivers/input/touchscreen/melfas_ts.c` | `06d3ae5874120e137efa455f42abcf7781effe2d` |
| `include/linux/melfas_ts.h` | `169376fc644baedce7243584dae5b2e00c134314` |
| `arch/arm/mach-tegra/board-p5.c` | `dd7bd1a99bbccca67b6fea763e1132d6f384fdb1` |
| `arch/arm/mach-tegra/include/mach/gpio-p5.h` | `f8f5774226738ca1fe54bf201e931f7a0fe72fa7` |

Linux 6.12.121, tag `v6.12.121`:

| Arquivo | Blob SHA |
|---|---|
| `drivers/input/touchscreen/melfas_mip4.c` | `a6946e3d8376d7e9b4c26f4194409e0ba78bb075` |
| `drivers/input/touchscreen/mms114.c` | `e703d6cc54d2e9f6208b70b3aa6b5830c69d131b` |
| `Documentation/devicetree/bindings/input/touchscreen/melfas,mms114.yaml` | `90ebd4f8354c27b5a4fb83ea6f9ad470dba843a2` |

## Hardware e ligação confirmados na placa legada

- I²C bus 0, endereço `0x48`, nome de board legado `melfas-ts`.
- IRQ: `GPIO_TOUCH_INT = PX6 = 190`, disparo legado `IRQF_TRIGGER_LOW`.
- Enable de alimentação: `GPIO_TOUCH_EN = PJ2 = 74`; o código antigo configura saída alta para ligar.
- Revisão de hardware: `GPIO_TOUCH_ID = PH2 = 58` só é lida em `system_rev >= 9`; revisões anteriores usam valor fixado pelo software e variante de placa.
- Coordenadas legadas: `max_x=799`, `max_y=1279`; pressão e largura máximas 255.
- Até 10 contatos simultâneos.
- Rotação compilada no driver: `COOD_ROTATE_270`; o código decodifica Y de X/Y e aplica `posY = max_x - posY`. O mapeamento final deve ser validado com a orientação física antes de fixar propriedades DTS.

## Protocolo de evento legado

O caminho de leitura de toque usa:

- endereço de registrador inicial `0x10`;
- leitura I²C de 5 bytes;
- byte 0: bit 4 indica estado de toque; bits 0–3 contêm report ID;
- bytes 1–3: coordenadas de 12 bits, X/Y empacotados em nibbles;
- byte 4: força/pressão;
- IDs 1–10 representam contatos; IDs 0x0C–0x0F são códigos especiais de diagnóstico/ruído/ESD, não slots normais;
- IRQ legado é tratado por thread e usa `IRQF_ONESHOT | IRQF_TRIGGER_LOW`.

O driver antigo transforma report ID em slot `reportID - 1`, reporta posição X/Y, TOUCH_MAJOR e WIDTH_MAJOR, e sincroniza cada evento.

## Incompatibilidade com os drivers Melfas upstream

O Linux 6.12.121 inclui drivers Melfas **MIP4** e **MMS114-family**, mas isso não prova compatibilidade com o protocolo P5:

- MIP4 implementa protocolo MIP 4.0 e tem endereçamento/estrutura de eventos próprios.
- MMS114-family usa registradores de pacote/informação próprios (incluindo pacote em `0x0F`) e bindings `melfas,mms114`, `melfas,mms134s`, `melfas,mms136`, `melfas,mms152` e `melfas,mms345l`.
- O driver legado P5 lê 5 bytes a partir de `0x10`, com layout específico acima. Não há evidência de que o CI seja MMS114 ou MIP4.

**Decisão:** não declarar `compatible = "melfas,mms114"` nem `"melfas,mip4_ts"` para o P5. Não reutilizar esses drivers apenas porque o fabricante e o endereço I²C coincidem.

## Requisito de segurança para o driver P5 novo

O driver novo deverá ser um driver de eventos somente, usando I²C regmap/transferências e input multitouch modernos. É proibido portar do legado:

- `mcs8000_download.h` ou qualquer downloader ISP/ISC;
- rotinas `mcsdl_download_binary_data`, `mms100_ISC_download_binary_data` e similares;
- `firmware_update()` ou qualquer atualização automática durante probe;
- atributos sysfs que aceitem escrita de comandos de firmware;
- manipulação GPIO bit-bang de SDA/SCL para ISP;
- escrita de registradores não necessária à leitura normal de eventos.

O probe deve apenas validar o adaptador I²C, obter recursos descritos no DTS, habilitar alimentação de forma controlada e registrar input. A implementação inicial não deve fazer reset por tentativa de recuperação automática: em falha I²C, reportar erro e liberar slots de forma segura. Sequência de power-cycle só poderá ser adicionada depois de validada.

## Plano de implementação

1. Separar o parser de 5 bytes em função pura e criar testes de unidade para IDs válidos, estados press/release, limites de coordenadas e códigos especiais.
2. Implementar leitura de eventos sem firmware, sem comandos de configuração e sem reset automático.
3. Declarar o dispositivo no DTS com compatibilidade própria InfoAND/Samsung apenas após definir o binding e o nome de compatibilidade tecnicamente correto.
4. Executar `dtbs_check`, compilação do driver e testes do parser em CI.
5. Confirmar orientação, pressão, latência e comportamento de IRQ no hardware antes de habilitar suspend/resume.

## Implementação inicial do driver

Foram adicionados:

- `kernel/p5/melfas/p5_melfas_i2c.c`: driver I²C/Input com leitura combinada do registrador `0x10`, IRQ threaded low-level/oneshot e 10 slots multitouch.
- `Kconfig.fragment` e `Makefile.fragment`: entradas de integração no kernel.
- `samsung,p5-melfas.yaml`: binding DT provisório com compatibilidade própria `samsung,p5-melfas`.
- `README.md`: contrato de coordenadas, limitações e integração.
- Workflow `.github/workflows/p5-melfas-kernel.yml`: integra os arquivos na árvore Linux 6.12.121 fixada, compila o objeto do driver e executa `dt_binding_check`.

A implementação não escreve no controlador, não faz firmware update, não reseta o CI e não aciona GPIO de alimentação. Em erro I²C, libera os slots para evitar toque preso. O binding não define ainda o controlador/offset IRQ definitivo; o DTS P5 permanece bloqueado até confirmar pinmux e revisão física.

**Validação:** o workflow de compilação do driver foi disparado; resultado ainda pendente nesta revisão. O teste isolado do parser continua aprovado. Nenhum teste físico foi realizado.

**Limites:** o código é uma primeira integração de software, não um driver homologado. Não habilitar no DTS de produção nem instalar no tablet até validar compilação, binding, IRQ, alimentação, orientação e eventos no hardware. Nenhuma escrita de firmware ou flash será executada.
