# Decisão de integração — InfoAND Browser no Embedded OS

**Data:** 2026-12-14  
**Alvo:** InfoAND Embedded OS / GT-P7300 (P5), Tegra 2, ARM32, 1 GB RAM  
**Estado:** decisão de arquitetura e auditoria de repositórios; integração ainda não implementada.

## Decisão

O InfoAND Browser desenvolvido pela InfoAND continua sendo o navegador oficial do produto. Não substituir sua identidade, fluxo de uso ou serviço por um navegador genérico.

O Buildroot gera um sistema Linux embarcado, não um ambiente Android. Os APKs e projetos Android atuais não podem ser executados diretamente como aplicações nativas do rootfs Buildroot: dependem do framework Android, Activity, Android SDK e bibliotecas Android.

Para o Embedded OS, a implementação escolhida é portar a interface e o comportamento do InfoAND Browser para um cliente Linux ARM32 nativo integrado ao shell InfoAND/LVGL, reutilizando o backend Chromium remoto e o contrato HTTPS já existente. A página é renderizada no servidor; o P5 atua como terminal leve. Não incluir um segundo Chromium local no tablet nesta primeira versão.

Esta decisão preserva a experiência e a infraestrutura do navegador InfoAND, mas não afirma que o APK Android será executado dentro do Linux.

## Repositórios analisados

### 1. InfoAND Browser — aplicativo Android

Repositório: https://github.com/infoand22-bot/InfoAND-Browser  
Branch principal analisada: `main`  
Commit observado: `db3b0b0a55c4a0e275dc2ae86a37d32ea4d493a3`.

O projeto contém:
- Aplicativo Kotlin/Android `br.com.infoand.browser`.
- `MainActivity` com barra de endereço, navegação, favoritos, histórico, guias e menu.
- Cliente HTTP `ChromiumApiClient` para o backend remoto.
- Recepção de screenshots PNG, exibição em imagem e envio de cliques/rolagem.
- Compilação Gradle/Android APK; minSdk 23, targetSdk 28, JDK 17.

A árvore principal é Android. Não existe alvo Linux C/C++ ou pacote Buildroot neste repositório. A Activity usa classes Android e dependências AndroidX/Material/Coroutines; portanto, o APK não é um binário ELF executável pelo Linux embarcado.

### 2. Plugin para Browser AOSP original

Repositório privado: `infoand22-bot/plugin-para-browser-original-Android-antigo-`.

Este projeto trata de integrar o backend remoto ao Browser AOSP `com.android.browser` do Android 7.1.2. A documentação descreve:
- Browser AOSP 7.1.2 / versionCode 25.
- WebView do sistema baseado em Chromium 61.0.3163.81.
- Componentes Java/Android para API remota e uma View com screenshot/toque.
- APK original Browser identificado em `engenharia-reversa/originais/Browser.apk`.
- Integração com a Activity original e autenticação de dispositivo ainda pendentes.

Também é Android e não é uma aplicação Linux/Buildroot. O documento do projeto afirma que não há APK modificado e instalável validado. Manter isso separado do port nativo para o Embedded OS.

### 3. Cliente remoto web/plugin

Na branch `feature/infoand-remote-plugin` do repositório InfoAND Browser existe um gateway Node.js e uma página HTML que:
- Encaminha as rotas permitidas para o serviço Chromium local.
- Injeta o Bearer token no servidor, sem enviá-lo ao JavaScript.
- Expõe navegação, screenshot, state, touch, key e text.
- Usa renderização remota e interação por toque.

É uma referência útil de contrato e UX, não um pacote Linux final. A configuração documentada usa allowlist de IP; isso não pode ser a única autenticação de um tablet que alterna entre Wi-Fi e rede móvel.

## Backend e contrato

A documentação dos repositórios aponta para o serviço remoto Chromium e API HTTP do InfoAND, com rotas:
- `POST /api/browser/navigate`
- `GET /api/browser/screenshot`
- `GET /api/browser/state`
- `POST /api/browser/click`
- `POST /api/browser/scroll`
- `POST /api/browser/touch`
- `POST /api/browser/key`
- `POST /api/browser/text`
- `POST /api/browser/back`, `/reload` e `/forward`

Base HTTPS documentada nos projetos Android: `https://wequilibriobemestar.sytes.net/browser-api`. A origem e a disponibilidade de cada rota devem ser confirmadas no servidor antes da integração; a documentação do Browser AOSP também referencia `https://infoand.sytes.net/browser-api`; os domínios e paths não devem ser considerados equivalentes sem teste no servidor.

## Requisitos obrigatórios para o cliente Linux

1. Portar a barra InfoAND, campo de endereço/pesquisa, voltar, avançar, recarregar e tela de página para um módulo LVGL independente.
2. Preservar favoritos, histórico, limpeza de histórico e guias em armazenamento local persistente, sem apresentar guias locais como sessões remotas independentes até o backend suportar isolamento por sessão.
3. Reutilizar a API Chromium existente; não iniciar outro motor de navegador dentro do P5 nesta fase.
4. Receber e decodificar PNG sem manter múltiplas imagens grandes em RAM. Atualizar sob demanda e limitar frequência/qualidade para o dispositivo de 1 GB.
5. Fazer requisições em thread/tarefa de rede separada do loop LVGL; timeouts, cancelamento, reconexão e mensagens offline não podem bloquear a UI.
6. TLS obrigatório. Não desativar validação de certificado. Não incluir token mestre, senha ou chave privada no rootfs.
7. Implementar identidade de dispositivo revogável e credencial curta com renovação segura. A API atual documentada usa Bearer mestre; isso precisa ser alterado antes de distribuição.
8. Isolar sessões Chromium por identidade de dispositivo/sessão. A transcrição do backend antigo menciona variáveis globais `cdp` e `currentUrl`; confirmar e eliminar compartilhamento entre clientes antes de acesso multi-dispositivo.
9. Fixar contrato de coordenadas. O cliente deve enviar coordenadas de tela/viewport claramente definidas; o backend deve convertê-las ao tamanho atual do viewport Chromium. Não passar valores normalizados 0..10000 diretamente ao CDP como pixels.
10. Download, upload, áudio/vídeo interativo, microfone, notificações e teclado de página só serão declarados funcionais quando existirem rotas e testes correspondentes.

## Integração com o shell atual

O shell LVGL já tem uma página/menu “Browser”, mas hoje mostra apenas o estado “motor Linux ARM32 e integração pendentes”. O primeiro trabalho de integração é substituir esse cartão por um módulo real do navegador, sem alterar a navegação global ou as outras páginas:
- estado inicial/offline;
- barra de endereço e ações;
- viewport de screenshot;
- interação por toque;
- favoritos/histórico/guias locais;
- estado de conexão e erro.

O shell deve continuar utilizável sem rede. A página Browser deve mostrar indisponibilidade quando o servidor não estiver acessível, sem simular uma página carregada.

## Critérios de aceite do navegador no Embedded OS

- Módulo compilado ARM32 e integrado ao pacote Buildroot.
- TLS e autenticação de dispositivo validados.
- Screenshot exibido com proporção correta e sem crescimento contínuo de memória.
- Endereço, navegação, voltar/avançar/recarregar, clique, gesto e teclado testados contra o backend real.
- Favoritos/histórico persistentes após reinício.
- Sessão remota isolada por dispositivo.
- Teste no P5 real com RAM, CPU, latência e comportamento offline medidos.
- Nenhum segredo mestre dentro do APK/rootfs/logs.

## Situação e bloqueios atuais

- O aplicativo Kotlin Android em `InfoAND-Browser` compila via Gradle/Android Actions; isso valida somente o APK Android.
- O plugin AOSP é documentação/código Android em integração; não é binário para Buildroot.
- O shell LVGL ARM32 está integrado ao rootfs candidato, mas a página Browser ainda é um placeholder.
- O backend Chromium remoto é reutilizável em princípio, porém autenticação por dispositivo, isolamento de sessão, escala de coordenadas e rotas de mídia/download precisam de confirmação/ajuste.
- Não há cliente Browser Linux ARM32 compilado, integrado ou testado.
- Não há imagem instalável do Embedded OS.

**Regra:** manter o InfoAND Browser como navegador oficial. Não marcar a integração concluída até que o cliente Linux esteja funcional e testado. Não substituir por navegador genérico nem confundir uma build APK Android com uma aplicação Linux.
