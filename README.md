# InfoAND Embedded OS — Samsung Galaxy Tab P7300

Sistema Linux embarcado experimental para o Samsung Galaxy Tab 8.9 GT-P7300 (codinome **p5**, NVIDIA Tegra 2 / ARM32).

## Direção fixa do projeto

- **Base:** Buildroot.
- **Alvo:** GT-P7300 / p5, Tegra 2 (ARMv7-A, Cortex-A9), 1 GB RAM.
- **Interface:** touchscreen, 2D leve como base; 3D/GPU Tegra 2 apenas opcional após validação.
- **Uso principal:** aplicações web; serviços pesados podem ficar no servidor InfoAND.
- **Android 7.1.2 atual:** preservar como sistema de recuperação até existir uma imagem Linux validada e um método de retorno testado.

Não mudar de plataforma sem decisão explícita do mantenedor.

## Estado atual

**Fase 0 — levantamento de compatibilidade.** Este repositório ainda não contém uma ROM instalável. Não grave imagens genéricas no tablet.

Buildroot constrói o userland/root filesystem; ele não fornece automaticamente o kernel, device tree, bootloader nem drivers específicos do P7300. Esses componentes precisam ser identificados e validados separadamente.

## Documentos

- [Compatibilidade do P7300](docs/compatibilidade-p7300.md)
- [Inventário de drivers e componentes do P7300](docs/inventario-drivers-p7300.md)
- [Mapa de hardware do kernel legado (LCD, toque e energia)](docs/mapa-hardware-kernel-legado-p7300.md)
- [Auditoria aprofundada do kernel legado P5](docs/auditoria-kernel-p5-aprofundada.md)
- [Auditoria dos drivers LCD/backlight e Melfas](docs/auditoria-drivers-lcd-touch-p7300.md)
- [Auditoria aprofundada CMC623, backlight e Melfas](docs/auditoria-cmc623-melfas-aprofundada-p7300.md)
- [Plano técnico de portabilidade P7300 — Buildroot, LCD, Melfas, Wi-Fi e boot](docs/plano-portabilidade-p7300.md)
- [Preparação autenticada do Buildroot 2025.02.20](docs/preparacao-buildroot-p7300.md)
- [Build de laboratório: rootfs ARM32](docs/build-lab-rootfs-p7300.md)
- [Defconfig do rootfs de laboratório](configs/p5_lab_defconfig)
- [Script de build do rootfs de laboratório](scripts/buildroot-p5-lab.sh)
- [Script de preparação/verificação do Buildroot](scripts/preparar-buildroot-p7300.sh)
- [Plano de desenvolvimento e instalação segura](docs/plano-e-instalacao.md)
- [Plano técnico de portabilidade P7300 — Buildroot, LCD, Melfas, Wi-Fi e boot](docs/plano-portabilidade-p7300.md)
- [Perfil gráfico leve: 2D prioritário e 3D opcional](docs/perfil-grafico-leve-p7300.md)
- [Auditoria gráfica Tegra 2 — suporte Linux e limites Mesa](docs/auditoria-grafica-tegra2-p7300.md)
- [Comparação de device tree Tegra20: P7300 versus PAZ00](docs/comparacao-devicetree-tegra20-p7300.md)
- [Auditoria do painel P7300: CMC623, GPIOs, clocks e backlight](docs/auditoria-painel-cmc623-p7300.md)
- [Interface InfoAND e integração remota do Andy](docs/interface-infoand-andy-remoto.md)
- [Coleta segura via ADB no Windows](docs/coleta-de-diagnostico.md)
- [Script de diagnóstico somente leitura](scripts/coletar-diagnostico-p7300.ps1)

## Critérios antes de qualquer instalação

1. Identificar com precisão variante, bootloader, partições e método de recuperação.
2. Obter e auditar fontes do kernel, device tree e configuração de hardware do p5.
3. Validar boot de teste sem sobrescrever Android (quando o método do dispositivo permitir).
4. Testar tela, toque, armazenamento, Wi-Fi, áudio, energia e suspensão.
5. Só então gerar instruções específicas de instalação e restauração.

**Regra de segurança:** nenhuma instrução de flash será publicada como executável até estar comprovada para o GT-P7300.
## Identidade visual e agente de IA

A interface deve seguir o padrão visual oficial InfoAND. O agente Andy executa no servidor `infoand-vnic`; o P7300 funciona como terminal leve e recebe respostas transmitidas em tempo real pela rede. O modelo de IA não será executado localmente no tablet.
