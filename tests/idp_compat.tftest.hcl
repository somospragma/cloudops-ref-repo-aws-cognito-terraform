# Retrocompatibilidad con v1.1.0 de federated_identity_providers: con client_id, client_secret,
# authorize_scopes y attribute_mapping (la forma de v1.1.0) se crean los mismos recursos, con las
# mismas claves de for_each y los mismos atributos. Los valores esperados son literales calculados
# leyendo main.tf, locals.tf y outputs.tf de v1.1.0. Estas aserciones deben pasar sin cambios contra
# upstream/main.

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
          name                         = "web"
          generate_secret              = false
          allowed_oauth_flows          = ["code"]
          allowed_oauth_scopes         = ["openid"]
          callback_urls                = ["https://app.example.com/callback"]
          logout_urls                  = []
          supported_identity_providers = ["Google", "Facebook"]
        }
      }
      federated_identity_providers = {
        google = {
          provider_type     = "Google"
          provider_name     = "Google"
          client_id         = "gid"
          client_secret     = "gsecret"
          authorize_scopes  = "email profile"
          attribute_mapping = { email = "email", username = "sub" }
        }
        facebook = {
          provider_type     = "Facebook"
          provider_name     = "Facebook"
          client_id         = "fid"
          client_secret     = "fsecret"
          authorize_scopes  = "email public_profile"
          attribute_mapping = { email = "email" }
        }
      }
    }
  }
}

run "identity_providers_estructurados_como_en_v1_1_0" {
  command = apply

  providers = {
    aws.project = aws
  }

  assert {
    condition     = toset(keys(aws_cognito_identity_provider.identity)) == toset(["pool1_google", "pool1_facebook"])
    error_message = "Las claves del identity provider deben ser <pool>_<proveedor>"
  }

  assert {
    condition     = aws_cognito_identity_provider.identity["pool1_google"].provider_details == tomap({ client_id = "gid", client_secret = "gsecret", authorize_scopes = "email profile" })
    error_message = "provider_details de Google debe armarse con client_id, client_secret y authorize_scopes"
  }

  assert {
    condition     = aws_cognito_identity_provider.identity["pool1_facebook"].provider_details == tomap({ client_id = "fid", client_secret = "fsecret", authorize_scopes = "email public_profile" })
    error_message = "provider_details de Facebook debe armarse con client_id, client_secret y authorize_scopes"
  }

  assert {
    condition     = aws_cognito_identity_provider.identity["pool1_google"].attribute_mapping == tomap({ email = "email", username = "sub" }) && aws_cognito_identity_provider.identity["pool1_google"].provider_name == "Google" && aws_cognito_identity_provider.identity["pool1_google"].provider_type == "Google"
    error_message = "attribute_mapping, provider_name y provider_type deben ser los recibidos"
  }

  assert {
    condition     = aws_cognito_identity_provider.identity["pool1_google"].user_pool_id == "us-east-1_MockPool1"
    error_message = "El identity provider cuelga del pool del módulo"
  }

  assert {
    condition     = toset(keys(output.identity_provider_ids)) == toset(["pool1_google", "pool1_facebook"])
    error_message = "identity_provider_ids debe conservar las claves <pool>_<proveedor>"
  }

  assert {
    condition     = toset(keys(aws_cognito_user_pool_client.client)) == toset(["pool1_web"])
    error_message = "Los clientes no cambian"
  }
}

# Un consumidor que pasa client_secret desde una variable sensible sigue planificando (en v1.1.0 también).
run "client_secret_sensible_como_en_v1_1_0" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      pool1 = {
        name                     = "acme-demo-dev-pool1"
        alias_attributes         = ["email"]
        auto_verified_attributes = ["email"]
        password_policy = {
          minimum_length    = 8
          require_lowercase = true
          require_numbers   = true
          require_symbols   = true
          require_uppercase = true
        }
        domain  = "acme-demo-dev"
        clients = {}
        federated_identity_providers = {
          google = {
            provider_type     = "Google"
            provider_name     = "Google"
            client_id         = "gid"
            client_secret     = sensitive("gsecret")
            authorize_scopes  = "email profile"
            attribute_mapping = { email = "email" }
          }
        }
      }
    }
  }

  assert {
    condition     = toset(keys(aws_cognito_identity_provider.identity)) == toset(["pool1_google"]) && toset(keys(output.identity_provider_ids)) == toset(["pool1_google"])
    error_message = "Un client_secret sensible no debe romper la validación ni el for_each de los identity providers estructurados"
  }
}

# Igual que arriba, pero con el secreto en una variable sensible de un módulo llamador (el caso real).
run "client_secret_de_variable_sensible_como_en_v1_1_0" {
  command = plan

  module {
    source = "./tests/sensitive_caller"
  }

  providers = {
    aws.project = aws
  }

  variables {
    secret = "gsecret"
  }

  assert {
    condition     = toset(keys(output.identity_provider_ids)) == toset(["pool1_google"])
    error_message = "Un client_secret que viene de una variable sensible no debe romper la validación ni el for_each"
  }
}
