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

## Estado atual — 2026-12-14

**Rootfs de laboratório e rootfs candidato:** Buildroot 2025.02.20 ARM32/Cortex-A9. O rootfs de laboratório foi validado anteriormente; o candidato com overlay de produto e shell LVGL ARM32 concluiu com sucesso no workflow [49109980982](https://github.com/infoand22-bot/infoand-embedded-os/actions/runs/49109980982). É um rootfs TAR, não uma imagem inicializável.

**Shell nativo:** C/LVGL integrado ao pacote externo Buildroot; compilação desktop SDL2 e compilação cruzada ARM32 registradas. O launcher só inicia com framebuffer disponível e mantém fallback para console. Vídeo, toque, navegação e consumo ainda não foram validados no P5 real.

**Drivers P5:** o transporte I²C CMC623 e o driver de eventos Melfas têm código separado para Linux 6.12.121. CI anterior compilou os objetos e validou os bindings; os testes isolados do protocolo CMC623 e do parser Melfas passaram. Isso não comprova comunicação com os componentes físicos.

**Integração de kernel:** foi adicionado o workflow [p5-kernel-integration.yml](.github/workflows/p5-kernel-integration.yml), que tenta compilar um kernel ARM32 Tegra20 completo com os dois drivers como módulos. Execução atual: [49211814158](https://github.com/infoand22-bot/infoand-embedded-os/actions/runs/49211814158). Mesmo se passar, o resultado é baseline genérico Tegra20, não kernel P5.

**Hardware conhecido:** diagnóstico ADB identifica GT-P7300, placa p5/p3, bootloader P7300XXKJ2 e revisão física 10. A revisão 10 resolve as alternativas condicionais de GPIO do código legado (MLCD_ON=PD0 e BL_RESET=PR5). A variante física do CMC623 (S.LSI/Fujitsu), o estado de TOUCH_ID, rails/polaridades e sequência do painel continuam sem confirmação.

**Bloqueio de imagem inicializável:** ainda não existe DTS específico P5 validado, kernel/DTB P5 integrado, sequência de painel CMC623 pronta, mapa atual de partições/bootloader confirmado nem teste de boot reversível. Wi-Fi BCM4330, áudio, bateria/PMIC, USB e suspensão também não foram homologados. O InfoAND Browser original continua sendo o navegador obrigatório do produto; não será substituído por navegador genérico. Andy permanece remoto no servidor InfoAND.

Buildroot monta o userland; não fornece automaticamente kernel, DTS, bootloader ou drivers específicos da placa. Nenhum artefato genérico deve ser gravado no tablet. Android 7.1.2 permanece intacto como recuperação.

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
- [Integração do InfoAND Browser com Buildroot — decisão e requisitos](docs/decisao-integracao-infoand-browser-buildroot.md)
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
