using './main.bicep'

param aksName = readEnvironmentVariable('CLUSTER_NAME')
param kubernetesVersion = '1.32.9'
param nodeVmSize = 'Standard_DS2_v2'
param nodeCount = 3
param adminUsername = 'k8sadmin'
param enableRBAC = true
param identityType = 'SystemAssigned'
param sshPublicKey = readEnvironmentVariable('SSH_KEY')
param ingressController = 'External'
