# TeclaViva — Documentação Completa do Projeto

*Consolidado do projeto: conceito, stack, gamificação, roadmap em fases, estudos, concorrentes e monetização*

## 1. Conceito e Visão do Produto

O **TeclaViva** é um conceito de aplicativo gratuito de autoaprendizado para piano e teclado, focado em tornar a prática diária acessível, intuitiva e engajadora em português.

* **Proposta de Valor:** Unir feedback em tempo real (via microfone acústico ou conexão MIDI), exercícios visuais interativos e gamificação orientada a hábitos diários curtos (5 a 15 minutos por dia).
* **Diferenciais Competitivos:** Enquanto a maioria dos aplicativos foca apenas em acertar notas e tempo, o TeclaViva busca evoluir para avaliar também **postura, tensão das mãos, dedilhado real e expressividade musical**, além de oferecer um ensino adaptativo de teoria musical em português.
* **Princípio de Acesso:** Aprendizado básico, repertório padrão e prática livre permanecem gratuitos, sem mensalidades obrigatórias.

---

## 2. Stack Tecnológica Recomendada

### Front-end (Mobile)

* **Recomendação Principal — Flutter:** Escolhido frente ao React Native por oferecer renderização gráfica de alta taxa de quadros (60/120 fps via Impeller/Skia), essencial para a cascata de notas rítmica, além de fácil integração nativa via **FFI** com bibliotecas C/C++ de áudio.
* **Alternativa — React Native:** Viável apenas se a equipe já dominar TypeScript e optar por WebView/Reanimated para o motor do jogo rítmico.

### Análise de Som e MIDI

* **Conexão Física (preferencial):** `CoreMIDI` (iOS) e `Android MIDI API` (via pacotes/bridges nativos) para leitura USB/Bluetooth MIDI com latência baixíssima (<10 ms) e polifonia exata.
* **Microfone Acústico (mobile):** Motor DSP em **C++** (algoritmo YIN ou FFT/CQT para detecção de pitch monofônico no MVP) integrado via FFI para evitar travamentos na thread de interface.
* **Versão Web Futura:** `Web Audio API` (`AudioWorklet`) + `Web MIDI API` para reutilizar a mesma lógica de análise de som no navegador.

### Back-end e Dados

* **API Principal — Node.js (NestJS ou Fastify + TypeScript):** Autenticação, catálogo de lições, progresso do usuário, streaks, missões e sincronização *offline-first* com **PostgreSQL** e **Redis** (cache e leaderboards).
* **Microsserviço Auxiliar — Python (FastAPI):** Pipeline assíncrono para ingestão de músicas (conversão de arquivos MIDI/MusicXML em lições JSON e extração de metadados) e futuras evoluções de detecção polifônica com IA.
* **Banco Local (App):** **SQLite / Drift** para suporte *offline-first* e processamento local imediato.

---

## 3. Arquitetura de Gamificação

* **Motor de Eventos (*Event-Driven*):** O app gera eventos locais de prática (ex.: `nota_acertada`, `licao_concluida`, `exercicio_perfeito`), processados primeiro localmente (SQLite/Drift) e sincronizados em lote com o back-end Node.js.
* **Árvore de Habilidades:** Estrutura em grafo direcionado acíclico (**DAG**) com pré-requisitos por trilha:
  1. Postura e Notas
  2. Mão Direita
  3. Mão Esquerda
  4. Independência
  5. Acordes e Improviso
* **Progressão e XP:** Cálculo baseado em precisão rítmica (feedback verde/amarelo/vermelho), velocidade de execução (50% a 100%) e uso do *Modo Espera* (*Wait Mode*), com bônus por consistência.
* **Retenção (*Streaks* e Missões):** Fuso horário do usuário salvo no servidor para validação justa da sequência diária (5 a 15 min/dia), metas semanais e missões curtas dinâmicas.
* **Chefões (*Boss Challenges*):** Músicas completas de domínio público no final de cada módulo que exigem uma nota mínima de precisão para desbloquear a próxima trilha.
* **Prevenção de Fraude e Consistência:** Validação básica de tempo de sessão e pontuação no servidor, com resolução de conflitos por timestamp ao reconectar.

---

## 4. Roadmap do MVP (Por Fases)

| Fase | Nome | Principais Entregas |
| --- | --- | --- |
| **Fase 1** | Fundação e Motor de Áudio/MIDI | Setup Flutter, banco local SQLite/Drift, back-end Node.js + PostgreSQL, integração CoreMIDI/Android MIDI e protótipo de detecção monofônica via microfone. |
| **Fase 2** | Exercícios Visuais e Feedback | Teclado virtual interativo, cascata de notas com cores por mão e numeração de dedos (1–5), metrônomo visual, controle de velocidade (50%–100%), feedback verde/amarelo/vermelho e Modo Espera (*Wait Mode*). |
| **Fase 3** | Gamificação e Currículo Inicial | Árvore de habilidades com as 3 primeiras trilhas (Postura e Notas, Mão Direita, Mão Esquerda), XP/níveis, streak diário, missões curtas e 1º desafio chefão com músicas de domínio público. |
| **Fase 4** | Polimento e Beta | Calibração de microfone, otimização de latência em aparelhos Android intermediários, sincronização *offline-first*, testes beta com iniciantes e publicação nas lojas. |

---

## 5. Roteiro de Estudos Teóricos

### Fase 1: Teoria Musical e Pedagogia do Piano

* **Fundamentos e Notação:** Leitura em clave de Sol e Fá (grande pauta), compassos, figuras rítmicas, síncopes, ligaduras e articulação.
* **Estruturas Harmônicas e Melódicas:** Intervalos, escalas (maiores, menores, pentatônicas, modos gregos), formação e inversão de acordes (tríades e tétrades), campo harmônico e progressões comuns.
* **Mecânica e Didática:** Dedilhado (*fingering*) ergonômico, independência entre mãos esquerda e direita, dinâmica (*velocity*/intensidade) e pedagogia progressiva.
* **Modelagem de Dados Musicais:** Formatos **MusicXML** e **MEI** para renderização e representação estruturada de partituras, compassos, vozes e símbolos de expressão.

### Fase 2: Processamento Digital de Sinais (DSP) para Áudio

* **Fundamentos de Sinais e Sistemas:** Teorema da amostragem (Nyquist-Shannon), quantização, janelamento (Hann, Hamming), **FFT**, **STFT** e **CQT** (*Constant-Q Transform*).
* **Detecção de Altura (*Pitch Detection*):**
  * *Monofônica:* Autocorrelação, **YIN** e **pYIN**.
  * *Polifônica:* **AMT** (*Automatic Music Transcription*) e redes neurais leves/quantizadas para mobile (ex.: *Onsets and Frames*, *Basic Pitch*, arquiteturas CRNN/Transformer via CoreML/TFLite/ONNX).
* **Detecção de Ataque (*Onset*) e Ritmo:** Fluxo espectral (*Spectral Flux*), envelope de energia, *Beat Tracking* e alinhamento temporal (*Dynamic Time Warping* — DTW).
* **Robustez e Baixa Latência:** Filtragem de ruído, cancelamento de eco, *buffer sizes* pequenos e APIs de áudio de baixa latência (AVAudioEngine/Core Audio no iOS, Oboe/AAudio no Android).

### Fase 3: Protocolo MIDI e Integração de Hardware

* **Arquitetura MIDI 1.0 e 2.0:** Mensagens (*Note On*, *Note Off*, *Velocity*, *Control Change* como pedal de sustain CC64, *Program Change*), canais, timestamps e resolução estendida.
* **Transporte e Conectividade:** **USB-MIDI**, **BLE-MIDI** e **Web MIDI API**, incluindo tratamento de *jitter* e sincronização de relógio (*clock sync*).
* **Avaliação de Performance:** Parse de arquivos `.mid` (SMF — *Standard MIDI Files*), mapeamento de eventos para a partitura e cálculo de tolerâncias de tempo e dinâmica.

---

## 6. Panorama de Concorrentes (2026)

* **Simply Piano (~US$ 119,99/ano):** Onboarding intuitivo, lições curtas e gamificadas (Solista e Acordes), escuta por microfone/MIDI e amplo catálogo pop.
* **Flowkey (~US$ 119,99/ano):** Vídeo em tempo real das mãos de um pianista acima da partitura e *Wait Mode*.
* **Skoove (~US$ 149,99/ano):** Leitura na pauta desde a primeira aula, músicas, teoria, feedback via áudio/MIDI, loops e suporte de instrutores.
* **Piano by Yousician (~US$ 119,99/ano):** Pontuação em tempo real de notas e ritmo, desafios semanais e trilha aberta multiplataforma.
* **Piano Marvel (~US$ 129,99/ano):** Foco em teclado MIDI para máxima precisão, currículo graduado e leitura à primeira vista (SASR).
* **Pianote / Musora (~US$ 229/ano):** Aulas em vídeo com professores reais, comunidade ativa, envio de vídeos para feedback e sessões ao vivo.
* **Artie (~US$ 89,99/ano):** Nova geração guiada por IA com notas em queda, modo de espera e feedback falado.
* **Outros Players:** *Playground Sessions*, *Hoffman Academy* e *Synthesia*.

---

## 7. Estratégias de Monetização (Sem Mensalidades Obrigatórias)

1. **Venda de Pacotes de Músicas Licenciadas (*Song Packs*):** Pacotes temáticos avulsos (ex.: clássicos da MPB, rock nacional, trilhas de cinema, bossa nova) com compra definitiva.
2. **Temas Visuais e Customização Estética:** Skins, paletas de cores, visuais de instrumentos e efeitos de luz/partículas no teclado virtual.
3. **Desafios Comunitários e Eventos Sazonais:** Passes opcionais para torneios, rankings exclusivos e desafios especiais com recompensas virtuais e conquistas.
4. **Modelo Freemium com Recursos Avançados (Sem Assinatura Recorrente):** Recursos essenciais (aprendizado básico, repertório padrão e prática livre) permanecem gratuitos; microtransações pontuais desbloqueiam análise avançada de desempenho, gravação em alta fidelidade e exportação de partituras/MIDI.
