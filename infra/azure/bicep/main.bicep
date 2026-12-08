// Azure Southeast Asia: Container Apps (API), PostgreSQL Flexible Server (PostGIS),
// Azure Cache for Redis, Key Vault, Application Insights, Container Registry.
// No secrets in this file — all via Key Vault references.
param location string = 'southeastasia'
param environment string = 'prod'
resource acr 'Microsoft.ContainerRegistry/registries@2023-07-01' = { name: 'evfn${environment}', location: location, sku: { name: 'Basic' } }
resource kv 'Microsoft.KeyVault/vaults@2023-07-01' = { name: 'evfn-${environment}-kv', location: location, properties: { tenantId: subscription().tenantId, sku: { name: 'standard', family: 'A' }, enableSoftDelete: true } }
resource postgres 'Microsoft.DBforPostgreSQL/flexibleServers@2023-12-01' = {
  name: 'evfn-${environment}-pg', location: location
  sku: { name: 'Standard_B2ms', tier: 'Burstable' }
  properties: { version: '16', storage: { storageSizeGB: 64 }, backup: { backupRetentionDays: 30, geoRedundantBackup: 'Enabled' } }
}
resource redis 'Microsoft.Cache/redis@2023-08-01' = { name: 'evfn-${environment}-redis', location: location, sku: { name: 'Basic', family: 'C', capacity: 1 }, properties: { enableNonSslPort: false } }
resource insights 'Microsoft.Insights/components@2020-02-02' = { name: 'evfn-${environment}-ai', location: location, kind: 'web', properties: { Application_Type: 'web' } }
output acrLoginServer string = acr.properties.loginServer
