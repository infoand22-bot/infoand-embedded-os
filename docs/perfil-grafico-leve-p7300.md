# Perfil gráfico leve — InfoAND Embedded OS / P7300

## Decisão de arquitetura

A interface principal será **2D leve**. Recursos 3D são opcionais e nunca podem ser requisito para iniciar, navegar, autenticar ou usar o Andy. O alvo é o Galaxy Tab P7300 (Tegra 2, Cortex-A9 ARM32, 1 GB RAM, 1280×800).

Esta decisão prioriza responsividade, previsibilidade e baixo consumo de memória. Não pressupõe que exista aceleração gráfica Linux funcional para o Tegra 2.

## Camadas

1. **Base funcional 2D:** compositor/servidor gráfico e toolkit ainda serão escolhidos após medir consumo e compatibilidade ARM32. A sessão deve iniciar sem OpenGL.
2. **Shell InfoAND:** painel, navegação, janelas, teclado virtual quando necessário e estados de rede; desenhos simples, sem blur, transparências extensas ou animações contínuas.
3. **Aplicações:** reutilizar o InfoAND Browser existente quando sua compatibilidade com Linux/ARM32 estiver comprovada. Andy permanece remoto em `infoand-vnic`.
4. **Aceleração opcional:** habilitar somente depois de identificar driver, biblioteca userspace e caminho de renderização compatíveis com o Tegra 2. Deve existir fallback 2D.

## Regras visuais e de desempenho

- Resolução de referência: 1280×800.
- Preferir superfícies opacas, áreas sólidas e ícones vetoriais/rasterizados pequenos.
- Animações curtas e discretas; oferecer modo sem animações.
- Evitar blur, parallax, partículas, vídeo de fundo, sombras grandes e transparência em tela cheia.
- Limitar redraws; atualizar somente regiões alteradas quando o toolkit permitir.
- Carregar imagens sob demanda e manter dimensões/formatos adequados à tela.
- Não reservar VRAM/RAM por suposição; medir o consumo real.
- Manter a interface utilizável com aceleração 3D ausente ou desativada.

## Política de GPU — NVIDIA Tegra 2

O Tegra 2 possui GPU NVIDIA, mas isso **não prova** que haja driver Linux compatível e utilizável nesta plataforma. Os blobs Android proprietários encontrados no inventário não devem ser tratados como drivers Linux intercambiáveis.

Antes de habilitar aceleração, documentar:
- driver de kernel disponível e compatível com o kernel/boot escolhidos;
- biblioteca EGL/GLES userspace compatível com ARM32 e com esse driver;
- suporte real ao dispositivo e à versão da API gráfica;
- estabilidade, consumo de RAM e temperatura em teste;
- fallback funcional sem aceleração.

Não assumir suporte a Vulkan, OpenGL ES moderno, NEON ou qualquer recurso não comprovado. Não baixar ou instalar blobs aleatórios. Não incluir dependência obrigatória de Mesa/Panfrost: a GPU Tegra 2 não é Mali.


## Evidência específica do Tegra 2

A documentação upstream do Linux descreve o driver `drm/tegra` para Tegra20, incluindo host1x, KMS e blocos GR2D/GR3D. Isso é suporte da família SoC, não validação da placa P5: o painel RGB, CMC623, PWM, clocks, resets, reguladores e device tree ainda precisam ser portados.

A documentação atual da Mesa lista NVIDIA Tegra a partir de Tegra K1 (Tegra124), não Tegra20. Assim, não assumir que Mesa forneça aceleração 3D para a ULP GeForce do P7300. GR3D fica experimental e fora dos requisitos. GR2D pode ser investigado separadamente, sem dependência no shell.

Referências:
- Kernel Linux DRM Tegra: https://docs.kernel.org/gpu/tegra.html
- Mesa — plataformas e drivers: https://docs.mesa3d.org/systems.html
- Auditoria detalhada: [auditoria gráfica Tegra 2](auditoria-grafica-tegra2-p7300.md)

## Plano de validação

1. Construir primeiro uma sessão mínima sem aceleração 3D.
2. Medir RAM ociosa, tempo de início, uso de CPU e fluidez de rolagem/toque.
3. Testar navegação entre telas, teclado, reconexão de rede e streaming do Andy.
4. Investigar aceleração Tegra 2 separadamente, sem bloquear o avanço da interface 2D.
5. Comparar 2D e aceleração opcional; manter 3D somente se melhorar a experiência sem comprometer estabilidade ou memória.

## Critérios de aceite

- A interface inicia sem GPU acelerada.
- Painel, menus, navegação e estados do Andy permanecem funcionais em modo 2D.
- Falha do driver gráfico não impede o boot da sessão.
- Efeitos 3D são opcionais e podem ser desligados.
- Consumo de RAM e CPU é medido no hardware real; não declarar desempenho antes do teste no P7300.

## Estado

Esta é uma decisão de arquitetura e especificação. Nenhum driver Tegra 2 foi habilitado, nenhuma sessão gráfica foi compilada e nenhum teste foi executado no tablet por esta alteração.
