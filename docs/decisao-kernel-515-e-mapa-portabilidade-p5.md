# Etapa K1 — decisão de kernel e mapa de portabilidade do GT-P7300

**Projeto:** InfoAND Embedded OS  
**Alvo:** Samsung Galaxy Tab 8.9 GT-P7300 (P5)  
**Data da auditoria:** 2026-12-12  
**Status:** análise estática/documental; nenhum kernel foi compilado nesta etapa e nenhum teste foi executado no tablet.

## 1. Decisão de base

Manter duas referências distintas:

- **Fonte de hardware P5:** `figue/android_kernel_samsung_p5_decatf`, branch `aosp-lollipop-stable`. É a referência para GPIOs, barramentos, timings, painel, CMC623, touch e demais particularidades da placa.
- **Kernel-alvo recomendado:** Linux **6.12.y ARM32**, por ser uma linha LTS ainda mantida e com suporte upstream Tegra20 documentado. Fixar uma tag/commit exato antes do build.
- **Linux 5.15.y:** útil como referência comparativa, mas a série encerrou em 5.15.227 em 1º de dezembro de 2026 e foi marcada EOL pelo mantenedor. Não será a base de produto.
- **Linux 4.4:** não foi localizada uma árvore P5 4.4 comprovada. Não será criada uma base 4.4 apenas por ser intermediária.

Não usar `master`, `stable` móvel ou árvore de fornecedor sem registrar origem e SHA. A escolha de 6.12 é uma decisão de engenharia inicial, sujeita a build ARM32 e validação de drivers; não significa suporte P5 pronto.

## 2. Achado importante: display Tegra20

A documentação do kernel 6.12 confirma que o driver DRM Tegra suporta gerações desde Tegra20 e oferece infraestrutura Host1x/KMS com outputs RGB, HDMI e outros. A interface RGB existe nas gerações anteriores ao Tegra124, portanto o Tegra20 é da família suportada.

Referências:
- https://docs.kernel.org/6.12/gpu/tegra.html
- https://www.kernel.org/doc/html/v5.15/gpu/tegra.html (referência histórica para comparação)

Isso confirma que há infraestrutura upstream para o controlador Tegra20, mas **não** confirma que o painel do P5 funcione sem o circuito CMC623 e sua sequência específica.

### Dados P5 extraídos do kernel legado

Arquivo: `arch/arm/mach-tegra/board-p5-panel.c` (o cabeçalho interno do arquivo contém nomenclatura histórica p4/p3, mas o código é usado pela inicialização de painel P5).

| Item | Valor legado encontrado | Tratamento no port |
|---|---|---|
| Saída | Tegra DC RGB paralelo | Mapear para DRM/KMS Tegra RGB |
| Painel | 800 × 1280, framebuffer 32 bpp | Confirmar orientação e formato |
| Barramento de pixels | 24 bits, MSB, ordem RED/BLUE, dithering ordenado | Conferir flags suportadas no driver 6.12 |
| Sync | HSync e VSync negativos | Traduzir para flags de modo |
| Variante S.LSI | 74.666667 MHz; HSync 16; VSync 3; HBP 90; VBP 12; HFP 48; VFP 4 | Variante A, sujeita à revisão real |
| Variante Fujitsu | 76 MHz; HSync 16; VSync 8; HBP 90; VBP 30; HFP 48; VFP 10 | Variante B, não selecionar por suposição |
| CMC623 | I²C GPIO bus 10, endereço 0x38 | Driver/bridge específico ainda necessário |
| Backlight | dispositivo legado `cmc623_pwm_bl` e PWM Tegra | Identificar canal, polaridade e sequência |
| Dimensões | 120 × 192 mm | Metadado de painel |

**Bloqueio:** o código legado seleciona timings conforme variante CMC623. A revisão física e a variante do circuito devem ser confirmadas antes de escolher um modo único no DTS.

### Sequência CMC623

O driver legado controla IMA_SLEEP, IMA_BYPASS, IMA_PWREN, IMA_N_RST, LVDS_N_SHDN, MLCD_ON1, MLCD_ON e BL_RESET. Também possui sequências diferentes para S.LSI/Fujitsu e caminhos distintos de resume, power-on, power-off e shutdown.

Não substituir essa sequência por `panel-simple` ou apenas `pwm-backlight`. Primeiro separar a sequência em estados e transições, identificar os rails reais e conferir cada GPIO/polaridade com o esquema ou medição segura da placa.

## 3. Touchscreen

O kernel legado registra:
- I²C bus 0, endereço 0x48;
- IRQ legado associado a Tegra PX6;
- enable associado a Tegra PJ2;
- área de coordenadas 800 × 1280;
- driver chamado `melfas_ts.c`.

O nome do driver **não identifica sozinho o CI instalado**. O código legado contém caminhos de firmware update/ISC/ISP e rotinas de escrita I²C.

**Regra para o novo driver:** implementar apenas identificação/leitura necessária e eventos Linux input; remover completamente downloader, ISP, ISC, atualização de firmware e escrita de firmware. Não testar comandos de escrita no controlador.

A seleção de um driver upstream, inclusive MMS114, fica bloqueada até identificar o componente exato e comparar protocolo, registradores, IRQ, reset e alimentação.

## 4. Matriz de portabilidade para Linux 6.12

| Bloco | Base upstream 6.12 | Trabalho P5 pendente | Situação |
|---|---|---|---|
| Tegra20 SoC / clocks / GPIO | DTSI e drivers Tegra20 upstream | Conferir recursos e pinmux da placa | Parcial |
| Host1x / display controller | DRM Tegra | DTS P5 e integração do painel | Candidato |
| RGB paralelo | DRM Tegra RGB | Timings, flags, clock e CMC623 | Candidato |
| CMC623 | Não foi confirmado driver upstream reutilizável | Driver I²C/bridge e sequência elétrica | Bloqueado |
| Backlight | PWM/backlight genéricos | Canal, polaridade, enable e temporização P5 | Bloqueado |
| Touch | I²C/input upstream | Identificar CI; driver somente leitura | Bloqueado |
| I²C GPIO | `i2c-gpio` | Recriar bus 10 e conferir pinos | Candidato |
| Wi-Fi | SDIO + driver/firmware correspondente | Confirmar BCM4330, modalias, firmware e NVRAM | Bloqueado |
| Áudio | ASoC e codec conforme placa | Identificar codec, barramento, clocks e roteamento | Bloqueado |
| Energia/bateria | Reguladores, power-supply e thermal | Identificar PMIC, fuel gauge, sensores e sequências | Bloqueado |
| Armazenamento/USB | MMC/USB Tegra | Conferir pinmux, alimentação e bootloader | Pendente |

O DTS de outra placa Tegra20 (por exemplo PAZ00, Harmony ou Colibri) pode ser consultado para entender bindings, mas não deve ser copiado como DTS do P5.

## 5. Próxima execução no repositório

Ordem obrigatória:

1. Fixar uma release Linux 6.12.y e seu commit exato.
2. Obter a árvore completa do kernel legado e registrar commit exato usado.
3. Extrair para uma tabela os GPIOs, IRQs, buses, endereços, reguladores e dependências de energia de todos os dispositivos P5.
4. Auditar o mapa de partições/bootloader e o limite de tamanho da partição boot. O kernel legado compilado anteriormente excedeu o tamanho conhecido da partição; não assumir que um kernel 5.15 caberá.
5. Criar um DTS P5 apenas depois de fechar os dados elétricos e de placa.
6. Fazer build cruzado ARM32 do kernel e DTB em CI/host Linux; validar configuração, warnings, símbolos e tamanho dos artefatos.
7. Só depois preparar um rootfs de laboratório e um método de boot temporário comprovadamente reversível.

## 6. Configuração inicial de build — ainda não aprovada

Arquitetura pretendida: ARM 32-bit, Tegra20/Cortex-A9. Não fixar ABI de userspace por inferência do kernel. A configuração de toolchain do Buildroot (glibc/musl, soft-float/hard-float) é decisão separada e deve ser compatível com os binários escolhidos para o sistema.

Não habilitar GPU 3D como requisito do shell. O primeiro shell InfoAND será 2D e deverá funcionar em framebuffer ou DRM/KMS validado.

## 7. Critérios de conclusão K1

K1 só poderá ser marcada concluída quando houver:
- commit/tag do kernel 6.12 fixado;
- commit do donor P5 fixado;
- inventário de hardware rastreável aos arquivos de origem;
- DTS P5 compilável e validado por ferramentas de Device Tree;
- kernel e DTB ARM32 compilados em ambiente reproduzível;
- relatório de tamanho/formato confrontado com o bootloader e mapa de partições.

**Nenhuma instalação, gravação de partição, flash ou alteração no tablet está autorizada por este documento.** O Android 7.1.2 deve permanecer intacto até imagem completa, recuperação comprovada e autorização explícita do usuário.


## 8. Estado de manutenção das versões

Em 12/12/2026, o arquivo oficial kernel.org lista Linux 5.15.227 como EOL. O anúncio do mantenedor confirma que 5.15.227 foi a última versão da série. Por isso, 5.15 deixa de ser recomendação de base de produto.

Linux 6.12 continua listado como linha longterm no kernel.org. A documentação 6.12 confirma o suporte genérico Tegra20 no DRM Tegra. Isso ainda não equivale a suporte específico ao Samsung P5.

Fontes:
- https://www.kernel.org/
- https://lkml.rescloud.iu.edu/2612.0/00246.html
- https://docs.kernel.org/6.12/gpu/tegra.html
