# Build-base Linux 6.12.121 ARM32 — Tegra20

**Projeto:** InfoAND Embedded OS  
**Alvo final:** Samsung Galaxy Tab 8.9 GT-P7300 (P5)  
**Etapa:** K2 — compilação genérica de referência, sem boot no dispositivo.

## Fonte fixada

- Repositório: https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux-stable.git
- Tag: `v6.12.121`
- Commit esperado: `9d1a0a88d90ae4f45ec1a123b0a20ffd35ae54e4`
- Tag object: `da50981d0dc596f463670330baee92a59aa2a020`
- Release publicada em 2026-12-06.
- A série 6.12 consta como longterm no kernel.org, com EOL projetado para dezembro de 2028.

A automação confere o commit após clonar a tag. Se a referência não resolver exatamente para o SHA fixado, o job falha.

## Fonte legada P5

- Repositório: https://github.com/figue/android_kernel_samsung_p5_decatf
- Branch de referência: `aosp-lollipop-stable`
- Commit recente retornado pela pesquisa do histórico: `7f68c1e8eaa1b9d6d4aa7aaf48fc10a07d564ce5`
- Arquivo de painel consultado: `arch/arm/mach-tegra/board-p5-panel.c` (o cabeçalho interno usa nomenclatura histórica p4).

O commit legado acima é uma referência de auditoria do histórico, não é incorporado ao kernel 6.12 e não é tratado como prova de compatibilidade. Antes de portar drivers, confirmar o HEAD remoto da branch e registrar o SHA de cada arquivo de origem.

## O que o workflow compila

- Arquitetura ARM32 (`ARCH=arm`).
- Toolchain cruzada `arm-linux-gnueabihf-`.
- Configuração genérica `tegra_defconfig`.
- `zImage` ARM32.
- DTBs Tegra20 genéricos disponíveis na árvore upstream.
- Configuração final, SHA-256 e manifesto de limitações.

## O que NÃO compila nem valida

- Não existe DTS específico P5 neste job.
- Nenhum driver CMC623, sequência de painel ou backlight P5 foi portado.
- Touchscreen Melfas/Iljin não foi identificado nem integrado.
- Wi-Fi, áudio, bateria, suspensão e sensores P5 não foram integrados.
- Não inclui bootloader, initramfs/rootfs, imagem de recuperação ou empacotamento Android boot image.
- Não valida o limite de 8 MiB da partição boot nem o método de inicialização do bootloader.
- Não prova que o kernel inicia no GT-P7300.

O artefato serve exclusivamente para validar a cadeia de compilação ARM32 e oferecer uma base upstream reproduzível para a próxima etapa de portabilidade.

## Segurança

**Não instalar, gravar ou fazer flash desses artefatos no tablet.** O Android 7.1.2 permanece intacto. Nenhuma operação de gravação no dispositivo faz parte deste workflow.

## Critério de aprovação K2

K2 só é aprovada quando o GitHub Actions concluir e o artefato for inspecionado quanto a:
1. SHA/tag corretos;
2. ELF/arquitetura e formato do zImage;
3. presença dos DTBs Tegra20;
4. configuração final e opções DRM/OF;
5. hashes e tamanho dos arquivos.

A aprovação K2 não significa kernel P5 funcional.
