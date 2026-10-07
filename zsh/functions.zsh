# Kubernetes helper functions.

function kstp() { kubectl exec "$@" -it -c stp -- bash; }
function kstpsh() { kubectl exec "$@" -it -c stp -- sh; }
function kbash() { kubectl exec "$@" -it -- bash; }
function ksh() { kubectl exec "$@" -it -- /bin/sh; }
function klogs() { kubectl logs "$@" }
function kdp() { kubectl delete pod "$@" }
function kde() { kubectl describe pod "$@" }
function kpp() { kubectl get pods -n platform "$@" }

function kfallback() {
  # Pick the first pod whose name starts with the given prefix and open a shell in it.
  local podname=$(kubectl get pods --no-headers -o custom-columns=":metadata.name" | grep "^$1" | head -1)
  if [ -z "$podname" ]; then
    echo "No pod found with prefix $1"
    return 1
  fi

  # Try kstp(); if it fails try kbash(); if that fails too try ksh().
  if ! kstp "$podname"; then
    echo "Failed to start bash in stp container, trying bash in default container..."
    if ! kbash "$podname"; then
      echo "Failed to start bash in default container, trying /bin/sh..."
      if ! ksh "$podname"; then
        echo "Failed to start /bin/sh as well."
        return 1
      fi
    fi
  fi
}
