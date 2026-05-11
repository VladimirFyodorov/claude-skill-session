---
name: session
description: Справочник по запуску локальных AI-агентов (Claude Code CLI + Codex CLI) через Ollama. Описывает рабочие команды, режимы запуска, MCP, Skills, контекст, сравнение агентов и известные ограничения.
---

# SKILL: /session

**Назначение**: документ-справочник с кратким индексом команд и режимов. Описывает, как правильно запускать Claude Code и Codex с локальной моделью через Ollama.

> Этот файл — quick-reference для запуска Claude Code и Codex с локальными моделями.

> Верифицировано на: `qwen3.5:9b` через Ollama, macOS, Claude Code 2.1.116

---

## Preconditions (общие для всех агентов)

```bash
# 1. Ollama запущен
ollama serve  # если не запущен

# 2. Модель загружена
ollama list | grep qwen3.5  # должна быть qwen3.5:9b

# 3. API доступен
curl -s http://localhost:11434/api/version  # → {"version":"..."}
```

---

## Claude Code CLI с локальной моделью

### Рабочие команды

**Рекомендованный способ (работает везде, в т.ч. из Claude Desktop):**

```bash
cd /path/to/repo && \
ANTHROPIC_BASE_URL=http://localhost:11434 ANTHROPIC_API_KEY=ollama \
  claude \
  --bare \
  --model qwen3.5:9b \
  --no-session-persistence \
  --permission-mode bypassPermissions \
  -p "prompt"
```

**Через ollama launch (эквивалент, немного короче):**

```bash
cd /path/to/repo && \
ollama launch claude --model qwen3.5:9b -- \
  --bare \
  --permission-mode bypassPermissions \
  -p "prompt"
```

### Обязательные флаги

| Флаг                                        | Зачем                                                                                                                                                              |
| ------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `--bare`                                    | Отключает OAuth/keychain/Desktop provider. Только `ANTHROPIC_API_KEY` из env. Без него из Claude Desktop окружения запрос уходит на Anthropic API, а не на Ollama. |
| `--permission-mode bypassPermissions`       | В non-interactive (`-p`) режиме `auto` вызывает `permission_denials` и инструменты не выполняются. Модель при этом галлюцинирует успех.                            |
| `ANTHROPIC_BASE_URL=http://localhost:11434` | Маршрутизирует Claude Code на Ollama Anthropic-совместимый API.                                                                                                    |
| `ANTHROPIC_API_KEY=ollama`                  | Любое ненастоящее значение — Ollama не проверяет ключ.                                                                                                             |

### Режимы запуска Claude

| Режим                      | Флаги                                                              | Описание                                                                                                                    |
| -------------------------- | ------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------- |
| Single-prompt              | `-p "prompt"` + `--no-session-persistence`                         | Один вопрос → один ответ → выход. Самый надёжный.                                                                           |
| Interactive (terminal)     | (без `-p`)                                                         | Сессия в терминале с многоходовым диалогом.                                                                                 |
| Stream-JSON (programmatic) | `--input-format stream-json --output-format stream-json --verbose` | Программный multi-turn. **Требует `--verbose`**. Каждая JSON-строка на stdin = отдельный turn. Верифицирован (Iteration 7). |

**Multi-turn stream-json пример**:

```bash
printf '{"type":"user","message":{"role":"user","content":"What is 2+2?"}}\n{"type":"user","message":{"role":"user","content":"Multiply that by 3"}}\n' | \
ANTHROPIC_BASE_URL=http://localhost:11434 ANTHROPIC_API_KEY=ollama \
  claude --bare --model qwen3.5:9b --no-session-persistence \
  --permission-mode bypassPermissions \
  --input-format stream-json --output-format stream-json --verbose
```

Результат: Turn 1 → "4", Turn 2 → "12" (контекст сохранён).

### Инструменты (верифицированы 5×5, qwen3.5:9b)

| Tool     | Надёжность | Примечание                                                                          |
| -------- | ---------- | ----------------------------------------------------------------------------------- |
| Write    | 5/5 ✅     | Создаёт файлы без ошибок                                                            |
| Read     | 5/5 ✅     | Prompt-зависимость: "how many lines" → неверный счёт; с уникальным маркером — точно |
| Bash     | 5/5 ✅     |                                                                                     |
| Edit     | 3/3 ✅     |                                                                                     |
| WebFetch | 1/1 ✅     |                                                                                     |

### Skills (slash-commands) с локальной моделью

```bash
# Skills работают в --bare режиме (источник: `claude --help`)
# НО: CLAUDE.md auto-discovery отключён в --bare
# Нужно явно подгрузить контекст:

ANTHROPIC_BASE_URL=http://localhost:11434 ANTHROPIC_API_KEY=ollama \
  claude --bare --model qwen3.5:9b \
  --permission-mode bypassPermissions \
  --add-dir /path/to/repo \
  -p "/qa-plan task-slug=foo ..."
```

**Важно**: навык `/skill-name` резолвится через `.claude/skills/<skill-name>/SKILL.md`. При `--bare` `CLAUDE.md` не читается автоматически — нужен `--add-dir <repo-root>`.

### MCP с локальной моделью

MCP-серверы (например Playwright) нужно передавать **явно** через `--mcp-config`:

```bash
# Playwright MCP (headed):
ANTHROPIC_BASE_URL=http://localhost:11434 ANTHROPIC_API_KEY=ollama \
  claude --bare --model qwen3.5:9b \
  --permission-mode bypassPermissions \
  --mcp-config ~/.claude/playwright-mcp.json \
  -p "prompt"
```

MCP-конфиги в репозитории:

- `~/.claude/.mcp.json` — глобальный (playwright headless)
- `~/.claude/playwright-mcp.json` — headed Playwright

С флагом `--strict-mcp-config` загружаются только явно указанные серверы (без глобального `.mcp.json`).

**Ограничение (верифицировано, Iteration 5)**: `--bare` + `-p` режим **не запускает MCP server subprocess**. Флаг `--mcp-config` читается, но процесс `@playwright/mcp` не форкается. Подтверждено через `ps aux`. Для MCP нужен интерактивный режим (без `-p`), где MCP subsystem инициализируется полноценно.

### Контекстное окно

| Параметр       | Значение                                                                        |
| -------------- | ------------------------------------------------------------------------------- |
| Model          | qwen3.5:9b                                                                      |
| Context length | **262 144 токенов** (262K)                                                      |
| Vision         | ❌ Не поддерживается (несмотря на наличие vision.embedding_length в метаданных) |

### Известные проблемы (root causes)

| Симптом                                 | Причина                                                                      | Решение                                                                                             |
| --------------------------------------- | ---------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| Файлы не создаются из Claude Desktop    | P1: `CLAUDE_CODE_PROVIDER_MANAGED_BY_HOST=1` маршрутизирует на Anthropic API | Добавить `--bare`                                                                                   |
| Файлы не создаются, модель говорит "OK" | P2: `--permission-mode auto` → `permission_denials` в non-interactive        | Использовать `bypassPermissions`                                                                    |
| XML вместо tool_use в ответе            | P3: `tool_choice:auto` у qwen3.5:9b                                          | Не проблема для claude CLI (он сам управляет форматом); может быть проблемой при прямых API вызовах |
| `env -i claude` выходит без вывода      | Keychain недоступен без env                                                  | Добавить `--bare` + задать `ANTHROPIC_API_KEY`                                                      |

---

## Codex CLI с локальной моделью

### Рабочая команда

```bash
codex exec --oss --local-provider ollama -m qwen3.5:9b \
  -s workspace-write \
  "prompt"
```

### Флаги

| Флаг                                         | Зачем                                                                                        |
| -------------------------------------------- | -------------------------------------------------------------------------------------------- |
| `--oss`                                      | Включает режим open-source провайдера                                                        |
| `--local-provider ollama`                    | Указывает Ollama как бэкенд                                                                  |
| `-m qwen3.5:9b`                              | Указывает модель. **Важно**: без `-m` codex скачивает свою модель (`gpt-oss:20b`, 12.85 GB)! |
| `-s workspace-write`                         | Sandbox с доступом на запись в рабочую директорию                                            |
| `--dangerously-bypass-approvals-and-sandbox` | Полный обход sandbox (аналог bypassPermissions у claude)                                     |

### ⚠️ Критично: Codex OSS скачивает собственную модель

По умолчанию `codex exec --oss` скачивает `gpt-oss:20b` (12.85 GB), **игнорируя** уже установленные модели. Всегда указывай `-m qwen3.5:9b` чтобы использовать существующую модель.

### Режимы запуска Codex

| Режим                  | Команда                          | Описание                                                          |
| ---------------------- | -------------------------------- | ----------------------------------------------------------------- |
| Non-interactive (exec) | `codex exec "prompt"`            | Один prompt → выполнение → выход. Рекомендован для автоматизации. |
| Interactive            | `codex "prompt"` или `codex`     | TUI-интерфейс с диалогом                                          |
| С JSON output          | `codex exec --json "prompt"`     | Вывод событий как JSONL                                           |
| С сохранением ответа   | `codex exec -o last.md "prompt"` | Последнее сообщение агента → файл                                 |

### MCP у Codex

Codex читает MCP конфиг из `~/.codex/config.toml`:

```toml
[mcp_servers.playwright_1]
command = "npx"
args = ["@playwright/mcp@latest", "--user-data-dir", "/path/.mcp-profile"]
```

**Ограничение (верифицировано, Iteration 5)**: qwen3.5:9b галлюцинирует MCP tool calls — описывает результат (скриншот сохранён) без реального выполнения. Файлы не создаются.

---

## Claude vs Codex: сравнение для локальной модели (qwen3.5:9b)

Верифицировано в тестировании.

| Параметр                               | Claude Code CLI                             | Codex CLI                                                      |
| -------------------------------------- | ------------------------------------------- | -------------------------------------------------------------- |
| Команда                                | `claude --bare --model qwen3.5:9b -p "..."` | `codex exec --oss --local-provider ollama -m qwen3.5:9b "..."` |
| Использует существующую модель         | ✅ да                                       | ✅ да (если указать `-m`)                                      |
| **Tool reliability (Write/Read/Bash)** | **3/3 ✅** (5/5 per tool в iter-2)          | **0/3 ❌** (галлюцинации)                                      |
| Skills (slash)                         | ✅ с `--add-dir`                            | ❌ нет slash-skills                                            |
| MCP                                    | ❌ не работает в `-p` режиме                | ❌ галлюцинации                                                |
| Контекст проекта (CLAUDE.md)           | Вручную через `--add-dir` в `--bare`        | Автоматически (читает `AGENTS.md`)                             |
| Multi-turn                             | ✅ stream-json (с `--verbose`)              | TUI + `codex exec`                                             |
| Latency (с tool use)                   | ~22–33s                                     | N/A (tool use не работает)                                     |
| Сохранение сессии                      | `--no-session-persistence` выключает        | `--ephemeral` выключает                                        |
| **Рекомендация**                       | **✅ Использовать для автоматизации**       | ❌ Не использовать с qwen3.5:9b                                |

---

## Связанные ресурсы

- [Ollama](https://ollama.ai) — запуск локальных LLM
- [Claude Code CLI](https://code.claude.com) — официальная документация
- [Codex CLI](https://github.com/openai/codex) — CLI агент с открытым исходным кодом
