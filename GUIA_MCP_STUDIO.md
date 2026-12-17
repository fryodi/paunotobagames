# Guia — Conectar o MCP do Roblox Studio

Guia para qualquer pessoa (ou IA) colocar o MCP do Roblox Studio para funcionar e
usar o Studio por comando, em vez de clicar. Escrito em cima do que foi testado
nesta máquina em **16/12/2026**, com o servidor `robloxstudio-mcp 3.7.0`.

> Regra de ouro: são **duas peças** e as duas precisam estar de pé.
> 1. **Servidor MCP** (processo Node) escutando em `http://127.0.0.1:58741/mcp`.
> 2. **Plugin dentro do Studio** (`MCPPlugin.rbxmx`) conectando nesse servidor.
>
> Servidor no ar sem plugin = `{"instances":[]}`. Plugin sem servidor = plugin
> mostrando "offline". Não confunda os dois.

---

## 1. Como a coisa se encaixa

```
  Chat / IA (OpenCode, Claude Code, Cursor)
        │  HTTP + token
        ▼
  Servidor MCP  ──►  http://127.0.0.1:58741/mcp
        ▲
        │  WebSocket / HTTP local
        ▼
  Plugin MCPPlugin.rbxmx  (rodando dentro do Roblox Studio)
        │
        ▼
  DataModel do lugar aberto  (Workspace, ServerScriptService, ...)
```

O servidor não fala com o Studio por mágica: quem tem acesso ao DataModel é o
**plugin**, que roda em Luau dentro do Studio. Se o plugin não carregou, nenhuma
tool funciona, mesmo com o servidor saudável.

---

## 2. Onde cada arquivo mora

| Peça | Windows nativo | Linux com Wine/TuxBlox (esta máquina) |
|---|---|---|
| Servidor MCP | `%LOCALAPPDATA%\Roblox\mcp.bat` → `StudioMCP.exe` | mesmo caminho, dentro do prefixo: `/home/bali/.tuxblox/runtime/pfx/drive_c/users/bali/AppData/Local/Roblox/` |
| Token de acesso | `%USERPROFILE%\.robloxstudio-mcp\auth-token` | `/home/bali/.robloxstudio-mcp/auth-token` |
| Plugin (fonte) | `npm .../robloxstudio-mcp/studio-plugin/MCPPlugin.rbxmx` | `/home/bali/.npm/_npx/0969bd0ae5ba7ffb/node_modules/@chrrxs/robloxstudio-mcp/studio-plugin/MCPPlugin.rbxmx` |
| Plugin (destino) | `%LOCALAPPDATA%\Roblox\Plugins\MCPPlugin.rbxmx` | `/home/bali/.tuxblox/runtime/pfx/drive_c/users/bali/AppData/Local/Roblox/Plugins/` |

**O destino do plugin é sagrado.** O Studio lê exatamente o caminho declarado em
`GlobalSettings_13.xml`, na linha:

```xml
<QDir name="PluginsDir">C:/Users/bali/AppData/Local/Roblox/Plugins</QDir>
```

Para conferir na sua máquina:

```bash
grep -A1 "PluginsDir" "$LOCALAPPDATA/Roblox/GlobalSettings_13.xml"
# Linux/TuxBlox:
grep -A1 "PluginsDir" /home/bali/.tuxblox/roblox/GlobalSettings_13.xml
```

### ⚠️ As duas armadilhas que quebraram aqui

1. **Pasta de versão não serve.** Colocar o `.rbxmx` em
   `Versions/version-<hash>/Plugins/` funciona até o Studio se atualizar — a
   atualização troca a pasta `version-<hash>` inteira e o plugin desaparece. Foi
   exatamente o que aconteceu: o Studio pulou para `version-9b2d1d8c74404035` e a
   pasta `Plugins` dela ficou só com `Qt5`.
2. **No Linux, o npm instala no lugar errado.** O `--auto-install-plugin` do
   pacote não conhece TuxBlox/Wine, então ele cai no fallback
   `~/Documents/Roblox/Plugins`. O Studio nunca lê essa pasta. Resultado:
   "plugin instalado" e `instances: []` para sempre.

Solução permanente: copiar à mão para o `PluginsDir` real (seção 4) ou exportar
`MCP_PLUGINS_DIR` antes de subir o servidor.

---

## 3. Configuração do lado do chat (cliente MCP)

### 3.1 Windows nativo — o formato que o fornecedor publica

```json
{
  "mcpServers": {
    "Roblox_Studio": {
      "command": "cmd.exe",
      "args": ["/c", "cd /d %LOCALAPPDATA%\\Roblox && .\\mcp.bat"]
    }
  }
}
```

Isso é **stdio**: o chat sobe o `mcp.bat` e conversa por stdin/stdout. Válido para
Claude Desktop, Claude Code, Cursor e qualquer cliente que aceite `mcpServers`.
Se o seu cliente usa outro nome de chave (`mcp.servers` no OpenCode, por
exemplo), o conteúdo é o mesmo — só muda o empacotamento.

### 3.2 Linux com Wine/TuxBlox — HTTP com token (o que está em uso aqui)

Neste ambiente o servidor roda como processo separado e o chat fala HTTP. Em
`~/.config/opencode/opencode.json`:

```json
{
  "mcp": {
    "servers": {
      "Roblox_Studio": {
        "type": "remote",
        "url": "http://127.0.0.1:58741/mcp",
        "oauth": false,
        "headers": {
          "X-MCP-Auth": "<conteudo de ~/.robloxstudio-mcp/auth-token>"
        }
      }
    }
  }
}
```

Pegue o token assim (nunca invente, nunca versione):

```bash
cat ~/.robloxstudio-mcp/auth-token
```

O servidor aceita duas formas de header:

```
X-MCP-Auth: <token>
Authorization: Bearer <token>
```

### 3.3 Alternativa para Linux/Wine sem processo separado

```json
{
  "mcpServers": {
    "Roblox_Studio": {
      "command": "npx",
      "args": ["-y", "@chrrxs/robloxstudio-mcp@3.7.0", "--auto-install-plugin"],
      "env": {
        "MCP_PLUGINS_DIR": "/home/<voce>/.tuxblox/runtime/pfx/drive_c/users/<voce>/AppData/Local/Roblox/Plugins"
      }
    }
  }
}
```

O `MCP_PLUGINS_DIR` corrige justamente o item 2 das armadilhas.

---

## 4. Instalar o plugin (o passo que falta sempre)

```bash
# 1. Ache o rbxmx que veio com o pacote
find ~ -name "MCPPlugin.rbxmx" 2>/dev/null | head

# 2. Descubra o PluginsDir real
grep -o 'PluginsDir">[^<]*' /home/bali/.tuxblox/roblox/GlobalSettings_13.xml

# 3. Copie para lá (Linux/TuxBlox)
DEST=/home/bali/.tuxblox/runtime/pfx/drive_c/users/bali/AppData/Local/Roblox/Plugins
mkdir -p "$DEST"
cp /caminho/do/MCPPlugin.rbxmx "$DEST/"
ls -la "$DEST"   # tem que aparecer MCPPlugin.rbxmx
```

Windows nativo:

```bat
copy "%LOCALAPPDATA%\..\..\caminho\MCPPlugin.rbxmx" "%LOCALAPPDATA%\Roblox\Plugins\"
```

**Depois de copiar, o Studio precisa reiniciar.** O Studio carrega plugins locais
uma única vez, no boot (`ReloadLocalPluginsOnChange` está `false` por padrão).
Copiar com o Studio aberto não faz nada.

---

## 5. Verificar se conectou (não confie na aparência)

### Passo 1 — o servidor está vivo?

```bash
TOKEN=$(cat ~/.robloxstudio-mcp/auth-token)
curl -s -X POST http://127.0.0.1:58741/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -H "X-MCP-Auth: $TOKEN" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2024-11-05","capabilities":{},"clientInfo":{"name":"check","version":"1"}}}'
```

Resposta esperada (é isso que aparece quando está tudo certo no servidor):

```
event: message
data: {"result":{"protocolVersion":"2024-11-05","capabilities":{...},
"serverInfo":{"name":"robloxstudio-mcp","version":"3.7.0"}, ...}}
```

Se voltar `{"error":"unauthorized"}` → token errado ou ausente. A mensagem do
próprio servidor diz onde está o arquivo do token.

Se voltar `Connection refused` → servidor não está rodando. Suba com:

```bash
cd "$LOCALAPPDATA/Roblox" && ./mcp.bat      # Windows
# Linux/TuxBlox:
cd /home/bali/.tuxblox/runtime/pfx/drive_c/users/bali/AppData/Local/Roblox && wine cmd /c mcp.bat
```

### Passo 2 — o Studio está conectado?

Chame a tool `get_connected_instances`:

| Resposta | Significado | O que fazer |
|---|---|---|
| `{"instances":[{...}],"multiplayerGroups":[]}` | ✅ conectado | pode usar tudo |
| `{"instances":[],"multiplayerGroups":[]}` | servidor ok, **plugin não carregou** | seção 4 + reiniciar Studio |
| erro de conexão | servidor fora | subir o `mcp.bat` |

### Passo 3 — teste real

```lua
-- pela tool execute_luau
return #game:GetDescendants()
```

Se retornar um número, o caminho todo está funcionando de ponta a ponta.

---

## 6. Diagnóstico rápido (tabela de sintomas)

| Sintoma | Causa provável | Correção |
|---|---|---|
| `instances: []` | plugin ausente ou Studio não reiniciado | copiar para `PluginsDir` + reiniciar |
| `instances: []` depois de atualizar o Studio | plugin estava na pasta `version-<hash>` | reinstalar em `AppData\Local\Roblox\Plugins` |
| Plugin aparece mas não conecta | porta ocupada por outro processo | `ss -tlnp \| grep 58741` e matar duplicados |
| `unauthorized` | header ausente/token antigo | reler `~/.robloxstudio-mcp/auth-token` |
| Vários `node ... robloxstudio-mcp` rodando | cada chat abriu o seu | manter um só, ou aceitar: só um segura a porta 58741 |
| Tools aparecem no chat mas toda chamada falha | plugin carregou em outro Studio/janela | `get_connected_instances` e passar `instance_id` |
| `MCPPlugin.rbxmx` não aparece em Plugins | caminho errado (`~/Documents/Roblox/Plugins` no Linux) | usar o `PluginsDir` do `GlobalSettings_13.xml` |

---

## 7. Checklist para um chat novo (copiar e seguir)

```
[ ] 1. Servidor no ar?      curl .../mcp com token → serverInfo 3.7.0
[ ] 2. Token correto?       cat ~/.robloxstudio-mcp/auth-token
[ ] 3. Plugin no lugar?     ls "$PLUGINS_DIR/MCPPlugin.rbxmx"
[ ] 4. Studio reiniciado depois de copiar o plugin?
[ ] 5. get_connected_instances → 1 instância?
[ ] 6. Teste final          execute_luau retornando valor
```

Só depois do item 5 vale a pena pedir para a IA "mexer no jogo". Antes disso ela
não tem acesso a nada e vai inventar.

---

## 8. Estado desta máquina em 16/12/2026

Verificado de fato:

- ✅ Servidor respondendo: `robloxstudio-mcp 3.7.0` em `127.0.0.1:58741`
  (PID 15851), token batendo com o configurado no OpenCode.
- ✅ `MCPPlugin.rbxmx` copiado para
  `/home/bali/.tuxblox/runtime/pfx/drive_c/users/bali/AppData/Local/Roblox/Plugins/`
  (3.942.238 bytes).
- ❌ `get_connected_instances` → `{"instances":[]}`. Falta reiniciar o Studio
  para carregar o plugin. **Sem reiniciar, nenhuma tool de mundo funciona.**

Pendência registrada em `PENDENCIAS.md`.
