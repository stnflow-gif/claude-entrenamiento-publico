# Entrenamiento de Claude Code (versión pública)

Instrucciones globales, ajustes y skills para dejar Claude Code (en VS Code) como lo uso.

**No trae claves, memorias ni datos de clientes.** Eso está solo en la versión privada.

## Instalar

```powershell
git clone https://github.com/stnflow-gif/claude-entrenamiento-publico
cd claude-entrenamiento-publico
powershell -ExecutionPolicy Bypass -File instalar.ps1
```

Después cerrá VS Code, volvé a abrirlo e iniciá sesión en Claude Code. Los plugins de `plugins.md` vienen con la cuenta; revisalos con `/plugin`. La skill `watch` necesita `winget install yt-dlp.yt-dlp yt-dlp.FFmpeg`.

## Qué trae

- `claude/CLAUDE.md`: instrucciones globales.
- `claude/settings.json`: modelo, esfuerzo y avisos, sin claves.
- `skills/`: awwwards, motion, css-animation, css-animation-skill, creative-excellence (genjutsu), ship-page, watch.
- `extras/gsap/`: GSAP, va a `Desktop\tipicos\gsap`.

## Skills que no están acá (instalarlas desde su repo)

Son de terceros y no traen licencia para copiarlas. En la PC nueva, pedile a Claude: "instalá esta skill: <link>".

- content-principles: https://github.com/aiwithremy/content-principles
- insforge, insforge-cli, insforge-debug, insforge-integrations: https://github.com/insforge/agent-skills
- remotion-best-practices: https://github.com/remotion-dev/skills
- find-skills: https://github.com/vercel-labs/skills
- docx: ya viene con la cuenta (`anthropic-skills:docx`).

## Memorias y aprendizajes

Están en el repo privado. Para bajarlo:

```powershell
winget install GitHub.cli
gh auth login
gh repo clone stnflow-gif/claude-entrenamiento
cd claude-entrenamiento
powershell -ExecutionPolicy Bypass -File instalar.ps1
```
