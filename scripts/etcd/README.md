# etcd_backup.sh — PPDM Generic Application Agent Backup Script for etcd

## Overview

This script backs up the Kubernetes etcd datastore via the Dell PowerProtect Data Manager (PPDM) Generic Application Agent. It takes a snapshot using `etcdctl snapshot save` and transfers it to DataDomain managed by PPDM.

## Requirements

| Item | Requirement |
|---|---|
| OS | RHEL 8/9 |
| Kubernetes | kubeadm-based cluster (certificates must exist under `/etc/kubernetes/pki/etcd/`) |
| etcdctl | `/usr/local/bin/etcdctl` (v3.5.x recommended) |
| PPDM | 19.16 or later |
| Execution user | root (PPDM Agent runs as root) |

## Installing etcdctl

etcdctl is not available in the default Rocky Linux / RHEL repositories. Download the binary directly from GitHub.

```bash
# Check the etcd version used by your cluster
kubectl -n kube-system get pod -l component=etcd \
  -o jsonpath='{.items[0].spec.containers[0].image}'
# Example: registry.k8s.io/etcd:3.5.15-0  →  use version v3.5.15

# Download the binary
ETCD_VER=v3.5.15
curl -LO "https://github.com/etcd-io/etcd/releases/download/${ETCD_VER}/etcd-${ETCD_VER}-linux-amd64.tar.gz"
tar -xzf etcd-${ETCD_VER}-linux-amd64.tar.gz
sudo mv etcd-${ETCD_VER}-linux-amd64/etcdctl /usr/local/bin/
etcdctl version
```

> **Note:** The image tag may include a `-0` Kubernetes suffix (e.g. `3.5.15-0`). Use only the base version (e.g. `v3.5.15`) when downloading from GitHub.

## PPDM Configuration

| Setting | Value |
|---|---|
| Application Type | **PaaS** |
| Backup Type | **FULL only** (LOG / INCR are not supported) |
| Script Type | Backup |

> **Note:** When Application Type is set to PaaS, no special keyword comment is required in the script.

## PPDM Environment Variables

The following environment variables are automatically injected by PPDM at runtime.

| Variable | Description |
|---|---|
| `DD_TARGET_DIRECTORY` | Backup output path on DataDomain |
| `BACKUP_LEVEL` | Backup level — only `FULL` is accepted |
| `BACKUP_RESPONSE_FILEPATH` | Path where the result JSON is written |

## Uploading the Script

**Always create and edit the script on a Linux machine** before uploading to PPDM. Editing on Windows introduces CRLF (`\r\n`) line endings, which cause the following error at runtime:

```
/bin/bash^M: bad interpreter: No such file or directory
```

If the script was edited on Windows, convert line endings on Linux before uploading:

```bash
sed -i 's/\r//' etcd_backup.sh
cat -A etcd_backup.sh | head -1  # Should show: #!/bin/bash$
```

## Log File

Script execution is logged to:

```
/var/log/etcd/ppdm.log
```

## Standalone Verification (without PPDM)

To verify that etcdctl is working correctly before connecting to PPDM:

```bash
sudo ETCDCTL_API=3 /usr/local/bin/etcdctl snapshot save /tmp/etcd-test.db \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/healthcheck-client.crt \
  --key=/etc/kubernetes/pki/etcd/healthcheck-client.key

sudo ETCDCTL_API=3 /usr/local/bin/etcdctl snapshot status /tmp/etcd-test.db
```
