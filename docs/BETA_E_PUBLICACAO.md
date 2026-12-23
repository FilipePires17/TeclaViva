# TeclaViva — Guia de Polimento, Testes Beta e Publicação

## 1. Protocolo de Testes Beta com Iniciantes

1. **Perfil dos testadores:** 5 a 15 iniciantes (sem leitura prévia de partitura), divididos entre:
   - Apenas teclado virtual (celular ou Chrome).
   - Piano/teclado acústico ou digital captado via **microfone**.
   - Teclado **USB-MIDI / BLE-MIDI**.
2. **Roteiro sugerido (sessão de 10–15 minutos):**
   - Abrir o app → ler o **Guia Rápido (`?`)** → executar *Encontrando o Dó Central* com **Modo Espera**.
   - Reduzir a velocidade para `75%` e tentar *Dó, Ré e Mi*.
   - Se usar microfone, abrir **Calibração de Microfone e Latência**, medir silêncio por 2s e validar a nota `Dó 4`.
   - Tentar o 1º Chefão (*Brilha, Brilha, Estrelinha* — mínimo `80%`).
3. **Métricas para acompanhar:**
   - Taxa de conclusão do 1º exercício.
   - Percentual de falsos erros no microfone em ambiente silencioso vs. ruído leve.
   - Percepção de latência em Android intermediário (`0 ms`, `40 ms`, `80 ms`, `120 ms`).
   - Clareza do feedback verde/amarelo/vermelho e da numeração de dedos (1–5).

---

## 2. Otimização de Latência em Android Intermediários

- **Buffer circular sem realocação:** `CircularAudioBuffer` reutiliza um único `Float32List` de análise.
- **Pré-gate de silêncio em Dart:** `NativeDspBridge.detectPitch` descarta frames abaixo de `noiseGateRms` antes de alocar memória FFI ou chamar YIN em C++.
- **Perfil Baixa Latência Android (`1024/256`):** disponível na tela **Calibração de Microfone e Latência**; reduz a janela de análise pela metade em aparelhos compatíveis.
- **Compensação de latência (`-150 ms` a `+250 ms`):** aplicada diretamente no cálculo de erro rítmico do `PracticeEngine`.
- **Recomendação prática:** para máxima precisão e polifonia exata, priorizar conexão **USB-MIDI** quando o teclado suportar.

---

## 3. Checklist de Publicação — Android (Google Play)

- [ ] Confirmar `minSdk >= 24` em `app/android/app/build.gradle.kts` (já configurado).
- [ ] Confirmar permissões `RECORD_AUDIO`, `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT` e `android.software.midi` (`required="false"`) no `AndroidManifest.xml`.
- [ ] Configurar chave de assinatura (`android/key.properties`) e `signingConfigs.release`.
- [ ] Gerar bundle de release:
  ```bash
  cd app
  flutter build appbundle --release
  ```
- [ ] Publicar primeiro em **Teste Interno / Fechado** no Google Play Console e coletar feedback antes da liberação geral.

---

## 4. Checklist de Publicação — iOS (TestFlight / App Store)

- [ ] Confirmar `NSMicrophoneUsageDescription` e `NSBluetoothAlwaysUsageDescription` em `app/ios/Runner/Info.plist` (já configurados em português).
- [ ] Configurar Team/Bundle Identifier (`com.teclaviva.tecla_viva`) e certificados no Xcode.
- [ ] Em macOS, gerar IPA de release:
  ```bash
  cd app
  flutter build ipa --release
  ```
- [ ] Enviar para **TestFlight** e convidar os testadores beta.

---

## 5. Checklist de Back-end em Produção

- [ ] Definir variáveis de ambiente: `PORT`, `HOST`, `DATABASE_URL`, `REDIS_URL` e `JWT_SECRET` forte (nunca usar o valor de exemplo).
- [ ] Rodar migração e seed das 9 lições iniciais:
  ```bash
  cd backend
  npm run db:migrate
  ```
- [ ] Validar `GET /health` retornando `{ "status": "ok", "database": "ok" }`.
- [ ] Monitorar `rejectedEvents` em `POST /sync/events` para acompanhar saúde da validação anti-fraude.
