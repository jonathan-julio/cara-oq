# Cara, oq?

## Catálogo de músicas e frases

Cada música é cadastrada em `assets/songs/catalog.json` com seus metadados,
capa, áudio completo e o caminho do arquivo `song.json`. O `song.json` contém
uma lista `phrases`; cada frase exige identificador, ordem, texto original,
tradução completa, palavras traduzidas individualmente e caminho do áudio de
referência.

Exemplo mínimo de `assets/songs/musica_01/song.json`:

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

Use `{"phrases":[]}` para uma música sem frases. Cada item de `words` representa
um token da frase, preservando pontuação no campo `original`. O campo `audio`
deve apontar para um asset dentro de `assets/songs/`. Para compatibilidade com
`tools/prepare_song.py`, a leitura também aceita `text` no lugar de `original`,
`audioPath` no lugar de `audio`, e `text` nas palavras. Conteúdo vazio permanece
marcado na tela como pendente de revisão; caminhos de áudio inválidos são
rejeitados.

Para adicionar uma música, crie sua pasta com `song.json`, capa, áudio e áudios
por frase; inclua os caminhos em `catalog.json` e registre a pasta da música
em `pubspec.yaml` para que o Flutter empacote seus assets.

## Gravação e reconhecimento de voz

A tela de prática grava WAV mono a 16 kHz e usa Whisper GGML (`tiny.en`) no
dispositivo para transcrever em inglês. O modelo é baixado na primeira
transcrição e fica no armazenamento do app para uso offline nas próximas
vezes; portanto, é necessária conexão à internet apenas para esse primeiro
download. A transcrição não avalia pronúncia nem atualiza o progresso.

O modelo foi treinado para fala, não para canto, e pode errar ou não reconhecer
voz cantada, especialmente com música de fundo. Android exige API 24 ou
superior e iOS exige versão 15.6 ou superior. A gravação temporária é apagada
após transcrever ou cancelar.



flutter run --release -d 00008030-0004741234B9402E