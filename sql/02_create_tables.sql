-- Script para criar todas as tabelas do sistema OAuth2
-- Execute este script conectado ao banco de dados auth

-- Conectar ao banco auth
\c auth

-- Criar tabela oauth_access_token
CREATE TABLE IF NOT EXISTS public.oauth_access_token (
	token_id varchar(256) NULL,
	token bytea NULL,
	authentication_id varchar(256) NOT NULL,
	user_name varchar(256) NULL,
	client_id varchar(256) NULL,
	authentication bytea NULL,
	refresh_token varchar(256) NULL,
	CONSTRAINT oauth_access_token_pk PRIMARY KEY (authentication_id)
);

-- Criar tabela oauth_approvals
CREATE TABLE IF NOT EXISTS public.oauth_approvals (
	userid varchar(256) NULL,
	clientid varchar(256) NULL,
	"scope" varchar(256) NULL,
	status varchar(10) NULL,
	expiresat timestamp NULL,
	lastmodifiedat timestamp NULL
);

-- Criar tabela oauth_client_details
CREATE TABLE IF NOT EXISTS public.oauth_client_details (
	client_id varchar(256) NOT NULL,
	resource_ids varchar(256) NULL,
	client_secret varchar(256) NULL,
	"scope" varchar(256) NULL,
	authorized_grant_types varchar(256) NULL,
	web_server_redirect_uri varchar(256) NULL,
	authorities varchar(256) NULL,
	access_token_validity int4 NULL,
	refresh_token_validity int4 NULL,
	additional_information varchar(4096) NULL,
	autoapprove varchar(256) NULL,
	CONSTRAINT oauth_client_details_pkey PRIMARY KEY (client_id)
);

-- Criar tabela oauth_client_token
CREATE TABLE IF NOT EXISTS public.oauth_client_token (
	token_id varchar(256) NULL,
	token bytea NULL,
	authentication_id varchar(256) NULL,
	user_name varchar(256) NULL,
	client_id varchar(256) NULL
);

-- Criar tabela oauth_code
CREATE TABLE IF NOT EXISTS public.oauth_code (
	code varchar(256) NULL,
	authentication bytea NULL
);

-- Criar tabela oauth_refresh_token
CREATE TABLE IF NOT EXISTS public.oauth_refresh_token (
	token_id varchar(256) NULL,
	token bytea NULL,
	authentication bytea NULL
);

-- Criar tabela user_auth (baseada na entidade UserAuth)
CREATE TABLE IF NOT EXISTS public.user_auth (
	login varchar(255) NOT NULL,
	email varchar(255) NULL UNIQUE,
	status varchar(255) NULL,
	password varchar(255) NULL,
	roles varchar(255) NULL,
	tenant varchar(255) NULL,
	active boolean DEFAULT true,
	date timestamp DEFAULT CURRENT_TIMESTAMP,
	pass_date timestamp DEFAULT CURRENT_TIMESTAMP,
	extra jsonb DEFAULT '{}'::jsonb,
	CONSTRAINT user_auth_pkey PRIMARY KEY (login)
);

-- Alterar owner das tabelas (se estiver usando usuário auth)
-- Descomente as linhas abaixo se criou o usuário auth
-- ALTER TABLE oauth_access_token OWNER TO auth;
-- ALTER TABLE oauth_approvals OWNER TO auth;
-- ALTER TABLE oauth_client_details OWNER TO auth;
-- ALTER TABLE oauth_client_token OWNER TO auth;
-- ALTER TABLE oauth_code OWNER TO auth;
-- ALTER TABLE oauth_refresh_token OWNER TO auth;
-- ALTER TABLE user_auth OWNER TO auth;

