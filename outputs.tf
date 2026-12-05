output "user_pool_ids" {
  description = "IDs de los Cognito User Pools de cada entrada: los creados por el módulo y los recibidos en existing_user_pool_id"
  value       = local.user_pool_ids
}

output "user_pool_domains" {
  description = "Dominio configurado para cada User Pool creado por el módulo (las entradas con existing_user_pool_id no aparecen)"
  value       = { for k, domain in aws_cognito_user_pool_domain.domain : k => domain.domain }
}

output "user_pool_client_ids" {
  description = "IDs de los clientes creados para cada User Pool"
  value       = { for k, client in aws_cognito_user_pool_client.client : k => client.id }
}

output "user_pool_client_secrets" {
  description = "Secreto de los clientes creados para cada User Pool"
  value       = { for k, client in aws_cognito_user_pool_client.client : k => client.client_secret }
  sensitive   = true
}

output "identity_provider_ids" {
  description = "IDs de los proveedores federados creados (si existen)"
  value = merge(
    { for k, idp in aws_cognito_identity_provider.identity : k => idp.id },
    { for k, idp in aws_cognito_identity_provider.identity_custom : k => idp.id },
  )
}

output "resource_server_ids" {
  description = "IDs de los Resource Servers creados"
  value       = { for k, rs in aws_cognito_resource_server.resource_server : k => rs.id }
}

output "user_pool_arns" {
  description = "ARNs de los Cognito User Pools creados por el módulo (las entradas con existing_user_pool_id no aparecen)"
  value       = { for k, pool in aws_cognito_user_pool.pool : k => pool.arn }
}

output "user_group_ids" {
  description = "IDs de los grupos de usuarios creados (si existen)"
  value       = { for k, group in aws_cognito_user_group.group : k => group.id }
}
