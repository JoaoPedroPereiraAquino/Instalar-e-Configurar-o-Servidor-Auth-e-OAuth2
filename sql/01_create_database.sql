-- Script para criar o banco de dados auth
-- Execute este script conectado como usuário postgres (superuser)

-- Criar banco de dados
CREATE DATABASE auth
    WITH 
    OWNER = postgres
    ENCODING = 'UTF8'
    LC_COLLATE = 'Portuguese_Brazil.1252'
    LC_CTYPE = 'Portuguese_Brazil.1252'
    TABLESPACE = pg_default
    CONNECTION LIMIT = -1;

-- Conectar ao banco auth
\c auth

-- Criar extensão pgcrypto (necessária para hash SHA512)
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Criar usuário auth (opcional, se quiser usar um usuário específico)
-- CREATE USER auth WITH PASSWORD '123456';
-- GRANT ALL PRIVILEGES ON DATABASE auth TO auth;

