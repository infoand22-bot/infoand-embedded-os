# Coleta segura de informações do P7300

Este procedimento é somente leitura. Ele coleta dados necessários para identificar bootloader, kernel, partições, tela, touchscreen, rede e firmware. Não instala, apaga, grava nem altera nada no tablet.

## No Windows

1. Conecte o Galaxy Tab P7300 por USB.
2. Ative Depuração USB e autorize o computador, se solicitado.
3. Baixe o script coletar-diagnostico-p7300.ps1 da pasta scripts.
4. Abra PowerShell na pasta onde salvou o script.
5. Execute:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\coletar-diagnostico-p7300.ps1
```

Se o ADB estiver em outro local:

```powershell
.\coletar-diagnostico-p7300.ps1 -Adb "C:\caminho\para\adb.exe"
```

O script usa o serial ADB já conhecido deste tablet. Se o serial exibido por adb devices for diferente, informe-o com -Serial.

## Resultado

Será criado o arquivo diagnostico-p7300.txt na pasta atual. Revise antes de compartilhar: propriedades podem conter identificadores do dispositivo ou informações de rede. Não compartilhe IMEI, número de série de hardware, endereços MAC, tokens ou dados pessoais; esses campos podem ser ocultados.

## Importante

- Não execute comandos de flash, reparticionamento, fastboot, Odin ou dd.
- Não use adb root.
- Não tente desbloquear bootloader nesta etapa.
- Se algum comando retornar permission denied ou arquivo inexistente, mantenha essa mensagem no relatório; ela também é informação útil.
