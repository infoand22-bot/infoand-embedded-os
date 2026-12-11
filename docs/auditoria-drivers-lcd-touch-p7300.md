# Auditoria dos drivers LCD/backlight e Melfas — P7300

Auditoria estática da branch aosp-lollipop-stable do kernel comunitário P5. Nenhum driver foi portado nem compilado.

## Backlight CMC623 PWM

Arquivo: drivers/video/backlight/cmc623_pwm_bl.c.

Achados no código:
- o driver registra um backlight Linux chamado pwm-backlight, com brilho máximo 255 e padrão 150;
- o controle efetivo chama a função externa set_backlight_pwm(level), portanto o driver depende de implementação de placa fora deste arquivo;
- há curva de brilho por níveis e callbacks de suspend/resume;
- o arquivo contém uma definição incondicional CONFIG_MACH_SAMSUNG_P4 antes dos ramos condicionais P4/P5. Isso faz com que o ramo P5 não seja selecionado nesse arquivo tal como está escrito, embora os valores de brilho mostrados nos dois ramos sejam iguais. Não copiar esse arquivo sem corrigir e compreender a seleção de placa;
- depende da API antiga early_suspend, que não existe como interface equivalente direta em kernels Linux atuais.

Consequência: o backlight P7300 não está resolvido por habilitar apenas backlight-pwm. É necessário localizar a implementação P5 de set_backlight_pwm, os pinos PWM/clock, o controle CMC623 e a sequência de energia.

## Touchscreen Melfas

Arquivos: drivers/input/touchscreen/melfas_ts.c e include/linux/melfas_ts.h.

Achados no código:
- o driver é específico da família Melfas MCS e utiliza platform-data legado;
- declara P5_MAX_TOUCH=10 e lê eventos pelo I2C;
- define SET_DOWNLOAD_BY_GPIO e inclui mcs8000_download.h, habilitando no próprio driver o caminho de download por GPIO;
- também contém rotina firmware_update e reset com desligamento/ligamento do touch. Isso é uma operação potencialmente destrutiva para o firmware interno do controlador, não apenas leitura de coordenadas;
- utiliza early_suspend e APIs de GPIO específicas do kernel Tegra/Samsung antigo.

Consequência: não transportar o driver integral como está. A primeira implementação moderna deve separar o protocolo de leitura de eventos da rotina de atualização de firmware, removendo o download por GPIO do caminho normal de probe. Só usar firmware depois de identificar exatamente o controlador e validar o arquivo correspondente. A compatibilidade elétrica de IRQ, reset, alimentação e revisão de placa deve ser preservada.

## Próximos passos específicos

1. Localizar no kernel legado a implementação de set_backlight_pwm e o registro dos dispositivos sec_cmc623/cmc623_pwm_bl.
2. Rastrear os GPIOs, PWM, clocks e reguladores usados pelo LCD e pelo CMC623 até board-p5.c/board-p5-panel.c/board-p5-power.c.
3. Separar no Melfas o caminho de eventos do caminho de atualização de firmware; não fazer qualquer escrita de firmware nos testes iniciais.
4. Mapear o driver para APIs atuais (I2C, input-multitouch, GPIO descriptor, regulator, backlight) antes de escrever o port.
5. Compilar contra o kernel escolhido e testar somente quando existir método de boot seguro e reversível.

## Fontes

- https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/video/backlight/cmc623_pwm_bl.c
- https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/drivers/input/touchscreen/melfas_ts.c
- https://github.com/figue/android_kernel_samsung_p5_decatf/blob/aosp-lollipop-stable/include/linux/melfas_ts.h
- https://github.com/figue/android_kernel_samsung_p5_decatf/tree/aosp-lollipop-stable/arch/arm/mach-tegra