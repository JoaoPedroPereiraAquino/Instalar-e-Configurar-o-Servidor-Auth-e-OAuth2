# Script para configurar um backend para usar o servidor OAuth2 (Tarefa 2)
# IMPORTANTE: Execute primeiro o executar_servidor_auth.ps1 (Tarefa 1) para iniciar o servidor auth
# Execute: powershell -ExecutionPolicy Bypass -File configurar_backend_oauth2.ps1

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  CONFIGURACAO DE BACKEND COM OAUTH2" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# ========================================
# VERIFICACAO DE PRE-REQUISITOS
# ========================================
Write-Host "[VERIFICACAO] Verificando pre-requisitos..." -ForegroundColor Yellow
Write-Host ""

$authServerUrl = "http://localhost:8082/auth-server"
$serverRunning = $false
$serverResponding = $false

# Verificar se o servidor está rodando na porta 8082
try {
    $tcpClient = New-Object System.Net.Sockets.TcpClient
    $tcpClient.Connect("localhost", 8082)
    $tcpClient.Close()
    $serverRunning = $true
} catch {
    $serverRunning = $false
}

# Verificar se o servidor responde corretamente
if ($serverRunning) {
    try {
        $response = Invoke-WebRequest -Uri "$authServerUrl/oauth/token" -Method POST -TimeoutSec 3 -ErrorAction Stop 2>&1
        $serverResponding = $true
    } catch {
        if ($_.Exception.Response) {
            $serverResponding = $true
        } else {
            $serverResponding = $false
        }
    }
}

if (-not $serverRunning -or -not $serverResponding) {
    Write-Host "========================================" -ForegroundColor Red
    Write-Host "  ATENCAO: SERVIDOR AUTH NAO ESTA RODANDO!" -ForegroundColor Red
    Write-Host "========================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "Este script requer que o servidor de autenticacao esteja rodando." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "ANTES de executar este script, voce DEVE executar primeiro:" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  powershell -ExecutionPolicy Bypass -File executar_servidor_auth.ps1" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "O script executar_servidor_auth.ps1 ira:" -ForegroundColor White
    Write-Host "  1. Configurar o banco de dados PostgreSQL" -ForegroundColor Gray
    Write-Host "  2. Criar as tabelas OAuth2" -ForegroundColor Gray
    Write-Host "  3. Inserir dados de teste" -ForegroundColor Gray
    Write-Host "  4. Iniciar o servidor de autenticacao" -ForegroundColor Gray
    Write-Host ""
    Write-Host "Apos o servidor iniciar, entao execute este script novamente." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Deseja continuar mesmo assim? (S/N): " -NoNewline -ForegroundColor Yellow
    $continuar = Read-Host
    
    if ($continuar -ne "S" -and $continuar -ne "s") {
        Write-Host ""
        Write-Host "Script cancelado. Execute primeiro o executar_servidor_auth.ps1" -ForegroundColor Yellow
        exit 1
    }
    
    Write-Host ""
    Write-Host "Continuando sem servidor rodando..." -ForegroundColor Yellow
    Write-Host "Os arquivos serao criados, mas os testes nao funcionarao." -ForegroundColor Gray
    Write-Host ""
}

# ========================================
# PASSO 1: Verificar Servidor Auth
# ========================================
Write-Host "[1/5] Verificando servidor de autenticacao..." -ForegroundColor Yellow

if ($serverRunning -and $serverResponding) {
    Write-Host "   Servidor auth esta rodando e respondendo!" -ForegroundColor Green
} else {
    Write-Host "   AVISO: Servidor auth nao esta respondendo" -ForegroundColor Yellow
    Write-Host "   Continuando para criar arquivos de configuracao..." -ForegroundColor Gray
    Write-Host "   (Execute executar_servidor_auth.ps1 primeiro para testar)" -ForegroundColor Gray
}

Write-Host ""

# ========================================
# PASSO 2: Obter Token de Teste
# ========================================
Write-Host "[2/5] Obtendo token OAuth2 de teste..." -ForegroundColor Yellow

$accessToken = $null
$tokenObtained = $false

try {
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
    
    $tokenResponse = Invoke-RestMethod -Uri "$authServerUrl/oauth/token" `
        -Method POST `
        -Headers $headers `
        -Body $body `
        -ErrorAction Stop
    
    $accessToken = $tokenResponse.access_token
    $tokenObtained = $true
    
    Write-Host "   Token obtido com sucesso!" -ForegroundColor Green
    Write-Host "   Token: $accessToken" -ForegroundColor Gray
    
} catch {
    Write-Host "   AVISO: Nao foi possivel obter token automaticamente" -ForegroundColor Yellow
    Write-Host "   Erro: $($_.Exception.Message)" -ForegroundColor Gray
    Write-Host "   Voce pode obter o token manualmente depois" -ForegroundColor Gray
}

Write-Host ""

# ========================================
# PASSO 3: Criar Arquivos de Configuracao
# ========================================
Write-Host "[3/5] Criando arquivos de configuracao..." -ForegroundColor Yellow

$configDir = "backend-oauth2-config"
if (-not (Test-Path $configDir)) {
    New-Item -ItemType Directory -Path $configDir | Out-Null
}

# Arquivo application.yml para backend
$backendYml = @"
# Configuracao do Backend com OAuth2
server:
  port: 8080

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
"@

$backendYml | Out-File -FilePath "$configDir\application-backend.yml" -Encoding UTF8
Write-Host "   Arquivo criado: $configDir\application-backend.yml" -ForegroundColor Green

# Arquivo de configuracao Spring Security
$securityConfig = @"
package com.example.backend.config;

import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configuration.WebSecurityConfigurerAdapter;
import org.springframework.security.oauth2.config.annotation.web.configuration.EnableResourceServer;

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
"@

$securityConfig | Out-File -FilePath "$configDir\SecurityConfig.java" -Encoding UTF8
Write-Host "   Arquivo criado: $configDir\SecurityConfig.java" -ForegroundColor Green

# Arquivo pom.xml com dependencias OAuth2
$pomDependencies = @"
<!-- Dependencias OAuth2 para Backend -->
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
"@

$pomDependencies | Out-File -FilePath "$configDir\dependencies-pom.xml" -Encoding UTF8
Write-Host "   Arquivo criado: $configDir\dependencies-pom.xml" -ForegroundColor Green

# Arquivo de exemplo de controller protegido
$controllerExample = @"
package com.example.backend.controller;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api")
public class ProtectedController {

    @GetMapping("/public")
    public String publicEndpoint() {
        return "Este endpoint e publico";
    }

    @GetMapping("/protected")
    @PreAuthorize("hasAuthority('SCOPE_read')")
    public String protectedEndpoint() {
        return "Este endpoint requer autenticacao OAuth2";
    }

    @GetMapping("/admin")
    @PreAuthorize("hasRole('ADMIN')")
    public String adminEndpoint() {
        return "Este endpoint requer role ADMIN";
    }
}
"@

$controllerExample | Out-File -FilePath "$configDir\ProtectedController.java" -Encoding UTF8
Write-Host "   Arquivo criado: $configDir\ProtectedController.java" -ForegroundColor Green

Write-Host ""

# ========================================
# PASSO 4: Testar Token em Recurso Protegido
# ========================================
Write-Host "[4/5] Testando uso do token..." -ForegroundColor Yellow

if ($tokenObtained -and $accessToken) {
    Write-Host "   Token disponivel para testes" -ForegroundColor Green
    Write-Host "   Token: $accessToken" -ForegroundColor Gray
    Write-Host ""
    Write-Host "   Exemplo de uso em requisicao:" -ForegroundColor Yellow
    Write-Host '   curl -H "Authorization: Bearer ' -NoNewline -ForegroundColor Cyan
    Write-Host "$accessToken" -NoNewline -ForegroundColor White
    Write-Host '" http://localhost:8080/api/protected' -ForegroundColor Cyan
} else {
    Write-Host "   Token nao disponivel" -ForegroundColor Yellow
    Write-Host "   Execute primeiro: executar_servidor_auth.ps1" -ForegroundColor Gray
}

Write-Host ""

# ========================================
# PASSO 5: Validar Token
# ========================================
Write-Host "[5/5] Validando token no servidor auth..." -ForegroundColor Yellow

if ($tokenObtained -and $accessToken) {
    try {
        $checkCredentials = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("teste:123456"))
        $checkHeaders = @{
            "Authorization" = "Basic $checkCredentials"
            "Content-Type" = "application/x-www-form-urlencoded"
        }
        
        $checkResponse = Invoke-RestMethod -Uri "$authServerUrl/oauth/check_token?token=$accessToken" `
            -Method POST `
            -Headers $checkHeaders `
            -ErrorAction Stop
        
        Write-Host "   Token validado com sucesso!" -ForegroundColor Green
        Write-Host ""
        Write-Host "   Detalhes do token:" -ForegroundColor Yellow
        $checkResponse | ConvertTo-Json -Depth 10 | Write-Host -ForegroundColor Cyan
        Write-Host ""
        
    } catch {
        Write-Host "   AVISO: Nao foi possivel validar o token" -ForegroundColor Yellow
        Write-Host "   Erro: $($_.Exception.Message)" -ForegroundColor Gray
    }
} else {
    Write-Host "   Pulando validacao (token nao disponivel)" -ForegroundColor Yellow
    Write-Host "   Execute primeiro: executar_servidor_auth.ps1 para iniciar o servidor" -ForegroundColor Gray
}

Write-Host ""

# ========================================
# RESUMO E INSTRUCOES
# ========================================
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  CONFIGURACAO CONCLUIDA!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Arquivos de configuracao criados em: $configDir\" -ForegroundColor Yellow
Write-Host ""
Write-Host "Proximos passos para integrar no seu backend:" -ForegroundColor Yellow
Write-Host ""
Write-Host "1. Adicione as dependencias OAuth2 no pom.xml do seu backend:" -ForegroundColor White
Write-Host "   (Veja: $configDir\dependencies-pom.xml)" -ForegroundColor Gray
Write-Host ""
Write-Host "2. Configure o application.yml:" -ForegroundColor White
Write-Host "   (Veja: $configDir\application-backend.yml)" -ForegroundColor Gray
Write-Host ""
Write-Host "3. Crie a classe SecurityConfig:" -ForegroundColor White
Write-Host "   (Veja: $configDir\SecurityConfig.java)" -ForegroundColor Gray
Write-Host ""
Write-Host "4. Use o token nas requisicoes:" -ForegroundColor White
Write-Host '   Header: Authorization: Bearer <token>' -ForegroundColor Gray
Write-Host ""
Write-Host "Informacoes do servidor OAuth2:" -ForegroundColor Yellow
Write-Host "  URL: $authServerUrl" -ForegroundColor White
Write-Host "  Cliente: teste / 123456" -ForegroundColor White
Write-Host "  Usuario: teste / 123456" -ForegroundColor White
Write-Host ""

if ($tokenObtained -and $accessToken) {
    Write-Host "Token de teste obtido:" -ForegroundColor Yellow
    Write-Host "  $accessToken" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Use este token para testar seu backend:" -ForegroundColor Yellow
    Write-Host '  curl -H "Authorization: Bearer ' -NoNewline -ForegroundColor Cyan
    Write-Host "$accessToken" -NoNewline -ForegroundColor White
    Write-Host '" http://localhost:8080/api/protected' -ForegroundColor Cyan
    Write-Host ""
} else {
    Write-Host ""
    Write-Host "NOTA: Token nao foi obtido porque o servidor auth nao esta rodando." -ForegroundColor Yellow
    Write-Host "Para obter um token, execute primeiro:" -ForegroundColor Yellow
    Write-Host "  powershell -ExecutionPolicy Bypass -File executar_servidor_auth.ps1" -ForegroundColor Cyan
    Write-Host ""
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  TAREFA 2 COMPLETA!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Ordem de execucao das tarefas:" -ForegroundColor Yellow
Write-Host "  1. executar_servidor_auth.ps1 (Tarefa 1 - Configurar e iniciar servidor auth)" -ForegroundColor White
Write-Host "  2. configurar_backend_oauth2.ps1 (Tarefa 2 - Este script)" -ForegroundColor White
Write-Host ""

