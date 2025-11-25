# Guia de Execução - Tarefa 1: Servidor de Autenticação OAuth2

Este guia explica como configurar e executar o servidor de autenticação OAuth2 do zero.

## Pré-requisitos

- PostgreSQL instalado e rodando
- Java instalado
- Maven instalado

## Executar Tudo (Recomendado)

Execute um único script que faz tudo automaticamente:

```powershell
powershell -ExecutionPolicy Bypass -File executar_servidor_auth.ps1
```

**O que este script faz:**
1. Verifica se o PostgreSQL está disponível
2. Configura o banco de dados (cria banco, tabelas e dados de teste)
3. Verifica a configuração
4. Executa o servidor Spring Boot em terminal separado
5. Aguarda o servidor iniciar
6. Testa automaticamente a obtenção de token OAuth2
7. Valida o token obtido
8. Mostra os resultados finais

**Durante a execução:**
- A senha do PostgreSQL está pré-configurada (Pedro345)
- O servidor será iniciado automaticamente
- Aguarde a mensagem: `Started AuthServerApplication`

**Para parar o servidor:** Pressione `Ctrl+C` no terminal do servidor

## Teste Automático

O script **testa automaticamente** o servidor após iniciar! Você verá:
- Token OAuth2 obtido com sucesso
- Detalhes do token (access_token, refresh_token, etc.)
- Validação do token

## Teste Manual (Opcional)

Se quiser testar manualmente em outro terminal:

```powershell
$body = @{
    grant_type = "password"
    username = "teste"
    password = "123456"
}

$credentials = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("teste:123456"))
$headers = @{
    "Authorization" = "Basic $credentials"
    "Content-Type" = "application/x-www-form-urlencoded"
}

$response = Invoke-RestMethod -Uri "http://localhost:8082/auth-server/oauth/token" `
    -Method POST `
    -Headers $headers `
    -Body $body

$response | ConvertTo-Json
```

**Resultado esperado:**
```json
{
  "access_token": "um-token-aqui",
  "token_type": "bearer",
  "refresh_token": "um-refresh-token-aqui",
  "expires_in": 15552000,
  "scope": "read write"
}
```

## Credenciais de Teste

Após a configuração, você terá:

**Cliente OAuth:**
- client_id: `teste`
- client_secret: `123456`

**Usuário:**
- login: `teste`
- password: `123456`
- roles: `admin`

## Configuração

### Senha do Banco de Dados

A senha do PostgreSQL está configurada em:
- `src/main/resources/application.yml`
- `application.yml` (raiz)

**Senha atual:** `Pedro345`

Se sua senha for diferente, edite ambos os arquivos ou altere a linha 59 do script `executar_servidor_auth.ps1`.

### Porta do Servidor

O servidor roda na porta **8082** por padrão.

## Resultados

O script faz tudo automaticamente e mostra os resultados na tela final:
1. Banco de dados configurado
2. Servidor iniciado com sucesso
3. Token OAuth2 obtido e validado
4. Detalhes completos do token

## Solução de Problemas

### Erro: "Error starting ApplicationContext"
- Verifique se a senha do banco está correta nos arquivos `application.yml`
- Verifique se o PostgreSQL está rodando
- Verifique se o banco `auth` existe

### Erro: "Port 8082 is already in use"
- Pare o processo que está usando a porta 8082
- Ou altere a porta no `application.yml`

### Erro de compatibilidade Java 25
- Os argumentos JVM já estão configurados no `pom.xml`
- Se ainda der erro, use Java 8, 11 ou 17

### Erro ao obter token (401 Unauthorized)
- Verifique se os dados de teste foram inseridos no banco
- Aguarde alguns segundos após o servidor iniciar
- O script tenta automaticamente até 5 vezes

## Arquivos Essenciais

- `executar_servidor_auth.ps1` - Script único que faz tudo (configurar e executar)
- `README.md` - Documentação original do projeto
- `sql/*.sql` - Scripts SQL para configuração do banco

