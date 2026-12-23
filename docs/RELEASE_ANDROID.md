# Release Android — Google Play Console (AAB)

Este guia mostra como gerar a sua **chave de assinatura privada** (`upload-keystore.jks`), configurar `app/android/key.properties` e gerar o arquivo **`.aab`** pronto para o **Teste Interno / Fechado** do Google Play Console.

> **Segurança:** nunca faça commit de `key.properties` nem do arquivo `.jks` no Git (ambos já estão no `.gitignore`). Guarde um backup seguro da keystore e das senhas — você precisará dela em todas as atualizações futuras do app.

## 1. Gerar a keystore de upload (uma única vez)

No PowerShell, na raiz do projeto:

```powershell
& "C:\Program Files\Java\jdk-17\bin\keytool.exe" -genkey -v `
  -keystore "app\android\app\upload-keystore.jks" `
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Responda às perguntas (nome, cidade, estado, país `BR`) e escolha uma senha forte.

## 2. Criar `app/android/key.properties`

Copie o modelo `app/android/key.properties.example` para `app/android/key.properties` e preencha com a mesma senha usada no passo 1:

```properties
storePassword=SUA_SENHA_DO_KEYSTORE
keyPassword=SUA_SENHA_DA_CHAVE
keyAlias=upload
storeFile=upload-keystore.jks
```

## 3. Gerar o App Bundle (`.aab`) de release

```powershell
cd app
flutter build appbundle --release
```

O arquivo gerado ficará em:

```text
app\build\app\outputs\bundle\release\app-release.aab
```

## 4. Publicar no Google Play Console

1. Acesse [play.google.com/console](https://play.google.com/console) e crie o app **TeclaViva** (ID do pacote: `com.teclaviva.tecla_viva`).
2. Vá em **Testes** → **Teste interno** (ou **Teste fechado**) → **Criar nova versão**.
3. Envie o arquivo `app-release.aab`.
4. Adicione os e-mails dos testadores e compartilhe o link de participação.

## Notas importantes

- A permissão `android.permission.INTERNET` já foi adicionada ao `main/AndroidManifest.xml` para que login, cadastro e sincronização funcionem no build de release.
- A URL padrão da API já aponta para `https://teclaviva-api.onrender.com`.
- A cada nova versão enviada à loja, aumente o `version:` em `app/pubspec.yaml` (ex.: `1.0.0+1` → `1.0.1+2`).
