# Roadmap de produto — InfoAND Embedded OS

**Alvo:** Samsung Galaxy Tab GT-P7300 (P5), Tegra 2 / ARMv7-A / 1 GB RAM.  
**Objetivo:** sistema operacional utilizável, com experiência InfoAND completa.  
**Estado:** desenvolvimento ativo; não existe ainda uma imagem inicializável ou instalável para o P5.

## Regra de produto

Buildroot é a infraestrutura de montagem do sistema. O produto entregue é o conjunto integrado de boot, kernel P5, root filesystem, serviços, shell gráfico InfoAND, aplicativos, configurações, atualização e recuperação.

Um pacote compilado isoladamente não representa uma funcionalidade pronta. Cada recurso só muda para **concluído** quando existe artefato reproduzível, integração no sistema e teste documentado no hardware ou em simulador apropriado.

## Arquitetura de referência

1. **Boot e plataforma:** bootloader compatível, kernel Linux ARM32, DTB exclusivo do P5, módulos e firmware redistribuível.
2. **Base do sistema:** Buildroot, init, usuários/grupos, montagem de armazenamento, logs, rede, relógio, permissões e recuperação.
3. **Sessão gráfica:** shell InfoAND 2D iniciado como sessão principal, sem exigir X11, Wayland ou GPU 3D.
4. **Dispositivos:** backend de vídeo framebuffer/DRM conforme o driver realmente validado; entrada touchscreen via evdev.
5. **Aplicativos:** Arquivos, Configurações, Rede, Andy remoto e cliente Linux ARM32 do InfoAND Browser (interface portável para LVGL, API Chromium remota). APK Android não é executável diretamente no rootfs Buildroot.
6. **Operação:** atualização verificável, rollback compatível com o mapa de partições, logs e diagnóstico.

## Diretrizes de UX

- Resolução de referência 1280 × 800, orientação horizontal e uso prioritário por toque.
- Identidade oficial InfoAND: navy `#142235`, navy2 `#1b3048`, ciano `#28c5d8`, lima `#b6ed67`, laranja `#ff9f43`.
- DM Sans para interface e Space Grotesk para títulos.
- Painel inicial com atalhos para Browser, Andy, Arquivos, Rede e Configurações.
- Menu global previsível, botão Voltar, foco visível, alvos de toque confortáveis, teclado virtual e escala ajustável.
- Estados reais de conectado, offline, carregando, indisponível e erro; nunca apresentar telas fictícias como serviços operacionais.
- O sistema local deve continuar navegável sem internet e sem Andy.
- O Andy executa remotamente no servidor InfoAND; credenciais não entram na imagem.
- Não declarar o APK Android do Browser compatível com Linux. Não substituir o produto Browser por outro sem decisão explícita.

## Marcos de entrega

### P0 — Contrato de produto e UX
- [x] Identidade visual e navegação do shell especificadas.
- [x] Protótipo HTML navegável para revisão visual em PC.
- [ ] Revisar fluxo de toque, estados, acessibilidade e comportamento offline.
- [ ] Congelar mapa de telas, componentes e tokens da primeira versão.

**Aceite:** fluxo completo revisável em 1280 × 800; ações indisponíveis claramente identificadas.

### P1 — Shell nativo executável
- [x] Selecionar LVGL 9.2.2 e fixar o commit upstream no pacote Buildroot; revisão final de licenciamento e UX continua pendente.
- [x] Implementar shell C/LVGL e simulador SDL2 compartilhando a camada de UI; build desktop e rootfs ARM32 candidato já foram compilados.
- [x] Implementar painel, navegação global, voltar, relógio, estado do sistema e páginas locais (simulador; falta o P5).
- [ ] Implementar backend de vídeo e toque isolados por interfaces, sem presumir framebuffer ou touchscreen antes do teste.
- [x] Adicionar testes de navegação, estados e inicialização (host).
- [ ] Medir tamanho, RAM e CPU; otimizar para 1 GB.

**Aceite:** shell executável no simulador, sem ações fictícias; build ARM32 reproduzível; backend do P5 ainda pode permanecer desativado até o driver ser validado.

### P2 — Sistema base de produto
- [x] Criar camada externa Buildroot versionada para os pacotes InfoAND (pacotes LVGL e InfoAND Shell já estão no repositório; ABI final permanece provisória).
- [ ] Fixar ABI, libc, float ABI e toolchain com testes de compatibilidade.
- [ ] Criar overlay de produto com init, usuários, permissões, logs e diretórios persistentes.
- [ ] Integrar rede, armazenamento, relógio, diagnóstico e recuperação.
- [ ] Iniciar o shell automaticamente como sessão principal, com fallback seguro para console.

**Aceite:** rootfs de produto integrado e reproduzível, não apenas rootfs de laboratório.

### P3 — Kernel e hardware P5
- [ ] Confirmar bootloader, partições, limites e método temporário não destrutivo.
- [ ] Fechar evidências elétricas e de placa para painel CMC623, backlight, touchscreen, Wi-Fi, áudio, PMIC, bateria e USB.
- [ ] Criar DTS específico P5 baseado nas evidências.
- [ ] Portar drivers legados necessários para kernel mantido.
- [ ] Validar kernel, DTB e módulos estaticamente.
- [ ] Fazer teste de boot somente quando existir procedimento reversível comprovado e autorização explícita.

**Aceite:** bootlog P5 e matriz de hardware com resultados reais. Um build Tegra genérico não satisfaz este marco.

### P4 — Aplicativos e serviços InfoAND
- [ ] Gerenciador de arquivos local com operações reais e confirmações.
- [ ] Configurações reais de rede, tela, som, energia, idioma e acessibilidade conforme drivers disponíveis.
- [ ] Cliente Andy remoto com HTTPS, autenticação segura, streaming, reconexão e estados offline.
- [ ] Portar a interface e o comportamento do InfoAND Browser oficial para cliente Linux ARM32/LVGL, reutilizando a API Chromium remota; não executar APK Android no rootfs Buildroot nem substituir por navegador genérico.
- [ ] Downloads, notificações e persistência.

**Aceite:** cada aplicativo executa sua função real no sistema; integrações não disponíveis permanecem explicitamente desativadas.

### P5 — Homologação e entrega
- [ ] Imagem completa com kernel P5, DTB, rootfs, shell, aplicativos, módulos e firmware.
- [ ] Build limpo reproduzível, manifesto, checksums e versões.
- [ ] Testes de boot, toque, display, rede, áudio, bateria, USB, armazenamento, suspensão e retomada.
- [ ] Teste prolongado de estabilidade, memória, temperatura e consumo.
- [ ] Método de restauração do Android validado e documentação de recuperação.
- [ ] Aprovação explícita antes de qualquer instalação interna.

**Aceite:** o usuário liga o P5 e encontra o InfoAND Embedded OS navegável, estável e com os recursos declarados como funcionais.

## Estado técnico confirmado — atualização 2026-12-14

- **Buildroot 2025.02.20:** rootfs de laboratório e rootfs candidato com shell LVGL ARM32 já foram gerados anteriormente. O candidato contém `infoand-shell`, LVGL 9.2.2, glibc e ABI EABI5 soft-float provisória. É um `rootfs.tar`, não uma imagem inicializável.
- **Shell InfoAND:** C/LVGL 9.2.2 está no pacote `br2-external`, com simulador SDL2 e backend candidato fbdev/evdev. O launcher foi corrigido para permanecer executável no Git; a CI agora verifica o modo do arquivo sem aplicar `chmod` para mascarar o problema. O shell ainda não foi executado no P5.
- **Kernel e drivers:** Linux 6.12.121 ARM32/Tegra20 está fixado por tag/commit. Os objetos do transporte CMC623 e do driver Melfas compilaram isoladamente em CI; os testes de parser/protocolo também passaram. A compilação combinada atual está no workflow [Generic Tegra20 ARM32 + P5 modules](../.github/workflows/p5-kernel-integration.yml), execução [49213230005](https://github.com/infoand22-bot/infoand-embedded-os/actions/runs/49213230005). O alvo continua sendo Tegra20 genérico com módulos P5: não é kernel P5, não contém DTB P5 e não é bootável no tablet.
- **DTS e display:** ainda não existe DTS P5 integrado/validado. O transporte CMC623 não implementa sequência de energia, tabelas de inicialização, controle real de backlight ou ligação do painel. A variante física S.LSI/Fujitsu ainda não foi identificada.
- **Touchscreen:** existe parser de cinco bytes e driver I²C/Input somente leitura. O driver não habilita ainda o GPIO PJ2/regulador, não está ligado ao DTS P5 e não foi testado com IRQ/eventos reais no tablet.
- **Placa:** diagnóstico anterior identifica revisão física 10 e bootloader P7300XXKJ2; isso permite selecionar os GPIOs condicionais MLCD_ON=PD0 e BL_RESET=PR5. O estado de TOUCH_ID, polaridades/rails, timings de painel e sequência CMC623 ainda precisam ser confirmados.
- **Sistema base:** não estão homologados Wi-Fi BCM4330, áudio, PMIC/bateria, USB, armazenamento, suspensão/retomada, logs persistentes, usuários e recuperação. O campo DHCP atual do candidato usa eth0 e não representa ainda a configuração Wi-Fi do P5.
- **InfoAND Browser:** os repositórios Android foram identificados e auditados. O APK Kotlin/Android e o plugin Browser AOSP não são executáveis diretamente no Buildroot. A decisão registrada é portar interface e comportamento do navegador InfoAND para LVGL ARM32 e reutilizar o Chromium remoto; o cliente Linux ainda não foi implementado. Autenticação revogável, isolamento de sessão e contrato de coordenadas também precisam ser fechados no backend.
- **Andy:** arquitetura remota definida, mas o cliente Linux/API ainda não está integrado ao shell.
- **Instalação:** não existe imagem completa/instalável homologada, mapa atual de partições confirmado nem método de boot reversível. Android 7.1.2 permanece preservado; nenhum flash foi realizado.

## Próxima execução obrigatória

1. Fechar as execuções CI de rootfs e kernel genérico, validar os dois módulos combinados e guardar artefatos/checksums.
2. Criar configuração de kernel e DTS específicos do P5 a partir dos dados rastreados da revisão 10; não selecionar variante CMC623 por suposição.
3. Integrar recursos de energia e IRQ do touchscreen, painel CMC623/backlight e eMMC no DTS/kernel P5.
4. Fechar o caminho não destrutivo de boot, limites reais de boot/partições e método de recuperação antes de qualquer teste no aparelho.
5. Integrar o cliente InfoAND Browser e Andy remoto ao shell, com autenticação e isolamento de sessão.
6. Produzir rootfs de produto, kernel, DTB e imagem completa; só homologar após boot real e testes de hardware.

## Segurança

Nenhum artefato genérico deve ser gravado no GT-P7300. Nenhum flash, reparticionamento ou alteração do Android será realizado sem imagem completa validada especificamente para o P5, recuperação comprovada e autorização explícita do usuário.
