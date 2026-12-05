# user_groups: grupos de usuarios (aws_cognito_user_group) opcionales por User Pool.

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
      domain  = "acme-demo-dev"
      clients = {}
      user_groups = {
        admins = {
          name        = "admins"
          description = "Administradores"
          precedence  = 1
          role_arn    = "arn:aws:iam::123456789012:role/demo-admins"
        }
        readers = {
          name = "readers"
        }
      }
    }
    pool2 = {
      name                     = "acme-demo-dev-pool2"
      alias_attributes         = ["email"]
      auto_verified_attributes = ["email"]
      password_policy = {
        minimum_length    = 10
        require_lowercase = true
        require_numbers   = true
        require_symbols   = false
        require_uppercase = true
      }
      domain  = "acme-demo-dev-2"
      clients = {}
      user_groups = {
        admins = {
          name       = "admins"
          precedence = 0
        }
      }
    }
  }
}

run "crea_grupos_con_claves_pool_grupo" {
  command = apply

  providers = {
    aws.project = aws
  }

  assert {
    condition     = toset(keys(aws_cognito_user_group.group)) == toset(["pool1_admins", "pool1_readers", "pool2_admins"])
    error_message = "Las claves deben ser <pool>_<grupo>"
  }

  assert {
    condition     = aws_cognito_user_group.group["pool1_admins"].name == "admins" && aws_cognito_user_group.group["pool1_admins"].description == "Administradores" && aws_cognito_user_group.group["pool1_admins"].precedence == 1 && aws_cognito_user_group.group["pool1_admins"].role_arn == "arn:aws:iam::123456789012:role/demo-admins"
    error_message = "Los atributos del grupo deben ser los recibidos"
  }

  assert {
    condition     = aws_cognito_user_group.group["pool1_readers"].description == null && aws_cognito_user_group.group["pool1_readers"].precedence == null && aws_cognito_user_group.group["pool1_readers"].role_arn == null
    error_message = "description, precedence y role_arn son opcionales (null por defecto)"
  }

  assert {
    condition     = aws_cognito_user_group.group["pool2_admins"].precedence == 0
    error_message = "precedence = 0 es válido"
  }

  assert {
    condition     = aws_cognito_user_group.group["pool1_admins"].user_pool_id == "us-east-1_MockPool1"
    error_message = "El grupo cuelga del pool de su entrada"
  }

  assert {
    condition     = toset(keys(output.user_group_ids)) == toset(["pool1_admins", "pool1_readers", "pool2_admins"])
    error_message = "user_group_ids debe tener una entrada por grupo"
  }
}

run "sin_grupos_no_crea_nada" {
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
          minimum_length    = 10
          require_lowercase = true
          require_numbers   = true
          require_symbols   = false
          require_uppercase = true
        }
        domain  = "acme-demo-dev"
        clients = {}
      }
    }
  }

  assert {
    condition     = length(aws_cognito_user_group.group) == 0 && output.user_group_ids == {}
    error_message = "Sin user_groups no se crean grupos"
  }
}

run "rechaza_precedence_negativa" {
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
          minimum_length    = 10
          require_lowercase = true
          require_numbers   = true
          require_symbols   = false
          require_uppercase = true
        }
        domain      = "acme-demo-dev"
        clients     = {}
        user_groups = { g = { name = "g", precedence = -1 } }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "rechaza_nombres_repetidos_en_el_pool" {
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
          minimum_length    = 10
          require_lowercase = true
          require_numbers   = true
          require_symbols   = false
          require_uppercase = true
        }
        domain      = "acme-demo-dev"
        clients     = {}
        user_groups = { a = { name = "same" }, b = { name = "same" } }
      }
    }
  }

  expect_failures = [var.user_pools]
}

run "grupos_en_un_pool_existente" {
  command = apply

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id = "us-east-1_ExtPool01"
        clients               = {}
        user_groups = {
          admins = { name = "admins", precedence = 1 }
        }
      }
    }
  }

  assert {
    condition     = aws_cognito_user_group.group["ext_admins"].user_pool_id == "us-east-1_ExtPool01" && length(aws_cognito_user_pool.pool) == 0
    error_message = "Los grupos de una entrada con existing_user_pool_id se crean en el pool existente"
  }
}

run "rechaza_precedence_no_entera" {
  command = plan

  providers = {
    aws.project = aws
  }

  variables {
    user_pools = {
      ext = {
        existing_user_pool_id = "us-east-1_ExtPool01"
        clients               = {}
        user_groups = {
          g = { name = "g", precedence = 1.5 }
        }
      }
    }
  }

  expect_failures = [var.user_pools]
}
