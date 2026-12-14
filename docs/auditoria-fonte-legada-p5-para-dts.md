# Auditoria da fonte legada P5 para migração a Device Tree

**Data:** 2026-12-14  
**Alvo:** Samsung GT-P7300 (P5), Tegra 2 / ARM32  
**Finalidade:** converter evidências de uma implementação histórica em uma matriz rastreável para o futuro DTS Linux. Este documento não declara os sinais elétricos atuais como medidos.

## Fontes analisadas

- Kernel legado `figue/android_kernel_samsung_p5_decatf`, branch `aosp-lollipop-stable`, commit `7f68c1e8eaa1b9d6d4aa7aaf48fc10a07d564ce5`.
- Configuração Android do dispositivo `LineageOS/android_device_samsung_p5`, branch `ics`, commit `fe5687e502d8240dd902aa843596a81b8847ecb5`.
- Arquivos relevantes: `board-p5.c`, `board-p5-panel.c`, `board-p5-power.c`, `board-p5-gpioi2c.c`, `gpio-p5.h`, `cmc623.c`, `melfas_ts.c`, `recovery.fstab`.

## Evidências do hardware

| Bloco | Evidência da fonte legada | Situação para Linux atual |
|---|---|---|
| SoC | Tegra 2 / Tegra20, configuração `MACH_SAMSUNG_P5` | Base SoC upstream existe; placa ainda precisa DTS próprio |
| LCD | RGB paralelo, 800 × 1280 no driver legado; framebuffer 32 bpp | Resolução/orientação confirmadas no código legado; formato, pinmux e sequência precisam portar/testar |
| CMC623 | I²C endereço 7-bit `0x38`, barramento GPIO-I²C ID 10 | Transporte Linux compila; registro do barramento e integração com painel ainda não feitos |
| CMC623 GPIO-I²C | SDA `PZ3`, SCL `PC6`, `udelay=1` (comentário legado: 200 kHz) | GPIO/pinmux precisam ser mapeados para o controlador GPIO atual e validados |
| Touch Melfas | I²C bus 0, endereço `0x48`; IRQ `PX6`; habilitação `PJ2` | Driver em portabilidade; DT, regulador e eventos ainda não validados no aparelho |
| Touch coordenadas | `max_x=799`, `max_y=1279`; pressão/largura máximas 255 | Evidência de orientação/coordenadas do driver legado; calibração real pendente |
| Touch ID | `PH2` seleciona variante Melfas/Iljin em algumas revisões | Diagnóstico ADB do aparelho: revisão 10; caminho de identificação física aplicável, leitura do sinal ainda pendente |
| PMIC | TPS6586x no código legado; LDO4 1,8 V associado a `vddio_sys` e ao touchscreen legado; LDO3 3,3 V; LDO6 3,3 V | Não migrar tensões/estados para DTS sem conferir datasheet, revisão e consumidores |
| Backlight | Driver legado `cmc623_pwm_bl`; revisão 10 usa `BL_RESET=PR5` | Driver e PWM ainda sem integração; polaridade/ordem de reset não confirmadas |
| Wi-Fi | GPIO `PQ2` aparece como WLAN_EN no mapa legado | BCM4330, firmware/NVRAM e sequência de alimentação pendentes |

## Modos de painel históricos

O driver legado contém duas configurações RGB alternativas, selecionadas conforme o tipo CMC623 identificado pelo código antigo:

| Parâmetro | S.LSI (74,666,667 Hz) | Fujitsu (76,000,000 Hz) |
|---|---:|---:|
| Pixel clock | 74.666667 MHz | 76 MHz |
| H sync | 16 | 16 |
| V sync | 3 | 8 |
| H back porch | 90 | 90 |
| V back porch | 12 | 30 |
| H front porch | 48 | 48 |
| V front porch | 4 | 10 |
| Active | 800 × 1280 | 800 × 1280 |
| Sync polarity | H/V negativas | H/V negativas |

**Não escolher uma das duas tabelas por suposição.** A variante física do CMC623 deste aparelho ainda precisa ser identificada. Os comentários e nomes de estruturas do código legado não substituem medição nem validação do painel.

### Revisão física já conhecida

O diagnóstico ADB fornecido em 11/12/2026 identifica o aparelho como revisão **10** (`P7300XXKJ2`). Isso permite eliminar as alternativas condicionais de revisão presentes no código legado: `MLCD_ON=PD0` e `BL_RESET=PR5`; `TOUCH_ID=PH2` deve ser tratado como sinal disponível para identificar a variante do touchscreen. Ainda não há leitura elétrica/ADB desse sinal nem identificação do tipo S.LSI/Fujitsu do CMC623. Portanto, a revisão 10 resolve a seleção dos GPIOs condicionais, mas não resolve a variante do painel.

## Barramentos e endereços extraídos

- Barramento 10: `image_convertor` em `0x38`; GPIO-I²C usa `GPIO_IMAGE_I2C_SDA=PZ3` e `GPIO_IMAGE_I2C_SCL=PC6`.
- Barramento 0: `melfas-ts` em `0x48`; IRQ derivada de `GPIO_TOUCH_INT=PX6`.
- O driver Melfas usa também `GPIO_TSP_SCL` e `GPIO_TSP_SDA` em sua plataforma legada. Confirmar o mapeamento desses dois sinais antes de produzir o nó DT; não inferir que sejam os mesmos sinais do barramento CMC623.

## Partições: evidência histórica, não mapa de gravação

O `recovery.fstab` do repositório Android legado lista:
- `mmcblk0p1`: EFS
- `mmcblk0p2`: recovery
- `mmcblk0p3`: boot
- `mmcblk0p4`: system
- `mmcblk0p5`: cache
- `mmcblk0p8`: data
- `mmcblk0p10`: preload

Esse arquivo é uma configuração antiga de recovery, não uma leitura do particionamento atual do tablet. Não usar para criar imagem, escrever partições ou definir offsets. O mapa real e o formato esperado pelo bootloader devem ser obtidos de forma não destrutiva no dispositivo e comparados com a documentação do bootloader antes de qualquer imagem instalável.

## Decisões de portabilidade

1. Manter o driver CMC623 em estado seguro: probe sem transações I²C, GPIO ou alimentação.
2. Para a revisão 10, usar como candidatos rastreados `TOUCH_INT=PX6`, `TOUCH_EN=PJ2` e `TOUCH_ID=PH2`; obter a leitura/estado real de TOUCH_ID antes de selecionar o protocolo/variante. Não habilitar firmware update automático.
3. Manter os dois modos de painel como variantes ainda não selecionadas até identificar o componente físico.
4. Não ligar backlight nem executar tabelas CMC623 até validar PMIC, GPIOs, polaridades, PWM e sequência.
5. Criar DTS P5 em etapas: primeiro SoC/serial/console e memória baseada em dados verificáveis; depois barramentos periféricos individuais; por último display e energia após revisão.
6. Não usar o mapa de partições legado como layout de imagem.

## Bloqueios para uma imagem instalável

- DTS P5 completo e compilado contra o kernel escolhido.
- Kernel P5 com console e boot comprovados por procedimento reversível.
- Variante CMC623 (S.LSI/Fujitsu), modo de painel, rails e backlight confirmados.
- Touchscreen com IRQ, energia e coordenadas testados.
- Wi-Fi, armazenamento, áudio, USB, PMIC/bateria e suspensão integrados ou explicitamente excluídos do escopo de primeira versão.
- Bootloader, layout de imagem, método de recuperação e retorno ao Android validados.
- Build completo reproduzível, manifesto, checksums e teste prolongado.

**Status:** revisão física 10 incorporada à matriz de GPIOs; variante CMC623 e leitura de TOUCH_ID continuam pendentes. Pesquisa de fonte legada concluída; nenhuma configuração de hardware foi ativada no tablet.
