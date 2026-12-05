# existing_user_pool_id: el módulo cuelga clientes, resource servers e identity providers
# de un User Pool que ya existe, sin crear el pool ni el dominio.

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
    ext = {
      existing_user_pool_id = "us-east-1_ExtPool01"
      clients = {
        m2m = {
          name                                 = "m2m"
          generate_secret                      = true
          allowed_oauth_flows                  = ["client_credentials"]
          allowed_oauth_scopes                 = ["my-api/read"]
          callback_urls                        = []
          logout_urls                          = []
          supported_identity_providers         = ["COGNITO"]
          allowed_oauth_flows_user_pool_client = true
        }
      }
      federated_identity_providers = {
        corp = {
          provider_type     = "Google"
          provider_name     = "Corp"
          client_id         = "cid"
          client_secret     = "csecret"
          authorize_scopes  = "email"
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
              scope_description = "Read"
            }
          }
        }
      }
    }
  }
}

run "pool_existente_no_crea_pool_ni_dominio" {
  command = apply

  providers = {
    aws.project = aws
  }

  assert {
    condition     = length(aws_cognito_user_pool.pool) == 0
    error_message = "No debe crear aws_cognito_user_pool para una entrada con existing_user_pool_id"
  }

  assert {
    condition     = length(aws_cognito_user_pool_domain.domain) == 0
    error_message = "No debe crear dominio para una entrada con existing_user_pool_id"
  }

  assert {
    condition     = aws_cognito_user_pool_client.client["ext_m2m"].user_pool_id == "us-east-1_ExtPool01"
    error_message = "El cliente debe colgar del pool existente"
  }

  assert {
    condition     = aws_cognito_resource_server.resource_server["ext_api"].user_pool_id == "us-east-1_ExtPool01"
    error_message = "El resource server debe colgar del pool existente"
  }

  assert {
    condition     = aws_cognito_identity_provider.identity["ext_corp"].user_pool_id == "us-east-1_ExtPool01"
    error_message = "El identity provider debe colgar del pool existente"
  }

  assert {
    condition     = output.user_pool_ids == { ext = "us-east-1_ExtPool01" }
    error_message = "user_pool_ids debe devolver el id recibido para los pools externos"
  }

  assert {
    condition     = output.user_pool_arns == {} && output.user_pool_domains == {}
    error_message = "user_pool_arns y user_pool_domains no incluyen pools externos"
  }
}

run "pool_creado_y_pool_existente_conviven" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      own = {
        name                     = "acme-demo-dev-own"
        alias_attributes         = ["email"]
        auto_verified_attributes = ["email"]
        password_policy = {
          minimum_length    = 8
          require_lowercase = true
          require_numbers   = true
          require_symbols   = false
          require_uppercase = true
        }
        domain = "acme-demo-dev-own"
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
      ext = {
        existing_user_pool_id = "us-east-1_ExtPool01"
        clients = {
          m2m = {
            name                 = "m2m"
            generate_secret      = true
            allowed_oauth_flows  = ["client_credentials"]
            allowed_oauth_scopes = ["my-api/read"]
            callback_urls        = []
            logout_urls          = []
          }
        }
      }
    }
  }

  assert {
    condition     = toset(keys(aws_cognito_user_pool.pool)) == toset(["own"]) && toset(keys(aws_cognito_user_pool_domain.domain)) == toset(["own"])
    error_message = "Solo la entrada sin existing_user_pool_id crea pool y dominio"
  }

  assert {
    condition     = output.user_pool_ids == { own = "us-east-1_MockPool1", ext = "us-east-1_ExtPool01" }
    error_message = "user_pool_ids debe incluir los pools creados y los externos"
  }

  assert {
    condition     = aws_cognito_user_pool_client.client["own_web"].user_pool_id == "us-east-1_MockPool1" && aws_cognito_user_pool_client.client["ext_m2m"].user_pool_id == "us-east-1_ExtPool01"
    error_message = "Cada cliente cuelga del pool de su entrada"
  }

  assert {
    condition     = toset(keys(output.user_pool_arns)) == toset(["own"])
    error_message = "user_pool_arns solo incluye pools creados"
  }
}

run "rechaza_name_con_pool_existente" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id = "us-east-1_ExtPool01"
        name                  = "ignorado"
        clients               = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_domain_con_pool_existente" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id = "us-east-1_ExtPool01"
        domain                = "ignorado"
        clients               = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_lambda_config_con_pool_existente" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id = "us-east-1_ExtPool01"
        lambda_config         = { pre_sign_up = "arn:aws:lambda:us-east-1:123456789012:function:x" }
        clients               = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_password_policy_con_pool_existente" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id = "us-east-1_ExtPool01"
        password_policy = {
          minimum_length    = 8
          require_lowercase = true
          require_numbers   = true
          require_symbols   = true
          require_uppercase = true
        }
        clients = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_pool_nuevo_sin_name" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      own = {
        alias_attributes         = ["email"]
        auto_verified_attributes = ["email"]
        password_policy = {
          minimum_length    = 8
          require_lowercase = true
          require_numbers   = true
          require_symbols   = true
          require_uppercase = true
        }
        domain  = "acme-demo-dev-own"
        clients = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_pool_nuevo_sin_domain" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      own = {
        name                     = "acme-demo-dev-own"
        alias_attributes         = ["email"]
        auto_verified_attributes = ["email"]
        password_policy = {
          minimum_length    = 8
          require_lowercase = true
          require_numbers   = true
          require_symbols   = true
          require_uppercase = true
        }
        clients = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_id_con_formato_invalido" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id = "no-es-un-id"
        clients               = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "acepta_pool_nuevo_sin_alias_attributes" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      own = {
        name                     = "acme-demo-dev-own"
        auto_verified_attributes = ["email"]
        password_policy = {
          minimum_length    = 8
          require_lowercase = true
          require_numbers   = true
          require_symbols   = true
          require_uppercase = true
        }
        domain  = "acme-demo-dev-own"
        clients = {}
      }
    }
  }

  assert {
    condition     = toset(keys(aws_cognito_user_pool.pool)) == toset(["own"])
    error_message = "alias_attributes y auto_verified_attributes son opcionales (en upstream/main también planifican con null)"
  }
}

run "acepta_pool_nuevo_sin_auto_verified_attributes" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      own = {
        name             = "acme-demo-dev-own"
        alias_attributes = ["email"]
        password_policy = {
          minimum_length    = 8
          require_lowercase = true
          require_numbers   = true
          require_symbols   = true
          require_uppercase = true
        }
        domain  = "acme-demo-dev-own"
        clients = {}
      }
    }
  }

  assert {
    condition     = toset(keys(aws_cognito_user_pool.pool)) == toset(["own"])
    error_message = "alias_attributes y auto_verified_attributes son opcionales (en upstream/main también planifican con null)"
  }
}

run "rechaza_pool_nuevo_sin_password_policy" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      own = {
        name                     = "acme-demo-dev-own"
        alias_attributes         = ["email"]
        auto_verified_attributes = ["email"]
        domain                   = "acme-demo-dev-own"
        clients                  = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_certificate_arn_con_pool_existente" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id = "us-east-1_ExtPool01"
        certificate_arn       = "arn:aws:acm:us-east-1:123456789012:certificate/11111111-2222-3333-4444-555555555555"
        clients               = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_admin_create_user_config_con_pool_existente" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id    = "us-east-1_ExtPool01"
        admin_create_user_config = { allow_admin_create_user_only = true }
        clients                  = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_user_attribute_update_settings_con_pool_existente" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id          = "us-east-1_ExtPool01"
        user_attribute_update_settings = { attributes_require_verification_before_update = ["email"] }
        clients                        = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_pre_token_generation_config_con_pool_existente" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id       = "us-east-1_ExtPool01"
        pre_token_generation_config = { lambda_arn = "arn:aws:lambda:us-east-1:123456789012:function:x", lambda_version = "V2_0" }
        clients                     = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_alias_attributes_con_pool_existente" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id = "us-east-1_ExtPool01"
        alias_attributes      = ["email"]
        clients               = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_auto_verified_attributes_con_pool_existente" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id    = "us-east-1_ExtPool01"
        auto_verified_attributes = ["email"]
        clients                  = {}
      }
    }
  }

  expect_failures = [var.user_pools]
}
