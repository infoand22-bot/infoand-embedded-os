# InfoAND Embedded OS — Samsung Galaxy Tab P7300

**Produto-alvo:** sistema operacional InfoAND completo, utilizável e orientado à experiência do usuário para o Samsung Galaxy Tab 8.9 GT-P7300 (codinome **p5**, NVIDIA Tegra 2 / ARM32). Buildroot é a infraestrutura de construção, não o produto entregue.

## Roadmap de produto

A execução agora é organizada por marcos de produto: shell nativo, sistema base integrado, kernel e drivers P5, aplicativos, segurança e imagem homologada. Consulte [Roadmap de produto InfoAND Embedded OS](docs/roadmap-produto-infoand-embedded-os.md).

## Direção fixa do projeto

- **Base:** Buildroot.
- **Alvo:** GT-P7300 / p5, Tegra 2 (ARMv7-A, Cortex-A9), 1 GB RAM.
- **Interface:** touchscreen, 2D leve como base; 3D/GPU Tegra 2 apenas opcional após validação.
- **Uso principal:** aplicações web; serviços pesados podem ficar no servidor InfoAND.
- **Android 7.1.2 atual:** preservar como sistema de recuperação até existir uma imagem Linux validada e um método de retorno testado.

Não mudar de plataforma sem decisão explícita do mantenedor.

## Estado atual

**Fase 1 — rootfs ARM32 de laboratório compilado e validado.** O workflow GitHub Actions `48970660371` concluiu com sucesso em 2026-12-12. O artefato `infoand-p5-lab-rootfs` contém `rootfs.tar` (3.840.000 bytes), configuração Buildroot, commit da fonte e metadados. O SHA-256 interno do TAR foi conferido: `37f0a48e3a26c7b1a671a23bc72c70ca419624de44b645b0f7db7ee57977855c`.

A inspeção do BusyBox confirmou ELF ARM 32-bit, EABI5 soft-float e ARMv7-A. Este resultado valida a geração do userland de laboratório, não a inicialização no tablet. O perfil glibc/soft-float permanece provisório.

**Estado do produto — shell nativo em validação.** O shell C/LVGL 9.2.2 já compila como simulador desktop SDL2 em GitHub Actions, com artefato publicado. A interface contém Painel, Browser, Andy, Arquivos, Rede e Configurações, com estados pendentes explícitos. Não é mais apenas um protótipo HTML.

A camada `br2-external` foi criada com pacotes Buildroot para LVGL e InfoAND Shell. O alvo P5 usa framebuffer Linux e inclui descoberta de touchscreen via evdev (ABS_X/ABS_Y + BTN_TOUCH); a detecção ainda precisa ser validada no hardware real. Um workflow está compilando o rootfs ARM32 candidato. Esse rootfs, mesmo após compilar, não será uma imagem inicializável: ainda faltam kernel P5, DTS, bootloader, sequência CMC623/painel, validação do touchscreen e demais periféricos.

O perfil glibc/soft-float continua provisório. A compilação desktop valida o código do shell e LVGL no host; não valida o framebuffer, evdev ou drivers do P7300.

Buildroot constrói o userland/root filesystem; ele não fornece automaticamente kernel, device tree, bootloader nem drivers específicos do P7300. Não grave imagens genéricas no tablet.

## Documentos

- [Roadmap de produto e critérios de aceite](docs/roadmap-produto-infoand-embedded-os.md)\n- [Shell nativo InfoAND: build e limitações](shell/README.md)\n- [Camada externa Buildroot e pacotes](br2-external/README.md)\n- [Defconfig candidato do shell P5](configs/p5_shell_candidate_defconfig)\n- [Workflow do rootfs candidato P5](.github/workflows/p5-shell-rootfs.yml)\n- [Workflow do simulador desktop](.github/workflows/shell-native.yml)

- [Compatibilidade do P7300](docs/compatibilidade-p7300.md)
- [Inventário de drivers e componentes do P7300](docs/inventario-drivers-p7300.md)
- [Mapa de hardware do kernel legado (LCD, toque e energia)](docs/mapa-hardware-kernel-legado-p7300.md)
- [Auditoria aprofundada do kernel legado P5](docs/auditoria-kernel-p5-aprofundada.md)
- [Auditoria dos drivers LCD/backlight e Melfas](docs/auditoria-drivers-lcd-touch-p7300.md)
- [Auditoria da fonte legada P5 para migração a DTS](docs/auditoria-fonte-legada-p5-para-dts.md)\n- [Auditoria aprofundada CMC623, backlight e Melfas](docs/auditoria-cmc623-melfas-aprofundada-p7300.md)
- [K4 — especificação segura do driver CMC623 P5](docs/k4-especificacao-driver-cmc623-p5.md)
- [K5 — protocolo CMC623 P5 e testes automatizados](docs/k5-protocolo-cmc623-p5.md)
- [CMC623 — camada I²C Linux sem energização no probe](kernel/p5/cmc623/README.md)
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
- [Auditoria inicial do suporte upstream Tegra20 para o P5](docs/auditoria-upstream-tegra20-p5.md)
- [Decisão de kernel 6.12 LTS e mapa de portabilidade P5](docs/decisao-kernel-612-e-mapa-portabilidade-p5.md)
- [Build-base Linux 6.12.121 ARM32 Tegra20](docs/kernel-6.12-arm32-baseline.md)
- [Workflow de compilação ARM32 Tegra20](.github/workflows/kernel-6.12-arm32.yml)
- [Auditoria do painel P7300: CMC623, GPIOs, clocks e backlight](docs/auditoria-painel-cmc623-p7300.md)
- [Auditoria K3 de portabilidade do kernel P5](docs/k3-auditoria-portabilidade-kernel-p5.md)
- [Protocolo e estratégia segura do touchscreen Melfas P5](docs/k3-touchscreen-melfas-protocol-p5.md)
- [Driver I²C/Input Melfas P5 e integração Linux 6.12](kernel/p5/melfas/README.md)
- [Binding Device Tree provisório Melfas P5](kernel/p5/melfas/samsung,p5-melfas.yaml)
- [Workflow de compilação do driver Melfas no Linux 6.12.121](.github/workflows/p5-melfas-kernel.yml)
- [Parser C isolado do protocolo Melfas P5 e testes](kernel/p5/melfas/)
- [UX/UI e arquitetura funcional do InfoAND Embedded OS](docs/ux-ui-e-arquitetura-infoand-embedded-os.md)
- [Etapas de execução após a conclusão do kernel P5](docs/etapas-apos-kernel-p5.md)
- [Protótipo navegável da interface InfoAND (PC)](ui-prototype/index.html)
- [Instruções e limites do protótipo UX](ui-prototype/README.md)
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
