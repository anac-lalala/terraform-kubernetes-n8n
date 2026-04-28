# Terraform K3s en AWS (Enfoque Academico, Costos Moderados)

Proyecto Terraform para desplegar una arquitectura Kubernetes ligera con K3s sobre EC2, administrable desde Lens, con persistencia separada del cluster mediante PostgreSQL en una EC2 dedicada + volumen EBS.

## 1) Objetivo de la arquitectura

Construir una plataforma sencilla, modular y defendible para laboratorio/clase:

- Kubernetes con K3s en 2 nodos EC2 (server + worker).
- Balanceo externo con Application Load Balancer (ALB).
- Persistencia externa separada del cluster (PostgreSQL en EC2 + EBS).
- Sin EKS, sin NAT Gateway y sin IAM personalizado.

## 2) Diagrama textual de arquitectura

Internet
-> ALB publico (HTTP 80)
-> Target Group (instance) a NodePort 30080
-> Nodos K3s en EC2 (server + worker)
-> Pods de aplicacion
-> Base de datos PostgreSQL externa (EC2 + EBS)

Red VPC:

- VPC: 172.20.4.0/22
- Subnets:
  - public_a: 172.20.4.0/24 (AZ 1)
  - public_d: 172.20.5.0/24 (AZ 2)
  - db_a: 172.20.6.0/24 (AZ 1)
  - db_b: 172.20.7.0/24 (AZ 2)

## 3) Recursos creados

- VPC, 4 subnets, Internet Gateway y route tables.
- Security Groups:
  - sg_alb
  - sg_k3s_nodes
  - sg_database
- 2 instancias EC2 para K3s:
  - k3s_server
  - k3s_worker
- 1 ALB publico con listener HTTP :80 y Target Group a puerto 30080.
- 1 instancia EC2 para PostgreSQL + 1 volumen EBS gp3 adicional para datos.

## 4) Por que K3s y no EKS

- Menor costo y menor complejidad para un ejercicio de clase.
- Evita dependencias de IAM avanzado y controladores adicionales.
- Rapido de instalar y suficiente para demostrar arquitectura Kubernetes.

## 5) Por que se evita NAT Gateway

- NAT Gateway genera costo fijo por hora + trafico.
- En cuenta de estudiante conviene simplificar costos.
- Esta arquitectura prioriza claridad conceptual sobre endurecimiento productivo.

## 6) Por que se evita IAM personalizado

- Restriccion del ejercicio y de cuentas academicas.
- Se evita crear roles/policies/instance profiles para no depender de permisos avanzados.

## 7) Estructura del proyecto

Esta version separa la infraestructura por capas y estados independientes:

- `terraform/01-network/terraform.tfstate`
- `terraform/02-database/terraform.tfstate`
- `terraform/03-k3s-platform/terraform.tfstate`
- `k8s-apps/n8n/` para la aplicacion

```
terraform-k3s-aws/
├── README.md
├── scripts/
│   ├── get-kubeconfig.sh
│   ├── launch-n8n.sh
│   ├── setup-n8n.sh
│   └── validate-n8n.sh
├── terraform/
│   ├── 01-network/
│   ├── 02-database/
│   └── 03-k3s-platform/
└── k8s-apps/
    ├── platform/
    └── n8n/
```

## 8) Configurar terraform.tfvars

1. Copia los ejemplos por capa:

```bash
cp terraform/01-network/terraform.tfvars.example terraform/01-network/terraform.tfvars
cp terraform/03-k3s-platform/terraform.tfvars.example terraform/03-k3s-platform/terraform.tfvars
cp terraform/02-database/terraform.tfvars.example terraform/02-database/terraform.tfvars
```

2. Edita al menos:

- En las tres capas: `project_name`, `aws_region`, `environment`.
- En `03-k3s-platform`: `key_name` y `allowed_ssh_cidr`.
- En `02-database`: `key_name`, `allowed_ssh_cidr` y `n8n_db_password`.

## 9) Ejecutar Terraform

Aplica las capas en este orden:

```bash
cd terraform/01-network && terraform init && terraform apply
cd ../02-database && terraform init && terraform apply
cd ../03-k3s-platform && terraform init && terraform apply
```

La base de datos depende solo de la red. La plataforma K3s depende solo de la red.

Antes de cada `apply`, ejecuta `terraform validate` dentro de cada carpeta de estado.

Despues de crear los tres estados, genera y aplica n8n desde la raiz del proyecto con los outputs de los stacks.

## 10) Conectarse por SSH con key existente

Ejemplos (ajusta ruta de tu .pem):

```bash
ssh -i ~/.ssh/mi-key.pem ubuntu@<K3S_SERVER_PUBLIC_IP>
ssh -i ~/.ssh/mi-key.pem ubuntu@<K3S_WORKER_PUBLIC_IP>
ssh -i ~/.ssh/mi-key.pem ubuntu@<DATABASE_PUBLIC_IP>
```

Tambien puedes usar los outputs `ssh_command_k3s_server`, `ssh_command_k3s_worker` y `database_public_ip`.

Ejemplo para obtener el comando SSH desde Terraform:

```bash
terraform -chdir=terraform/03-k3s-platform output -raw ssh_command_k3s_server
```

## 11) Verificar K3s en el nodo principal

En el server:

```bash
sudo kubectl get nodes -o wide
sudo systemctl status k3s --no-pager
```

## 12) Unir el worker al cluster (manual y simple)

1. En el server, obtener token:

```bash
sudo cat /var/lib/rancher/k3s/server/node-token
```

2. En el worker, ejecutar helper:

```bash
sudo /usr/local/bin/join-k3s-worker.sh <K3S_SERVER_PRIVATE_IP> <TOKEN>
```

3. Validar desde el server:

```bash
sudo kubectl get nodes -o wide
```

## 13) Obtener kubeconfig

En el server:

```bash
sudo cat /etc/rancher/k3s/k3s.yaml
```

O usar script:

```bash
./scripts/get-kubeconfig.sh <K3S_SERVER_PUBLIC_IP_O_DNS>
```

Este script reemplaza `127.0.0.1` por la IP o DNS indicada.

## 14) Importar cluster en Lens

En tu PC crea un túnel:
```bash
ssh -i ~/.ssh/mi-key.pem -L 6443:127.0.0.1:6443 ubuntu@<K3S_SERVER_PUBLIC_IP_O_DNS>
```

1. Copia el kubeconfig ajustado a tu equipo local.
2. En Lens: Add Cluster -> Browse Kubeconfig.
3. Selecciona el archivo kubeconfig.
4. Verifica que el endpoint sea la IP/DNS publico del server y no `127.0.0.1`.

## 15) Instalar NGINX Ingress Controller con NodePort 30080

Como K3s se instala sin Traefik, instala ingress-nginx y luego fija NodePorts:

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.11.1/deploy/static/provider/cloud/deploy.yaml
kubectl apply -f k8s-apps/platform/nginx-ingress-nodeport.yaml
```

Verificar servicio:

```bash
kubectl -n ingress-nginx get svc ingress-nginx-controller
```

Debe mostrar NodePort 30080 para HTTP.

## 16) Desplegar n8n en Kubernetes

### 16.1 Lanzamiento simplificado (recomendado)

Desde la raiz del proyecto:

```bash
 mkdir -p ~/.kube
cp /mnt/c/Users/<user>/AppData/Roaming/Lens/kubeconfigs/<id>-pasted-kubeconfig.yaml ~/.kube/k3s-aws.yaml
```
```bash
chmod +x ./scripts/launch-n8n.sh ./scripts/setup-n8n.sh ./scripts/validate-n8n.sh
./scripts/launch-n8n.sh
```

Este script hace todo el flujo inicial:

- Genera secretos y deployment de n8n con outputs de Terraform.
- Instala ingress-nginx.
- Fuerza NodePort 30080/30443.
- Aplica namespace, secret, deployment, service e ingress de n8n.
- Espera readiness de ingress y n8n.

### 16.2 Flujo manual (si quieres controlar paso a paso)

Ejecuta en tu maquina local (en esta carpeta):

```bash
chmod +x ./scripts/setup-n8n.sh ./scripts/validate-n8n.sh
./scripts/setup-n8n.sh
```

El script lee:

- `terraform/03-k3s-platform` para `alb_dns_name`
- `terraform/02-database` para `database_private_ip`, `n8n_db_name`, `n8n_db_user` y `n8n_db_password`

Y genera:

- `k8s-apps/n8n/generated/deployment.generated.yaml`
- `k8s-apps/n8n/generated/secret.generated.yaml`

Nota: si quieres sobreescribir valores, puedes exportar variables antes del script:

```bash
export N8N_DB_PASSWORD='tu_password_seguro'
export N8N_ENCRYPTION_KEY='tu_clave_larga'
./scripts/setup-n8n.sh
```

### 16.3 Aplicar manifiestos de n8n

```bash
kubectl apply -f k8s-apps/n8n/namespace.yaml
kubectl apply -f k8s-apps/n8n/generated/secret.generated.yaml
kubectl apply -f k8s-apps/n8n/generated/deployment.generated.yaml
kubectl apply -f k8s-apps/n8n/service.yaml
kubectl apply -f k8s-apps/n8n/ingress.yaml
```

### 16.4 Verificar n8n con kubectl

```bash
./scripts/validate-n8n.sh
kubectl -n n8n get pods -o wide
kubectl -n n8n logs deploy/n8n --tail=100
kubectl -n n8n get ingress
```

### 16.5 Acceder a n8n desde el ALB

```bash
cd terraform/03-k3s-platform && terraform output alb_dns_name
```

Abre:

```text
http://<ALB_DNS_NAME>/
```

Si el pod esta `Running` y el ingress-nginx responde en NodePort 30080, deberias ver la interfaz de n8n.

### 16.6 Conexion de n8n hacia PostgreSQL externo

- PostgreSQL queda inicializado en EC2 database con DB `n8n` y usuario `n8n_user`.
- El script `setup-n8n.sh` apunta `DB_POSTGRESDB_HOST` a `database_private_ip` (output de `terraform/02-database`).
- Security Groups permiten 5432 solo desde nodos K3s.

Para revisar desde el nodo database:

```bash
sudo cat /root/n8n-db.env
sudo -u postgres psql -c "\l"
```

### 16.7 Ver en Lens (paso a paso)

1. Importa kubeconfig en Lens (seccion 14).
2. Abre tu cluster y verifica `Nodes`: server y worker en `Ready`.
3. Ve a namespace `ingress-nginx` y valida que el pod controller este `Running`.
4. Ve a namespace `n8n`:
  - `Workloads -> Pods`: pod `n8n` en `Running`.
  - `Network -> Services`: `n8n-service` en puerto 5678.
  - `Network -> Ingresses`: `n8n-ingress` apuntando a `n8n-service:5678`.
5. En `Logs` del pod n8n, confirma que no haya errores de autenticacion a PostgreSQL.

## 17) Destruir infraestructura por capas

```bash
terraform -chdir=terraform/02-database destroy
terraform -chdir=terraform/03-k3s-platform destroy
terraform -chdir=terraform/01-network destroy
```

## 18) Advertencia de costos

Aunque la arquitectura es moderada, puede generar costos:

- ALB (costo por hora y por uso).
- EC2 (server, worker, database).
- EBS (volumenes gp3).
- Transferencia de datos.

Apaga o destruye recursos al terminar el laboratorio.

## Notas de diseno academico

- PostgreSQL no se expone a Internet por puerto 5432 (solo desde sg_k3s_nodes).
- Se evita IAM avanzado para compatibilidad con cuenta de estudiante.
- Se evita EKS y NAT Gateway para mantener costo y complejidad bajo control.
- La capa de persistencia esta separada logicamente del cluster Kubernetes.
