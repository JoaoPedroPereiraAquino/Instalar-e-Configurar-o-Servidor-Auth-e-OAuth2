# Guia de Configuração de Backend com OAuth2

Este guia explica como configurar um backend Spring Boot para usar o servidor de autenticação OAuth2.

## ⚠️ IMPORTANTE: Ordem de Execução

**VOCÊ DEVE EXECUTAR OS SCRIPTS NA SEGUINTE ORDEM:**

1. **PRIMEIRO:** Execute `executar_servidor_auth.ps1` (Tarefa 1 - Configurar e iniciar servidor auth)
2. **DEPOIS:** Execute `configurar_backend_oauth2.ps1` (Tarefa 2 - Configurar backend)

O script `configurar_backend_oauth2.ps1` **requer** que o servidor de autenticação esteja rodando!

## Pré-requisitos

- **Servidor de autenticação OAuth2 rodando** (porta 8082) - Execute `executar_servidor_auth.ps1` primeiro!
- Backend Spring Boot existente ou novo projeto

## Executar Configuração

**IMPORTANTE:** Certifique-se de que o servidor auth está rodando antes de executar este script!

Execute o script que cria todos os arquivos de configuração necessários:

```powershell
powershell -ExecutionPolicy Bypass -File configurar_backend_oauth2.ps1
```

**Se você executar este script antes do `executar_servidor_auth.ps1`, o script irá avisar e perguntar se deseja continuar.**

**O que este script faz:**
1. Verifica se o servidor auth está rodando
2. Obtém um token OAuth2 de teste
3. Cria arquivos de configuração para o backend
4. Testa e valida o token
5. Mostra instruções de integração

## Arquivos Criados

O script cria uma pasta `backend-oauth2-config` com:

- `application-backend.yml` - Configuração do Spring Boot
- `SecurityConfig.java` - Classe de configuração de segurança
- `dependencies-pom.xml` - Dependências Maven necessárias
- `ProtectedController.java` - Exemplo de controller protegido

## Integração no Backend

### Passo 1: Adicionar Dependências

Adicione no `pom.xml` do seu backend:

```xml
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-oauth2-resource-server</artifactId>
</dependency>
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-oauth2-client</artifactId>
</dependency>
<dependency>
    <groupId>org.springframework.security</groupId>
    <artifactId>spring-security-oauth2-jose</artifactId>
</dependency>
```

### Passo 2: Configurar application.yml

Adicione no `application.yml` do seu backend:

```yaml
spring:
  security:
    oauth2:
      client:
        registration:
          auth-server:
            client-id: teste
            client-secret: 123456
            authorization-grant-type: password
            scope: read,write
        provider:
          auth-server:
            token-uri: http://localhost:8082/auth-server/oauth/token
            user-info-uri: http://localhost:8082/auth-server/oauth/check_token
            user-name-attribute: user_name

# Configuracao de recursos protegidos (tokens opacos)
security:
  oauth2:
    resource:
      opaque-token:
        introspection-uri: http://localhost:8082/auth-server/oauth/check_token
        client-id: teste
        client-secret: 123456
```

### Passo 3: Criar SecurityConfig

Crie a classe de configuração de segurança (veja exemplo em `backend-oauth2-config/SecurityConfig.java`):

```java
@Configuration
@EnableWebSecurity
@EnableResourceServer
public class SecurityConfig extends WebSecurityConfigurerAdapter {
    
    @Override
    protected void configure(HttpSecurity http) throws Exception {
        http
            .authorizeRequests()
                .antMatchers("/public/**").permitAll()
                .anyRequest().authenticated()
            .and()
            .oauth2ResourceServer()
                .opaqueToken();
    }
}
```

### Passo 4: Proteger Endpoints

Use anotações para proteger seus endpoints:

```java
@PreAuthorize("hasAuthority('SCOPE_read')")
@GetMapping("/api/protected")
public String protectedEndpoint() {
    return "Endpoint protegido";
}
```

## Usar Token nas Requisições

Após obter um token do servidor auth, use nas requisições:

```bash
curl -H "Authorization: Bearer <token>" http://localhost:8080/api/protected
```

## Credenciais do Servidor OAuth2

- URL: `http://localhost:8082/auth-server`
- Cliente: `teste` / `123456`
- Usuário: `teste` / `123456`

## Obter Token

Para obter um token, faça uma requisição ao servidor auth:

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

$token = $response.access_token
```

