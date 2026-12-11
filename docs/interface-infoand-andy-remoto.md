# Interface InfoAND e integração remota do Andy

## Objetivo

O P7300 será um terminal InfoAND de baixo consumo. A interface e a identidade visual ficam no tablet; o agente de IA e o processamento pesado permanecem no servidor `infoand-vnic`. O usuário conversa com o Andy e recebe respostas progressivamente, em tempo real.

## Identidade visual obrigatória

Usar o sistema visual oficial InfoAND, baseado na interface de referência do InfoAND PDV:

| Elemento | Valor |
|---|---|
| Navy principal | `#142235` |
| Navy secundário | `#1b3048` |
| Ciano | `#28c5d8` |
| Lima | `#b6ed67` |
| Laranja de destaque | `#ff9f43` |
| Tipografia de interface | DM Sans |
| Tipografia de títulos | Space Grotesk |

O visual deve ser leve, legível em 1280×800 e adequado a toque. Evitar efeitos, animações e sombras pesadas no hardware Tegra 2/1 GB RAM. Usar o laranja `#ff9f43` como cor complementar de destaque — pequenos detalhes, ícones ativos, avisos leves e pontos de interação. Não substituir o ciano nem o lima, e evitar grandes áreas laranja. Preservar a identidade e os elementos reconhecíveis do InfoAND, não criar uma marca visual paralela.

Texto de rodapé do Andy, quando houver rodapé:
> Andy — seu parceiro de ideias e soluções da InfoAND.

## Arquitetura do Andy

- **Execução:** serviço/agente no servidor `infoand-vnic`.
- **Cliente:** interface no P7300; não executar modelo de IA localmente.
- **Transporte:** HTTPS pela rede.
- **Resposta em tempo real:** streaming da resposta à medida que o servidor a produz. A interface deve apresentar os fragmentos progressivamente, sem esperar a resposta inteira.
- **Protocolo:** preferir SSE/streaming HTTP se a API atual suportar; WebSocket apenas se necessário para fluxo bidirecional, especialmente voz.
- **Sessão:** manter contexto de conversa conforme as regras de autenticação e sessão já existentes no serviço.
- **Falhas:** mostrar estado de conexão, distinguir erro de rede de erro do agente, permitir reconexão sem duplicar mensagens e preservar o texto já recebido.
- **Segurança:** HTTPS, autenticação existente do InfoAND e autorização por usuário. Não embutir tokens fixos no aplicativo, firmware ou imagem do sistema.

## Requisitos de experiência

1. Enviar mensagem sem bloquear a interface.
2. Mostrar imediatamente que a mensagem foi enviada e que Andy está processando.
3. Renderizar a resposta em fluxo, conforme os dados chegam.
4. Permitir interromper a geração se a API oferecer cancelamento.
5. Manter rolagem e leitura confortáveis em tela sensível ao toque.
6. Exibir indisponibilidade do servidor sem travar a interface local.
7. Não simular tempo real com polling repetitivo ou texto pré-carregado.

## Integração: o que precisa ser auditado no servidor

Antes de escrever o cliente definitivo, inspecionar o serviço real em `infoand-vnic` e confirmar:

- processo e porta efetivamente usados pelo agente Andy;
- rotas reais de chat e, se aplicável, voz;
- mecanismo de autenticação e renovação de sessão;
- se a resposta já é transmitida por SSE, WebSocket ou streaming HTTP;
- formato real dos eventos/chunks e sinal de conclusão/erro;
- política de CORS, proxy reverso Nginx e timeouts;
- suporte a cancelamento e recuperação de sessão.

**Não presumir nomes de rotas, portas ou formatos de payload.** Não alterar o serviço de IA existente nem o Nginx até essa auditoria. A integração deve adaptar-se à API já implantada, não criar um segundo agente concorrente.

## Restrições do P7300

- ARM32, Cortex-A9/Tegra 2, 1 GB RAM.
- Interface local 2D e cliente de rede leves.
- Nenhum modelo de linguagem, banco vetorial ou serviço pesado no tablet.
- Se a conexão cair, a interface continua utilizável e informa que o Andy está desconectado.
- A experiência de streaming depende da conectividade e da latência entre o tablet e `infoand-vnic`; não prometer funcionamento offline do agente.

## Critério de aceite

A integração só será considerada pronta quando, no próprio P7300:

1. a interface aplicar corretamente as cores e tipografia InfoAND;
2. uma mensagem chegar ao Andy hospedado em `infoand-vnic`;
3. a resposta começar a aparecer antes de o servidor terminar de gerá-la;
4. uma interrupção de rede for informada sem congelar a interface;
5. a autenticação funcionar sem credenciais fixas no cliente.

Este documento define a arquitetura desejada. Não afirma que a integração já foi implementada ou testada.


## Navegador obrigatório: InfoAND Browser existente

O navegador do sistema será o **InfoAND Browser já desenvolvido**, cuja interface o mantenedor aprovou. Não substituir por Chromium genérico, navegador de terceiros ou uma nova interface improvisada.

- Preservar a interface e a identidade visual já criadas para o InfoAND Browser.
- O navegador será o cliente local para abrir os sistemas web InfoAND e conversar com o Andy remoto.
- A integração no P7300 depende de validar compatibilidade do motor e dos componentes Android/WebView originais que já estavam em análise.
- O fato de a interface estar aprovada não significa que o navegador esteja funcional no P7300/Linux neste momento. Não declarar compatibilidade nem funcionamento antes de teste real.
- Respeitar a decisão de pausar novas alterações no Browser até concluir a engenharia reversa de `Browser.apk` e `webview.apk`. Não alterar seu código, API ou serviço no servidor como parte deste projeto sem autorização explícita.
- Planejar a integração como componente do sistema InfoAND, mantendo o trabalho existente e corrigindo a causa real da falha em vez de recomeçar o navegador.

