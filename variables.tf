#Variables cognito

variable "user_pools" {
  description = "Mapa de configuraciones para cada Cognito User Pool, con clientes, dominio y (opcionalmente) proveedores de identidad"
  type = map(object({
    name                     = string
    alias_attributes         = list(string)
    auto_verified_attributes = list(string)
    password_policy = object({
      minimum_length    = number
      require_lowercase = bool
      require_numbers   = bool
      require_symbols   = bool
      require_uppercase = bool
    })
    domain          = string                 # Dominio para el User Pool (único por pool)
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
      provider_type     = string # "Google", "Facebook", etc.
      provider_name     = string # Nombre que se usará en Cognito (por ejemplo, "Google")
      client_id         = string
      client_secret     = string
      authorize_scopes  = string # Ejemplo: "email profile"
      attribute_mapping = map(string)
    })), {}) # Valor por defecto: mapa vacío
    resource_servers = optional(map(object({
      identifier = string
      name       = string
      scopes = optional(map(object({
        scope_name        = string
        scope_description = string
      })), {})
    })), {})
    admin_create_user_config = optional(object({
      allow_admin_create_user_only = optional(bool, false) # true: solo administradores pueden crear usuarios (deshabilita auto-registro)
    }), null)
    user_attribute_update_settings = optional(object({
      attributes_require_verification_before_update = list(string) # Atributos a verificar antes de actualizar: "email" y/o "phone_number"
    }), null)
    schema = optional(list(object({
      name                     = string                # Nombre del atributo SIN el prefijo "custom:" (para atributos custom)
      attribute_data_type      = string                # "String", "Number", "DateTime" o "Boolean"
      mutable                  = optional(bool, true)  # Si el valor puede modificarse después de creado el usuario
      required                 = optional(bool, false) # Si el atributo es obligatorio en el registro
      developer_only_attribute = optional(bool, false) # Si solo el desarrollador (API admin) puede modificarlo
      string_attribute_constraints = optional(object({
        min_length = optional(string)
        max_length = optional(string)
      }))
      number_attribute_constraints = optional(object({
        min_value = optional(string)
        max_value = optional(string)
      }))
    })), []) # Atributos del esquema. IMPORTANTE: no se pueden modificar ni eliminar una vez creados.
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
    condition = alltrue(flatten([
      for pool in values(var.user_pools) : [
        for attr in pool.schema : contains(["String", "Number", "DateTime", "Boolean"], attr.attribute_data_type)
      ]
    ]))
    error_message = "schema[*].attribute_data_type debe ser uno de: String, Number, DateTime, Boolean."
  }

  validation {
    condition = alltrue(flatten([
      for pool in values(var.user_pools) : [
        for attr in pool.schema : !(attr.string_attribute_constraints != null && attr.number_attribute_constraints != null)
      ]
    ]))
    error_message = "Un atributo de schema no puede definir string_attribute_constraints y number_attribute_constraints a la vez."
  }

  validation {
    condition = alltrue(flatten([
      for pool in values(var.user_pools) : [
        for attr in pool.schema : (
          (attr.string_attribute_constraints == null || attr.attribute_data_type == "String") &&
          (attr.number_attribute_constraints == null || attr.attribute_data_type == "Number")
        )
      ]
    ]))
    error_message = "string_attribute_constraints solo aplica a atributos String y number_attribute_constraints solo a atributos Number."
  }

  validation {
    condition = alltrue([
      for pool in values(var.user_pools) :
      length(distinct([for attr in pool.schema : attr.name])) == length(pool.schema)
    ])
    error_message = "Los nombres de los atributos de schema deben ser únicos dentro de cada user pool."
  }
}
