# Kubernetes (kustomize)

This repo ships a simple Kubernetes setup equivalent to `docker-compose.yml`:

- `expresscart` (Node.js) on port `1111`
- `expresscart-nginx` (reverse proxy) on port `8080`
- `expresscart-mongodb` (MongoDB) on port `27017`

## Build images (local clusters)

The ExpressCart Deployment expects a locally built image tag: `expresscart:local`.

```bash
docker build -t expresscart:local .
```

If you are using **kind**:

```bash
kind load docker-image expresscart:local
```

## Deploy

```bash
kubectl apply -k k8s
```

Notes:

- The included PVCs require a default StorageClass in your cluster.

Wait for pods:

```bash
kubectl -n expresscart-demo get pods
```

## Access the app

Port-forward the Nginx Service:

```bash
kubectl -n expresscart-demo port-forward svc/expresscart-nginx 8080:8080
```

Then open:

- Storefront: `http://localhost:8080/`
- Admin: `http://localhost:8080/admin/dashboard`

## Load test data (optional)

Apply the included Job:

```bash
kubectl -n expresscart-demo apply -f k8s/job-testdata.yaml
```

Watch it complete:

```bash
kubectl -n expresscart-demo logs -l job-name=expresscart-testdata -f
```
