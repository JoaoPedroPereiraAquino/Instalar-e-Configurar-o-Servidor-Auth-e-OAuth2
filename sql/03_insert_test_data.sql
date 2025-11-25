-- Script para inserir dados de teste (cliente OAuth e usuário)
-- Execute este script conectado ao banco de dados auth

-- Conectar ao banco auth
\c auth

-- Garantir que a extensão pgcrypto está instalada
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Inserir cliente OAuth de teste
-- client_id: teste
-- client_secret: 123456 (já em hash SHA512)
INSERT INTO oauth_client_details (
    client_id, 
    client_secret, 
    "scope", 
    authorized_grant_types, 
    access_token_validity, 
    refresh_token_validity
) VALUES (
    'teste', 
    'ba3253876aed6bc22d4a6ff53d8406c6ad864195ed144ab5c87621b6c233b548baeae6956df346ec8c17f5ea10f35ee3cbc514797ed7ddd3145464e2a0bab413', 
    'read,write', 
    'password,authorization_code,refresh_token', 
    15552000, 
    15552000
) ON CONFLICT (client_id) DO NOTHING;

-- Inserir usuário de teste
-- login: teste
-- password: 123456 (hash SHA512)
-- roles: admin
-- tenant: teste
INSERT INTO user_auth (
    login, 
    "password", 
    roles, 
    tenant, 
    active
) VALUES (
    'teste', 
    (SELECT ENCODE(DIGEST('123456','sha512'),'hex')), 
    'admin', 
    'teste', 
    true
) ON CONFLICT (login) DO NOTHING;

-- Verificar se os dados foram inseridos
SELECT 'Cliente OAuth inserido:' as info;
SELECT client_id, "scope", authorized_grant_types FROM oauth_client_details WHERE client_id = 'teste';

SELECT 'Usuário inserido:' as info;
SELECT login, roles, tenant, active FROM user_auth WHERE login = 'teste';

