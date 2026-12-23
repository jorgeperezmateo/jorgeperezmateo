// Optional real Azure deployment template; compiled offline in CI, never deployed.
// Deploy only to a separately authorized existing lab resource group.
// Parameter is an existing Microsoft Entra security group's object ID.
targetScope = 'resourceGroup'

@description('Object ID of a dedicated Microsoft Entra security group; no default.')
param groupObjectId string

resource readerRole 'Microsoft.Authorization/roleDefinitions@2022-04-01' existing = {
  scope: subscription()
  name: 'acdd72a7-3385-48ef-bd42-f606fba81ae7'
}

resource readerAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, groupObjectId, readerRole.id)
  properties: {
    principalId: groupObjectId
    principalType: 'Group'
    roleDefinitionId: readerRole.id
  }
}
