# Retrocompatibilidad con v1.1.0: una configuración que NO usa user_groups no crea grupos y
# conserva recursos, claves de for_each, nombres y outputs de v1.1.0 (literales calculados leyendo
# main.tf, locals.tf y outputs.tf). Estas aserciones deben pasar sin cambios contra upstream/main.

mock_provider "aws" {
  mock_resource "aws_cognito_user_pool" {
    defaults = {
      id = "us-east-1_MockPool1"
    }
  }
}

variables {
  user_pools = {
    pool1 = {
      name                     = "acme-demo-dev-pool1"
      alias_attributes         = ["email"]
      auto_verified_attributes = ["email"]
      password_policy = {
        minimum_length    = 10
        require_lowercase = true
        require_numbers   = true
        require_symbols   = false
        require_uppercase = true
      }
      domain = "acme-demo-dev"
      clients = {
        web = {
          name                 = "web"
          generate_secret      = false
          allowed_oauth_flows  = ["code"]
          allowed_oauth_scopes = ["openid"]
          callback_urls        = ["https://app.example.com/callback"]
          logout_urls          = []
        }
      }
    }
  }
}

run "sin_user_groups_igual_que_v1_1_0" {
  command = apply

  providers = {
    aws.project = aws
  }

  assert {
    condition     = toset(keys(aws_cognito_user_pool.pool)) == toset(["pool1"]) && aws_cognito_user_pool.pool["pool1"].name == "acme-demo-dev-pool1"
    error_message = "El pool no cambia"
  }

  assert {
    condition     = toset(keys(aws_cognito_user_pool_client.client)) == toset(["pool1_web"]) && toset(keys(aws_cognito_user_pool_domain.domain)) == toset(["pool1"])
    error_message = "Clientes y dominio no cambian"
  }

  assert {
    condition     = output.user_pool_ids == { pool1 = "us-east-1_MockPool1" } && toset(keys(output.user_pool_client_ids)) == toset(["pool1_web"])
    error_message = "Los outputs existentes no cambian"
  }
}
