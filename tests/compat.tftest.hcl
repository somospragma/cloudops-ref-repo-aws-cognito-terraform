# Retrocompatibilidad con v1.1.0: una configuración que NO usa existing_user_pool_id
# produce los mismos recursos, claves de for_each, nombres y atributos que upstream/main.
# Los valores esperados son literales calculados leyendo main.tf, locals.tf y outputs.tf de v1.1.0.
# Estas mismas aserciones deben pasar sin cambios contra upstream/main.

mock_provider "aws" {
  mock_resource "aws_cognito_user_pool" {
    defaults = {
      id  = "us-east-1_MockPool1"
      arn = "arn:aws:cognito-idp:us-east-1:123456789012:userpool/us-east-1_MockPool1"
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
          generate_secret      = true
          allowed_oauth_flows  = ["code"]
          allowed_oauth_scopes = ["openid"]
          callback_urls        = ["https://app.example.com/callback"]
          logout_urls          = ["https://app.example.com/logout"]
        }
        mobile = {
          name                 = "mobile"
          generate_secret      = false
          allowed_oauth_flows  = ["code"]
          allowed_oauth_scopes = ["openid"]
          callback_urls        = ["app://callback"]
          logout_urls          = []
        }
      }
      federated_identity_providers = {
        google = {
          provider_type     = "Google"
          provider_name     = "Google"
          client_id         = "gid"
          client_secret     = "gsecret"
          authorize_scopes  = "email profile"
          attribute_mapping = { email = "email" }
        }
      }
      resource_servers = {
        api = {
          identifier = "my-api"
          name       = "My API"
          scopes = {
            read = {
              scope_name        = "read"
              scope_description = "Read access"
            }
          }
        }
      }
    }
    pool2 = {
      name                     = "acme-demo-dev-pool2"
      alias_attributes         = ["email", "phone_number"]
      auto_verified_attributes = ["email"]
      password_policy = {
        minimum_length    = 8
        require_lowercase = true
        require_numbers   = true
        require_symbols   = true
        require_uppercase = true
      }
      domain          = "acme-demo-dev-2"
      certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/11111111-2222-3333-4444-555555555555"
      clients = {
        admin = {
          name                 = "admin"
          generate_secret      = true
          allowed_oauth_flows  = ["implicit"]
          allowed_oauth_scopes = ["email", "openid"]
          callback_urls        = ["https://admin.example.com/callback"]
          logout_urls          = ["https://admin.example.com/logout"]
        }
      }
    }
  }
}

run "mismas_claves_y_nombres_que_v1_1_0" {
  command = apply

  providers = {
    aws.project = aws
  }

  assert {
    condition     = toset(keys(aws_cognito_user_pool.pool)) == toset(["pool1", "pool2"])
    error_message = "Las claves de aws_cognito_user_pool.pool deben ser las claves de user_pools"
  }

  assert {
    condition     = aws_cognito_user_pool.pool["pool1"].name == "acme-demo-dev-pool1" && aws_cognito_user_pool.pool["pool2"].name == "acme-demo-dev-pool2"
    error_message = "El nombre del pool debe ser el recibido"
  }

  assert {
    condition     = aws_cognito_user_pool.pool["pool1"].password_policy[0].minimum_length == 10 && aws_cognito_user_pool.pool["pool2"].password_policy[0].require_symbols == true
    error_message = "La política de contraseñas debe ser la recibida"
  }

  assert {
    condition     = toset(keys(aws_cognito_user_pool_domain.domain)) == toset(["pool1", "pool2"])
    error_message = "Debe haber un dominio por pool, con la misma clave"
  }

  assert {
    condition     = aws_cognito_user_pool_domain.domain["pool1"].domain == "acme-demo-dev" && aws_cognito_user_pool_domain.domain["pool1"].certificate_arn == null
    error_message = "El dominio por defecto no lleva certificado"
  }

  assert {
    condition     = aws_cognito_user_pool_domain.domain["pool2"].certificate_arn == "arn:aws:acm:us-east-1:123456789012:certificate/11111111-2222-3333-4444-555555555555"
    error_message = "El dominio personalizado lleva el certificado recibido"
  }

  assert {
    condition     = toset(keys(aws_cognito_user_pool_client.client)) == toset(["pool1_mobile", "pool1_web", "pool2_admin"])
    error_message = "Las claves de los clientes deben ser <pool>_<cliente>"
  }

  assert {
    condition     = aws_cognito_user_pool_client.client["pool1_web"].user_pool_id == "us-east-1_MockPool1" && aws_cognito_user_pool_client.client["pool2_admin"].user_pool_id == "us-east-1_MockPool1"
    error_message = "Los clientes cuelgan del pool que crea el módulo"
  }

  assert {
    condition     = toset(keys(aws_cognito_identity_provider.identity)) == toset(["pool1_google"])
    error_message = "La clave del identity provider debe ser <pool>_<proveedor>"
  }

  assert {
    condition     = aws_cognito_identity_provider.identity["pool1_google"].provider_details == tomap({ client_id = "gid", client_secret = "gsecret", authorize_scopes = "email profile" })
    error_message = "provider_details estructurado debe seguir armándose con client_id, client_secret y authorize_scopes"
  }

  assert {
    condition     = aws_cognito_identity_provider.identity["pool1_google"].user_pool_id == "us-east-1_MockPool1"
    error_message = "El identity provider cuelga del pool que crea el módulo"
  }

  assert {
    condition     = toset(keys(aws_cognito_resource_server.resource_server)) == toset(["pool1_api"]) && aws_cognito_resource_server.resource_server["pool1_api"].identifier == "my-api"
    error_message = "La clave del resource server debe ser <pool>_<servidor>"
  }

  assert {
    condition     = output.user_pool_ids == { pool1 = "us-east-1_MockPool1", pool2 = "us-east-1_MockPool1" }
    error_message = "user_pool_ids debe tener una entrada por pool con su id"
  }

  assert {
    condition     = toset(keys(output.user_pool_arns)) == toset(["pool1", "pool2"]) && toset(keys(output.user_pool_domains)) == toset(["pool1", "pool2"])
    error_message = "user_pool_arns y user_pool_domains deben tener una entrada por pool"
  }

  assert {
    condition     = output.user_pool_domains == { pool1 = "acme-demo-dev", pool2 = "acme-demo-dev-2" }
    error_message = "user_pool_domains debe devolver los dominios recibidos"
  }

  assert {
    condition     = toset(keys(output.user_pool_client_ids)) == toset(["pool1_mobile", "pool1_web", "pool2_admin"]) && toset(keys(output.identity_provider_ids)) == toset(["pool1_google"]) && toset(keys(output.resource_server_ids)) == toset(["pool1_api"])
    error_message = "Los outputs de clientes, identity providers y resource servers deben conservar sus claves"
  }
}

run "sin_pools_no_crea_nada" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {}
  }

  assert {
    condition     = length(aws_cognito_user_pool.pool) == 0 && length(aws_cognito_user_pool_domain.domain) == 0 && output.user_pool_ids == {}
    error_message = "Con user_pools vacío no se crea nada y user_pool_ids es un mapa vacío"
  }
}

# En v1.1.0 alias_attributes y auto_verified_attributes aceptan null explícito (el provider los trata como opcionales).
run "alias_y_auto_verified_null_como_en_v1_1_0" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      nulls = {
        name                     = "acme-demo-dev-nulls"
        alias_attributes         = null
        auto_verified_attributes = null
        password_policy = {
          minimum_length    = 8
          require_lowercase = true
          require_numbers   = true
          require_symbols   = true
          require_uppercase = true
        }
        domain  = "acme-demo-dev-nulls"
        clients = {}
      }
    }
  }

  assert {
    condition     = toset(keys(aws_cognito_user_pool.pool)) == toset(["nulls"]) && aws_cognito_user_pool.pool["nulls"].name == "acme-demo-dev-nulls"
    error_message = "Un pool con alias_attributes y auto_verified_attributes en null se crea igual que en v1.1.0"
  }
}
