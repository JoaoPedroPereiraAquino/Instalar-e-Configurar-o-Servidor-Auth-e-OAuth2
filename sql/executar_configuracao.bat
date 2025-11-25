@echo off
REM Script Batch para configurar o banco de dados PostgreSQL
REM Execute este script no Prompt de Comando

echo ========================================
echo Configuracao do Banco de Dados Auth
echo ========================================
echo.

REM Solicitar senha do PostgreSQL
set /p SENHA_POSTGRES="Digite a senha do usuario postgres: "

REM Configurar variável de ambiente para senha
set PGPASSWORD=%SENHA_POSTGRES%

echo.
echo 1. Criando banco de dados 'auth'...
psql -U postgres -f sql\01_create_database.sql
if errorlevel 1 (
    echo    Erro ao criar banco de dados
    pause
    exit /b 1
)
echo    Banco de dados criado com sucesso!

echo.
echo 2. Criando tabelas...
psql -U postgres -d auth -f sql\02_create_tables.sql
if errorlevel 1 (
    echo    Erro ao criar tabelas
    pause
    exit /b 1
)
echo    Tabelas criadas com sucesso!

echo.
echo 3. Inserindo dados de teste...
psql -U postgres -d auth -f sql\03_insert_test_data.sql
if errorlevel 1 (
    echo    Erro ao inserir dados de teste
    pause
    exit /b 1
)
echo    Dados de teste inseridos com sucesso!

echo.
echo ========================================
echo Configuracao concluida com sucesso!
echo ========================================
echo.
echo Credenciais de teste:
echo   Cliente OAuth:
echo     client_id: teste
echo     client_secret: 123456
echo   Usuario:
echo     login: teste
echo     password: 123456
echo.

REM Limpar senha
set PGPASSWORD=
set SENHA_POSTGRES=

pause

