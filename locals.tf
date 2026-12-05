locals {
  # Pools que crea el módulo (sin existing_user_pool_id)
  managed_user_pools = { for pool_key, pool in var.user_pools : pool_key => pool if pool.existing_user_pool_id == null }

  # ID del pool de cada entrada: el creado por el módulo o el existente recibido. Las claves son disjuntas.
  user_pool_ids = merge(
    { for pool_key, pool in aws_cognito_user_pool.pool : pool_key => pool.id },
    { for pool_key, pool in var.user_pools : pool_key => pool.existing_user_pool_id if pool.existing_user_pool_id != null },
  )

  user_pool_clients = flatten([
    for pool_key, pool in var.user_pools : [
      for client_key, client in pool.clients : {
        id                                   = "${pool_key}_${client_key}"
        user_pool_id                         = local.user_pool_ids[pool_key]
        name                                 = client.name
        generate_secret                      = client.generate_secret
        allowed_oauth_flows                  = client.allowed_oauth_flows
        allowed_oauth_scopes                 = client.allowed_oauth_scopes
        callback_urls                        = client.callback_urls
        logout_urls                          = client.logout_urls
        supported_identity_providers         = client.supported_identity_providers
        explicit_auth_flows                  = client.explicit_auth_flows
        allowed_oauth_flows_user_pool_client = client.allowed_oauth_flows_user_pool_client
        prevent_user_existence_errors        = client.prevent_user_existence_errors
        enable_token_revocation              = client.enable_token_revocation
        auth_session_validity                = client.auth_session_validity
        access_token_validity                = client.access_token_validity
        id_token_validity                    = client.id_token_validity
        refresh_token_validity               = client.refresh_token_validity
        token_validity_units                 = client.token_validity_units
      }
    ]
  ])

  user_pool_clients_map = { for client in local.user_pool_clients : client.id => client }

  user_pool_identity_providers = flatten([
    for pool_key, pool in var.user_pools : [
      for idp_key, idp in lookup(pool, "federated_identity_providers", {}) : {
        id                = "${pool_key}_${idp_key}"
        user_pool_id      = local.user_pool_ids[pool_key]
        provider_name     = idp.provider_name
        provider_type     = idp.provider_type
        attribute_mapping = idp.attribute_mapping
        idp_identifiers   = idp.idp_identifiers
        provider_details = {
          client_id        = idp.client_id
          client_secret    = idp.client_secret
          authorize_scopes = idp.authorize_scopes
        }
        provider_details_custom = idp.provider_details
      }
    ]
  ])

  # Identity providers con provider_details estructurado (client_id, client_secret, authorize_scopes)
  identity_providers_map = { for idp in local.user_pool_identity_providers : idp.id => idp if !can(keys(idp.provider_details_custom)) }

  # Identity providers con provider_details libre (OIDC, SAML, etc.)
  identity_providers_custom_map = { for idp in local.user_pool_identity_providers : idp.id => idp if can(keys(idp.provider_details_custom)) }

  user_pool_resource_servers = flatten([
    for pool_key, pool in var.user_pools : [
      for rs_key, rs in lookup(pool, "resource_servers", {}) : {
        id           = "${pool_key}_${rs_key}"
        user_pool_id = local.user_pool_ids[pool_key]
        identifier   = rs.identifier
        name         = rs.name
        scopes       = rs.scopes
      }
    ]
  ])

  resource_servers_map = { for rs in local.user_pool_resource_servers : rs.id => rs }

  user_pool_groups = flatten([
    for pool_key, pool in var.user_pools : [
      for group_key, group in pool.user_groups : {
        id           = "${pool_key}_${group_key}"
        user_pool_id = local.user_pool_ids[pool_key]
        name         = group.name
        description  = group.description
        precedence   = group.precedence
        role_arn     = group.role_arn
      }
    ]
  ])

  user_groups_map = { for group in local.user_pool_groups : group.id => group }
}
