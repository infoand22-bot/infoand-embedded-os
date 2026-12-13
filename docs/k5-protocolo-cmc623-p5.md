# K5 — camada de protocolo CMC623 P5

**Base de evidência:** código legado Samsung P5, drivers/video/tegra/cmc623.c.  
**Implementação:** kernel/p5/cmc623/p5_cmc623_protocol.[ch].  
**CI:** GitHub Actions run 49062738088 — success.

## Protocolo confirmado na fonte histórica

### Escrita de registrador

A rotina cmc623_I2cWrite16() monta exatamente três bytes: endereço do registrador, byte alto e byte baixo do valor de 16 bits. O helper atual codifica essa sequência sem acessar hardware.

### Leitura de registrador

A rotina cmc623_I2cRead16() envia o endereço do registrador em uma transferência I²C e, em seguida, faz uma segunda transferência para ler dois bytes. O valor é reconstruído em big-endian.

**Implicação:** não presumir que um adapter genérico regmap-I²C, com leitura combinada/repeated-start, reproduz o protocolo legado. O futuro adapter deve implementar e testar a sequência exata de duas transferências.

## Implementação entregue

- p5_cmc623_encode_write(): gera [register, MSB, LSB].
- p5_cmc623_decode_read(): decodifica MSB/LSB.
- Testes de valores extremos, exemplo do registrador 0xB4, endianess e argumentos inválidos.
- Workflow automatizado com -Wall -Wextra -Werror -pedantic.

## Resultado

GitHub Actions 49062738088: **success**. Compilação e execução dos testes concluídas.

Isso valida apenas o helper puro e seu contrato de bytes. Não valida transações no barramento, registradores do chip, painel, backlight ou hardware físico.

## Próxima tarefa

Construir o adapter I²C Linux usando as duas transações separadas na leitura e escrita de três bytes, sem qualquer I/O no probe. Em seguida, adicionar testes de falha/short-transfer com adapter simulado. Só depois disso será considerada uma interface backlight, condicionada à variante do CMC623 e à sequência de inicialização validada.
