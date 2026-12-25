# Roadmap de produto — InfoAND Embedded OS

**Alvo:** Samsung Galaxy Tab GT-P7300 (P5), Tegra 2 / ARMv7-A / 1 GB RAM.  
**Objetivo:** sistema operacional utilizável, com experiência InfoAND completa.  
**Estado:** planejamento de execução do produto; não existe ainda uma imagem inicializável para o P5.

## Regra de produto

Buildroot é a infraestrutura de montagem do sistema. O produto entregue é o conjunto integrado de boot, kernel P5, root filesystem, serviços, shell gráfico InfoAND, aplicativos, configurações, atualização e recuperação.

Um pacote compilado isoladamente não representa uma funcionalidade pronta. Cada recurso só muda para **concluído** quando existe artefato reproduzível, integração no sistema e teste documentado no hardware ou em simulador apropriado.

## Arquitetura de referência

1. **Boot e plataforma:** bootloader compatível, kernel Linux ARM32, DTB exclusivo do P5, módulos e firmware redistribuível.
2. **Base do sistema:** Buildroot, init, usuários/grupos, montagem de armazenamento, logs, rede, relógio, permissões e recuperação.
3. **Sessão gráfica:** shell InfoAND 2D iniciado como sessão principal, sem exigir X11, Wayland ou GPU 3D.
4. **Dispositivos:** backend de vídeo framebuffer/DRM conforme o driver realmente validado; entrada touchscreen via evdev.
5. **Aplicativos:** Arquivos, Configurações, Rede, Andy remoto e InfoAND Browser quando houver binário Linux ARM32 compatível comprovado.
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
- [ ] Fixar toolkit gráfico, versão, commit e licença.
- [ ] Implementar shell nativo ARM32 e simulador desktop com a mesma camada de interface.
- [ ] Implementar painel, navegação global, voltar, relógio, estado do sistema e páginas locais.
- [ ] Implementar backend de vídeo e toque isolados por interfaces, sem presumir framebuffer ou touchscreen antes do teste.
- [ ] Adicionar testes de navegação, estados e inicialização.
- [ ] Medir tamanho, RAM e CPU; otimizar para 1 GB.

**Aceite:** shell executável no simulador, sem ações fictícias; build ARM32 reproduzível; backend do P5 ainda pode permanecer desativado até o driver ser validado.

### P2 — Sistema base de produto
- [ ] Criar camada externa Buildroot versionada para os pacotes InfoAND.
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
- [ ] Auditoria independente do InfoAND Browser para Linux ARM32/Chromium.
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

## Estado técnico confirmado — atualização 2026-12-25

- Buildroot 2025.02.20: rootfs ARM32 de laboratório existente; candidato integrado ao shell está sendo reconstruído com o kernel recém-compilado. Ainda não é imagem inicializável.
- Linux 6.12.121 ARM32 Tegra20: compilação concluída com sucesso no workflow 14; zImage, System.map, DTB P5 draft e módulos CMC623/Melfas foram publicados como artefato.
- DTS P5: compila e passa validação de bindings, mas permanece draft. Compilação não comprova mapeamento elétrico nem boot real.
- Display/CMC623: controlador de display e PMIC permanecem desabilitados no DTS; sequência elétrica e pinmux ainda precisam ser fechados.
- Touchscreen: driver Melfas compila; identificação de variante, IRQ, alimentação, coordenadas e operação no hardware continuam pendentes.
- Wi-Fi BCM4330, áudio, bateria, carregamento, suspensão e energia: ainda não homologados.
- Shell: aplicação C/LVGL 9.2.2 e simulador desktop existem; pacote Buildroot/ARM32 e backend framebuffer ainda precisam passar no build candidato e depois no hardware.
- Browser e Andy: não estão integrados ao Linux; Andy deve permanecer remoto.
- Bootloader, mapa de partições e método reversível de boot: ainda não auditados no dispositivo.
- Android 7.1.2: permanece preservado no tablet.

## Próxima execução obrigatória

1. Verificar e fechar a execução do kernel genérico apenas como ferramenta de referência.
2. Construir a primeira versão do shell nativo e o simulador desktop.
3. Integrar o shell a uma camada externa Buildroot e produzir build ARM32 reproduzível.
4. Em paralelo, concluir a auditoria de bootloader/partições e a matriz de hardware P5.
5. Só depois unir shell, kernel específico, DTB e rootfs em uma imagem completa.

## Segurança

Nenhum artefato genérico deve ser gravado no GT-P7300. Nenhum flash, reparticionamento ou alteração do Android será realizado sem imagem completa validada especificamente para o P5, recuperação comprovada e autorização explícita do usuário.
