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

### Fase 4 — interface InfoAND
- Interface 2D leve, resolução nativa e operação por toque.
- Inicialização direta na interface.
- Navegador escolhido somente após medir memória e compatibilidade.
- Serviços pesados podem ser acessados pela rede no servidor InfoAND.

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

## Como será a instalação quando estiver pronta

O procedimento final será escrito aqui, com comandos específicos e verificados para o GT-P7300. Até lá, não há instalação segura para orientar: compilar Buildroot no computador não torna automaticamente o resultado inicializável no tablet.