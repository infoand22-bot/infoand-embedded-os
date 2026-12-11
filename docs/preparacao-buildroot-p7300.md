# Preparação reproduzível da fonte Buildroot para P7300

## Versão fixada

A referência do projeto é **Buildroot 2025.02.20**, release LTS 2025.02. A página oficial lista 2025.02.20 como a versão LTS mais recente; a série estável 2026.11 é outra linha e não será adotada automaticamente.

Fontes oficiais:
- https://buildroot.org/download.html
- https://buildroot.org/downloads/buildroot-2025.02.20.tar.xz
- https://buildroot.org/downloads/buildroot-2025.02.20.tar.xz.sign

## Preparação no host Linux

O script `scripts/preparar-buildroot-p7300.sh` baixa o tarball e a assinatura detached, exige verificação GPG bem-sucedida e extrai a árvore em uma pasta de trabalho. Uso:

```sh
chmod +x scripts/preparar-buildroot-p7300.sh
./scripts/preparar-buildroot-p7300.sh "$HOME/andamento-infoand"
```

Antes da execução, a chave pública usada para verificar a assinatura deve estar no keyring GPG e sua impressão digital deve ser conferida por canal oficial do projeto Buildroot. O script falha fechado se a assinatura não validar. Ele imprime o SHA-256 observado para registro do build.

## Limites deliberados desta etapa

Este script **não**:
- escolhe hard-float, softfp ou soft-float;
- escolhe libc, toolchain ou versão de kernel;
- gera defconfig ou rootfs;
- compila kernel/DTB;
- cria imagem de boot ou flash;
- acessa ou altera o Galaxy Tab P7300.

A razão é manter separada a preparação autenticada do Buildroot da decisão de ABI do InfoAND Browser. O navegador existente continua sendo o navegador obrigatório do produto, mas seu binário e suas dependências ainda precisam ser inspecionados antes de fechar ABI/libc.

## Critério de conclusão

A preparação só é considerada concluída quando:
1. a assinatura GPG for válida com chave cuja impressão digital foi conferida;
2. o tarball for extraído;
3. o SHA-256 impresso for registrado junto ao ambiente de build.

Isso prepara a fonte; não representa uma compilação nem um sistema inicializável.
