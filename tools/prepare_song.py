#!/usr/bin/env python3
"""Generate a draft aligned to Whisper segments from the supplied audio."""
import argparse
import json
import pathlib
import re
import shutil
import subprocess
import tempfile
import urllib.request

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--model', default='small', help='faster-whisper model (e.g. small, medium, large-v3)')
parser.add_argument('--ollama-model', default=None, help='Optional local Ollama model to draft PT-BR translations')
args = parser.parse_args()
from faster_whisper import WhisperModel

root = pathlib.Path(__file__).resolve().parents[1]
song = root / 'assets/songs/babydoll'
metadata = json.loads((song / 'song.json').read_text(encoding='utf-8'))
metadata.pop('phrases', None)
base = 'assets/songs/babydoll'
model = WhisperModel(args.model, device='cpu', compute_type='int8')
segments, _ = model.transcribe(str(song / 'audio.mp3'), language='en', task='transcribe', word_timestamps=True, beam_size=5, condition_on_previous_text=False)

def translate(text, words):
    if not args.ollama_model:
        return '', [{'text': w, 'translation': ''} for w in words]
    prompt = ('Translate this English song fragment into natural Brazilian Portuguese. '
              'Return JSON only with keys translation (string) and words (array of objects '
              'with text and translation, one object per supplied word in exact order). '
              'Use contextual meanings. Fragment: ' + text + '\nWords: ' + json.dumps(words))
    req = urllib.request.Request('http://localhost:11434/api/generate', data=json.dumps({'model':args.ollama_model,'prompt':prompt,'format':'json','stream':False}).encode(),headers={'Content-Type':'application/json'})
    try:
        with urllib.request.urlopen(req, timeout=180) as response:
            data = json.loads(json.loads(response.read())['response'])
        translated = data['words']
        if [x['text'] for x in translated] != words or not isinstance(data['translation'], str) or not all(isinstance(x['translation'],str) for x in translated):
            raise ValueError('Formato de tradução inválido')
        return data['translation'], translated
    except Exception as e:
        print(f'Aviso: tradução não preenchida: {e}')
        return '', [{'text': w, 'translation': ''} for w in words]

# Limit long ASR segments by word timestamps. These are drafts, not verified lyrics.
chunks=[]
for seg in segments:
    words = [w for w in (seg.words or []) if w.word.strip() and w.start is not None and w.end is not None]
    if not words:
        continue
    batch=[]
    for word in words:
        if batch and (len(batch)>=14 or word.end-batch[0].start>9 or word.start-batch[-1].end>0.8):
            chunks.append(batch); batch=[]
        batch.append(word)
    if batch:
        chunks.append(batch)
if not chunks:
    raise SystemExit('Nenhuma frase reconhecida; os arquivos existentes não foram alterados.')
entries=[]
with tempfile.TemporaryDirectory(dir=song) as directory:
    out=pathlib.Path(directory)
    for i, chunk in enumerate(chunks,1):
        text=''.join(w.word for w in chunk).strip()
        words=re.findall(r"[A-Za-z]+(?:['’][A-Za-z]+)*|\d+",text)
        translation, word_data=translate(text, words)
        start=max(0,chunk[0].start-0.12)
        end=min(metadata['durationSeconds'],chunk[-1].end+0.15)
        name=f'{i:03}.mp3'
        subprocess.run(['ffmpeg','-v','error','-y','-ss',str(start),'-i',str(song/'audio.mp3'),'-t',str(max(0.05,end-start)),'-vn','-codec:a','libmp3lame','-b:a','128k',str(out/name)],check=True)
        entries.append({'id':f'{i:03}','order':i,'text':text,'translation':translation,'words':word_data,'audioPath':f'{base}/phrases/{name}','startSeconds':round(start,3),'endSeconds':round(end,3)})
        print(f'{i}: {start:.2f}s–{end:.2f}s')
    for old in (song/'phrases').glob('*.mp3'):
        if old.stem.isdigit(): old.unlink()
    for clip in out.glob('*.mp3'): shutil.move(str(clip),str(song/'phrases'/clip.name))
(song/'song.json').write_text(json.dumps({**metadata,'phrases':entries},ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(f'{len(entries)} trechos gerados. Revise letra, traduções e cortes antes de usar para avaliar pronúncia.')
