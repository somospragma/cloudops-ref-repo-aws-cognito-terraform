# **🚀 Módulo Terraform para Cognito: cloudops-ref-repo-aws-cognito-terraform**

## Descripción:

Este módulo de Terraform permite la creación de múltiples **Cognito User Pools** en AWS, incluyendo la configuración de dominios, clientes (app clients), proveedores de identidad federados (por ejemplo, Google y Facebook), Lambda triggers y personalización avanzada de tokens (access token customization) de forma opcional. Con este módulo, podrás gestionar de forma centralizada la infraestructura de autenticación de tus aplicaciones.

---

## Características

- **Múltiples User Pools:** Permite crear varios pools de usuarios según las necesidades de tu aplicación.
- **User Pool existente:** Con `existing_user_pool_id` el módulo no crea el pool ni el dominio y crea clientes, resource servers e identity providers sobre un pool que gestiona otro stack.
- **Configuración de Dominio:** Asigna a cada pool su propio dominio (utilizando el dominio predeterminado de Cognito o uno personalizado mediante un certificado ACM).
- **Clientes Asociados:** Define múltiples clientes para cada pool, configurando flujos OAuth, scopes, URLs de callback y logout.
- **Public Clients:** Soporte nativo para clientes públicos (SPA, mobile) con defaults seguros: `prevent_user_existence_errors`, `enable_token_revocation` y `auth_session_validity`.
- **Proveedores Federados Opcionales:** Habilita la autenticación a través de proveedores externos (por ejemplo, Google y Facebook) de forma opcional. Para OIDC, SAML y otros se pasa `provider_details` tal cual.
- **Grupos de usuarios:** Crea grupos (`aws_cognito_user_group`) opcionales en cada pool (también en pools existentes), con descripción, precedencia y rol IAM existente.
- **Resource Servers:** Configura servidores de recursos con scopes personalizados para proteger APIs.
- **Lambda Triggers:** Configura funciones Lambda para personalizar el flujo de autenticación (pre-registro, post-confirmación, migración de usuarios, etc.).
- **Pre Token Generation V2/V3:** Soporte para personalización de access tokens mediante `pre_token_generation_config` con versiones V2_0 y V3_0 (requiere plan Essentials o Plus).

---

Consulta CHANGELOG.md para la lista de cambios de cada versión. *Recomendamos encarecidamente que en tu código fijes la versión exacta que estás utilizando para que tu infraestructura permanezca estable y actualices las versiones de manera sistemática para evitar sorpresas.*

## Estructura del Módulo

El módulo cuenta con la siguiente estructura:

```bash
cloudops-ref-repo-aws-cognito-terraform/
├── tests/
│   ├── compat.tftest.hcl
│   ├── existing_user_pool.tftest.hcl
│   ├── groups_compat.tftest.hcl
│   ├── idp_compat.tftest.hcl
│   ├── idp_provider_details.tftest.hcl
│   ├── sensitive_caller/            (módulo auxiliar de las pruebas)
│   ├── sensitive_caller_custom/     (módulo auxiliar de las pruebas)
│   └── user_groups.tftest.hcl
└── sample/
    ├── main.tf
    ├── outputs.tf
    ├── providers.tf
    ├── terraform.auto.tfvars
    └── variables.tf
├── CHANGELOG.md
├── README.md
├── locals.tf
├── main.tf
├── outputs.tf
├── variables.tf
```

- Los archivos principales del módulo (`main.tf`, `outputs.tf`, `variables.tf`, `locals.tf`) se encuentran en el directorio raíz.
- `CHANGELOG.md` y `README.md` también están en el directorio raíz para fácil acceso.
- La carpeta `sample/` contiene un ejemplo de implementación del módulo.


## Uso del Módulo:

```hcl
module "cognito" {
  source = "./terraform-aws-cognito"

  user_pools = {
    pool1 = {
      name                     = "xxxx"
      alias_attributes         = ["xxxx"]
      auto_verified_attributes = ["xxxx"]
      password_policy = {
        minimum_length    = xx
        require_lowercase = true
        require_numbers   = true
        require_symbols   = false
        require_uppercase = true
      }
      domain = "xxxx"
      # certificate_arn solo se necesita si se usa un dominio personalizado
      # certificate_arn = "arn:aws:acm:us-east-1:123456789:certificate/xxxx"

      # Proveedores federados (opcional)
      federated_identity_providers = {
        google = {
          provider_type     = "Google"
          provider_name     = "Google"
          client_id         = "YOUR_GOOGLE_CLIENT_ID"
          client_secret     = "YOUR_GOOGLE_CLIENT_SECRET"
          authorize_scopes  = "email profile"
          attribute_mapping = {
            email    = "xxxx"
            username = "xxxx"
          }
        }
        facebook = {
          provider_type     = "Facebook"
          provider_name     = "Facebook"
          client_id         = "YOUR_FACEBOOK_CLIENT_ID"
          client_secret     = "YOUR_FACEBOOK_CLIENT_SECRET"
          authorize_scopes  = "email public_profile"
          attribute_mapping = {
            email    = "xxxx"
            username = "xxxx"
          }
        }
      }

      # Resource Servers (opcional)
      resource_servers = {
        api = {
          identifier = "my-api"
          name       = "My API"
          scopes = {
            read = {
              scope_name        = "read"
              scope_description = "Read access"
            }
            write = {
              scope_name        = "write"
              scope_description = "Write access"
            }
          }
        }
      }

      # Lambda Triggers (opcional)
      lambda_config = {
        pre_sign_up       = "arn:aws:lambda:us-east-1:123456789:function:pre-signup"
        post_confirmation = "arn:aws:lambda:us-east-1:123456789:function:post-confirm"
        custom_message    = "arn:aws:lambda:us-east-1:123456789:function:custom-msg"
      }

      # Pre Token Generation V2_0 (opcional, requiere plan Essentials o Plus)
      # Permite personalizar el access token (agregar claims, scopes, etc.)
      pre_token_generation_config = {
        lambda_arn     = "arn:aws:lambda:us-east-1:123456789:function:pre-token-gen"
        lambda_version = "V2_0"  # V1_0 = solo ID token, V2_0 = ID + access, V3_0 = ID + access + M2M
      }

      # Configuración de clientes para este pool
      clients = {
        clienteWeb = {
          name                         = "xxxx"
          generate_secret              = true
          allowed_oauth_flows          = ["xxxx"]
          allowed_oauth_scopes         = ["xxxx"]
          callback_urls                = ["xxxx"]
          logout_urls                  = ["xxxx"]
          supported_identity_providers = ["Google", "Facebook", "COGNITO"]
          explicit_auth_flows          = ["ALLOW_USER_SRP_AUTH", "ALLOW_REFRESH_TOKEN_AUTH"]
          access_token_validity        = 60
          id_token_validity            = 60
          refresh_token_validity       = 30
          token_validity_units = {
            access_token  = "minutes"
            id_token      = "minutes"
            refresh_token = "days"
          }
        }
        clienteMobile = {
          name                 = "xxxx"
          generate_secret      = false
          allowed_oauth_flows  = ["code"]
          allowed_oauth_scopes = ["openid", "email", "profile"]
          callback_urls        = ["myapp://callback"]
          logout_urls          = ["myapp://logout"]
          explicit_auth_flows  = ["ALLOW_USER_SRP_AUTH", "ALLOW_REFRESH_TOKEN_AUTH"]
          # Los siguientes campos usan defaults seguros:
          # supported_identity_providers         = ["COGNITO"]
          # allowed_oauth_flows_user_pool_client = true
          # prevent_user_existence_errors        = "ENABLED"
          # enable_token_revocation              = true
          # auth_session_validity                = 3
        }
      }
    }
  }
}
```

## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 0.13.1 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 5.32.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws.project"></a> [aws.project](#provider\_aws) | >= 5.32.0 |

## Resources

| Name | Type |
|------|------|
| [aws_cognito_user_pool.pool](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cognito_user_pool) | resource |
| [aws_cognito_user_pool_client.client](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cognito_user_pool_client) | resource |
| [aws_cognito_user_pool_domain.domain](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cognito_user_pool_domain) | resource |
| [aws_cognito_identity_provider.identity](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cognito_identity_provider) | resource |
| [aws_cognito_identity_provider.identity_custom](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cognito_identity_provider) | resource |
| [aws_cognito_resource_server.resource_server](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cognito_resource_server) | resource |
| [aws_cognito_user_group.group](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cognito_user_group) | resource |

## 📌 Variables

### 🔹 Configuración General

| Nombre          | Tipo   | Descripción | Predeterminado | Obligatorio |
|-----------------|--------|-------------|----------------|-------------|
| `client`        | string | Nombre del cliente. | - | Sí |
| `environment`   | string | Entorno de despliegue (dev, staging, prod, etc.). | - | Sí |
| `project`       | string | Nombre del proyecto. | - | Sí |
| `functionality` | string | Funcionalidad específica dentro del proyecto. | - | Sí |
| `application`   | string | Nombre de la aplicación asociada al API Gateway. | - | Sí |
| `aws_region`    | string | Región de AWS donde se desplegará la infraestructura. | - | Sí |

### 🔹 Configuración de User_pool

**Tipo:** `map(object({ ... }))`  
**Descripción:**  
Contiene la configuración para cada Cognito User Pool. Cada entrada del mapa define un pool con sus propiedades, clientes, proveedores de identidad federados y Lambda triggers.

### Estructura de cada pool

```hcl
object({
  existing_user_pool_id    = optional(string, null) // (Opcional) ID de un User Pool que ya existe. Si se define, el módulo no crea el pool ni el dominio (ver "Usar un User Pool existente").
  name                     = optional(string, null)       // Nombre del Cognito User Pool. Obligatorio si no se define existing_user_pool_id.
  alias_attributes         = optional(list(string), null) // Lista de atributos alias permitidos (ejemplo: ["email"]). Opcional; con existing_user_pool_id no se admite.
  auto_verified_attributes = optional(list(string), null) // Lista de atributos a verificar automáticamente (ejemplo: ["email"] o ["email", "phone_number"]). Opcional; con existing_user_pool_id no se admite.
  password_policy = optional(object({         // Configuración de la política de contraseñas. Obligatorio si no se define existing_user_pool_id.
    minimum_length    = number,               // Número mínimo de caracteres.
    require_lowercase = bool,                 // Se requiere al menos una letra minúscula.
    require_numbers   = bool,                 // Se requiere al menos un número.
    require_symbols   = bool,                 // Se requiere al menos un símbolo.
    require_uppercase = bool                  // Se requiere al menos una letra mayúscula.
  }), null)
  domain          = optional(string, null)   // Obligatorio si no se define existing_user_pool_id. Prefijo para el dominio del pool (por ejemplo, "pool1-miapp" se convierte en pool1-miapp.auth.<region>.amazoncognito.com).
  certificate_arn = optional(string, null)   // (Opcional) ARN del certificado ACM para dominios personalizados. Omitir o null para usar el dominio predeterminado.
  clients = map(object({                      // Configuración de los clientes (app clients) asociados al pool.
    name                         = string,    // Nombre del cliente.
    generate_secret              = bool,      // Indica si se debe generar un secret. false para public clients (SPA/mobile).
    allowed_oauth_flows          = list(string), // Flujos OAuth permitidos (ejemplo: ["implicit"] o ["code"]).
    allowed_oauth_scopes         = list(string), // Scopes permitidos (ejemplo: ["email", "openid"]).
    callback_urls                = list(string), // Lista de URLs de callback.
    logout_urls                  = list(string), // Lista de URLs de logout.
    supported_identity_providers         = optional(list(string), ["COGNITO"]) // (Opcional) Proveedores soportados. Default: ["COGNITO"].
    explicit_auth_flows                  = optional(list(string), []) // (Opcional) Flujos de autenticación explícitos.
    allowed_oauth_flows_user_pool_client = optional(bool, true)  // (Opcional) Habilita OAuth 2.0. Default: true.
    prevent_user_existence_errors        = optional(string, "ENABLED") // (Opcional) Evita enumeración de usuarios. Default: "ENABLED".
    enable_token_revocation              = optional(bool, true)   // (Opcional) Permite revocar refresh tokens. Default: true.
    auth_session_validity                = optional(number, 3)    // (Opcional) Duración de sesión auth en minutos (3-15). Default: 3.
    access_token_validity                = optional(number, 60)   // (Opcional) Validez del access token. Default: 60.
    id_token_validity                    = optional(number, 60)   // (Opcional) Validez del ID token. Default: 60.
    refresh_token_validity               = optional(number, 30)   // (Opcional) Validez del refresh token. Default: 30.
    token_validity_units = optional(object({   // (Opcional) Unidades de validez de tokens.
      access_token  = optional(string, "minutes")
      id_token      = optional(string, "minutes")
      refresh_token = optional(string, "days")
    }), {})
  }))
  federated_identity_providers = optional(map(object({  // (Opcional) Configuración de proveedores de identidad federados.
    provider_type     = string,            // Tipo de proveedor (ejemplo: "Google", "Facebook", "OIDC" o "SAML").
    provider_name     = string,            // Nombre que se usará en Cognito (ejemplo: "Google").
    client_id         = optional(string, null),  // Client ID obtenido al registrar la aplicación en el proveedor. Obligatorio si no se define provider_details.
    client_secret     = optional(string, null),  // Client Secret correspondiente. Obligatorio si no se define provider_details.
    authorize_scopes  = optional(string, null),  // Scopes autorizados (ejemplo: "email profile"). Obligatorio si no se define provider_details.
    attribute_mapping = optional(map(string), null),  // Mapeo de atributos entre el proveedor y Cognito.
    provider_details  = optional(map(string), null),  // Detalles del proveedor, se usan tal cual (ver "Identity providers OIDC y SAML"). No se combina con client_id, client_secret ni authorize_scopes.
    idp_identifiers   = optional(list(string), null)  // Identificadores del proveedor (por ejemplo, dominios de email para SAML).
  })), {})  // Valor por defecto: mapa vacío.
  resource_servers = optional(map(object({   // (Opcional) Configuración de servidores de recursos para APIs.
    identifier = string,                     // Identificador único del servidor de recursos.
    name       = string,                     // Nombre descriptivo del servidor de recursos.
    scopes = optional(map(object({           // (Opcional) Scopes personalizados para el servidor de recursos.
      scope_name        = string,            // Nombre del scope.
      scope_description = string             // Descripción del scope.
    })), {})
  })), {})
  user_groups = optional(map(object({        // (Opcional) Grupos de usuarios del pool.
    name        = string,                    // Nombre del grupo (único dentro del pool).
    description = optional(string, null),    // Descripción del grupo.
    precedence  = optional(number, null),    // Precedencia (entero >= 0); menor valor = mayor prioridad.
    role_arn    = optional(string, null)     // ARN de un rol IAM existente asociado al grupo (el módulo no crea roles).
  })), {})  // Valor por defecto: mapa vacío (no se crean grupos).
  admin_create_user_config = optional(object({     // (Opcional) Configuración de creación de usuarios.
    allow_admin_create_user_only = optional(bool, false) // true: solo administradores pueden crear usuarios (deshabilita auto-registro).
  }), null)  // Valor por defecto: null (se usa el default de AWS, auto-registro permitido).
  user_attribute_update_settings = optional(object({ // (Opcional) Verificación previa a la actualización de atributos.
    attributes_require_verification_before_update = list(string) // "email" y/o "phone_number"; deben estar en auto_verified_attributes.
  }), null)  // Valor por defecto: null (no se configura).
  lambda_config = optional(object({          // (Opcional) Lambda triggers para personalizar el flujo de autenticación.
    pre_sign_up                    = optional(string, null) // ARN de Lambda ejecutada antes del registro.
    post_confirmation              = optional(string, null) // ARN de Lambda ejecutada después de la confirmación.
    pre_authentication             = optional(string, null) // ARN de Lambda ejecutada antes de la autenticación.
    post_authentication            = optional(string, null) // ARN de Lambda ejecutada después de la autenticación.
    custom_message                 = optional(string, null) // ARN de Lambda para personalizar mensajes (verificación, MFA).
    define_auth_challenge          = optional(string, null) // ARN de Lambda para definir retos de autenticación custom.
    create_auth_challenge          = optional(string, null) // ARN de Lambda para crear retos de autenticación custom.
    verify_auth_challenge_response = optional(string, null) // ARN de Lambda para verificar respuestas a retos custom.
    pre_token_generation           = optional(string, null) // ARN de Lambda pre-generación de token (V1_0 solamente, solo modifica ID token).
    user_migration                 = optional(string, null) // ARN de Lambda para migrar usuarios desde otro sistema.
  }), null)  // Valor por defecto: null (no se configura lambda_config).
  pre_token_generation_config = optional(object({  // (Opcional) Configuración avanzada para personalización de access token.
    lambda_arn     = string                        // ARN de la Lambda para pre-generación de token.
    lambda_version = string                        // Versión del evento: "V1_0", "V2_0" o "V3_0".
  }), null)  // Requiere plan Essentials o Plus. Valor por defecto: null.
})
```

### 🔹 Usar un User Pool existente

Cuando el User Pool lo crea otro stack (u otro equipo) y solo necesitás agregarle app clients, resource servers o identity providers, definí `existing_user_pool_id` en la entrada. El módulo no crea `aws_cognito_user_pool` ni `aws_cognito_user_pool_domain` para esa entrada y cuelga `clients`, `resource_servers` y `federated_identity_providers` de ese ID.

```hcl
user_pools = {
  externo = {
    existing_user_pool_id = "us-east-1_AbCdEf123"

    clients = {
      m2m = {
        name                 = "demo-m2m"
        generate_secret      = true
        allowed_oauth_flows  = ["client_credentials"]
        allowed_oauth_scopes = ["demo-api/read"]
        callback_urls        = []
        logout_urls          = []
      }
    }

    resource_servers = {
      api = {
        identifier = "demo-api"
        name       = "Demo API"
        scopes = {
          read = { scope_name = "read", scope_description = "Lectura" }
        }
      }
    }
  }
}
```

- Las claves de `for_each` no cambian (`<pool>_<cliente>`, etc.) ni dependen de que el pool lo cree el módulo.
- Una entrada con `existing_user_pool_id` **no admite** `name`, `alias_attributes`, `auto_verified_attributes`, `password_policy`, `domain`, `certificate_arn`, `admin_create_user_config`, `user_attribute_update_settings`, `lambda_config` ni `pre_token_generation_config`: describen un pool que el módulo no gestiona y se descartarían en silencio, así que la validación los rechaza. Una entrada sin `existing_user_pool_id` exige `name`, `password_policy` y `domain` (el provider ya exigía `name` y `domain`, y `password_policy` se usaba sin valor por defecto); `alias_attributes` y `auto_verified_attributes` siguen siendo opcionales.
- `existing_user_pool_id` debe conocerse en el plan (literal, variable o data source). Si es un atributo de un recurso creado en el mismo apply, el plan falla con `Invalid for_each argument`.
- El módulo no valida que el pool exista ni que no tenga ya un cliente o proveedor con el mismo nombre.
- El output `user_pool_ids` incluye el ID recibido; `user_pool_arns` y `user_pool_domains` solo incluyen pools creados por el módulo.

### 🔹 Grupos de usuarios (`user_groups`)

```hcl
user_pools = {
  my-pool = {
    # ... configuración del pool (o existing_user_pool_id) ...
    user_groups = {
      admins = {
        name        = "admins"
        description = "Administradores"
        precedence  = 1
        role_arn    = "arn:aws:iam::123456789012:role/demo-admins" # rol existente; el módulo no crea roles
      }
      readers = { name = "readers" }
    }
  }
}
```

- Las claves de `for_each` son `<pool>_<grupo>`, igual que en clientes, identity providers y resource servers. Si dos combinaciones producen la misma clave (por ejemplo, pool `a_b` + grupo `c` y pool `a` + grupo `b_c`), Terraform falla con "Duplicate object key".
- Se validan `precedence` (entero >= 0) y que los `name` sean únicos dentro de cada pool.
- Funciona también con `existing_user_pool_id`: los grupos se crean en el pool existente.

### 🔹 Identity providers OIDC y SAML (`provider_details`)

`client_id`, `client_secret` y `authorize_scopes` alcanzan para Google o Facebook, pero no para OIDC ni SAML, que necesitan otras claves (`oidc_issuer`, `attributes_request_method`, `authorize_url`, `token_url`, `attributes_url`, `jwks_uri`, `MetadataURL`, etc.). Con `provider_details` se pasa el mapa tal cual a `aws_cognito_identity_provider`:

```hcl
federated_identity_providers = {
  corp = {
    provider_type = "OIDC"
    provider_name = "CorpOidc"
    provider_details = {
      client_id                 = "my-client-id"
      client_secret             = var.oidc_client_secret
      oidc_issuer               = "https://idp.example.com"
      attributes_request_method = "GET"
      authorize_scopes          = "openid email"
      authorize_url             = "https://idp.example.com/authorize"
      token_url                 = "https://idp.example.com/token"
      attributes_url            = "https://idp.example.com/userinfo"
      jwks_uri                  = "https://idp.example.com/jwks"
    }
    attribute_mapping = { email = "email" }
  }
  corp_saml = {
    provider_type    = "SAML"
    provider_name    = "CorpSaml"
    provider_details = { MetadataURL = "https://idp.example.com/metadata" }
    idp_identifiers  = ["example.com"]
  }
}
```

- Cada proveedor define `provider_details` **o bien** `client_id`, `client_secret` y `authorize_scopes`; combinarlos se rechaza (los campos estructurados se descartarían en silencio). `provider_details` no puede ser un mapa vacío. Un proveedor estructurado con alguno de los tres en `null` explícito también se rechaza (el API de Cognito exige esas tres claves para Google, Facebook y LoginWithAmazon).
- Los proveedores con `provider_details` se crean con el recurso `aws_cognito_identity_provider.identity_custom` (claves `<pool>_<proveedor>`, como en `identity`) y su `provider_details` se marca como **sensible** (puede incluir `client_secret`): se muestra como `(sensitive value)` en planes. Se marca el mapa completo, no solo el secreto.
- Los proveedores estructurados (Google, Facebook) siguen en `aws_cognito_identity_provider.identity` sin cambios. Su `provider_details` **no** se marca como sensible: hacerlo cambiaría el plan de quien ya los usa (Terraform muestra una actualización in-place solo por cambiar la marca).
- `attribute_mapping` pasa a ser opcional e `idp_identifiers` se acepta en ambos tipos de proveedor.
- Para no exponer el secreto en el código, pasalo desde una variable marcada `sensitive = true`: funciona tanto en `provider_details` como en `client_secret` (cubierto por tests con un módulo llamador que usa una variable sensible).
- Migrar un proveedor ya creado de la forma estructurada a `provider_details` cambia su dirección (`identity["k"]` pasa a `identity_custom["k"]`); sin ayuda Terraform haría destroy y create con el mismo `provider_name`. Usá un `moved` en el root del consumidor:

```hcl
moved {
  from = module.cognito.aws_cognito_identity_provider.identity["pool_corp"]
  to   = module.cognito.aws_cognito_identity_provider.identity_custom["pool_corp"]
}
```

### 🔹 Lambda Triggers disponibles

| Trigger | Descripción | Caso de uso |
|---------|-------------|-------------|
| `pre_sign_up` | Se ejecuta antes de registrar un usuario | Validaciones custom, auto-confirmación |
| `post_confirmation` | Se ejecuta después de confirmar un usuario | Enviar bienvenida, crear registros en BD |
| `pre_authentication` | Se ejecuta antes de autenticar | Validaciones adicionales, bloqueo por IP |
| `post_authentication` | Se ejecuta después de autenticar | Logging, analytics, actualizar último login |
| `custom_message` | Personaliza mensajes de verificación/MFA | Branding de emails, mensajes localizados |
| `define_auth_challenge` | Define el flujo de retos custom | Autenticación multi-factor personalizada |
| `create_auth_challenge` | Crea el reto de autenticación | Generar OTP, preguntas de seguridad |
| `verify_auth_challenge_response` | Verifica la respuesta al reto | Validar OTP, verificar respuestas |
| `pre_token_generation` | Modifica tokens antes de emitirlos (V1_0) | Agregar claims al ID token, roles dinámicos |
| `user_migration` | Migra usuarios de otro sistema | Migración gradual desde legacy auth |

### 🔹 Pre Token Generation Config (Access Token Customization)

Para personalizar el **access token** (agregar claims, scopes, o suprimir claims), utiliza `pre_token_generation_config` en lugar de `lambda_config.pre_token_generation`. Este campo permite configurar versiones V2_0 y V3_0 del evento de pre-generación de token.

| Versión | Plan requerido | Capacidades |
|---------|---------------|-------------|
| `V1_0` | Lite, Essentials, Plus | Solo personalización de ID token |
| `V2_0` | Essentials, Plus | Personalización de ID token + access token |
| `V3_0` | Essentials, Plus | Personalización de ID token + access token + M2M (client_credentials) |

**Ejemplo de uso:**

```hcl
user_pools = {
  my-pool = {
    # ... configuración del pool ...

    # Personalización de access token (V2_0)
    pre_token_generation_config = {
      lambda_arn     = "arn:aws:lambda:us-east-1:123456789012:function:pre-token-gen"
      lambda_version = "V2_0"
    }
  }
}
```

**Notas importantes:**
- Si se definen ambos (`lambda_config.pre_token_generation` y `pre_token_generation_config`), el ARN debe ser idéntico en ambos campos (requisito del provider AWS).
- Se recomienda usar únicamente `pre_token_generation_config` para nuevas implementaciones.
- El User Pool debe tener el plan Essentials o Plus para usar V2_0 o V3_0.

### 📤 Outputs

| **Nombre**          | **Descripción** | **Sensible** |
|--------------------------|-----------------------------------------------------------------------------------------------------------|---|
| user_pool_ids            | IDs de los Cognito User Pools de cada entrada: los creados por el módulo y, para las entradas con `existing_user_pool_id`, el ID recibido. | No |
| user_pool_arns           | ARNs de los Cognito User Pools creados por el módulo. Útil para configurar `aws_lambda_permission` con triggers. No incluye entradas con `existing_user_pool_id`. | No |
| user_pool_domains        | Dominios configurados para cada User Pool creado por el módulo. No incluye entradas con `existing_user_pool_id`. | No |
| user_pool_client_ids     | IDs de los clientes (app clients) creados para cada User Pool. | No |
| user_pool_client_secrets | Secrets de los clientes creados para cada User Pool. | **Sí** |
| identity_provider_ids    | IDs de los proveedores federados creados, estructurados o con `provider_details` (si se han definido en la configuración del pool). | No |
| resource_server_ids      | IDs de los Resource Servers creados para cada User Pool. | No |
| user_group_ids           | IDs de los grupos de usuarios creados (si se han definido en la configuración del pool). | No |
