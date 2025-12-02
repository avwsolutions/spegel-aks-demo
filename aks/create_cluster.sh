#!/bin/bash
source ../.env

az deployment group create \
  --resource-group ${RESOURCE_GROUP}\
  --template-file main.bicep \
  --parameters aks.bicepparam #\
##--debug