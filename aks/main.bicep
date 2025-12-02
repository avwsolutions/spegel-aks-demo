@description('The location of the resources')
param location string = resourceGroup().location

@description('Name of the AKS cluster')
param aksName string

@description('Kubernetes version to deploy (e.g., 1.28.3)')
param kubernetesVersion string

@description('VM size for the default node pool')
param nodeVmSize string = 'Standard_DS2_v2'

@description('Node count for the system node pool')
param nodeCount int = 3

@description('SSH public key for node access - SECURE, not stored in params file')
@minLength(1)
param sshPublicKey string

@description('Admin username for Linux nodes')
param adminUsername string = 'azureuser'

@description('Whether to enable RBAC')
param enableRBAC bool = true

@description('Enable managed identity for the AKS cluster')
param identityType string = 'SystemAssigned'

@description('Enable ingressController for the AKS cluster')
param ingressController string = 'None'

@description('List of DNS zone resource IDs (public or private) to attach to App Routing')
param dnsZoneResourceIds array = []

resource aks 'Microsoft.ContainerService/managedClusters@2025-10-01' = {
  name: aksName
  location: location
  identity: {
    type: identityType
  }
  properties: {
    kubernetesVersion: kubernetesVersion
    dnsPrefix: '${aksName}-dns'
    enableRBAC: enableRBAC

    linuxProfile: {
      adminUsername: adminUsername
      ssh: {
        publicKeys: [
          {
            keyData: sshPublicKey
          }
        ]
      }
    }

    ingressProfile: {
      webAppRouting: {
        enabled: true
        dnsZoneResourceIds: dnsZoneResourceIds
        nginx: {
          defaultIngressControllerType: ingressController
        }
      }
    }

    agentPoolProfiles: [
      {
        name: 'systempool'
        mode: 'System'
        count: nodeCount
        vmSize: nodeVmSize
        osType: 'Linux'
        type: 'VirtualMachineScaleSets'
      }
    ]

    networkProfile: {
      networkPlugin: 'azure'
      loadBalancerSku: 'standard'
    }

    apiServerAccessProfile: {
      enablePrivateCluster: false
    }
  }
}

output aksClusterName string = aks.name
output kubeVersion string = aks.properties.kubernetesVersion
