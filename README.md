# claude-skill-session

> Справочник по запуску Claude Code CLI и Codex CLI с локальными моделями через Ollama

[Claude Code](https://code.claude.com) skill для работы с локальными AI-агентами (qwen3.5:9b и другие модели через Ollama).

## Установка

```bash
git clone https://github.com/VladimirFyodorov/claude-skill-session ~/.claude/skills/session
```

Или с помощью install.sh:

```bash
git clone https://github.com/VladimirFyodorov/claude-skill-session /tmp/claude-skill-session
bash /tmp/claude-skill-session/install.sh
```

## Использование

Открой Claude Code и введи:

```
/session
```

## Что включено

- Рабочие команды Claude Code CLI с `--bare` + Ollama
- Обязательные флаги и объяснение каждого
- Режимы запуска: single-prompt, interactive, stream-JSON multi-turn
- Таблица надёжности инструментов (Write/Read/Bash/Edit/WebFetch)
- Ограничения MCP в `-p` режиме
- Команды и ограничения Codex CLI
- Сравнение Claude vs Codex для qwen3.5:9b

## Требования

- [Claude Code](https://code.claude.com) CLI
- [Ollama](https://ollama.ai) с qwen3.5:9b (или другой совместимой моделью)

## License

MIT — см. [LICENSE](LICENSE)
