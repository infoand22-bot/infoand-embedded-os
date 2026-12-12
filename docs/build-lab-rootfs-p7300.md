# Build de laboratório — rootfs ARM32 do P7300

## Objetivo

Gerar o primeiro artefato real do projeto: um root filesystem mínimo ARM32 com BusyBox, para validar a cadeia Buildroot/toolchain e permitir inspeções futuras. Este marco não é uma ROM nem uma imagem inicializável do GT-P7300.

## Perfil provisório

- Buildroot: 2025.02.20 LTS.
- CPU: ARMv7-A / Cortex-A9.
- ABI do artefato de laboratório: EABI soft-float.
- libc do artefato de laboratório: glibc.
- Init: BusyBox.
- Saída: `rootfs.tar`.

**Atenção:** EABI soft-float e glibc são escolhas provisórias exclusivas deste ensaio. Não definem o ABI/libc finais do InfoAND Embedded OS. O perfil foi mantido sem VFP/NEON e sem dependências do InfoAND Browser para não antecipar a decisão de compatibilidade do produto. A configuração deverá ser revista após a definição do userland final.

## O que será compilado

- toolchain ARM32 pelo Buildroot;
- BusyBox e sistema mínimo;
- diretórios e arquivos básicos de rootfs;
- arquivo TAR do rootfs.

Não compila nem inclui kernel, DTB, bootloader, driver de painel, touchscreen, Wi-Fi, GPU, interface gráfica ou navegador.

## Execução local em Linux

Na raiz do repositório:

```sh
git clone --depth 1 --branch 2025.02.20 https://gitlab.com/buildroot.org/buildroot.git ../buildroot-2025.02.20
chmod +x scripts/buildroot-p5-lab.sh
JOBS=2 scripts/buildroot-p5-lab.sh ../buildroot-2025.02.20 ./output-p5-lab
```

O script verifica a versão exata do Buildroot, aplica o defconfig, confere arquitetura/ABI e interrompe se kernel for habilitado. O resultado esperado é `output-p5-lab/images/rootfs.tar`.

## Execução pelo GitHub Actions

A automação `.github/workflows/buildroot-p5-lab.yml` pode ser iniciada manualmente em **Actions → Buildroot P5 laboratory rootfs → Run workflow**. Também executa quando os arquivos de configuração/build são alterados.

O artefato `infoand-p5-lab-rootfs` contém:
- `rootfs.tar`;
- `rootfs.tar.sha256`;
- `buildroot.config`;
- commit exato da fonte Buildroot;
- `BUILD-INFO.txt`.

## Critérios de aceite

1. Workflow termina com sucesso.
2. `rootfs.tar` existe e não está vazio.
3. SHA-256 acompanha o artefato.
4. Configuração confirma ARMv7-A/Cortex-A9 e EABI soft-float.
5. Não há kernel, DTB, imagem de boot ou flash.

Mesmo aprovado, o TAR só prova a geração do rootfs. Não deve ser gravado no tablet nem confundido com imagem de boot.

## Resultado executado — 2026-12-12

Workflow GitHub Actions:
- Run: [48970660371](https://github.com/infoand22-bot/infoand-embedded-os/actions/runs/48970660371)
- Commit de configuração: `23146608b23b0624efe8af74817fa8d1055301ec`
- Resultado: `success`; todas as etapas concluídas.
- Artefato: `infoand-p5-lab-rootfs` (ID `16615879044`), disponível até 2027-01-11.
- Pacote ZIP: 1.674.906 bytes.
- `rootfs.tar`: 3.840.000 bytes.
- SHA-256 do TAR: `37f0a48e3a26c7b1a671a23bc72c70ca419624de44b645b0f7db7ee57977855c` — verificação `sha256sum -c` aprovada.
- BusyBox: ELF 32-bit LSB ARM, EABI5, ARMv7-A, soft-float; carregador dinâmico `/lib/ld-linux.so.3`.

### Conclusão do marco

Os critérios 1–5 desta etapa foram atendidos para o artefato de laboratório. A inspeção confirmou a arquitetura e o ABI declarados e que o pacote contém somente o rootfs/configuração/metadados, sem kernel, DTB ou imagem de boot. Isso **não** comprova boot no P7300, compatibilidade final do ABI com o navegador nem funcionamento de drivers/hardware.

O perfil glibc + EABI soft-float continua provisório. Não instalar, gravar ou extrair este TAR diretamente em partições do tablet.
