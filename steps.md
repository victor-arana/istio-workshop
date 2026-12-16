Steps:
1. Azure Login
```bash
az login
az account show --output table

## Check the current state of the infrastructure
VARIANT=minimal
tofu -chdir=workstation/$VARIANT apply


curl --noproxy '*' https://ifconfig.me
```

```bash
echo $WORKSHOP_NAME $WORKSHOP_REPO_URL
for t in git curl jq openssl az kubectl helm tofu istioctl; do 
    command -v $t >/dev/null && echo "ok $t" || echo "MISSING $t"; 
done


sudo apt-get update && sudo apt-get install -y git curl
git clone "$WORKSHOP_REPO_URL" ~/istio-workshop
echo 'source "$HOME/istio-workshop/labs/env.sh"' >> ~/.bashrc


# Clone only if not already cloned (otherwise pull latest)
if [ -d ~/istio-workshop/.git ]; then
  git -C ~/istio-workshop pull --ff-only
else
  git clone "$WORKSHOP_REPO_URL" ~/istio-workshop
fi

# Add the source line only once
grep -qxF 'source "$HOME/istio-workshop/labs/env.sh"' ~/.bashrc \
  || echo 'source "$HOME/istio-workshop/labs/env.sh"' >> ~/.bashrc


cd ~/istio-workshop
less scripts/install-tools.sh          # read it first
scripts/install-tools.sh               # installs what is missing, then prints a check
scripts/install-tools.sh --check       # any time: shows ok or MISSING per tool

cd ISTIO_HOME="${ISTIO_HOME:-$HOME/.istio}"


```




## 1. Sign in to your own Azure subscription

The VM belongs to the instructor, but the cluster is created in **your** subscription, with your account. The VM holds no Azure permissions of its own.

```bash
az login --use-device-code          # open the URL it prints on your computer, enter the code, sign in
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
az account show -o table            # check it is the right one
```

Check you can create what the workshop needs:

```bash
echo $WORKSHOP_NAME $TF_VAR_location $TF_VAR_kubernetes_version
for p in Microsoft.ContainerService Microsoft.Compute Microsoft.Network Microsoft.Storage; do
  az provider register --namespace $p
done                                # needs Contributor (or Owner) on the subscription
az vm list-usage -l $TF_VAR_location -o table | grep -iE "DSv5|Total Regional"   # you need about 6 free vCPUs
```

## 2. Create the cluster (stack 1)

```bash
cd ~/istio-workshop/stack-1-cluster
tofu init
tofu plan          # read it: a resource group and one AKS cluster, in your subscription
tofu apply         # type yes; takes 5 to 10 minutes
```

## 3. Connect kubectl

```bash
eval "$(tofu output -raw get_credentials)"
kubectl get nodes

istioctl x precheck
```

## 4. Installing the Istio components into Kubernetes
To perform the demo install, use the `istioctl` CLI as shown next:
```bash
 istioctl install --set profile=demo -y
```
Let’s see what components are installed into the istio-system namespace:

```bash
kubectl get pod -n istio-system
```


## Deploying BookInfo
Create a namespace and enable sidecar injection
```bash
kubectl create namespace bookinfo
kubectl label namespace bookinfo istio-injection=enabled
```

Deploy the application
```bash
ISTIO_HOME="${ISTIO_HOME:-$HOME/.istio}"/istio-1.32.0
cd $ISTIO_HOME/istio-1.32.0$ISTIO_HOME/istio-1.32.0
kubectl apply -n bookinfo -f $ISTIO_HOME/istio-1.32.0/samples/bookinfo/platform/kube/bookinfo.yaml
```

Wait for all pods to be ready
```bash
kubectl get pods -n bookinfo -w
```

Verify the services
```bash
kubectl get svc -n bookinfo
```



## Testing internal connectivity
```bash
kubectl exec -n bookinfo deploy/ratings-v1 -c ratings -- \
  curl -s http://productpage.bookinfo:9080/productpage | head -20
```

## Sertting up the Ingress
Apply the BookInfo gateway and virtual service
```bash
kubectl apply -n bookinfo -f $ISTIO_HOME/istio-1.32.0/samples/bookinfo/networking/bookinfo-gateway.yaml
```
This creates a Gateway and a Virtual Service:
```bash
kubectl get gateway -n bookinfo
kubectl get virtualservice -n bookinfo
```

Get the ingress gateway addresses:
```bash
export INGRESS_HOST=$(kubectl get svc -n istio-system istio-ingressgateway \
  -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
if [ -z "$INGRESS_HOST" ]; then
  export INGRESS_HOST=$(kubectl get svc -n istio-system istio-ingressgateway \
    -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
fi
export INGRESS_PORT=$(kubectl get svc -n istio-system istio-ingressgateway \
  -o jsonpath='{.spec.ports[?(@.name=="http2")].port}')
export GATEWAY_URL=${INGRESS_HOST}:${INGRESS_PORT}

echo "http://${GATEWAY_URL}/productpage"
```

Open that URL in your browser. You should see the Bookinfo product page


## Viewing metrics
If you installed the demo profile, you can install Istio's sample obversability addons:
```bash
kubectl apply -f $ISTIO_HOME/istio-1.32.0/samples/addons/kiali.yaml
kubectl apply -f $ISTIO_HOME/istio-1.32.0/samples/addons/prometheus.yaml
kubectl apply -f $ISTIO_HOME/istio-1.32.0/samples/addons/grafana.yaml
```

Generate some traffic first:
```bash
for i in $(seq 1 100); do
  curl -s -o /dev/null http://${GATEWAY_URL}/productpage
done
```

Open the Kali dashboard
```bash
istioctl dashboard kiali >/tmp/kiali-dashboard.log 2>&1 &
```


Forward port 20001 to your local machine
```bash
ssh -L 20001:localhost:20001 workshop@20.172.128.125
``

Verify Grafana Is Installed and Start the Dashboard on the VM
```bash
kubectl get svc -n istio-system grafana
istioctl dashboard grafana
istioctl dashboard grafana >/tmp/grafana-dashboard.log 2>&1 &
# Stop the Background Dashboard When Done
pkill -f "port-forward.*grafana"
```

Forward port 3000 to your local machine
```bash
ssh -L 3000:localhost:3000 workshop@20.172.128.125
```


From the root of the Istio distribution you downloaded, run the following to install the example supporting components:

```bash
cd ~/.istio/istio-1.32.0
kubectl apply -f ./samples/addons
```

Now, if we check the istio-system namespace, we see the supporting components installed:
```bash
kubectl get pod -n istio-system

cd $HOME
git clone https://github.com/istioinaction/book-source-code

```


The first thing to do is create a namespace in Kubernetes in which we’ll deploy our services:
```bash
kubectl create namespace istioinaction
kubectl config set-context $(kubectl config current-context) --namespace=istioinaction
```

From the root of the source code, run the istioctl command we introduced earlier:
```bash
istioctl kube-inject -f ~/book-source-code/services/catalog/kubernetes/catalog.yaml
```