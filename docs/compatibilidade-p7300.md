# Levantamento de compatibilidade — Galaxy Tab P7300 (p5)

## Identificação conhecida

| Item | Dado de referência |
|---|---|
| Modelo | Samsung Galaxy Tab 8.9 GT-P7300 |
| Codinome | p5 |
| SoC | NVIDIA Tegra 2 T20/T250 |
| CPU | Dual-core ARM Cortex-A9, ARM32 |
| GPU | NVIDIA ULP GeForce |
| RAM | 1 GB |
| Tela | 1280 × 800 |
| Sistema atualmente funcional | Android 7.1.2 (instalação do usuário) |

Características de referência: [comunidade do P7300/p5](https://community.e.foundation/t/samsung-galaxy-tab-8-9-gt-p73xx-p5-p5wifi/49688).

## O que está confirmado em nível de plataforma

- O Linux possui suporte geral à família NVIDIA Tegra 2 / Tegra20.
- Existem fontes comunitárias de kernel e configurações Android específicas para Samsung p5/P7300.
- Buildroot pode construir um root filesystem ARM32, mas não substitui o trabalho de portar o kernel e os drivers do dispositivo.

Referências iniciais:
- [Kernel Linux — device tree Tegra20](https://kernel.googlesource.com/pub/scm/linux/kernel/git/bpf/bpf-next/+/66435063c5f31caa70ecadb3de4fe4d17b141b51/arch/arm/boot/dts/tegra20-paz00.dts)
- [Kernel comunitário para Samsung p5](https://github.com/figue/android_kernel_samsung_p5_decatf)
- [Configuração Android LineageOS para p5](https://github.com/LineageOS/android_device_samsung_p5)
- [Buildroot oficial](https://buildroot.org/)

## Lacunas que ainda precisam ser verificadas no hardware real

A existência de suporte Tegra20 genérico **não prova** que o P7300 inicializará com kernel mainline. Ainda precisamos comparar os arquivos específicos do p5 com o suporte upstream.

| Componente | Situação |
|---|---|
| Bootloader / cadeia de boot | Não auditado nesta fase |
| Device tree específico p5 | Localizar, comparar e validar |
| Painel LCD e backlight | Samsung PLS, RGB paralelo, CMC623 e PWM confirmados no kernel legado; portabilidade ainda não validada |
| Touchscreen | Melfas confirmado: I²C 0x48, bus 0, IRQ GPIO e alimentação GPIO; revisão/firmware ainda exigem validação |
| eMMC / microSD | Identificar partições e suporte |
| Wi-Fi / Bluetooth | Chipset, firmware e driver a confirmar |
| Áudio / microfone | WM8903/WM8753/TLV320AIC326X aparecem no defconfig legado; codec efetivo e roteamento P7300 ainda a validar |
| Câmeras | Não é requisito inicial; suporte não confirmado |
| GPU / aceleração 2D/3D | Alto risco; não assumir aceleração funcional |
| Suspensão / bateria / carga | TPS6586x e mapa de reguladores P5 confirmados no código legado; sequência e consumo ainda a validar |
| Modem 3G (P7300) | Não é requisito do primeiro protótipo |

## Diretriz gráfica definida

A interface InfoAND será 2D leve como base. A GPU NVIDIA ULP GeForce/Tegra 2 será investigada apenas como aceleração opcional; o sistema não dependerá de OpenGL para iniciar ou operar. Não presumir que drivers proprietários Android funcionem em Linux. Ver [perfil gráfico leve](perfil-grafico-leve-p7300.md) para camadas, restrições e critérios de teste.

## Decisão técnica provisória

- Manter Buildroot como base única.
- Não escolher ainda versão final de kernel, bootloader, compositor ou navegador.
- Não fixar ABI hard-float/soft-float nem opções de FPU antes de inspecionar a configuração de kernel/toolchain e os binários disponíveis para o p5.
- Não incluir Waydroid nem Play Store no escopo: o objetivo aprovado é um sistema Linux embarcado com interface web.
- O primeiro marco é provar boot e I/O básico, não executar navegador moderno localmente.

## Próxima coleta necessária

Antes de gerar device tree ou scripts de flash, obter do tablet e das fontes p5:
1. identificação exata do produto/variante e revisão;
2. tabela de partições e informações do bootloader;
3. configuração e versão do kernel atualmente instalado;
4. device tree / board files usados pelo kernel Android;
5. nomes/IDs dos controladores de touchscreen, Wi-Fi, áudio e painel.

Nenhuma partição deve ser apagada ou sobrescrita durante essa coleta.

## Evidência extraída da configuração histórica do dispositivo

Foi localizada a configuração pública LineageOS/CyanogenMod do GT-P7300 e sua configuração comum p5. Ela confirma parâmetros concretos usados no build Android histórico:

- ABI `armeabi-v7a` e `armeabi` secundária.
- Arquitetura ARMv7-A, CPU Cortex-A9 e FPU VFPv3-D16.
- Plataforma `tegra` e SMP habilitado.
- Wi-Fi Broadcom `bcmdhd`, com módulo e arquivos de firmware específicos.
- A configuração histórica desabilitava WebGL (`ENABLE_WEBGL := false`), embora habilitasse o renderizador OpenGL do Android.
- A configuração de dispositivo apontava para um kernel pré-compilado (`TARGET_PREBUILT_KERNEL`); portanto, esse repositório de device tree não entrega por si só um kernel Linux moderno pronto.

Fontes consultadas:
- [BoardConfig.mk do p5](https://github.com/LineageOS/android_device_samsung_p5/blob/ics/BoardConfig.mk)
- [BoardConfigCommon.mk do p5-common](https://github.com/LineageOS/android_device_samsung_p5-common/blob/ics/BoardConfigCommon.mk)

**Interpretação:** já temos uma referência útil para toolchain ARM32 e para identificar o Wi-Fi. Isso não comprova que o firmware Broadcom antigo seja diretamente utilizável no Linux atual, nem resolve painel, touchscreen, GPU ou boot. Os valores são de uma configuração Android antiga e não devem ser copiados automaticamente para o Buildroot.


## Atualização após auditoria direta do kernel P5

A árvore `figue/android_kernel_samsung_p5_decatf` na branch `aosp-lollipop-stable` identifica Linux 3.1.10. O código legado usa platform-data de placa, e não uma configuração DTS pronta. Foram confirmados o painel Samsung PLS em RGB paralelo com CMC623/PWM, o touchscreen Melfas e o PMIC TPS6586x. Há risco de atualização automática de firmware no probe do driver Melfas; não ativá-lo em testes iniciais sem isolar essa rotina e validar os binários. Consulte [auditoria aprofundada](auditoria-kernel-p5-aprofundada.md).
