# Protótipo UX InfoAND Embedded OS

**Versão:** 0.1  
**Estado:** protótipo navegável de interface; não é o shell Linux final e não controla hardware.

## Executar no computador

Não requer instalação, dependências, servidor ou internet:

1. Baixe/clone o repositório.
2. Abra `ui-prototype/index.html` em um navegador moderno.
3. Use o menu lateral ou os cartões do painel para navegar.

Resolução de referência: **1280 × 800**. O layout também se adapta a telas menores.

## O que está implementado

- Identidade visual InfoAND: navy `#142235`, navy secundário `#1b3048`, ciano `#28c5d8`, lima `#b6ed67` e laranja `#ff9f43`.
- Painel inicial e navegação por seis áreas.
- Telas de Browser, Andy, Arquivos, Rede e Configurações.
- Estados explícitos para componentes não integrados.
- Navegação por mouse e toque; foco visível por teclado.
- Sem fontes, imagens ou bibliotecas externas.

## Limites deliberados

- Os cartões e páginas são demonstração de UX, não aplicativos funcionais.
- Browser, Andy, arquivos, rede, brilho, áudio e energia não executam ações reais.
- Data/hora e estado de rede são textos de demonstração.
- Não há código LVGL nesta versão.
- Não há integração Buildroot, framebuffer, DRM/KMS ou evdev.

## Próxima etapa técnica

1. Validar visualmente o fluxo e os estados deste protótipo.
2. Criar o shell equivalente em LVGL, com versão fixada e backend SDL2 apenas para simulação no PC.
3. Criar receita própria Buildroot/br2-external depois de confirmar dependências e compilação ARM32.
4. Medir binário, RAM e CPU antes de considerar integração no rootfs.

O Android 7.1.2 do P5 permanece intacto. Nenhuma imagem deste protótipo deve ser gravada no tablet.
