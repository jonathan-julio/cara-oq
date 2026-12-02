# Cara, oq?

Aplicativo Flutter para aprender inglês com músicas. A pessoa escolhe uma
música, estuda cada frase com tradução palavra a palavra, escuta a pronúncia e
pratica a fala usando reconhecimento de voz no próprio dispositivo.

## Funcionalidades

- catálogo de músicas e frases carregado de assets JSON;
- áudio de referência por frase e reprodução em velocidade reduzida;
- tradução da frase e consulta da tradução de cada palavra;
- leitura da frase com Text-to-Speech;
- gravação em WAV mono a 16 kHz;
- transcrição offline com Whisper GGML após o primeiro download do modelo;
- avaliação da tentativa por alinhamento de palavras, formas aceitas e nível de
  dificuldade;
- progresso persistido localmente com `shared_preferences`.

O reconhecimento é voltado para fala em inglês e pode apresentar resultados
imprecisos para canto ou música com voz de fundo. A transcrição não é uma
avaliação fonética da pronúncia.

## Arquitetura

O código segue uma organização modular inspirada em Clean Architecture:

```text
lib/
├── core/
│   ├── constants/       # cores e valores compartilhados
│   ├── di/              # composição das implementações concretas
│   ├── routes/          # rotas e bindings do GetX
│   ├── theme/           # tema global
│   └── widgets/         # componentes compartilhados
└── modules/
    ├── home/
    ├── music/
    │   ├── data/        # models, repositories e integrações externas
    │   ├── domain/      # entidades, contratos e regras de negócio
    │   └── presentation/# controllers, páginas e widgets
    └── profile/
```

As regras de negócio dependem de abstrações do `domain`. Implementações de
Flutter e plugins ficam em `data`, e as páginas acessam o estado por
controllers de apresentação. O registro das dependências é centralizado em
`lib/core/di/app_dependencies.dart`.

## Requisitos

- Flutter compatível com Dart `^3.11.4`;
- Android com API 24 ou superior;
- iOS 15.6 ou superior;
- Xcode e CocoaPods para executar no iOS;
- conexão com a internet na primeira transcrição, para baixar o modelo
  Whisper.

Confira o ambiente com:

```bash
flutter doctor
```

## Configuração do ambiente

1. Instale o Flutter e configure o SDK no `PATH`.
2. Clone o repositório e entre na pasta do projeto.
3. Instale as dependências:

   ```bash
   flutter pub get
   ```

4. Conecte um dispositivo físico ou inicie um emulador:

   ```bash
   flutter devices
   ```

No iOS, instale as dependências nativas quando necessário:

```bash
cd ios
pod install
cd ..
```

Conceda permissão de microfone ao aplicativo quando solicitado. Em execução
física, mantenha o dispositivo desbloqueado e autorizado para desenvolvimento.

## Executar

Para executar em modo de desenvolvimento:

```bash
flutter run
```

Para escolher um dispositivo específico:

```bash
flutter run -d <device-id>
```

Para uma execução próxima à produção:

```bash
flutter run --release -d <device-id>
```

## Testes e qualidade

Execute a análise estática e os testes antes de enviar alterações:

```bash
flutter analyze
flutter test
```

Para formatar o código:

```bash
dart format lib test
```

## Catálogo de músicas

O catálogo principal fica em `assets/songs/catalog.json`. Cada entrada aponta
para os metadados de uma música, normalmente um `song.json` com uma lista de
`phrases`:

```json
{
  "phrases": [
    {
      "id": "001",
      "order": 1,
      "original": "You are here.",
      "translation": "Você está aqui.",
      "words": [
        { "original": "You", "translation": "Você" },
        { "original": "are", "translation": "está" },
        { "original": "here.", "translation": "aqui" }
      ],
      "audio": "assets/songs/musica_01/phrases/001.mp3"
    }
  ]
}
```

Para adicionar uma música:

1. crie uma pasta em `assets/songs/`;
2. adicione o arquivo de metadados, capa, áudio completo e áudios das frases;
3. registre a música em `assets/songs/catalog.json`;
4. inclua a pasta da música na seção `flutter.assets` de `pubspec.yaml`;
5. valide os dados executando `flutter test`.

Uma música sem frases pode usar `{"phrases":[]}`. Para compatibilidade com
`tools/prepare_song.py`, os metadados também aceitam `text` no lugar de
`original` e `audioPath` no lugar de `audio`. Caminhos de áudio precisam apontar
para assets existentes.

## Scripts auxiliares

O script `tools/prepare_song.py` auxilia na preparação de músicas e frases.
Consulte a ajuda antes de utilizá-lo:

```bash
python3 tools/prepare_song.py --help
```
