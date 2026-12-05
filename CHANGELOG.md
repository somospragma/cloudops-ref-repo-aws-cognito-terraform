# Changelog

## [Unreleased]
### Added
- `existing_user_pool_id` (opcional) en cada entrada de `user_pools`: si se define, el módulo no crea `aws_cognito_user_pool` ni `aws_cognito_user_pool_domain` para esa entrada y crea los clientes, resource servers e identity providers sobre ese User Pool. El output `user_pool_ids` devuelve el ID recibido para esas entradas.
- Validaciones: una entrada con `existing_user_pool_id` rechaza los campos que describen el pool (`name`, `alias_attributes`, `auto_verified_attributes`, `password_policy`, `domain`, `certificate_arn`, `admin_create_user_config`, `user_attribute_update_settings`, `lambda_config`, `pre_token_generation_config`); una entrada sin él exige `name`, `password_policy` y `domain`; el ID debe tener formato de User Pool de Cognito.
- Tests con `terraform test` y `mock_provider` en `tests/`: retrocompatibilidad con v1.1.0 y comportamiento de `existing_user_pool_id`.

- `user_groups` (opcional, por entrada de `user_pools`): crea `aws_cognito_user_group` con `name`, `description`, `precedence` y `role_arn` (rol IAM existente; el módulo no crea roles), también sobre pools existentes. Claves de `for_each` `<pool>_<grupo>`. Por defecto no se crea ningún grupo. Output `user_group_ids`. Validaciones: `precedence` entero `>= 0` y nombres únicos por pool.

- `federated_identity_providers[*].provider_details` (opcional, `map(string)`): si se define se pasa tal cual a `aws_cognito_identity_provider`, lo que permite OIDC (`oidc_issuer`, `attributes_request_method`, endpoints, `jwks_uri`) y SAML (`MetadataURL`, etc.). No se puede combinar con `client_id`, `client_secret` ni `authorize_scopes`. Los proveedores con `provider_details` se crean en `aws_cognito_identity_provider.identity_custom`, con `provider_details` marcado como sensible; `identity_provider_ids` los incluye.
- `federated_identity_providers[*].idp_identifiers` (opcional) en ambos tipos de proveedor.
- Validaciones: cada proveedor define `provider_details` o bien `client_id`, `client_secret` y `authorize_scopes`; `provider_details` no puede ser vacío. Funcionan también cuando los secretos vienen de variables sensibles.

### Changed
- `name`, `alias_attributes`, `auto_verified_attributes`, `password_policy` y `domain` pasan a `optional(..., null)` en el tipo de `user_pools`; `name`, `password_policy` y `domain` se exigen mediante `validation` cuando no hay `existing_user_pool_id` (`alias_attributes` y `auto_verified_attributes` siguen siendo opcionales, como en la práctica lo eran).
- Descripciones de los outputs `user_pool_ids`, `user_pool_arns` y `user_pool_domains`.

- `client_id`, `client_secret`, `authorize_scopes` y `attribute_mapping` pasan a `optional(..., null)` en el tipo de `federated_identity_providers` (los tres primeros se exigen mediante `validation` cuando no hay `provider_details`).

### Compatibilidad
- Los proveedores con `client_id`, `client_secret` y `authorize_scopes` siguen en `aws_cognito_identity_provider.identity` con las mismas claves y atributos (`idp_identifiers` es `null` por defecto). Su `provider_details` NO se marca como sensible: marcarlo produciría una actualización in-place en el plan de los consumidores existentes. Un proveedor estructurado con `client_id`, `client_secret` o `authorize_scopes` en `null` explícito pasa a rechazarse con una `validation` (el API de Cognito exige esas claves para los tipos que el módulo podía expresar).
- `user_groups` tiene default `{}`: no crea ningún recurso nuevo y el plan es el mismo.
- Sin cambios para consumidores existentes: con la configuración actual el plan es el mismo (mismos recursos, mismas claves de `for_each`, mismos nombres y atributos). No se renombra ni elimina nada y no cambian `required_version` ni la versión mínima del provider. `name`, `password_policy` y `domain` siguen siendo obligatorios para quien no usa `existing_user_pool_id` (ahora lo exige una `validation` con mensaje propio en lugar del chequeo de tipo); `alias_attributes` y `auto_verified_attributes` aceptan `null` como antes.
- `user_pool_arns` y `user_pool_domains` no incluyen las entradas con `existing_user_pool_id` (no hay recurso del módulo).
