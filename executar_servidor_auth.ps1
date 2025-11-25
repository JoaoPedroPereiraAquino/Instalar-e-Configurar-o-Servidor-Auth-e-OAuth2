# Script único para configurar e executar o servidor de autenticação (Tarefa 1)
# Execute: powershell -ExecutionPolicy Bypass -File executar_servidor_auth.ps1
# IMPORTANTE: Este script deve ser executado ANTES do configurar_backend_oauth2.ps1
#
# CONFIGURACAO DA SENHA:
# A senha do PostgreSQL está pré-configurada como "Pedro345"
# Se sua senha for diferente, edite a linha 59 deste arquivo:
#   $PostgresPassword = "Pedro345"  <- Altere aqui
#
# CONFIGURACAO: Se sua senha do PostgreSQL for diferente de "Pedro345",
# edite a linha abaixo (procure por: $PostgresPassword = "Pedro345")

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  CONFIGURACAO E EXECUCAO DO SERVIDOR" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# ========================================
# PASSO 1: Verificar PostgreSQL
# ========================================
Write-Host "[1/4] Verificando PostgreSQL..." -ForegroundColor Yellow

# Adicionar PostgreSQL ao PATH
$postgresPaths = @(
    "C:\Program Files\PostgreSQL\18\bin",
    "C:\Program Files\PostgreSQL\17\bin",
    "C:\Program Files\PostgreSQL\16\bin",
    "C:\Program Files\PostgreSQL\15\bin",
    "C:\Program Files\PostgreSQL\14\bin"
)

$psqlFound = $false
$psqlPath = ""
foreach ($pgPath in $postgresPaths) {
    if (Test-Path (Join-Path $pgPath "psql.exe")) {
        $env:Path += ";$pgPath"
        $psqlPath = $pgPath
        $psqlFound = $true
        Write-Host "   PostgreSQL encontrado em: $pgPath" -ForegroundColor Green
        break
    }
}

if (-not $psqlFound) {
    Write-Host "   ERRO: PostgreSQL nao encontrado!" -ForegroundColor Red
    Write-Host "   Instale o PostgreSQL ou adicione ao PATH" -ForegroundColor Yellow
    exit 1
}

# Verificar se PostgreSQL está rodando
$pgRunning = Test-NetConnection -ComputerName localhost -Port 5432 -InformationLevel Quiet -WarningAction SilentlyContinue
if (-not $pgRunning) {
    Write-Host "   AVISO: PostgreSQL pode nao estar rodando na porta 5432" -ForegroundColor Yellow
    Write-Host "   Tentando continuar mesmo assim..." -ForegroundColor Gray
}

Write-Host ""

# ========================================
# PASSO 2: Configurar Banco de Dados
# ========================================
Write-Host "[2/4] Configurando banco de dados..." -ForegroundColor Yellow

# Senha pré-configurada (pode ser alterada se necessário)
$PostgresPassword = "Pedro345"

Write-Host "   Usando senha pre-configurada do PostgreSQL" -ForegroundColor Gray
Write-Host "   (Se sua senha for diferente, edite o script na linha com 'Pedro345')" -ForegroundColor Yellow
Write-Host ""

# Configurar variável de ambiente
$env:PGPASSWORD = $PostgresPassword

# Script 1: Criar banco
Write-Host "   Criando banco de dados 'auth'..." -ForegroundColor Gray
try {
    $output = psql -U postgres -f sql\01_create_database.sql 2>&1
    if ($LASTEXITCODE -eq 0 -or $output -match "already exists") {
        Write-Host "   Banco de dados OK" -ForegroundColor Green
    } else {
        Write-Host "   AVISO: Erro ao criar banco (pode ja existir)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "   AVISO: Erro ao criar banco: $_" -ForegroundColor Yellow
}

# Script 2: Criar tabelas
Write-Host "   Criando tabelas..." -ForegroundColor Gray
try {
    $output = psql -U postgres -d auth -f sql\02_create_tables.sql 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "   Tabelas criadas" -ForegroundColor Green
    } else {
        Write-Host "   AVISO: Erro ao criar tabelas" -ForegroundColor Yellow
    }
} catch {
    Write-Host "   AVISO: Erro ao criar tabelas: $_" -ForegroundColor Yellow
}

# Script 3: Inserir dados de teste
Write-Host "   Inserindo dados de teste..." -ForegroundColor Gray
try {
    $output = psql -U postgres -d auth -f sql\03_insert_test_data.sql 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "   Dados de teste inseridos" -ForegroundColor Green
    } else {
        Write-Host "   AVISO: Erro ao inserir dados" -ForegroundColor Yellow
    }
} catch {
    Write-Host "   AVISO: Erro ao inserir dados: $_" -ForegroundColor Yellow
}

# Limpar senha da memória
$env:PGPASSWORD = ""
$PostgresPassword = ""

Write-Host ""

# ========================================
# PASSO 3: Verificar Configuração
# ========================================
Write-Host "[3/4] Verificando configuracao..." -ForegroundColor Yellow

# Verificar se application.yml existe
$appYml = "src\main\resources\application.yml"
if (Test-Path $appYml) {
    Write-Host "   Arquivo de configuracao encontrado" -ForegroundColor Green
    Write-Host "   AVISO: Certifique-se de que a senha esta correta" -ForegroundColor Yellow
} else {
    Write-Host "   AVISO: Arquivo application.yml nao encontrado" -ForegroundColor Yellow
}

Write-Host ""

# ========================================
# PASSO 4: Executar Servidor
# ========================================
Write-Host "[4/4] Iniciando servidor Spring Boot..." -ForegroundColor Yellow
Write-Host ""

# Obter diretório atual
$currentDir = Get-Location

# Criar comando para executar no CMD
$cmdCommand = "cd /d `"$currentDir`" && mvn spring-boot:run"

Write-Host "Abrindo terminal separado para o servidor..." -ForegroundColor Gray
Write-Host ""

# Abrir novo CMD para executar o servidor
$processInfo = New-Object System.Diagnostics.ProcessStartInfo
$processInfo.FileName = "cmd.exe"
$processInfo.Arguments = "/k $cmdCommand"
$processInfo.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Normal
$processInfo.UseShellExecute = $true

$serverProcess = [System.Diagnostics.Process]::Start($processInfo)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  AGUARDANDO SERVIDOR INICIAR" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Servidor iniciando em terminal separado..." -ForegroundColor Yellow
Write-Host "Aguardando servidor ficar disponivel na porta 8082..." -ForegroundColor Gray
Write-Host ""

# Aguardar servidor iniciar (verificar porta 8082)
$maxAttempts = 60
$attempt = 0
$serverStarted = $false

while ($attempt -lt $maxAttempts -and -not $serverStarted) {
    Start-Sleep -Seconds 2
    $attempt++
    
    # Verificar se porta 8082 está em uso
    $portCheck = netstat -ano | findstr :8082
    if ($portCheck) {
        # Tentar fazer requisição HTTP para confirmar
        try {
            $response = Invoke-WebRequest -Uri "http://localhost:8082/auth-server/oauth/token" -Method POST -TimeoutSec 2 -ErrorAction Stop 2>&1
            $serverStarted = $true
        } catch {
            # Se retornou erro HTTP (não timeout), servidor está respondendo
            if ($_.Exception.Response) {
                $serverStarted = $true
            }
        }
    }
    
    if (-not $serverStarted) {
        Write-Host "." -NoNewline -ForegroundColor Gray
        if ($attempt % 10 -eq 0) {
            Write-Host " ($attempt/$maxAttempts)" -ForegroundColor Gray
        }
    }
}

Write-Host ""
Write-Host ""

if ($serverStarted) {
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "  SERVIDOR INICIADO COM SUCESSO!" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "Servidor disponivel em:" -ForegroundColor Yellow
    Write-Host "  http://localhost:8082/auth-server" -ForegroundColor Cyan
    Write-Host ""
    
    # ========================================
    # PASSO 5: Testar Token OAuth2
    # ========================================
    Write-Host "[5/5] Testando obtencao de token OAuth2..." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Aguardando servidor ficar totalmente pronto..." -ForegroundColor Gray
    Write-Host "(Aguarde alguns segundos para o servidor terminar de inicializar)" -ForegroundColor Gray
    
    # Aguardar mais tempo para o servidor terminar de inicializar
    Start-Sleep -Seconds 10
    
    Write-Host "Solicitando token OAuth2..." -ForegroundColor Gray
    Write-Host ""
    
    $tokenObtained = $false
    $maxTokenAttempts = 5
    
    for ($tokenAttempt = 1; $tokenAttempt -le $maxTokenAttempts; $tokenAttempt++) {
        try {
            $body = @{
                grant_type = "password"
                username = "teste"
                password = "123456"
            }
            
            Write-Host "Tentativa $tokenAttempt/$maxTokenAttempts..." -ForegroundColor Gray
            
            # Criar credenciais HTTP Basic para o cliente OAuth
            $credentials = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("teste:123456"))
            $headers = @{
                "Authorization" = "Basic $credentials"
                "Content-Type" = "application/x-www-form-urlencoded"
            }
            
            $response = Invoke-RestMethod -Uri "http://localhost:8082/auth-server/oauth/token" `
                -Method POST `
                -Headers $headers `
                -Body $body `
                -ErrorAction Stop
            
            $tokenObtained = $true
            
            Write-Host ""
            Write-Host "========================================" -ForegroundColor Green
            Write-Host "  TESTE DE TOKEN REALIZADO COM SUCESSO!" -ForegroundColor Green
            Write-Host "========================================" -ForegroundColor Green
            Write-Host ""
            Write-Host "Resposta do servidor:" -ForegroundColor Yellow
            Write-Host ""
            $response | ConvertTo-Json -Depth 10 | Write-Host -ForegroundColor Cyan
            Write-Host ""
            
            $accessToken = $response.access_token
            if ($accessToken) {
                Write-Host "Token obtido: $accessToken" -ForegroundColor Green
                Write-Host ""
                
                # Validar token
                Write-Host "Validando token..." -ForegroundColor Gray
                try {
                    $checkCredentials = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("teste:123456"))
                    $checkHeaders = @{
                        "Authorization" = "Basic $checkCredentials"
                        "Content-Type" = "application/x-www-form-urlencoded"
                    }
                    
                    $checkResponse = Invoke-RestMethod -Uri "http://localhost:8082/auth-server/oauth/check_token?token=$accessToken" `
                        -Method POST `
                        -Headers $checkHeaders `
                        -ErrorAction Stop
                    
                    Write-Host "Token validado com sucesso!" -ForegroundColor Green
                    Write-Host ""
                    Write-Host "Detalhes do token:" -ForegroundColor Yellow
                    $checkResponse | ConvertTo-Json -Depth 10 | Write-Host -ForegroundColor Cyan
                } catch {
                    Write-Host "AVISO: Nao foi possivel validar o token (mas o token foi obtido)" -ForegroundColor Yellow
                }
            }
            
            Write-Host ""
            Write-Host "========================================" -ForegroundColor Cyan
            Write-Host "  TAREFA 1 COMPLETA!" -ForegroundColor Green
            Write-Host "========================================" -ForegroundColor Cyan
            Write-Host ""
            Write-Host "Proxima tarefa:" -ForegroundColor Yellow
            Write-Host "  Execute: configurar_backend_oauth2.ps1 (Tarefa 2 - Configurar backend)" -ForegroundColor Cyan
            Write-Host ""
            
            break
            
        } catch {
            if ($tokenAttempt -lt $maxTokenAttempts) {
                Write-Host "Aguardando servidor ficar pronto... (tentativa $tokenAttempt/$maxTokenAttempts)" -ForegroundColor Yellow
                Start-Sleep -Seconds 5
            } else {
                Write-Host ""
                Write-Host "AVISO: Nao foi possivel obter o token apos $maxTokenAttempts tentativas" -ForegroundColor Yellow
                Write-Host "Erro: $($_.Exception.Message)" -ForegroundColor Gray
                
                # Tentar obter mais detalhes do erro
                if ($_.Exception.Response) {
                    $statusCode = $_.Exception.Response.StatusCode.value__
                    Write-Host "Status HTTP: $statusCode" -ForegroundColor Yellow
                    
                    if ($statusCode -eq 401) {
                        Write-Host ""
                        Write-Host "Possiveis causas:" -ForegroundColor Yellow
                        Write-Host "  - Credenciais do cliente OAuth incorretas" -ForegroundColor Gray
                        Write-Host "  - Cliente OAuth 'teste' nao foi criado no banco" -ForegroundColor Gray
                        Write-Host "  - Usuario 'teste' nao foi criado no banco" -ForegroundColor Gray
                        Write-Host ""
                        Write-Host "Verifique se os dados de teste foram inseridos corretamente:" -ForegroundColor Yellow
                        Write-Host "  psql -U postgres -d auth -c 'SELECT * FROM oauth_client_details;'" -ForegroundColor Cyan
                        Write-Host "  psql -U postgres -d auth -c 'SELECT * FROM user_auth;'" -ForegroundColor Cyan
                    }
                }
                
                Write-Host ""
                Write-Host "O servidor esta rodando, mas o teste falhou." -ForegroundColor Yellow
                Write-Host "Voce pode testar manualmente em outro terminal:" -ForegroundColor Gray
                Write-Host ""
                Write-Host '  $body = @{' -ForegroundColor Cyan
                Write-Host '      grant_type = "password"' -ForegroundColor Cyan
                Write-Host '      username = "teste"' -ForegroundColor Cyan
                Write-Host '      password = "123456"' -ForegroundColor Cyan
                Write-Host '  }' -ForegroundColor Cyan
                Write-Host '  Invoke-RestMethod -Uri "http://teste:123456@localhost:8082/auth-server/oauth/token" -Method POST -Body $body -ContentType "application/x-www-form-urlencoded"' -ForegroundColor Cyan
                Write-Host ""
            }
        }
    }
    
    if (-not $tokenObtained) {
        Write-Host ""
        Write-Host "NOTA: O servidor esta rodando, mas o teste automatico falhou." -ForegroundColor Yellow
        Write-Host "Isso pode acontecer se o servidor ainda estiver inicializando." -ForegroundColor Gray
        Write-Host "Tente testar manualmente em alguns segundos." -ForegroundColor Gray
        Write-Host ""
    }
    
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "  INFORMACOES IMPORTANTES" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "O servidor esta rodando em um terminal separado." -ForegroundColor Gray
    Write-Host "Para parar o servidor, feche a janela do CMD ou pressione Ctrl+C nela." -ForegroundColor Gray
    Write-Host ""
    Write-Host "Credenciais de teste:" -ForegroundColor Yellow
    Write-Host "  Cliente OAuth: teste / 123456" -ForegroundColor White
    Write-Host "  Usuario: teste / 123456" -ForegroundColor White
    Write-Host ""
    Write-Host "Proxima tarefa:" -ForegroundColor Yellow
    Write-Host "  Execute: configurar_backend_oauth2.ps1 (Tarefa 2 - Configurar backend)" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Este terminal pode ser fechado." -ForegroundColor Yellow
    
} else {
    Write-Host "========================================" -ForegroundColor Red
    Write-Host "  ERRO: SERVIDOR NAO INICIOU" -ForegroundColor Red
    Write-Host "========================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "O servidor nao ficou disponivel apos $maxAttempts tentativas." -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Verifique:" -ForegroundColor Yellow
    Write-Host "  - O terminal do servidor para ver erros" -ForegroundColor Gray
    Write-Host "  - Se a porta 8082 esta livre" -ForegroundColor Gray
    Write-Host "  - Se o banco de dados esta configurado corretamente" -ForegroundColor Gray
    Write-Host ""
    Write-Host "O processo do servidor ainda pode estar rodando." -ForegroundColor Yellow
    Write-Host "Feche o terminal do servidor se necessario." -ForegroundColor Yellow
}

Write-Host ""

