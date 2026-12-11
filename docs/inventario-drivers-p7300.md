# Inventário de drivers e componentes — GT-P7300 (p5)

## Objetivo

Separar o que já está identificado em fontes históricas Android do que ainda precisa ser comprovado para um Linux Buildroot. Arquivos Android proprietários não são automaticamente drivers Linux utilizáveis.

## Identidade de hardware consolidada

- Dispositivo: Samsung Galaxy Tab 8.9 GT-P7300, codinome p5.
- SoC: NVIDIA Tegra 2 T20/T250, ARMv7-A, Cortex-A9, VFPv3-D16.
- RAM: 1 GB.
- Tela: 1280 × 800.
- O P7310/p5wifi é uma variante Wi-Fi distinta; não misturar sua configuração com o P7300 celular.

## Evidência histórica disponível

A configuração de dispositivo CyanogenMod/LineageOS da família p5 contém um inventário de blobs proprietários em `proprietary-files.txt` e um script antigo `extract-files.sh`. O script extraía arquivos de `/system` do Android em execução para um diretório vendor; isso é uma receita histórica de extração, não prova de que um backup completo desses arquivos esteja guardado no PC.

O inventário lista, entre outros:

| Área | Componentes históricos identificados |
|---|---|
| GPU / composição | `libEGL_tegra.so`, `libGLESv1_CM_tegra.so`, `libGLESv2_tegra.so`, `gralloc.tegra.so`, `hwcomposer.tegra.so`, `overlay.tegra.so` |
| Multimídia Tegra | `libnvmm*`, `libnvomx*`, `libnvavp.so`, `nvrm_daemon`, arquivos `nvmm_*.axf`, `nvrm_avp.bin` |
| Wi-Fi / Bluetooth | `bcmdhd` indicado na configuração comum; firmware Broadcom e `bcm4330B1.hcd` na lista proprietária |
| Áudio | `libaudio.so`, `libaudiopolicy.so`, configurações LVVEFS e bibliotecas Samsung |
| Câmera | bibliotecas NVIDIA e Samsung de câmera |
| Sensores / GPS | `sensors.p3.so`, `gps.tegra.so`, `gpsd` e bibliotecas relacionadas |
| Rádio celular | `libsec-ril.so`, `libsecril-client.so` |

Referências primárias:
- Device tree histórico: https://github.com/LineageOS/android_device_samsung_p5
- Lista de blobs: https://github.com/LineageOS/android_device_samsung_p5/blob/ics/proprietary-files.txt
- Script de extração: https://github.com/LineageOS/android_device_samsung_p5/blob/ics/extract-files.sh
- Configuração comum: https://github.com/LineageOS/android_device_samsung_p5-common/blob/ics/BoardConfigCommon.mk
- Kernel comunitário legado: https://github.com/figue/android_kernel_samsung_p5_decatf

## O que isso significa para Buildroot

- Bibliotecas EGL/GLES e HAL Android são binários de user space Android; não podem ser tratados como drivers DRM/Mesa Linux nem copiados diretamente para Buildroot.
- Os blobs NVIDIA de multimídia dependem de interfaces e serviços do kernel Android antigo; não presumir compatibilidade com GStreamer/FFmpeg Linux moderno.
- O módulo Wi-Fi Android `bcmdhd.ko` só pode ser reutilizado se a ABI do kernel, símbolos, configuração e firmware forem compatíveis. Um módulo compilado para kernel 2.6/3.x não é intercambiável com um kernel atual.
- A lista de blobs ajuda a identificar periféricos e dependências históricas, mas não substitui o device tree, drivers do kernel e documentação elétrica do P7300.
- A presença de `TARGET_PREBUILT_KERNEL` no BoardConfig histórico confirma que aquela configuração Android dependia de um kernel pré-compilado; não entrega, por si só, uma árvore de kernel Linux moderna pronta.

## Matriz de viabilidade preliminar

| Componente | Evidência | Situação para Buildroot |
|---|---|---|
| CPU / SMP | Cortex-A9 ARMv7-A documentado na configuração p5-common | Base arquitetural identificada |
| Boot / kernel | Kernel legado específico existe; configuração Android usava kernel pré-compilado | Cadeia de boot e kernel compatível ainda precisam ser validados |
| Display | Tegra20 tem suporte upstream genérico; painel e alimentação do p5 exigem descrição própria | Não comprovado no P7300 |
| Touchscreen | Hardware Android legado existe, mas o controlador exato e seu driver Linux não foram confirmados nesta auditoria | Bloqueador para UI touchscreen |
| GPU 3D | Blobs Tegra proprietários antigos identificados | Aceleração 3D Linux moderna não comprovada; planejar primeiro UI 2D |
| Wi-Fi | Broadcom `bcmdhd` e firmware aparecem na configuração antiga | Identificar chip/revisão e compatibilidade com driver Linux |
| Bluetooth | Broadcom indicado na configuração histórica | Não comprovado no Linux |
| Áudio | HAL e bibliotecas Android legadas identificadas | Codec, ligação I2S e driver ALSA do p5 precisam ser confirmados |
| Câmeras | Blobs NVIDIA/Samsung identificados | Fora do primeiro protótipo |
| Modem / GPS | RIL e GPS legados identificados | Fora do primeiro protótipo |

## Estado dos backups do aparelho

Registros anteriores da sessão de recuperação identificaram:
- ROM Android 7.1 do p5: `aosp-7.1-p5-20171005.zip`, cópia mencionada em `Downloads\GT-P7300-recovery\aosp-7.1-p5-20171005.zip`.
- SHA-256 registrado: `467CEF2E71426B2BCF84063C98220884088B66E9E1C9CD486FF586C13AA02A4D`.
- A pasta `/sdcard/TWRP` foi descrita como contendo configuração, sem backup de partições.
- Não há, nos registros recuperados, nomes/caminhos verificáveis de um pacote separado com dumps de drivers, firmware ou partições.

Isso não invalida a possibilidade de o usuário ter outros backups no Windows. Significa apenas que eles não estão identificados no inventário versionado até agora. Não solicitar nova coleta geral do tablet para repetir dados já conhecidos.

## Próximas tarefas técnicas

1. Auditar o kernel legado p5 e identificar versão, configuração, drivers e device tree disponíveis.
2. Comparar os controladores declarados no kernel legado com os drivers presentes no kernel Linux escolhido para Buildroot.
3. Identificar os blobs/firmwares reais disponíveis no ZIP Android e, se necessário, extrair somente os arquivos de user space relevantes para análise — sem incorporá-los automaticamente à imagem.
4. Criar um device tree p5 separado, baseado em evidências do hardware, nunca copiando o DTS de uma placa Tegra20 diferente.
5. Fazer primeiro um protótipo sem aceleração 3D: console framebuffer, armazenamento e entrada; só depois avançar para interface gráfica.

## Segurança

Nenhum procedimento deste documento grava partições. Não desbloquear bootloader, não usar Odin/fastboot/Recovery para instalar imagens e não sobrescrever Android enquanto kernel, device tree e restauração integral não estiverem validados.

## Artefatos já fornecidos e analisados anteriormente

Não solicitar novamente os mesmos arquivos ou uma coleta geral do aparelho. O histórico do trabalho registra:

- ROM Android 7.1 específica do P7300: `aosp-7.1-p5-20171005.zip`, copiada para `Downloads\GT-P7300-recovery\aosp-7.1-p5-20171005.zip`; SHA-256 `467CEF2E71426B2BCF84063C98220884088B66E9E1C9CD486FF586C13AA02A4D`.
- Recovery TWRP 3.0.2.0 específico do P7300: `twrp3020-20160927-p5.zip`, anteriormente em `C:\Users\Morgan\Downloads\GT-P7300-PACOTE\twrp3020-20160927-p5.zip`. O pacote contém `recovery/recovery.img` (4.775.936 bytes) e `recovery/hidden.img` (16.777.216 bytes). O recovery extraído teve SHA-256 `A1DDA7FEB5823FA3C398A2239CE811C857D5D0445F96772BF6A3E42C40383AE0`.
- Em trabalho anterior com o conjunto donor/original foram extraídos 106 arquivos e conferidos os 106 hashes, sem divergências.
- O kernel `zImage` desse conjunto tinha 9.867.776 bytes; a partição boot medida tinha 8.388.608 bytes. Portanto esse kernel não cabe nessa partição, mesmo sem ramdisk e cabeçalho. Não usar esse arquivo para montar uma imagem de boot.
- O registro anterior também identificou pendências de kernel compacto, painel/CMC623 e HALs proprietárias; um DTB P5 de laboratório foi classificado como não inicializável. Nenhum flash foi realizado.
- A pasta `/sdcard/TWRP` no aparelho foi descrita como contendo configurações, não um backup integral das partições. Isso é diferente dos 106 arquivos extraídos e verificados do conjunto donor/original.

Observação de rastreabilidade: o histórico recuperado não expõe o caminho completo do diretório local que continha os 106 arquivos nem a listagem nominal dos 106 itens. Não inventar esse caminho ou afirmar que o conjunto está atualmente montado no ambiente. Os fatos e hashes acima, porém, já foram registrados e não devem ser pedidos novamente.

