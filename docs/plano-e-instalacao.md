# Plano de desenvolvimento e instalação segura

## Fases

### Fase 0 — compatibilidade (atual)
- Identificar hardware e variante exata do P7300.
- Auditar kernel, device tree, bootloader e partições.
- Comparar o suporte Tegra20 upstream com os arquivos específicos p5.
- Registrar o que é confirmado, provável e desconhecido.

**Saída:** matriz de hardware e decisão documentada de viabilidade.

### Fase 1 — ambiente de compilação
- Fixar uma versão estável do Buildroot após a auditoria.
- Criar configuração ARM32 específica, sem presumir ABI/FPU.
- Construir primeiro um root filesystem mínimo e reproduzível.
- Automatizar build e armazenar logs/checksums.

**Saída:** rootfs de teste; ainda não é uma imagem para gravar no tablet.

### Fase 2 — kernel e boot de teste
- Preparar kernel e device tree compatíveis com p5.
- Definir um método de boot de teste que não destrua a instalação Android.
- Validar console, memória, armazenamento e inicialização.

**Saída:** primeiro boot Linux comprovado.

### Fase 3 — hardware essencial
- Tela, backlight, touchscreen.
- Wi-Fi e armazenamento.
- Áudio e gerenciamento de energia, se viáveis.
- Registrar limitações de GPU e codecs.

### Fase 4 — interface InfoAND e Andy remoto
- Interface 2D leve, resolução nativa (1280×800) e operação por toque.
- Aplicar a identidade visual oficial InfoAND: navy `#142235`, navy secundário `#1b3048`, ciano `#28c5d8` e lima `#b6ed67` e laranja complementar `#ff9f43`; tipografia DM Sans e Space Grotesk.
- Iniciar diretamente na interface InfoAND, com navegação web e acesso ao Andy.
- O agente de IA/serviço Andy permanece executando no `infoand-vnic`; o tablet não hospeda nem carrega o modelo de IA.
- As respostas do Andy devem chegar progressivamente em tempo real pela rede (streaming verdadeiro, não texto simulado ou atualização por polling lento), com indicador de conexão, tratamento de queda/reconexão e autenticação.
- Preferir HTTPS com streaming HTTP (SSE ou mecanismo já oferecido pela API existente). Usar WebSocket apenas se a API atual precisar de comunicação bidirecional, como voz ao vivo.
- Não inventar endpoint nem alterar o serviço existente: antes de integrar, auditar a API real do Andy em `infoand-vnic`, seus caminhos, autenticação e suporte a streaming.
- Usar o InfoAND Browser já desenvolvido e aprovado; preservar sua interface. Não substituir por navegador genérico.
- Antes da integração, concluir a análise autorizada de compatibilidade do Browser.apk/WebView original e testar o motor no ambiente-alvo. Não declarar funcionamento sem teste no P7300.
- Serviços pesados permanecem no servidor InfoAND.

### Fase 5 — imagem e procedimento de instalação
Só produzir instruções de instalação depois de comprovar:
- imagem correta para GT-P7300/p5;
- método de boot/flash específico;
- cópia de segurança verificável;
- procedimento de restauração testado;
- checksums dos artefatos.

## Regras para não danificar o tablet

- Não usar imagens genéricas de Tegra 2, Transformer, Xoom ou outros modelos.
- Não executar comandos de reparticionamento, dd, Odin ou fastboot sem procedimento confirmado para o P7300.
- Não apagar Android nem recovery durante os testes iniciais.
- Guardar ROM, recovery, PIT/partições e instruções originais fora do tablet.
- Um arquivo de ROM sozinho não garante recuperação; é necessário conhecer o método de restauração e preservar os componentes necessários.
- O empacotador exige `INFOAND_P5_ROOT_DEVICE` validado no tablet. O instalador de recovery exige `INFOAND_P5_BOOT_PART` e `INFOAND_P5_SYSTEM_PART` verificados no recovery, além do marcador `INSTALLATION-STATUS: CLEARED FOR FLASHING` e confirmação digitada. Esses valores não devem ser preenchidos por suposição.
- O empacotador também exige `kernel-release.txt` como último argumento e valida exatamente `6.12.121`; os módulos do rootfs são instalados sob esse mesmo release.

## Como será a instalação quando estiver pronta

O procedimento final será escrito aqui, com comandos específicos e verificados para o GT-P7300. Até lá, não há instalação segura para orientar: compilar Buildroot no computador não torna automaticamente o resultado inicializável no tablet.