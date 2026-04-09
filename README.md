# Auto Editor

Pipeline automático de edição de vídeo para Claude Code. Um comando, vídeo pronto.

## O que faz

Pega um vídeo de talking head e entrega editado profissionalmente:

1. **Decupagem agressiva** — remove silêncios, "uh/hm/tipo/né", gaguejos, repetições semânticas
2. **J-cut 0.5s** — áudio da próxima cena entra meio segundo antes do vídeo (transição cinematográfica)
3. **Zoom 125% alternado** — alterna entre zoom e normal a cada corte (dinâmico)
4. **Legendas automáticas** — Montserrat Bold amarelo, posicionadas abaixo do centro

## Requisitos

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code)
- [FFmpeg](https://ffmpeg.org/download.html) no PATH
- Python 3.8+ com [openai-whisper](https://github.com/openai/whisper): `pip install openai-whisper`

## Instalação

```bash
git clone <repo-url> auto-editor
cd auto-editor
bash install.sh
```

## Uso

No Claude Code, diga:

```
/auto-editor C:\caminho\do\video.mp4
```

Ou simplesmente:

```
edita esse vídeo: C:\caminho\do\video.mp4
```

### Opções

- `--lang es` — forçar idioma (auto-detecta por padrão)
- `--no-captions` — pular legendas
- `--no-jcut` — corte direto sem J-cut

## Exemplo

**Antes:** vídeo de 1:37 com silêncios, hesitações e repetições
**Depois:** vídeo de 0:46 limpo, com J-cuts, zoom alternado e legendas

## Desinstalar

```bash
bash install.sh --uninstall
```

## Créditos

Criado por Matheus @ Core Educação com Claude Code.
