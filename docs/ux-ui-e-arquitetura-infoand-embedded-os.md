# UX/UI e arquitetura funcional — InfoAND Embedded OS / P5

Revisão: 2026-12-12.
Estado: especificação de produto e plano de implementação; ainda não é interface compilada nem testada no tablet.

## 1. Objetivo do produto

O InfoAND Embedded OS deve entregar uma experiência de terminal InfoAND completa no Samsung Galaxy Tab GT-P7300, com boot confiável, interface tátil, acesso aos serviços InfoAND e ferramentas locais essenciais. Não é uma distribuição desktop genérica nem uma continuação do Android Go.

O sistema precisa ser leve para Tegra 2 / Cortex-A9 / 1 GB RAM. A interface deve continuar utilizável sem GPU 3D, sem conexão com a internet e quando o serviço remoto Andy estiver indisponível.

## 2. Identidade visual obrigatória

A identidade deve seguir o padrão InfoAND já aprovado no InfoAND PDV e no InfoAND Browser. Não criar uma marca paralela.

| Token | Valor | Uso |
|---|---|---|
| Navy | `#142235` | Fundo principal e navegação |
| Navy secundário | `#1b3048` | Painéis, barras e superfícies |
| Ciano | `#28c5d8` | Ação principal, seleção e foco |
| Lima | `#b6ed67` | Confirmação e estado positivo |
| Laranja | `#ff9f43` | Destaques pequenos e avisos leves |
| Texto principal | branco/off-white com contraste alto | Leitura |
| Tipografia UI | DM Sans | Texto, campos e menus |
| Tipografia de títulos | Space Grotesk | Títulos e cabeçalhos |

Rodapé do Andy, quando aplicável: “Andy — seu parceiro de ideias e soluções da InfoAND.”

Regras:
- Layout de referência: 1280 × 800, orientação horizontal.
- Alvos de toque confortáveis; não depender de hover ou clique direito.
- Contraste AA como meta para texto normal; foco visível em todos os controles.
- Ícones simples, consistentes e reconhecíveis; rótulos textuais para ações críticas.
- Sem blur, transparência extensa, partículas, parallax, vídeo de fundo ou sombras pesadas.
- Animações curtas e opcionais; modo reduzir movimento.
- Escala de interface e tamanho de texto ajustáveis.

## 3. Estrutura da experiência

### Tela inicial / Painel InfoAND
- Barra superior: logotipo InfoAND, hora/data, estado de Wi-Fi/rede, bateria e acesso rápido às configurações.
- Área principal: cartões grandes para InfoAND Browser, Andy, Arquivos, Rede e Configurações.
- Estado de conexão do servidor InfoAND visível sem bloquear o uso local.
- Indicador discreto de tarefas/downloads quando existir atividade.

### Navegação global
- Menu lateral recolhível com Painel, Navegador, Andy, Arquivos, Rede e Configurações.
- Botão Voltar e navegação previsível; evitar menus profundos.
- Estados ativos e foco sempre visíveis.
- Confirmação para ações destrutivas; nenhuma ação crítica acionada por toque único acidental.

### Configurações
- Rede Wi-Fi e Ethernet/USB quando suportadas.
- Tela: brilho, orientação, escala e tempo para apagar.
- Som: volume e saída detectada.
- Energia: bateria, suspensão e desligamento.
- Data/hora e idioma.
- Armazenamento: espaço livre e mídias detectadas.
- Sistema: versão, build ID, logs e estado dos componentes.
- Acessibilidade: tamanho de fonte, contraste e reduzir movimento.

### Arquivos
- Navegação por armazenamento local e mídia removível.
- Abrir, copiar, mover, renomear e excluir com confirmação.
- Barra de espaço livre; mensagens de erro compreensíveis.
- Sem indexação em segundo plano pesada por padrão.

### Andy
- Cliente remoto; modelo e processamento permanecem no servidor `infoand-vnic`.
- Mensagens enviadas aparecem imediatamente; resposta renderizada em streaming real.
- Estados separados: conectando, conectado, processando, resposta parcial, concluído e erro.
- Preservar conversa parcial após falha de rede; oferecer tentar novamente sem duplicar mensagens.
- Não embutir tokens ou senhas no sistema.
- Voz só depois de validar microfone, saída de áudio, API e consumo.

### InfoAND Browser
- O navegador existente continua sendo o navegador de referência e não deve ser substituído por um navegador genérico.
- Não modificar seu código, API ou serviço como parte desta etapa.
- O APK Android atual não é presumido compatível com Linux/ARM32. A integração depende de análise técnica separada e autorização própria.
- Até existir binário compatível comprovado, a UI mostra o componente como indisponível/não integrado; não simular que abre.

## 4. Arquitetura gráfica proposta

### Decisão de produto
Shell 2D nativo e leve, iniciado diretamente como sessão principal. Não exigir X11, Wayland ou aceleração 3D no primeiro protótipo.

### Candidato técnico para protótipo
Avaliar LVGL como toolkit do shell, com renderização por software:
- primeiro backend: fbdev se o kernel fornecer `/dev/fb0`;
- backend de produção preferencial: DRM/KMS com dumb buffers quando o driver de display P5 estiver validado;
- entrada: evdev para touchscreen, depois de o driver Melfas estar validado;
- SDL2 apenas para simulação e desenvolvimento no PC, não como requisito do tablet;
- sem EGL/GLES, OpenGL ou GPU Tegra como dependência do shell.

LVGL é uma opção a validar por build ARM32, footprint, licenciamento e manutenção. Não adicionar pacote nem fixar versão até confirmar a integração com Buildroot 2025.02.20 e fazer uma compilação reproduzível. Referências técnicas: documentação LVGL Linux framebuffer, DRM e evdev.

### Camadas do sistema
1. Bootloader e kernel específico P5.
2. Device tree, PMIC, armazenamento e drivers de placa.
3. Rootfs Buildroot, init BusyBox, udev/mdev conforme requisitos e rede.
4. Serviço de sessão/shell InfoAND.
5. Aplicativos locais e conectores remotos.
6. Andy remoto em `infoand-vnic`; navegador existente integrado apenas quando tecnicamente compatível.

## 5. Requisitos técnicos transversais

- Boot: sequência previsível, logs persistentes e modo de recuperação.
- Hardware: LCD/CMC623, touchscreen, PMIC/reguladores, Wi-Fi/Bluetooth, áudio, bateria, USB, armazenamento e suspensão.
- Rede: Wi-Fi com firmware/NVRAM corretos, DHCP, DNS, TLS e reconexão.
- Segurança: usuário sem privilégios para uso diário, permissões mínimas, atualização assinada, segredos fora da imagem e serviços desnecessários desativados.
- Robustez: watchdog quando suportado, tratamento de falhas, recuperação de serviço e desligamento limpo.
- Observabilidade: versão/build ID, logs, estado dos drivers, memória, CPU, temperatura e armazenamento.
- Desempenho: medir boot, RAM ociosa, CPU em navegação, latência de toque e consumo durante streaming; não declarar metas cumpridas sem teste no P5.
- Compatibilidade: ARM32 confirmada; ABI/libc final ainda provisória. Não ativar NEON nem hard-float sem evidência do alvo e teste dos binários.

## 6. Plano de implementação por fases

### Fase A — Base reprodutível e UX executável no PC
1. Manter o rootfs de laboratório atual como referência, sem tratá-lo como produto.
2. Criar protótipo do shell InfoAND em modo desktop/SDL para validar layout, navegação, foco, escalas e estados.
3. Versionar tokens, ícones, componentes e telas; gerar screenshots de regressão em 1280 × 800.
4. Medir tamanho do binário e dependências ARM32 antes de integrar ao rootfs.

### Fase B — Kernel e console P5
1. Fechar bootloader, partições, limites de imagem e método de boot não destrutivo.
2. Fechar mapa elétrico P5: painel/CMC623, PWM, touch, PMIC, SDHCI, Wi-Fi e áudio.
3. Selecionar árvore kernel e configurar Tegra20; criar DTS P5 baseado em evidências, não no DTS de outra placa.
4. Compilar kernel/DTB e validar estaticamente.
5. Só depois de existir método de boot temporário comprovado, testar console sem sobrescrever Android.

### Fase C — Interface no hardware
1. Validar saída de vídeo e framebuffer/DRM.
2. Validar touchscreen e orientação/calibração.
3. Executar shell InfoAND em 2D por software.
4. Validar Wi-Fi, teclado virtual, brilho, áudio e energia.
5. Medir RAM/CPU/temperatura e ajustar animações, caches e resolução de imagens.

### Fase D — Serviços e aplicativos
1. Integrar rede e configurações locais.
2. Integrar Andy remoto por API real auditada, HTTPS e streaming.
3. Avaliar compatibilidade do InfoAND Browser existente sem alterar seu projeto.
4. Implementar arquivos, downloads e notificações.
5. Testar desconexão, reinício de serviços e persistência.

### Fase E — Segurança e entrega
1. Atualização e rollback seguros.
2. Imagem completa reproduzível com kernel, DTB, rootfs e metadados.
3. Teste de restauração Android validado.
4. Checklist de hardware e testes de estabilidade.
5. Só com aprovação explícita, planejar instalação.

## 7. Critérios de aceite UX/UI

- Painel legível e utilizável em 1280 × 800.
- Todas as ações essenciais utilizáveis por toque.
- Nenhum controle depende de hover.
- Menu, Voltar, foco, teclado virtual e escala funcionam.
- Estados offline/erro são claros e não congelam a sessão.
- Navegação local funciona sem rede.
- Shell inicia sem aceleração 3D.
- Identidade visual e tipografia seguem tokens InfoAND.
- Não há botões fictícios nem aplicativos que aparentem funcionar sem integração real.

## 8. Critérios de aceite técnico

- Buildroot limpo e reproduzível com versões fixadas.
- Kernel e DTS específicos do P5 compilam sem erros e passam validação estática.
- Boot de teste comprovado sem sobrescrever Android.
- Tela e toque validados no dispositivo real.
- Wi-Fi, áudio, USB, bateria e suspensão testados individualmente.
- Segurança, logs, atualização e restauração documentados.
- Consumo de RAM/CPU e estabilidade medidos no P7300 real.

## 9. Restrições e decisões preservadas

- Android Go está pausado; direção do produto é Linux Buildroot.
- Android 7.1.2 permanece como recuperação.
- Não flashar, reparticionar ou alterar o tablet sem imagem completa validada e autorização explícita.
- Não assumir GPU 3D, Vulkan, driver Wi-Fi ou touchscreen sem comprovação.
- Não alterar o projeto InfoAND Browser nem os serviços do servidor nesta etapa.
- O rootfs de laboratório atual não é inicializável e não deve ser gravado em partição.

## 10. Referências técnicas

- Buildroot manual: https://buildroot.org/downloads/manual/manual.html
- LVGL Embedded Linux: https://lvgl.io/docs/open/integration/embedded_linux
- LVGL framebuffer: https://lvgl.io/docs/open/integration/embedded_linux/drivers/fbdev
- LVGL DRM/KMS: https://lvgl.io/docs/open/integration/embedded_linux/drivers/drm
- LVGL evdev: https://lvgl.io/docs/open/integration/embedded_linux/drivers/evdev
- Kernel DRM Tegra: https://docs.kernel.org/gpu/tegra.html
- Auditoria P5: [auditoria-upstream-tegra20-p5.md](auditoria-upstream-tegra20-p5.md)
- Integração Andy: [interface-infoand-andy-remoto.md](interface-infoand-andy-remoto.md)
- Perfil gráfico leve: [perfil-grafico-leve-p7300.md](perfil-grafico-leve-p7300.md)

## 11. Verificação de integração LVGL no Buildroot fixado

A consulta à árvore oficial Buildroot tag `2025.02.20` não encontrou um pacote `package/lvgl` (o caminho retorna 404 e o diretório `package/` não lista LVGL). Portanto, não habilitar uma opção inexistente no menuconfig nem presumir integração nativa.

Se o protótipo LVGL for aprovado, será necessário adicionar uma receita Buildroot própria e reproduzível ou um br2-external do InfoAND, fixando uma versão/tag/commit do LVGL, checksum/fonte, opções de compilação e dependências. O pacote deve ser validado primeiro em simulador SDL no host e depois cruzado para ARM32 sem GPU. O backend de produção só será escolhido depois de existir um dispositivo de vídeo funcional: fbdev no protótipo inicial, ou DRM/KMS quando o driver Tegra/P5 estiver validado.

Referências:
- Árvore Buildroot 2025.02.20: https://github.com/buildroot/buildroot/tree/2025.02.20/package
- LVGL Linux port: https://github.com/lvgl/lv_port_linux
- LVGL documentação de Buildroot: https://lvgl.io/docs/open/integration/embedded_linux/distros/buildroot/app_deployment

**Estado:** toolkit candidato identificado; pacote Buildroot próprio ainda não criado; nenhum binário de interface foi compilado.
