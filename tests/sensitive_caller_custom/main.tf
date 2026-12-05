# Módulo auxiliar de las pruebas: consume el módulo con un secreto que viene de una variable
# marcada como sensible, como hace un consumidor real.
terraform {
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      configuration_aliases = [aws.project]
    }
  }
}

variable "secret" {
  type      = string
  sensitive = true
}

module "cognito" {
  source = "../.."
  providers = {
    aws.project = aws.project
  }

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
          client_secret     = var.secret
          authorize_scopes  = "email profile"
          attribute_mapping = { email = "email" }
        }
        corp = {
          provider_type = "OIDC"
          provider_name = "CorpOidc"
          provider_details = {
            client_id                 = "oidc-client"
            client_secret             = var.secret
            oidc_issuer               = "https://idp.example.com"
            attributes_request_method = "GET"
          }
        }
      }
    }
  }
}

output "identity_provider_ids" {
  value = module.cognito.identity_provider_ids
}
