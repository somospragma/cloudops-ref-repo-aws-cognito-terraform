#Variables cognito

variable "user_pools" {
  description = "Mapa de configuraciones para cada Cognito User Pool, con clientes, dominio y (opcionalmente) proveedores de identidad"
  type = map(object({
    existing_user_pool_id    = optional(string, null)       # ID de un User Pool que ya existe (no lo gestiona este módulo). Si se define, no se crean el pool ni el dominio y los clientes, resource servers e identity providers de esta entrada se crean sobre ese pool
    name                     = optional(string, null)       # Obligatorio si no se define existing_user_pool_id
    alias_attributes         = optional(list(string), null) # Opcional; con existing_user_pool_id no se admite
    auto_verified_attributes = optional(list(string), null) # Opcional; con existing_user_pool_id no se admite
    password_policy = optional(object({                     # Obligatorio si no se define existing_user_pool_id
      minimum_length    = number
      require_lowercase = bool
      require_numbers   = bool
      require_symbols   = bool
      require_uppercase = bool
    }), null)
    domain          = optional(string, null) # Dominio para el User Pool (único por pool). Obligatorio si no se define existing_user_pool_id
    certificate_arn = optional(string, null) # ARN del certificado (si se usa dominio personalizado; null para dominio predeterminado)
    clients = map(object({
      name                                 = string
      generate_secret                      = bool
      allowed_oauth_flows                  = list(string)
      allowed_oauth_scopes                 = list(string)
      callback_urls                        = list(string)
      logout_urls                          = list(string)
      supported_identity_providers         = optional(list(string), ["COGNITO"])
      explicit_auth_flows                  = optional(list(string), [])
      allowed_oauth_flows_user_pool_client = optional(bool, true)
      prevent_user_existence_errors        = optional(string, "ENABLED")
      enable_token_revocation              = optional(bool, true)
      auth_session_validity                = optional(number, 3)
      access_token_validity                = optional(number, 60)
      id_token_validity                    = optional(number, 60)
      refresh_token_validity               = optional(number, 30)
      token_validity_units = optional(object({
        access_token  = optional(string, "minutes")
        id_token      = optional(string, "minutes")
        refresh_token = optional(string, "days")
      }), {})
    }))
    federated_identity_providers = optional(map(object({
      provider_type     = string                       # "Google", "Facebook", "OIDC", "SAML", etc.
      provider_name     = string                       # Nombre que se usará en Cognito (por ejemplo, "Google")
      client_id         = optional(string, null)       # Obligatorio si no se define provider_details
      client_secret     = optional(string, null)       # Obligatorio si no se define provider_details
      authorize_scopes  = optional(string, null)       # Ejemplo: "email profile". Obligatorio si no se define provider_details
      attribute_mapping = optional(map(string), null)  # Mapeo de atributos entre el proveedor y Cognito
      provider_details  = optional(map(string), null)  # Si se define, se usa tal cual (OIDC, SAML, etc.); no se combina con client_id, client_secret ni authorize_scopes
      idp_identifiers   = optional(list(string), null) # Identificadores del proveedor (por ejemplo, dominios de email para SAML)
    })), {})                                           # Valor por defecto: mapa vacío
    resource_servers = optional(map(object({
      identifier = string
      name       = string
      scopes = optional(map(object({
        scope_name        = string
        scope_description = string
      })), {})
    })), {})
    user_groups = optional(map(object({
      name        = string                 # Nombre del grupo (único dentro del pool)
      description = optional(string, null) # Descripción del grupo
      precedence  = optional(number, null) # Precedencia (entero >= 0); menor valor = mayor prioridad
      role_arn    = optional(string, null) # ARN de un rol IAM existente asociado al grupo (el módulo no crea roles)
    })), {})                               # Valor por defecto: mapa vacío (no se crean grupos). Funciona también con existing_user_pool_id
    admin_create_user_config = optional(object({
      allow_admin_create_user_only = optional(bool, false) # true: solo administradores pueden crear usuarios (deshabilita auto-registro)
    }), null)
    user_attribute_update_settings = optional(object({
      attributes_require_verification_before_update = list(string) # Atributos a verificar antes de actualizar: "email" y/o "phone_number"
    }), null)
    lambda_config = optional(object({
      pre_sign_up                    = optional(string, null) # ARN de Lambda para pre-registro
      post_confirmation              = optional(string, null) # ARN de Lambda post-confirmación
      pre_authentication             = optional(string, null) # ARN de Lambda pre-autenticación
      post_authentication            = optional(string, null) # ARN de Lambda post-autenticación
      custom_message                 = optional(string, null) # ARN de Lambda para mensajes personalizados
      define_auth_challenge          = optional(string, null) # ARN de Lambda para definir reto de auth
      create_auth_challenge          = optional(string, null) # ARN de Lambda para crear reto de auth
      verify_auth_challenge_response = optional(string, null) # ARN de Lambda para verificar respuesta de reto
      pre_token_generation           = optional(string, null) # ARN de Lambda pre-generación de token (V1_0 solamente)
      user_migration                 = optional(string, null) # ARN de Lambda para migración de usuarios
    }), null)
    pre_token_generation_config = optional(object({
      lambda_arn     = string # ARN de la Lambda para pre-generación de token
      lambda_version = string # Versión del evento: "V1_0", "V2_0" o "V3_0"
    }), null)                 # Configuración avanzada para personalizar access token (requiere plan Essentials o Plus)
  }))
  default = {}

  validation {
    condition = length([
      for k, p in var.user_pools : k
      if p.existing_user_pool_id == null ? (
        p.name == null || p.password_policy == null || p.domain == null
      ) : false
    ]) == 0
    error_message = "Cada entrada de user_pools sin existing_user_pool_id debe definir name, password_policy y domain."
  }

  validation {
    condition = length([
      for k, p in var.user_pools : k
      if p.existing_user_pool_id == null ? false : (
        p.name != null || p.alias_attributes != null || p.auto_verified_attributes != null || p.password_policy != null ||
        p.domain != null || p.certificate_arn != null || p.admin_create_user_config != null ||
        p.user_attribute_update_settings != null || p.lambda_config != null || p.pre_token_generation_config != null
      )
    ]) == 0
    error_message = "Una entrada de user_pools con existing_user_pool_id no crea el pool ni el dominio: no admite name, alias_attributes, auto_verified_attributes, password_policy, domain, certificate_arn, admin_create_user_config, user_attribute_update_settings, lambda_config ni pre_token_generation_config (se ignorarían en silencio)."
  }

  validation {
    condition = length([
      for k, p in var.user_pools : k
      if p.existing_user_pool_id == null ? false : !can(regex("^[\\w-]+_[0-9a-zA-Z]+$", p.existing_user_pool_id))
    ]) == 0
    error_message = "existing_user_pool_id debe tener el formato de un ID de User Pool de Cognito (por ejemplo, us-east-1_AbCdEf123)."
  }

  validation {
    condition = length(flatten([
      for pool_key, pool in var.user_pools : [
        for group_key, group in pool.user_groups : "${pool_key}/${group_key}"
        if group.precedence == null ? false : (group.precedence < 0 || floor(group.precedence) != group.precedence)
      ]
    ])) == 0
    error_message = "user_groups[*].precedence debe ser un entero mayor o igual a 0."
  }

  validation {
    condition = length([
      for pool_key, pool in var.user_pools : pool_key
      if length(distinct([for group in values(pool.user_groups) : group.name])) != length(pool.user_groups)
    ]) == 0
    error_message = "Los nombres (name) de user_groups deben ser únicos dentro de cada User Pool."
  }

  validation {
    condition = length(flatten([
      for pool_key, pool in var.user_pools : [
        for idp_key, idp in pool.federated_identity_providers : "${pool_key}/${idp_key}"
        if !can(keys(idp.provider_details)) ? (
          try(nonsensitive(idp.client_id), idp.client_id) == null || try(nonsensitive(idp.client_secret), idp.client_secret) == null || try(nonsensitive(idp.authorize_scopes), idp.authorize_scopes) == null
          ) : (
          try(nonsensitive(idp.client_id), idp.client_id) != null || try(nonsensitive(idp.client_secret), idp.client_secret) != null || try(nonsensitive(idp.authorize_scopes), idp.authorize_scopes) != null
        )
      ]
    ])) == 0
    error_message = "Cada federated_identity_providers debe definir provider_details, o bien client_id, client_secret y authorize_scopes; no se pueden combinar (los campos estructurados se descartarían en silencio)."
  }

  validation {
    condition = length(flatten([
      for pool_key, pool in var.user_pools : [
        for idp_key, idp in pool.federated_identity_providers : "${pool_key}/${idp_key}"
        if !can(keys(idp.provider_details)) ? false : length(idp.provider_details) == 0
      ]
    ])) == 0
    error_message = "provider_details no puede ser un mapa vacío."
  }
}