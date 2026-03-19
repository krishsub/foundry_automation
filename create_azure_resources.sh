#! /usr/bin/bash

# Set variables
RESOURCE_GROUP_PREFIX="Scrap-Resources-"
STORAGE_ACCOUNT_PREFIX="kstoracc"
CONTAINER_NAME="kcontainer"
SEARCH_SERVICE_PREFIX="ksearchsvc-"
AI_FOUNDRY_SERVICE_PREFIX="aif-svc-"
AI_FOUNDRY_PROJECT_PREFIX="aif-devproj-"
LOCATION="swedencentral"

# ensure logged in to Azure CLI
az account show > /dev/null 2>&1 || { echo "Please login to Azure CLI using 'az login'"; exit 1; }

# Get default subscription name
SUBSCRIPTION_NAME=$(az account show --query name -o tsv)

# Get last character of subscription name
LAST_CHAR=${SUBSCRIPTION_NAME: -1}

RESOURCE_GROUP_NAME="${RESOURCE_GROUP_PREFIX}${LAST_CHAR}"

# Create resource group
echo "Creating resource group: $RESOURCE_GROUP_NAME in location: $LOCATION"
az group create --name "$RESOURCE_GROUP_NAME" --location "$LOCATION" --tags "SecurityControl=Ignore" "CostControl=Ignore"

# Create Azure Storage Account
STORAGE_ACCOUNT_NAME="${STORAGE_ACCOUNT_PREFIX}${LAST_CHAR}"
echo "Creating storage account: $STORAGE_ACCOUNT_NAME in resource group: $RESOURCE_GROUP_NAME"
az storage account create --name "$STORAGE_ACCOUNT_NAME" --resource-group "$RESOURCE_GROUP_NAME" --location "$LOCATION" --sku Standard_LRS

# Create container in the storage account
echo "Creating container: $CONTAINER_NAME in storage account: $STORAGE_ACCOUNT_NAME"
az storage container create --name "$CONTAINER_NAME" --account-name "$STORAGE_ACCOUNT_NAME"

# Grant storage blob data contributor role to the current user
CURRENT_USER=$(az ad signed-in-user show --query userPrincipalName -o tsv)
SCOPE="subscriptions/$(az account show --query id -o tsv)/resourceGroups/$RESOURCE_GROUP_NAME/providers/Microsoft.Storage/storageAccounts/$STORAGE_ACCOUNT_NAME"
echo "Assigning 'Storage Blob Data Contributor' role to user: $CURRENT_USER for scope: $SCOPE"
az role assignment create --assignee "$CURRENT_USER" --role "Storage Blob Data Contributor" --scope "$SCOPE"

# Create Azure Search Service
SEARCH_SERVICE_NAME="${SEARCH_SERVICE_PREFIX}${LAST_CHAR}"
echo "Creating Azure Search Service: $SEARCH_SERVICE_NAME in resource group: $RESOURCE_GROUP_NAME"
az search service create --name "$SEARCH_SERVICE_NAME" --resource-group "$RESOURCE_GROUP_NAME" --location "$LOCATION" --sku Standard

# Create AI Foundry Service
AI_FOUNDRY_SERVICE_NAME="${AI_FOUNDRY_SERVICE_PREFIX}${LAST_CHAR}"
echo "Creating AI Foundry Service: $AI_FOUNDRY_SERVICE_NAME in resource group: $RESOURCE_GROUP_NAME"
az cognitiveservices account create --name "$AI_FOUNDRY_SERVICE_NAME" --custom-domain "$AI_FOUNDRY_SERVICE_NAME" --resource-group "$RESOURCE_GROUP_NAME" --location "$LOCATION" --kind AIServices --sku S0

# Create AI Foundry Project
AI_FOUNDRY_PROJECT_NAME="${AI_FOUNDRY_PROJECT_PREFIX}${LAST_CHAR}"
echo "Creating AI Foundry Project: $AI_FOUNDRY_PROJECT_NAME in AI Foundry Service: $AI_FOUNDRY_SERVICE_NAME"
az cognitiveservices account project create --project-name "$AI_FOUNDRY_PROJECT_NAME" --resource-group "$RESOURCE_GROUP_NAME" --location "$LOCATION" --name "$AI_FOUNDRY_SERVICE_NAME"
