# GKE Autopilot in two regions with OpenTofu

[![CI](https://github.com/dancb/gke-autopilot-opentofu/actions/workflows/ci.yml/badge.svg)](https://github.com/dancb/gke-autopilot-opentofu/actions/workflows/ci.yml)

Infrastructure as code for one **GKE Autopilot** cluster per region on Google Cloud, sharing a VPC
and a private Docker registry, plus a small Node.js service that reports the region it runs in.

> **Lab project.** It is a compact starting point for learning and demos. See
> [Limitations](#limitations) before using it for anything else.

## The problem it solves

Repeating the same cluster by hand in a second region is where configurations start to drift. Here a
region is one entry in a list: the subnet and the cluster are created from the same code, and every
cluster pulls the same image from the same registry.

## Architecture

```mermaid
flowchart TB
    DEV["docker buildx"] -->|push| AR
    U1["Users"] --> LB1
    U2["Users"] --> LB2

    subgraph P["Google Cloud project"]
        AR[("Artifact Registry<br/>us-central1")]
        subgraph V["Custom VPC"]
            subgraph R1["us-central1 · 10.10.1.0/24"]
                LB1["Load balancer"] --> C1["GKE Autopilot<br/>welcome-app x2"]
            end
            subgraph R2["us-east1 · 10.10.2.0/24"]
                LB2["Load balancer"] --> C2["GKE Autopilot<br/>welcome-app x2"]
            end
        end
    end

    AR -->|read-only pull| C1
    AR -->|read-only pull| C2
```

## What it creates

| Resource | Quantity | File |
|---|---|---|
| Required Google Cloud APIs | 3 | `apis.tf` |
| Custom-mode VPC | 1 | `network.tf` |
| Subnet | 1 per region | `network.tf` |
| GKE Autopilot cluster | 1 per region | `gke.tf` |
| Artifact Registry repository (Docker) | 1 | `artifact.tf` |
| Read-only access to that repository for the nodes | 1 | `artifact.tf` |

The load balancers are created by Kubernetes when you apply `kubernetes/service.yaml`.

## Requirements

- [OpenTofu](https://opentofu.org) 1.6 or later
- Google Cloud CLI with `gke-gcloud-auth-plugin`, `kubectl` and Docker with `buildx`
- A Google Cloud project with billing and the Cloud Resource Manager API enabled
- A Cloud Storage bucket for the state

## Deploy

### 1. Infrastructure

```bash
gcloud auth application-default login

export TF_VAR_gcp_project_id="<your-project-id>"

tofu init -backend-config="bucket=<your-state-bucket>"
tofu plan
tofu apply
```

### 2. Image

GKE Autopilot runs on `amd64` by default. The `--platform` flag matters if you build on Apple silicon.

```bash
export IMAGE="$(tofu output -raw image_repository)/welcome-app:1.0.0"

gcloud auth configure-docker us-central1-docker.pkg.dev
docker buildx build --platform linux/amd64 -t "$IMAGE" --push application
```

### 3. Application, once per region

```bash
for REGION in us-central1 us-east1; do
  gcloud container clusters get-credentials "gke-autopilot-cluster-$REGION" \
    --region "$REGION" --project "$TF_VAR_gcp_project_id"
  sed "s|IMAGE_PLACEHOLDER|$IMAGE|" kubernetes/deployment.yaml | kubectl apply -f -
  kubectl apply -f kubernetes/service.yaml
done
```

Wait for the external IP and open it. Each cluster answers with its own region. The command reads the
cluster in the current context, which is the last one of the loop:

```bash
kubectl get service welcome-app --watch
```

## Variables

| Name | Default | Description |
|---|---|---|
| `gcp_project_id` | required | Project to deploy into |
| `project_name` | `gke-autopilot` | Prefix of every resource name |
| `gcp_regions` | `["us-central1", "us-east1"]` | One cluster is created in each |
| `subnet_cidrs` | one `/24` per region | Must have an entry for every region |
| `deletion_protection_enabled` | `false` | Set it to `true` for anything that is not a lab |

To add a region, add it to `gcp_regions` and give it a range in `subnet_cidrs`.

## Run the application locally

```bash
docker build -t welcome-app:local application
docker run --rm -p 8080:8080 welcome-app:local
```

`http://localhost:8080` shows `Region: unknown`, because the metadata server only exists on Google Cloud.

## Clean up

Delete the Kubernetes services first, so their load balancers do not stay behind:

```bash
for REGION in us-central1 us-east1; do
  gcloud container clusters get-credentials "gke-autopilot-cluster-$REGION" \
    --region "$REGION" --project "$TF_VAR_gcp_project_id"
  kubectl delete -f kubernetes/service.yaml
done

tofu destroy
```

The APIs stay enabled on purpose: something else in the project may need them.

## Security notes

- The container runs as a non-root user, without Linux capabilities or privilege escalation.
- Image pulls use a read-only role on one repository, not on the whole project.
- Project id and state bucket are inputs; no account data or credentials are in the code.
- State files can contain sensitive values. Keep the bucket private and versioned.

## Cost notes

This stack is **not free while it is up**. You pay for each cluster's management fee, the CPU and
memory requested by the pods, one load balancer per region, the stored images and the traffic between
regions. Use a single region to try it, and destroy it when you finish.

## Limitations

- Each region has its own IP address. There is no global load balancer, so there is no automatic
  failover between regions.
- The service is plain HTTP, without a domain or certificate.
- Clusters keep the default public control plane endpoint and use the default Compute Engine service
  account. Production would need private access and a dedicated service account.
- The registry lives in one region, and the other cluster pulls from it.
- CI validates the code and starts the container. It does not deploy to Google Cloud.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `ImagePullBackOff` with `no match for platform in manifest` | Image built for `arm64`; rebuild with `--platform linux/amd64` |
| `ImagePullBackOff` with `NotFound` | The tag in the deployment was never pushed |
| `gke-gcloud-auth-plugin not found` | `gcloud components install gke-gcloud-auth-plugin` |

## Author

**Daniel Carrasco**, AWS & Kubernetes Architect

Released under the [MIT License](LICENSE).
