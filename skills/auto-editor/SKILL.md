---
name: auto-editor
description: >
  Edição automática de vídeo com pipeline completo: decupagem agressiva (remove silêncios,
  fillers, gaguejos, repetições semânticas), J-cut 0.5s cinematográfico, zoom 125% alternado,
  e legendas automáticas. Funciona com qualquer vídeo de talking head.
  Trigger: "edita esse video", "edit video", "decupar", "auto edit", "edição automática",
  "cortar silêncios", "legendar vídeo", "add captions", "/auto-editor".
---

# Auto Editor — Pipeline Completo de Edição de Vídeo

Edição automática profissional para vídeos de talking head. Um comando, vídeo pronto.

## Requisitos

- **FFmpeg** instalado e no PATH
- **Python 3.8+** com `openai-whisper` instalado (`pip install openai-whisper`)
- Fonte **Montserrat Bold** (baixa automaticamente se não encontrar)

## Uso

```
/auto-editor <caminho-do-video>
/auto-editor <caminho-do-video> --lang es
/auto-editor <caminho-do-video> --no-captions
/auto-editor <caminho-do-video> --no-jcut
```

## Pipeline Completo

### Etapa 1: Probe do Vídeo
Detectar resolução, rotação (iPhone), duração, codec.
```
ffprobe -v quiet -print_format json -show_format -show_streams <video>
```
IMPORTANTE: vídeos iPhone têm rotation=90 no side_data. A resolução REAL após auto-rotação inverte W e H.

### Etapa 2: Extrair Áudio + Detectar Silêncios (paralelo)
```bash
# Extrair audio
ffmpeg -i <video> -vn -acodec libmp3lame -ar 16000 -ac 1 -q:a 4 <audio.mp3>

# Detectar silêncios
ffmpeg -i <video> -af silencedetect=noise=-28dB:d=0.3 -f null -
```

### Etapa 3: Transcrever com Whisper
```python
import whisper
model = whisper.load_model('medium')  # ou 'small' pra ser mais rápido
result = model.transcribe(audio_path, language=LANG, word_timestamps=True)
```
Salvar palavras com timestamps em JSON.

### Etapa 4: Decupagem Agressiva
Processar em Python. Remover:

| Tipo | Detecção | Threshold |
|------|----------|-----------|
| **Silêncios** | silencedetect output | noise=-28dB, d=0.3, padding=0.03s |
| **Fillers** | word match | uh, uhm, hm, tipo, né, então, assim, basicamente, enfim, bueno, este, o sea |
| **Gaguejos** | palavras consecutivas idênticas | manter última ocorrência |
| **False starts** | fala < 1.5s entre dois silêncios | remover tudo |
| **Repetições semânticas** | SequenceMatcher ratio > 0.35 OU content word overlap > 40% | manter última versão |

Gerar lista de segmentos "keep" (start, end) com duração mínima de 0.5s.

### Etapa 5: Montar com J-Cut + Zoom Alternado

**Parâmetros:**
- J-CUT: 0.5s (áudio da próxima cena entra antes do vídeo)
- ZOOM: 125% (crop proporcional ao aspect ratio do vídeo)
- Primeiro segmento: sempre ZOOM + fade-in 0.5s

**Resolução do Zoom (calcular baseado no vídeo):**
```python
W, H = real_width, real_height  # APÓS rotação
cw = int(W / 1.25) // 2 * 2
ch = int(H / 1.25) // 2 * 2
cx = (W - cw) // 2
cy = int((H - ch) * 0.35)  # raised pra talking head
ZOOM = f"crop={cw}:{ch}:{cx}:{cy},scale={W}:{H}"
```

**J-Cut — Implementação em Duas Camadas:**

O J-cut cria transições cinematográficas onde o áudio da próxima cena começa 0.5s antes do vídeo trocar.

**Camada 1 (Base):** Video + áudio concat combinado (v=1:a=1), cada segmento estendido +0.5s no final.
- Segmentos que RECEBEM J-cut: trim começa 0.5s depois (pula o que já foi ouvido no overlay)
- Segmentos que ENVIAM J-cut: estendem 0.5s + fade-out no áudio
- Só aplicar J-cut quando o próximo segmento > 1.5s

**Camada 2 (Overlay):** Áudio de 0.5s do início da próxima cena, posicionado com `adelay` no ponto exato da transição.
- fade-in de 0.2s
- volume 1.5x (pra ser audível sobre o fade-out da cena atual)

**Mix final:** `amix=inputs=N:duration=first:dropout_transition=0:normalize=0`

**Zoom alternado:** segmentos pares = ZOOM, ímpares = NORMAL (ou vice-versa). Primeiro segmento sempre ZOOM.

### Etapa 6: Legendas Automáticas (opcional)

1. Transcrever o vídeo EDITADO (timestamps novos)
2. Agrupar palavras: max 5 por grupo, split em pausas > 0.5s
3. Gerar ASS no estilo Core:
   - Fonte: Montserrat Bold, tamanho 48
   - Cor: Amarelo #FFCC00 (ASS: &H0000CCFF)
   - Outline: 3px preto
   - Posição: MarginV=820 (um pouco abaixo do centro)
   - Alignment: 2 (bottom center)
4. Baixar Montserrat Bold se não existir
5. Queimar com: `ffmpeg -i <video> -vf "ass=<subs>.ass:fontsdir=<fonts>" ...`

### Etapa 7: Renderizar

```bash
ffmpeg -i <input> -filter_complex_script <filter.txt> \
  -map "[outv]" -map "[outa]" \
  -c:v libx264 -preset fast -crf 18 \
  -c:a aac -b:a 192k \
  -movflags +faststart \
  <output.mp4> -y
```

## Output

Reportar ao usuário:
```
Auto Editor concluído!
- Original: X:XX (XXs) | XX MB
- Editado:  X:XX (XXs) | XX MB  
- Removido: XX% (silêncios, fillers, repetições)
- J-cuts: N transições de 0.5s
- Legendas: N grupos (idioma: XX)
- Arquivo: <caminho>
```

## Idiomas Suportados

O idioma é auto-detectado pelo Whisper, mas pode ser forçado com `--lang`:
- pt (português), es (español), en (english), fr, de, it, ja, ko, zh, etc.

## Troubleshooting

- **Vídeo iPhone com dimensões erradas:** Checar `side_data_list` → `rotation`. Se rotation=90, inverter W/H.
- **Crop "too big":** Dimensões do crop são para APÓS auto-rotação, não as dimensões raw.
- **J-cut com áudio duplicado:** O próximo segmento DEVE começar com trim +0.5s (pular o que o overlay já tocou).
- **Legendas desincronizadas:** Sempre transcrever o vídeo EDITADO, não o original.
