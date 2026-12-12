# Azure Bootstrap State

Experimental. Creates the Azure Storage account that holds the Terraform state
of `terraform/azure/foundation`. This stack keeps local state once, before the
remote state exists. See [Azure provider](../../../docs/azure.md) for the
provider status.

## 1. Azure access

Install the Azure CLI and sign in. The CLI session is the credential Terraform
uses; no client secret is stored.

```sh
az login
az account list --output table
az account set --subscription <subscription-id>
```

The identity that runs Terraform needs, on the subscription or on the target
resource groups:

- `Contributor` to create resources.
- `Role Based Access Control Administrator` (or `Owner`) to create the role
  assignments this stack and the foundation make: blob data access for the
  state and network access for the AKS control plane identity.

New subscriptions must have the resource providers registered once:

```sh
for namespace in Microsoft.Storage Microsoft.Network Microsoft.Compute \
  Microsoft.ContainerService Microsoft.ManagedIdentity; do
  az provider register --namespace "$namespace"
done
```

## 2. Create the state account

```sh
cd terraform/azure/bootstrap-state
cp terraform.tfvars.example terraform.tfvars
```

Set `subscription_id`, `location` and `allowed_cidrs` in `terraform.tfvars`.
`allowed_cidrs` must contain the public address of every workstation or runner
that runs Terraform (`curl -fsSL https://ifconfig.me`); the storage firewall
denies everything else.

From the repository root:

```sh
mise run azure:state:plan
mise run azure:state:apply
```

The apply task shows the plan, asks for confirmation and writes
`terraform/azure/foundation/backend.hcl` from the `backend_hcl` output.

## 3. Security notes

- Shared keys are disabled; Terraform reaches the state with Microsoft Entra
  ID (`use_azuread_auth = true`) and the Storage Blob Data Contributor role.
- The account uses TLS 1.2, infrastructure encryption, zone-redundant
  replication, blob versioning and 30 days of blob and container soft delete.
- `prevent_destroy` blocks accidental deletion of the account.
- `terraform.tfvars`, `backend.hcl` and local state files are ignored by Git.
  The subscription ID stays in those files.
