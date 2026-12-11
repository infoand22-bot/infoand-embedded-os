# Auditoria gráfica Tegra 2 — suporte Linux e decisão de implementação

Data: 2026-12-11.

## Resumo executivo

A documentação atual do kernel Linux confirma que o driver `drm/tegra` cobre a família Tegra desde Tegra20 e inclui os blocos gráficos integrados GR2D e GR3D anteriores ao Tegra124. O driver é dividido em infraestrutura host1x, KMS/display e interfaces de userspace para submissão de tarefas.

Isso é uma evidência positiva de suporte no kernel para a família Tegra 2, mas **não comprova que o P7300 esteja pronto para usar o driver**: ainda faltam device tree/dados de placa, clocks, resets, alimentação, painel CMC623 e sequência elétrica específicos do aparelho.

A documentação atual da Mesa lista suporte Tegra a partir de Tegra K1 (Tegra124), não Tegra20. Portanto, não devemos assumir que uma stack Mesa moderna ofereça aceleração OpenGL/OpenGL ES 3D para a GPU ULP GeForce do P7300. A presença de GR2D/GR3D no driver do kernel não equivale a um driver 3D userspace pronto.

## Evidências externas

- Kernel Linux, documentação oficial do driver DRM Tegra: https://docs.kernel.org/gpu/tegra.html
  - Tegra20 está dentro das gerações cobertas pelo driver.
  - O driver contempla host1x, KMS/display e interfaces de userspace.
  - GR2D e GR3D são os blocos integrados nas gerações anteriores ao Tegra124.
  - O KMS contempla interfaces RGB em gerações Tegra antigas; isso é relevante para investigar a saída RGB paralela do P5, mas não resolve o CMC623 nem a sequência de painel.
- Mesa, lista oficial de plataformas/drivers: https://docs.mesa3d.org/systems.html
  - A lista de suporte NVIDIA Tegra da Mesa começa em Tegra K1 e posteriores.
  - Não há base nesta documentação para prometer aceleração 3D Mesa na ULP GeForce Tegra 2.

## Decisão técnica para o P7300

1. **Primeiro alvo: 2D sem dependência de GPU.** Implementar e validar a sessão gráfica em modo framebuffer/DRM/KMS simples, conforme o caminho de display que vier a ser comprovado para a placa.
2. **Investigar DRM/KMS Tegra20:** avaliar o driver upstream para host1x e display controller, sem assumir que o DTS de outra placa serve para o P7300.
3. **GR2D:** manter como investigação futura de aceleração 2D, condicionada a driver, memória, clocks, reset e userspace compatíveis.
4. **GR3D:** classificar como experimental/não garantido. Não ativar dependência OpenGL no shell.
5. **Mesa:** não adicionar dependência de Mesa 3D como critério do primeiro protótipo; a documentação atual não sustenta suporte Tegra20 para esse caminho.
6. **Blobs Android NVIDIA:** não reutilizar automaticamente bibliotecas EGL/GLES do Android no Linux. Exigem ABI, kernel driver e interface binária compatíveis, ainda não demonstrados.
7. **Fallback:** qualquer falha em host1x, DRM, GR2D ou GR3D não pode impedir a interface 2D básica.

## Próximas tarefas verificáveis

- Mapear no kernel legado P5 os registradores/recursos e dados de placa do display controller Tegra, clocks, resets, reguladores e GPIOs.
- Comparar o binding upstream `nvidia,tegra20-host1x` e os drivers `drm/tegra` com os recursos efetivamente declarados pelo P5.
- Resolver primeiro o caminho de display RGB + CMC623 + PWM; só então avaliar KMS no painel interno.
- Não criar DTS final, habilitar GR3D ou produzir imagem de boot até concluir o mapeamento específico da placa.

## Estado e limites

Esta etapa é pesquisa documental e decisão de arquitetura. Não houve compilação, teste de driver, medição de FPS, nem teste no tablet. O suporte da família Tegra20 no kernel upstream não deve ser confundido com suporte validado do GT-P7300 completo.
