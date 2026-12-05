# provider_details libre (OIDC, SAML, etc.) en federated_identity_providers.
# issensitive() requiere Terraform >= 1.8 (terraform test ya requiere >= 1.7 con mock_provider).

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
          supported_identity_providers = ["CorpOidc", "Google"]
        }
      }
      federated_identity_providers = {
        corp = {
          provider_type = "OIDC"
          provider_name = "CorpOidc"
          provider_details = {
            client_id                 = "oidc-client"
            client_secret             = "oidc-secret"
            oidc_issuer               = "https://idp.example.com"
            attributes_request_method = "GET"
            authorize_scopes          = "openid email"
            authorize_url             = "https://idp.example.com/authorize"
            token_url                 = "https://idp.example.com/token"
            attributes_url            = "https://idp.example.com/userinfo"
            jwks_uri                  = "https://idp.example.com/jwks"
          }
          attribute_mapping = { email = "email" }
          idp_identifiers   = ["example.com"]
        }
        google = {
          provider_type     = "Google"
          provider_name     = "Google"
          client_id         = "gid"
          client_secret     = "gsecret"
          authorize_scopes  = "email profile"
          attribute_mapping = { email = "email" }
        }
      }
    }
  }
}

run "provider_details_libre_se_usa_tal_cual_y_es_sensible" {
  command = apply

  providers = {
    aws.project = aws
  }

  assert {
    condition     = toset(keys(aws_cognito_identity_provider.identity_custom)) == toset(["pool1_corp"])
    error_message = "El proveedor con provider_details va al recurso identity_custom con clave <pool>_<proveedor>"
  }

  assert {
    condition     = toset(keys(aws_cognito_identity_provider.identity)) == toset(["pool1_google"])
    error_message = "El proveedor estructurado sigue en identity"
  }

  assert {
    condition = nonsensitive(aws_cognito_identity_provider.identity_custom["pool1_corp"].provider_details) == tomap({
      client_id                 = "oidc-client"
      client_secret             = "oidc-secret"
      oidc_issuer               = "https://idp.example.com"
      attributes_request_method = "GET"
      authorize_scopes          = "openid email"
      authorize_url             = "https://idp.example.com/authorize"
      token_url                 = "https://idp.example.com/token"
      attributes_url            = "https://idp.example.com/userinfo"
      jwks_uri                  = "https://idp.example.com/jwks"
    })
    error_message = "provider_details libre debe pasarse sin agregar ni quitar claves"
  }

  assert {
    condition     = issensitive(aws_cognito_identity_provider.identity_custom["pool1_corp"].provider_details)
    error_message = "provider_details libre debe marcarse como sensible (puede incluir client_secret)"
  }

  assert {
    condition     = aws_cognito_identity_provider.identity_custom["pool1_corp"].idp_identifiers == tolist(["example.com"]) && aws_cognito_identity_provider.identity_custom["pool1_corp"].attribute_mapping == tomap({ email = "email" })
    error_message = "idp_identifiers y attribute_mapping deben pasarse"
  }

  assert {
    condition     = aws_cognito_identity_provider.identity_custom["pool1_corp"].user_pool_id == "us-east-1_MockPool1"
    error_message = "El identity provider cuelga del pool del módulo"
  }

  assert {
    condition     = issensitive(aws_cognito_identity_provider.identity["pool1_google"].provider_details) == false
    error_message = "El provider_details estructurado no cambia (marcarlo como sensible alteraría el plan de consumidores existentes)"
  }

  assert {
    condition     = toset(keys(output.identity_provider_ids)) == toset(["pool1_corp", "pool1_google"])
    error_message = "identity_provider_ids incluye ambos tipos de proveedor"
  }
}

run "saml_sin_attribute_mapping" {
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
          saml = {
            provider_type    = "SAML"
            provider_name    = "CorpSaml"
            provider_details = { MetadataURL = "https://idp.example.com/metadata" }
            idp_identifiers  = ["example.com"]
          }
        }
      }
    }
  }

  assert {
    condition     = nonsensitive(aws_cognito_identity_provider.identity_custom["pool1_saml"].provider_details) == tomap({ MetadataURL = "https://idp.example.com/metadata" }) && length(aws_cognito_identity_provider.identity) == 0
    error_message = "attribute_mapping es opcional y SAML va a identity_custom"
  }
}

run "rechaza_provider_details_con_client_id" {
  command = plan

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
          corp = {
            provider_type    = "OIDC"
            provider_name    = "CorpOidc"
            client_id        = "se-descartaria"
            provider_details = { oidc_issuer = "https://idp.example.com" }
          }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_provider_details_con_client_secret" {
  command = plan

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
          corp = {
            provider_type    = "OIDC"
            provider_name    = "CorpOidc"
            client_secret    = "se-descartaria"
            provider_details = { oidc_issuer = "https://idp.example.com" }
          }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_provider_details_con_authorize_scopes" {
  command = plan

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
          corp = {
            provider_type    = "OIDC"
            provider_name    = "CorpOidc"
            authorize_scopes = "se descartaria"
            provider_details = { oidc_issuer = "https://idp.example.com" }
          }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_proveedor_sin_provider_details_ni_campos_estructurados" {
  command = plan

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
          corp = {
            provider_type = "OIDC"
            provider_name = "CorpOidc"
          }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_estructurado_incompleto" {
  command = plan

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
            provider_type = "Google"
            provider_name = "Google"
            client_id     = "gid"
            client_secret = "gsecret"
          }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_estructurado_sin_client_id" {
  command = plan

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
            provider_type    = "Google"
            provider_name    = "Google"
            client_secret    = "gsecret"
            authorize_scopes = "email"
          }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_estructurado_sin_client_secret" {
  command = plan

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
            provider_type    = "Google"
            provider_name    = "Google"
            client_id        = "gid"
            authorize_scopes = "email"
          }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_provider_details_vacio" {
  command = plan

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
          corp = {
            provider_type    = "OIDC"
            provider_name    = "CorpOidc"
            provider_details = {}
          }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "valores_sensibles_en_estructurado_y_en_provider_details" {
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
            idp_identifiers   = ["google.example.com"]
          }
          corp = {
            provider_type = "OIDC"
            provider_name = "CorpOidc"
            provider_details = {
              client_id                 = "oidc-client"
              client_secret             = sensitive("oidc-secret")
              oidc_issuer               = "https://idp.example.com"
              attributes_request_method = "GET"
            }
          }
        }
      }
    }
  }

  assert {
    condition     = toset(keys(aws_cognito_identity_provider.identity)) == toset(["pool1_google"]) && toset(keys(aws_cognito_identity_provider.identity_custom)) == toset(["pool1_corp"])
    error_message = "Los secretos sensibles no deben romper los for_each: cada proveedor va a su recurso"
  }

  assert {
    condition     = issensitive(aws_cognito_identity_provider.identity_custom["pool1_corp"].provider_details)
    error_message = "provider_details libre sigue siendo sensible"
  }

  assert {
    condition     = aws_cognito_identity_provider.identity["pool1_google"].idp_identifiers == tolist(["google.example.com"])
    error_message = "idp_identifiers se pasa también en el recurso estructurado"
  }

  assert {
    condition     = toset(keys(output.identity_provider_ids)) == toset(["pool1_corp", "pool1_google"])
    error_message = "identity_provider_ids incluye ambos tipos de proveedor"
  }
}

run "rechaza_provider_details_sensible_con_client_id" {
  command = plan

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
          corp = {
            provider_type    = "OIDC"
            provider_name    = "CorpOidc"
            client_id        = "se-descartaria"
            provider_details = { client_secret = sensitive("oidc-secret"), oidc_issuer = "https://idp.example.com" }
          }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_estructurado_sensible_sin_authorize_scopes" {
  command = plan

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
            provider_type = "Google"
            provider_name = "Google"
            client_id     = "gid"
            client_secret = sensitive("gsecret")
          }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_provider_details_vacio_junto_a_secretos_sensibles" {
  command = plan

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
          corp = {
            provider_type    = "OIDC"
            provider_name    = "CorpOidc"
            provider_details = {}
          }
          google = {
            provider_type    = "Google"
            provider_name    = "Google"
            client_id        = "gid"
            client_secret    = sensitive("gsecret")
            authorize_scopes = "email"
          }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "secretos_de_variable_sensible_en_estructurado_y_en_provider_details" {
  command = plan

  module {
    source = "./tests/sensitive_caller_custom"
  }

  providers = {
    aws.project = aws
  }

  variables {
    secret = "s3cr3t"
  }

  assert {
    condition     = toset(keys(output.identity_provider_ids)) == toset(["pool1_corp", "pool1_google"])
    error_message = "Con secretos de una variable sensible, los dos for_each (estructurado y provider_details) siguen funcionando"
  }
}
