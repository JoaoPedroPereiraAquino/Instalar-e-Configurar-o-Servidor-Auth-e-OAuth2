# Instalar e Configurar o Servidor Auth e OAuth2

Este projeto contém a solução completa para duas tarefas relacionadas à configuração e uso de um servidor de autenticação OAuth2.

## Estrutura do Projeto

O projeto está organizado em duas tarefas principais:

### Tarefa 1: Configurar e Executar Servidor de Autenticação OAuth2

**Objetivo:** Configurar o banco de dados PostgreSQL, criar as tabelas OAuth2 necessárias e executar o servidor de autenticação.

**Script:** `executar_servidor_auth.ps1`

**Documentação:** `EXECUTAR_SERVIDOR_AUTH.md`

**O que esta tarefa faz:**
- Verifica se o PostgreSQL está disponível
- Cria o banco de dados `auth`
- Cria todas as tabelas OAuth2 necessárias
- Insere dados de teste (cliente OAuth e usuário)
- Inicia o servidor Spring Boot na porta 8082
- Testa automaticamente a obtenção de token OAuth2
- Valida o token obtido

**Como executar:**
```powershell
powershell -ExecutionPolicy Bypass -File executar_servidor_auth.ps1
```

**Pré-requisitos:**
- PostgreSQL instalado e rodando
- Java instalado
- Maven instalado

**Credenciais de teste criadas:**
- Cliente OAuth: `teste` / `123456`
- Usuário: `teste` / `123456`
- Servidor disponível em: `http://localhost:8082/auth-server`

---

### Tarefa 2: Configurar Backend para Usar OAuth2

**Objetivo:** Criar arquivos de configuração para integrar um backend Spring Boot com o servidor de autenticação OAuth2.

**Script:** `configurar_backend_oauth2.ps1`

**Documentação:** `GUIA_BACKEND_OAUTH2.md`

**O que esta tarefa faz:**
- Verifica se o servidor de autenticação está rodando
- Obtém um token OAuth2 de teste
- Cria arquivos de configuração para backend Spring Boot
- Valida o token obtido
- Fornece instruções de integração

**Como executar:**
```powershell
powershell -ExecutionPolicy Bypass -File configurar_backend_oauth2.ps1
```

**IMPORTANTE:** Esta tarefa requer que a Tarefa 1 tenha sido executada primeiro, pois o servidor de autenticação precisa estar rodando.

**Arquivos criados:**
- `backend-oauth2-config/application-backend.yml` - Configuração Spring Boot
- `backend-oauth2-config/SecurityConfig.java` - Configuração de segurança
- `backend-oauth2-config/dependencies-pom.xml` - Dependências Maven
- `backend-oauth2-config/ProtectedController.java` - Exemplo de controller protegido

---

## Ordem de Execução

Execute as tarefas na seguinte ordem:

1. **Primeiro:** Execute `executar_servidor_auth.ps1` (Tarefa 1)
2. **Depois:** Execute `configurar_backend_oauth2.ps1` (Tarefa 2)

A Tarefa 2 depende da Tarefa 1 estar completa e o servidor estar rodando.

---

## Configuração do Banco de Dados

### Senha do PostgreSQL

A senha do PostgreSQL está pré-configurada como `Pedro345` nos scripts. Se sua senha for diferente:

1. Edite o arquivo `executar_servidor_auth.ps1` na linha que contém `$PostgresPassword = "Pedro345"`
2. Edite os arquivos `application.yml` (raiz e `src/main/resources/application.yml`)

### Scripts SQL

Os scripts SQL estão localizados na pasta `sql/`:

- `01_create_database.sql` - Cria o banco de dados `auth` e extensão `pgcrypto`
- `02_create_tables.sql` - Cria todas as tabelas OAuth2 e `user_auth`
- `03_insert_test_data.sql` - Insere cliente OAuth e usuário de teste

---

## Schema do Banco de Dados

O projeto utiliza as seguintes tabelas OAuth2:

- `oauth_access_token` - Tokens de acesso
- `oauth_approvals` - Aprovações de escopo
- `oauth_client_details` - Detalhes dos clientes OAuth
- `oauth_client_token` - Tokens dos clientes
- `oauth_code` - Códigos de autorização
- `oauth_refresh_token` - Tokens de refresh
- `user_auth` - Usuários do sistema

---

## Endpoints do Servidor OAuth2

Após executar a Tarefa 1, o servidor estará disponível em:

- **URL Base:** `http://localhost:8082/auth-server`
- **Obter Token:** `POST /oauth/token`
- **Validar Token:** `POST /oauth/check_token`
- **Token Key:** `GET /oauth/token_key`

### Exemplo de Requisição de Token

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

### Exemplo de Validação de Token

```powershell
$checkCredentials = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("teste:123456"))
$checkHeaders = @{
    "Authorization" = "Basic $checkCredentials"
    "Content-Type" = "application/x-www-form-urlencoded"
}

$checkResponse = Invoke-RestMethod -Uri "http://localhost:8082/auth-server/oauth/check_token?token=<seu-token>" `
    -Method POST `
    -Headers $checkHeaders

$checkResponse | ConvertTo-Json
```

---

## Tecnologias Utilizadas

- **Spring Boot 2.0.3** - Framework Java
- **Spring Security OAuth2** - Autenticação e autorização
- **PostgreSQL** - Banco de dados
- **Maven** - Gerenciamento de dependências
- **Hibernate/JPA** - Persistência de dados

---

## Solução de Problemas

### Erro: "Error starting ApplicationContext"
- Verifique se a senha do banco está correta nos arquivos `application.yml`
- Verifique se o PostgreSQL está rodando
- Verifique se o banco `auth` existe

### Erro: "Port 8082 is already in use"
- Pare o processo que está usando a porta 8082
- Ou altere a porta no `application.yml`

### Erro de compatibilidade Java
- Os argumentos JVM já estão configurados no `pom.xml` para Java 9+
- Se ainda houver problemas, use Java 8, 11 ou 17

### Erro ao obter token (401 Unauthorized)
- Verifique se os dados de teste foram inseridos no banco
- Aguarde alguns segundos após o servidor iniciar
- O script tenta automaticamente até 5 vezes

### Servidor não inicia
- Verifique o terminal do servidor para ver erros
- Verifique se a porta 8082 está livre
- Verifique se o banco de dados está configurado corretamente

---

## Arquivos Importantes

### Scripts de Execução
- `executar_servidor_auth.ps1` - Script da Tarefa 1
- `configurar_backend_oauth2.ps1` - Script da Tarefa 2

### Documentação
- `EXECUTAR_SERVIDOR_AUTH.md` - Guia detalhado da Tarefa 1
- `GUIA_BACKEND_OAUTH2.md` - Guia detalhado da Tarefa 2

### Configuração
- `pom.xml` - Dependências Maven
- `application.yml` - Configuração do Spring Boot
- `sql/*.sql` - Scripts SQL para configuração do banco

---

## Informações Adicionais

### Credenciais Padrão

**Cliente OAuth:**
- client_id: `teste`
- client_secret: `123456`

**Usuário:**
- login: `teste`
- password: `123456`
- roles: `admin`

### Porta do Servidor

O servidor roda na porta **8082** por padrão. Para alterar, edite o arquivo `application.yml`.

---

## Estrutura de Diretórios

```
.
├── executar_servidor_auth.ps1          # Script Tarefa 1
├── configurar_backend_oauth2.ps1        # Script Tarefa 2
├── EXECUTAR_SERVIDOR_AUTH.md            # Guia Tarefa 1
├── GUIA_BACKEND_OAUTH2.md               # Guia Tarefa 2
├── sql/                                 # Scripts SQL
│   ├── 01_create_database.sql
│   ├── 02_create_tables.sql
│   └── 03_insert_test_data.sql
├── backend-oauth2-config/              # Arquivos de configuração backend
│   ├── application-backend.yml
│   ├── SecurityConfig.java
│   ├── dependencies-pom.xml
│   └── ProtectedController.java
├── src/                                 # Código fonte do servidor
└── pom.xml                              # Configuração Maven
```

---

## Autor

Projeto desenvolvido como solução para as tarefas de instalação e configuração do servidor de autenticação OAuth2.
