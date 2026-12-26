# Plano de execução após a conclusão do kernel P5

**Projeto:** InfoAND Embedded OS — Samsung Galaxy Tab GT-P7300 (p5)  
**Base:** Buildroot  
**Estado:** plano de execução; nenhuma etapa abaixo deve ser considerada concluída até haver evidência de build e teste.

Este documento define a sequência a partir do momento em que o kernel específico do P5 estiver compilado e aprovado em validação estática. A compilação do kernel, isoladamente, não significa que o tablet já inicializa ou que os periféricos funcionam.

## Marco K0 — Kernel concluído

Só considerar o kernel concluído quando:
- fonte e commit estiverem fixados;
- configuração P5 estiver versionada;
- kernel e módulos compilarem reproduzivelmente para ARMv7-A;
- DTB específico do GT-P7300 estiver compilado;
- verificações estáticas de kernel, DTB, endereços, GPIOs, clocks e reguladores estiverem documentadas;
- tamanho e formato dos artefatos forem compatíveis com o método de boot comprovado;
- não houver dependência de blobs ou drivers de outra placa sem prova de compatibilidade.

**Não é autorização para gravar ou inicializar o tablet.** O método de teste precisa ser não destrutivo e validado separadamente.

## Fase 1 — Boot e base de hardware

1. Auditar novamente bootloader, mapa de partições, formato de imagem e limites reais.
2. Definir método de boot temporário e reversível, sem sobrescrever Android.
3. Montar kernel + DTB + rootfs de teste em artefato de laboratório.
4. Validar console serial/bootlog e detecção de RAM, armazenamento, I²C, SPI, SDHCI e reguladores.
5. Registrar falhas reais e corrigir antes de avançar.

**Saída:** log de inicialização reproduzível e inventário dos dispositivos detectados.

## Fase 2 — Display e entrada

1. Validar controlador Tegra20 e saída RGB do P5.
2. Implementar e validar sequência elétrica CMC623, incluindo rails, reset, bypass, sleep, shutdown e backlight.
3. Validar modo de vídeo 1280×800 e estabilidade após reinicialização.
4. Identificar a variante real do controlador touchscreen; não presumir Melfas/Iljin apenas pelo nome do driver legado.
5. Implementar driver de entrada somente leitura operacional: sem firmware update, ISP/ISC ou escrita de firmware.
6. Validar coordenadas, orientação, calibração, pressão e estabilidade.

**Saída:** console gráfico 2D e touchscreen funcionais no P5.

## Fase 3 — Rootfs de produto

1. Fixar ABI ARM32, libc, float ABI e opções de CPU com base em testes reais.
2. Definir overlay de sistema, usuários, grupos, permissões e diretórios persistentes.
3. Integrar módulos do kernel e firmware redistribuível autorizado.
4. Configurar init, udev ou mdev conforme dependências comprovadas.
5. Configurar relógio, logs persistentes, armazenamento, rede básica e recuperação.
6. Gerar rootfs reproduzível e validar montagem, permissões e inicialização.

Implementação de build: o pacote LVGL aplica patch C/ASM-only porque ThorVG, exemplos e demos estão desativados; assim, o toolchain alvo não precisa compilar libstdc++ nem runtime C++.
O CI pré-baixa zlib 1.4 do release oficial no GitHub e valida o SHA-256 fixado pelo Buildroot; o endpoint zlib.net entregou HTML em vez do tarball. A validação de hash permanece obrigatória.

**Saída:** rootfs de produto inicializando em ambiente de teste compatível.

## Fase 4 — Shell InfoAND

1. Fixar versão/commit LVGL e licenciamento.
2. Criar receita Buildroot própria ou br2-external, com hashes e dependências fixadas.
3. Compilar primeiro o simulador SDL2 no PC; SDL2 não será dependência obrigatória no tablet.
4. Compilar shell para ARM32 com backend Linux apropriado.
5. Selecionar fbdev somente se o kernel fornecer framebuffer funcional; preferir DRM/KMS apenas quando o driver P5 estiver validado.
6. Integrar evdev após touchscreen funcional.
7. Implementar painel, menu, foco, voltar, escala, acessibilidade, estados offline e mensagens de erro.
8. Configurar inicialização automática como sessão principal, com fallback para console/recuperação.
9. Medir RAM, CPU, tempo de inicialização e latência de toque.

**Saída:** shell InfoAND nativo, sem X11/Wayland ou aceleração 3D obrigatória.

## Fase 5 — Periféricos e conectividade

Validar separadamente:
- Wi-Fi BCM4330: identificação SDIO, driver, firmware/NVRAM, associação e reconexão;
- Ethernet/USB, DHCP, DNS e TLS;
- áudio: codec, mixer, microfone, saída e controle de volume;
- bateria, carregamento, temperatura e sensores disponíveis;
- brilho, suspensão, retomada e desligamento;
- USB host/device e armazenamento removível.

Não marcar funcionalidade como concluída só porque o módulo carrega: exigir teste real do dispositivo.

**Saída:** matriz de hardware com evidência de funcionamento, limitações e logs.

## Fase 6 — Aplicativos InfoAND

1. Implementar gerenciador de arquivos com operações locais e permissões corretas.
2. Integrar Andy por API HTTPS real, autenticação segura, streaming e reconexão.
3. Não incluir tokens, senhas ou chaves privadas na imagem.
4. Auditar separadamente a possibilidade de portar o InfoAND Browser Chromium para Linux ARM32.
5. Não presumir que o APK Android funciona em Buildroot; não substituir silenciosamente o navegador oficial.
6. Manter funções não integradas desabilitadas e identificadas como indisponíveis.

**Saída:** aplicativos testados individualmente e integrados ao shell.

## Fase 7 — Segurança, atualização e recuperação

1. Executar serviços com privilégios mínimos.
2. Desativar serviços e portas desnecessários.
3. Proteger credenciais, certificados e dados persistentes.
4. Implementar atualização verificável e rollback, se o esquema de partições permitir.
5. Documentar recuperação e restauração do Android.
6. Testar falhas de energia, boot interrompido, falta de rede e corrupção de dados em ambiente controlado.

**Saída:** plano de atualização e recuperação testado, sem depender de tentativa de flash no escuro.

## Fase 8 — Imagem completa e homologação

A imagem final só será considerada candidata a instalação quando incluir:
- kernel P5;
- DTB P5;
- rootfs Buildroot;
- módulos e firmware necessários;
- shell InfoAND;
- configuração de boot comprovada;
- checksums, versões e instruções de recuperação.

Executar:
- build limpo e reproduzível;
- validação de integridade e tamanho;
- teste de boot não destrutivo;
- teste de tela, toque, rede, áudio, bateria, USB e armazenamento;
- teste prolongado de estabilidade, temperatura e consumo;
- restauração Android comprovada.

## Critérios de liberação

A instalação no armazenamento interno permanece bloqueada até que:
1. exista imagem completa e validada especificamente para o GT-P7300;
2. método de instalação e recuperação esteja comprovado;
3. Android possa ser restaurado;
4. o usuário aprove explicitamente a instalação.

## Situação técnica atual — 2026-12-26

- Rootfs Buildroot ARM32 de laboratório já foi compilado; não é imagem inicializável.
- Shell nativo C/LVGL 9.2.2 compila no simulador desktop. Builds desktop #14 e #15 concluíram com sucesso; o build #15 validou o estado de rede. Alterações seguintes incluem armazenamento, relógio UTC, rolagem por toque e atualização segura dos indicadores; aguardam a validação do build mais recente.
- O painel consulta memória, armazenamento raiz, uptime, bateria e estado das interfaces diretamente em procfs/sysfs. Isso não certifica conectividade à internet nem funcionamento dos drivers P5.
- O driver Melfas agora aciona GPIO_TOUCH_EN/PJ2 em nível alto no probe e desliga no erro/remoção; mantém protocolo somente de leitura, sem firmware update ou escrita de configuração. A sequência ainda precisa de teste no tablet.
- O serviço S98 gera inventário de hardware somente leitura em /run; o relatório é volátil e não altera partições.
- Linux 6.12.121 ARM32 Tegra20 foi compilado no workflow 14, incluindo módulos CMC623 e Melfas e DTB P5 draft. O artefato é baseline genérico, não é imagem inicializável nem está validado no GT-P7300.
- O kernel de integração agora habilita `CONFIG_ARM_APPENDED_DTB` e gera `zImage-p5-appended` com DTB alinhado após o zImage. O layout ainda precisa ser comparado com um `boot.img` stock antes de qualquer instalação.
- O workflow de kernel foi atualizado para publicar também o .config exato e validar o DTB compilado (identidade P5 e nó de RAM). Uma nova execução está em fila/em validação.
- O rootfs de produto está em compilação no Buildroot 2025.02.20. O workflow agora preserva cache de downloads, exige o .config do kernel e inclui evidência do DTB no artefato.
- O empacotador ROM exige zImage, DTB, configuração Tegra/Device Tree, módulos P5 e SHA de 40 caracteres da fonte. Também bloqueia a criação do boot.img enquanto PMIC, eMMC ou controlador de display estiverem desabilitados no DTB; valida a integridade ext4 sem aplicar restrições do kernel legado 3.1.10.
- O kernel de integração está sendo configurado com Tegra DRM + fbdev emulação, MMC/SDHCI, I²C, input e módulos P5. Isso habilita os drivers em build, mas não prova operação no tablet.
- O DTS continua draft: o controlador de display e PMIC permanecem desabilitados. O endereço TPS6586x `0x74` e a IRQ legada `INT_EXTERNAL_PMU` (GIC SPI 86, nível baixo) foram transcritos do board code; os pinmuxes legados RM/I2C1 e I2CP/DVC também foram traduzidos. O PMIC ainda exige topologia de entrada dos rails e portabilidade do modo PWM_ONLY/slew de SM0/SM1 (3520/1760 µV/s), ausentes no caminho DT upstream atual. Sequência CMC623/painel e revisão da placa continuam pendentes. Wi-Fi permanece desabilitado.
- O código legado P5 identifica o eMMC interno no Tegra SDMMC4 (SDHCI id 3), barramento de 8 bits e `built_in=1`; o LDO5 TPS6586x fornece `vcore_mmc` a 3,3 V e era inicializado desligado. O DTS registra `vmmc-supply` e o pinmux SDIO4 de ATB/GMA/GME com pull-up, mas mantém o nó desabilitado até validar alimentação LDO5, revisão da placa e enumeração real. O SDMMC1/SDHCI id 0 é o Wi-Fi SDIO legado. A numeração moderna `/dev/mmcblk*` não deve ser presumida.
- Wi-Fi BCM4330, áudio, bateria, carregamento, suspensão e energia ainda não foram homologados.
- Bootloader, mapa real de partições e método reversível de boot ainda precisam ser auditados no tablet.
- Android 7.1.2 deve permanecer intacto até existir recuperação comprovada.
